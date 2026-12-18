const { Admin, Customer, Staff } = require('../models');
const { verifyToken } = require('../services/auth');
const { ApiError, forbidden } = require('../services/errors');

async function load(req, Model, type) {
  const [scheme = '', token] = (req.headers.authorization || '').split(' ');
  if (scheme.toLowerCase() !== 'bearer' || !token) return null;
  const payload = verifyToken(token, type);
  if (!payload) return null;
  // Хүсэлт бүрт DB-ээс шалгана: идэвхгүй ажилтан, хуучин token шууд хаагдана
  const user = await Model.findByPk(payload.id);
  if (!user || payload.v !== user.tokenVersion) return null;
  if (type !== 'customer' && !user.active) return null;
  return user;
}

async function requireCustomer(req, res, next) {
  req.customer = await load(req, Customer, 'customer');
  if (!req.customer) throw new ApiError(401, 'Нэвтэрнэ үү.');
  next();
}

// Token байвал req.customer тавина, байхгүй бол зочин хэвээр (сагсны үнэ тооцоход)
async function optionalCustomer(req, res, next) {
  req.customer = await load(req, Customer, 'customer');
  next();
}

async function requireStaff(req, res, next) {
  req.staff = await load(req, Staff, 'staff');
  if (!req.staff) throw new ApiError(401, 'Ажилтны эрхээр нэвтэрнэ үү.');
  req.actor = { role: req.staff.role, id: req.staff.id, name: req.staff.name };
  next();
}

const staffRole = (role) => (req, res, next) => {
  if (req.staff.role !== role) {
    throw forbidden(role === 'store' ? 'Зөвхөн дэлгүүрийн ажилтан энэ үйлдлийг хийнэ.' : 'Зөвхөн хүргэлтийн ажилтан энэ үйлдлийг хийнэ.');
  }
  next();
};

async function requireAdmin(req, res, next) {
  req.admin = await load(req, Admin, 'admin');
  if (!req.admin) throw new ApiError(401, 'Админ эрхээр нэвтэрнэ үү.');
  req.actor = { role: 'admin', id: req.admin.id, name: req.admin.name };
  next();
}

function requireOwner(req, res, next) {
  if (req.admin.role !== 'owner') throw forbidden('Зөвхөн эзэмшигч энэ үйлдлийг хийнэ.');
  next();
}

module.exports = {
  requireCustomer, optionalCustomer, requireStaff, staffRole, requireAdmin, requireOwner,
};
