const router = require('express').Router();
const { Op } = require('sequelize');
const { validate } = require('../../services/validate');
const { ApiError } = require('../../services/errors');
const { sequelize, Address, Favorite, Notification, SmsCode, Order } = require('../../models');

router.get('/', (req, res) => res.json(req.customer));

// Зөвхөн нэр. Утас, оноог захиалагч өөрчилж чадахгүй.
router.put('/', async (req, res) => {
  const data = validate(req.body, { name: { label: 'Нэр', required: true, min: 2, max: 100 } });
  res.json(await req.customer.update(data));
});

function anonPhone(customerId) {
  const n = 10_000_000 + (customerId % 89_000_000);
  return String(n);
}

// Бүртгэл устгах: захиалга байвал хувийн мэдээллийг цэвэрлэнэ, захиалгын түүх үлдэнэ (Play/App Store шаардлага).
router.delete('/', async (req, res) => {
  const customer = req.customer;
  const openOrder = await Order.findOne({
    where: {
      customerId: customer.id,
      status: { [Op.notIn]: ['delivered', 'cancelled'] },
    },
  });
  if (openOrder) {
    throw new ApiError(409, 'Идэвхтэй захиалга байгаа тул одоогоор бүртгэл устгах боломжгүй. Дууссаны дараа дахин оролдоно уу.');
  }

  await sequelize.transaction(async (t) => {
    const phone = customer.phone;
    await Address.destroy({ where: { customerId: customer.id }, transaction: t });
    await Favorite.destroy({ where: { customerId: customer.id }, transaction: t });
    await Notification.destroy({ where: { customerId: customer.id }, transaction: t });
    await SmsCode.destroy({ where: { phone }, transaction: t });
    await customer.update({
      name: '',
      phone: anonPhone(customer.id),
      points: 0,
      tokenVersion: customer.tokenVersion + 1,
    }, { transaction: t });
  });
  res.json({ message: 'Бүртгэл устлаа.' });
});

module.exports = router;
