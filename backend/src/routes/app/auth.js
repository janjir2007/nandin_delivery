const bcrypt = require('bcryptjs');
const router = require('express').Router();
const { Customer, SmsCode } = require('../../models');
const { signToken, DUMMY_HASH } = require('../../services/auth');
const sms = require('../../services/sms');
const { clock, today } = require('../../services/dates');
const { SMS_PER_DAY } = require('../../config/constants');
const { validate } = require('../../services/validate');
const { ApiError } = require('../../services/errors');
const { smsSendLimits, smsVerifyLimit } = require('../../middleware/loginLimit');

const CODE_TTL_MS = 5 * 60 * 1000;
const MAX_ATTEMPTS = 5;

// 1) Утсанд код илгээнэ (mock: үргэлж 1234, live: 6 оронтой). Утас бүрд өдөрт 10 удаа (УБ-ын өдрөөр).
router.post('/send-code', ...smsSendLimits(), async (req, res) => {
  const { phone } = validate(req.body, { phone: { label: 'Утас', type: 'phone', required: true } });
  const day = today();
  const prev = await SmsCode.findOne({ where: { phone } });
  const sentCount = prev && prev.sentDay === day ? prev.sentCount : 0;
  if (sentCount >= SMS_PER_DAY) throw new ApiError(429, 'Өнөөдөр хэт олон код авлаа. Маргааш дахин оролдоно уу.');
  const code = sms.generateCode();
  const codeHash = await bcrypt.hash(code, 10);
  const expiresAt = new Date(clock.now().getTime() + CODE_TTL_MS);
  await SmsCode.upsert({
    phone, codeHash, expiresAt, attempts: 0, sentDay: day, sentCount: sentCount + 1,
  }, { conflictFields: ['phone'] });
  await sms.send(phone, `NandinMeat баталгаажуулах код: ${code}`);
  res.json({ message: 'Код илгээлээ.', expiresIn: CODE_TTL_MS / 1000, ...(sms.isMock() && { mock: true }) });
});

// 2) Кодыг шалгана. Шинэ дугаар бол захиалагч үүсгэнэ (нэргүй → isNew: true, апп нэр асууна).
router.post('/verify', smsVerifyLimit(), async (req, res) => {
  const { phone, code } = validate(req.body, {
    phone: { label: 'Утас', type: 'phone', required: true },
    code: { label: 'Код', required: true, raw: true, max: 10 },
  });
  const row = await SmsCode.findOne({ where: { phone } });
  const alive = row && row.expiresAt > clock.now() && row.attempts < MAX_ATTEMPTS;
  const ok = alive ? await bcrypt.compare(code, row.codeHash) : await bcrypt.compare(code, DUMMY_HASH);
  if (!ok) {
    if (alive) await row.increment('attempts');
    throw new ApiError(401, alive || !row ? 'Код буруу байна.' : 'Кодын хугацаа дууссан. Дахин код авна уу.');
  }
  // Өдрийн тоолуур хадгалагдана: кодыг л хүчингүй болгоно
  await row.update({ attempts: MAX_ATTEMPTS, expiresAt: clock.now() });
  const [customer, created] = await Customer.findOrCreate({ where: { phone }, defaults: { phone } });
  res.json({ token: signToken(customer, 'customer'), customer, isNew: created || !customer.name });
});

module.exports = router;
