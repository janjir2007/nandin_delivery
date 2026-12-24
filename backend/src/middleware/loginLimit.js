const { rateLimit, ipKeyGenerator } = require('express-rate-limit');

// Тоолуур санах ойд байна: сервер дахин асахад тэглэгдэнэ.
const MIN = 60 * 1000;

// count: 'failed' = зөвхөн амжилтгүй (status >= 400), 'all' = бүх хүсэлт
const limiter = ({
  windowMs, limit, key, message, count = 'failed',
}) => rateLimit({
  windowMs,
  limit,
  skipSuccessfulRequests: count === 'failed',
  standardHeaders: 'draft-7',
  legacyHeaders: false,
  keyGenerator: key,
  handler: (req, res) => res.status(429).json({ message }),
});

const ip = (req) => ipKeyGenerator(req.ip);
const field = (req, name) => String(req.body?.[name] ?? '').replace(/\s/g, '').toLowerCase().slice(0, 255);
const TOO_MANY = 'Оролдлого хэт олон байна. 15 минутын дараа дахин оролдоно уу.';

// Админ: IP + имэйл, 15 минутад 10 буруу оролдлого
exports.adminLoginLimit = () => limiter({
  windowMs: 15 * MIN, limit: 10, key: (req) => `${ip(req)}|${field(req, 'email')}`, message: TOO_MANY,
});

// Ажилтан: 4 оронтой PIN амархан таагдана. IP + код 15 минутад 10, код (бүх IP) 1 цагт 30 буруу.
exports.staffLoginLimits = () => [
  limiter({
    windowMs: 15 * MIN, limit: 10, key: (req) => `${ip(req)}|${field(req, 'code')}`, message: TOO_MANY,
  }),
  limiter({
    windowMs: 60 * MIN,
    limit: 30,
    key: (req) => `code|${field(req, 'code')}`,
    message: 'Энэ кодоор нэвтрэх оролдлого хэт олон байна. 1 цагийн дараа дахин оролдоно уу.',
  }),
];

// SMS код илгээх: утас бүрд 15 минутад 5, IP бүрд 1 цагт 50 (амжилттай ч тоологдоно — SMS мөнгөтэй)
exports.smsSendLimits = () => [
  limiter({
    windowMs: 15 * MIN,
    limit: 5,
    count: 'all',
    key: (req) => `sms|${field(req, 'phone')}`,
    message: 'Код хэт олон удаа илгээлээ. 15 минутын дараа дахин оролдоно уу.',
  }),
  limiter({
    windowMs: 60 * MIN, limit: 50, count: 'all', key: ip, message: 'Хэт олон хүсэлт ирлээ. Түр хүлээгээд дахин оролдоно уу.',
  }),
];

// SMS код шалгах: IP + утас 15 минутад 10 буруу
exports.smsVerifyLimit = () => limiter({
  windowMs: 15 * MIN, limit: 10, key: (req) => `${ip(req)}|${field(req, 'phone')}`, message: TOO_MANY,
});

// Verify.mn session эхлүүлэх: сервер SMS илгээхгүй (хэрэглэгч 144773 руу илгээнэ). Зөвхөн session үүсгэхэд хязгаар.
const VERIFY_START_MSG = 'Баталгаажуулах хүсэлт хэт олон. 15 минутын дараа дахин оролдоно уу.';
exports.verifyMnStartLimits = () => [
  limiter({
    windowMs: 15 * MIN,
    limit: 20,
    count: 'all',
    key: (req) => `verifymn|${field(req, 'phone')}`,
    message: VERIFY_START_MSG,
  }),
  limiter({
    windowMs: 60 * MIN, limit: 80, count: 'all', key: ip, message: 'Хэт олон хүсэлт ирлээ. Түр хүлээгээд дахин оролдоно уу.',
  }),
];
