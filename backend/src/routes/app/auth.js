const bcrypt = require('bcryptjs');
const router = require('express').Router();
const { Customer, SmsCode } = require('../../models');
const {
  signToken,
  customerLogin,
  signRegisterToken,
  verifyRegisterToken,
  DUMMY_HASH,
} = require('../../services/auth');
const sms = require('../../services/sms');
const { clock, today } = require('../../services/dates');
const { SMS_PER_DAY } = require('../../config/constants');
const { validate, passwordRule, MIN_PASSWORD } = require('../../services/validate');
const { ApiError } = require('../../services/errors');
const { smsSendLimits, smsVerifyLimit, verifyMnStartLimits } = require('../../middleware/loginLimit');
const {
  isMock: verifyMock,
  createVerifyMnSession,
  getVerifyMnSession,
  rememberVerifySession,
  getRememberedSession,
  consumeVerifySession,
  pruneVerifySessions,
} = require('../../services/verifyMn');

const CODE_TTL_MS = 5 * 60 * 1000;
const MAX_ATTEMPTS = 5;

// Утас + нууц үгээр нэвтрэх (Verify.mn зөвхөн бүртгэлд)
router.post('/login', smsVerifyLimit(), async (req, res) => {
  res.json(await customerLogin(Customer, req.body));
});

// Verify.mn-ээр утас баталгаажуулсны дараа нэр, нууц үг тохируулна
router.post('/register', async (req, res) => {
  const data = validate(req.body, {
    registerToken: { label: 'Баталгаажуулалт', required: true, raw: true, max: 500 },
    password: passwordRule,
    name: { label: 'Нэр', required: true, min: 2, max: 100 },
  });
  const proof = verifyRegisterToken(data.registerToken);
  if (!proof) throw new ApiError(401, 'Баталгаажуулалт хүчинтэй биш эсвэл хугацаа дууссан. Дахин оролдоно уу.');
  const local = getRememberedSession(proof.sessionId);
  if (!local?.phoneVerified || local.phone !== proof.phone) {
    throw new ApiError(401, 'Баталгаажуулалт хүчинтэй биш. Дахин оролдоно уу.');
  }

  let customer = await Customer.findOne({ where: { phone: proof.phone } });
  if (customer?.passwordHash) throw new ApiError(409, 'Энэ дугаар аль хэдийн бүртгэлтэй. Нэвтэрнэ үү.');
  if (!customer) customer = Customer.build({ phone: proof.phone });
  await customer.setPassword(data.password);
  customer.name = data.name;
  await customer.save();
  consumeVerifySession(proof.sessionId);
  res.json({ token: signToken(customer, 'customer'), customer, isNew: true });
});

// --- Хуучин SMS OTP (тест, dev) ---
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
  await row.update({ attempts: MAX_ATTEMPTS, expiresAt: clock.now() });
  const customer = await Customer.findOne({ where: { phone } });
  if (!customer?.passwordHash) throw new ApiError(403, 'Эхлээд бүртгүүлнэ үү (Verify.mn + нууц үг).');
  res.json({ token: signToken(customer, 'customer'), customer, isNew: false });
});

// Verify.mn — зөвхөн бүртгэлийн утас баталгаажуулалт
router.post('/verify/start', ...verifyMnStartLimits(), async (req, res) => {
  pruneVerifySessions();
  const { phone } = validate(req.body, { phone: { label: 'Утас', type: 'phone', required: true } });
  if (!/^[6-9]\d{7}$/.test(phone)) {
    throw new ApiError(400, 'Монгол утасны дугаар буруу (8 орон, 6–9-өөр эхэлнэ).');
  }
  const existing = await Customer.findOne({ where: { phone } });
  if (existing?.passwordHash) {
    throw new ApiError(409, 'Энэ дугаар аль хэдийн бүртгэлтэй. Нэвтэрнэ үү.');
  }
  const session = await createVerifyMnSession(phone);
  rememberVerifySession(session.sessionId, { phone, purpose: 'register' });
  const displayInstruction = session.displayInstruction
    || `Та өөрийн ${phone} дугаараас 144773 дугаарт "${session.text}" гэж SMS илгээнэ үү. 2 SIM-тэй бол зөв SIM-ээ сонгоно уу.`;
  res.json({
    sessionId: session.sessionId,
    phone: session.phone,
    shortcode: session.shortcode,
    text: session.text,
    smsUri: session.smsUri,
    displayInstruction,
    expiresAt: session.expiresAt,
    ...(verifyMock() && { mock: true }),
  });
});

router.get('/verify/:sessionId', async (req, res) => {
  const sessionId = String(req.params.sessionId || '');
  const local = getRememberedSession(sessionId);
  if (!local?.phone) throw new ApiError(404, 'SESSION олдсонгүй');

  const remote = await getVerifyMnSession(sessionId);
  const sessionStatus = remote.sessionStatus || 'PENDING';

  if (sessionStatus !== 'VERIFIED') {
    return res.json({ sessionId, sessionStatus, expiresAt: remote.expiresAt || null });
  }

  local.phoneVerified = true;
  rememberVerifySession(sessionId, local);

  const existing = await Customer.findOne({ where: { phone: local.phone } });
  if (existing?.passwordHash) {
    return res.json({
      sessionId,
      sessionStatus: 'VERIFIED',
      alreadyRegistered: true,
      phone: local.phone,
    });
  }

  res.json({
    sessionId,
    sessionStatus: 'VERIFIED',
    phone: local.phone,
    registerToken: signRegisterToken(local.phone, sessionId),
    passwordMinLength: MIN_PASSWORD,
  });
});

module.exports = router;