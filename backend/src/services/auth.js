const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { jwtSecret } = require('../config/env');
const { ApiError } = require('./errors');
const { validate } = require('./validate');

// Хэрэглэгч олдоогүй үед ч bcrypt ажиллуулж, хариу өгөх хугацааг ижил болгоно
const DUMMY_HASH = bcrypt.hashSync('no-such-user', 10);

// Захиалагч утсан дээрээ удаан нэвтэрсэн хэвээр, ажилтан 30 хоног, админ 7 хоног.
// tokenVersion (PIN/нууц үг солих, идэвхгүй болгох) хуучин token-г шууд хаана.
const TOKEN_TTL = { admin: '7d', staff: '30d', customer: '90d' };

// type: 'admin' | 'staff' | 'customer'. Нэг төрлийн token нөгөө талд хүчингүй.
const signToken = (user, type) => jwt.sign(
  { id: user.id, type, v: user.tokenVersion },
  jwtSecret,
  { algorithm: 'HS256', expiresIn: TOKEN_TTL[type] },
);

function verifyToken(token, type) {
  try {
    const payload = jwt.verify(token, jwtSecret, { algorithms: ['HS256'] });
    return payload.type === type ? payload : null;
  } catch {
    return null;
  }
}

async function adminLogin(Admin, body) {
  const { email, password } = validate(body, {
    email: { label: 'Имэйл', required: true },
    password: { label: 'Нууц үг', required: true, raw: true },
  });
  const admin = await Admin.findOne({ where: { email: email.toLowerCase() } });
  const ok = admin ? await admin.checkPassword(password) : await bcrypt.compare(password, DUMMY_HASH);
  if (!admin || !ok) throw new ApiError(401, 'Имэйл эсвэл нууц үг буруу байна.');
  if (!admin.active) throw new ApiError(403, 'Таны эрх идэвхгүй байна.');
  return { token: signToken(admin, 'admin'), admin };
}

// Дэлгүүр, хүргэлтийн ажилтан: код (D-01 / K-01) + 4 оронтой PIN
async function staffLogin(Staff, body) {
  const { code, pin } = validate(body, {
    code: { label: 'Код', required: true, max: 20 },
    pin: { label: 'PIN', required: true, raw: true, max: 20 },
  });
  const staff = await Staff.findOne({ where: { code: code.toUpperCase() } });
  const ok = staff ? await staff.checkPin(pin) : await bcrypt.compare(pin, DUMMY_HASH);
  if (!staff || !ok) throw new ApiError(401, 'Код эсвэл PIN буруу байна.');
  if (!staff.active) throw new ApiError(403, 'Таны эрх идэвхгүй байна.');
  return { token: signToken(staff, 'staff'), staff };
}

module.exports = {
  adminLogin, staffLogin, signToken, verifyToken, TOKEN_TTL, DUMMY_HASH,
};
