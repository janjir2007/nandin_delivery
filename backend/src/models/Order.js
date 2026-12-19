const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');
const {
  ORDER_STATUSES, ORDER_TYPES, PAYMENT_METHODS, PAYMENT_STATUSES,
} = require('../config/constants');
const {
  need, str, int, oneOf, coord,
} = require('./fields');

const maybeDate = () => ({ type: DataTypes.DATE, allowNull: true });

module.exports = sequelize.define('Order', {
  number: need(DataTypes.INTEGER),
  status: oneOf(ORDER_STATUSES, 'new'),
  type: oneOf(ORDER_TYPES, 'normal'),
  // Хаягийг захиалгын үеийнх нь хэлбэрээр хадгална (хаяг засагдсан ч захиалга өөрчлөгдөхгүй)
  addressLabel: str(),
  addressText: need(),
  addressNote: str(),
  lat: coord('lat'),
  lng: coord('lng'),
  phone: need(),
  customerName: str(),
  note: str(),
  // Цагаан сар: зөвхөн өдөр. Энгийн: asap, эсвэл deliveryDate (өнөөдөр/маргааш) + timeSlot ("18:00–19:00")
  deliveryDate: { type: DataTypes.DATEONLY, allowNull: true },
  asap: { type: DataTypes.BOOLEAN, allowNull: false, defaultValue: true },
  timeSlot: str(),
  paymentMethod: oneOf(PAYMENT_METHODS),
  paymentStatus: oneOf(PAYMENT_STATUSES, 'unpaid'),
  paidAmount: int(0),
  qpayInvoiceId: { type: DataTypes.STRING, allowNull: true },
  // Дүн (бүгд ₮, бүхэл): subtotal = мөрүүдийн нийлбэр (ЦС-ын кг хөнгөлөлт орсон)
  subtotal: int(0),
  promoCode: str(),
  promoPct: int(0),
  discount: int(0), // урамшууллын кодын хөнгөлөлт
  pointsUsed: int(0),
  deliveryFee: int(0),
  total: int(0),
  refundAmount: int(0),
  // Төлсний дараа жинлээд дүн өссөн бол хүргэлтийн үед авах зөрүү
  dueAmount: int(0),
  // Хүргэлтийн ажилтан хаалган дээр авсан дүн (хүргэгдэх үеийн toCollect). Өдрийн тайланд.
  collectedAmount: int(0),
  pointsEarned: int(0),
  cancelReason: str(),
  rejectReason: str(),
  cancelledBy: str(), // customer | store | admin
  confirmedAt: maybeDate(), // ЦС-ын урьдчилсан захиалгыг дэлгүүр баталгаажуулсан
  paidAt: maybeDate(),
  deliveredAt: maybeDate(),
}, { indexes: [{ unique: true, name: 'orders_number_uq', fields: ['number'] }, { fields: ['status'] }] });
