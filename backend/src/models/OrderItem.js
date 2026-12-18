const sequelize = require('../config/database');
const { UNITS } = require('../config/constants');
const {
  need, int, json, oneOf, decimal,
} = require('./fields');

// Бараа устсан, үнэ өөрчлөгдсөн ч захиалгын мөр хэвээр (нэр, үнийг хуулж хадгална)
module.exports = sequelize.define('OrderItem', {
  productName: need(),
  unit: oneOf(UNITS),
  quantity: decimal('quantity'), // piece: ширхэг, kg: захиалсан кг, pack: нийт кг
  packs: json({}), // pack: { "5": 1, "2": 1, "1": 0 }
  pieces: int(0), // pack: хүссэн ширхэг (байвал)
  options: json([]), // [{ groupId, group, optionId, name, priceDelta }]
  unitPrice: int(), // бараа + сонголтын нэмэгдэл (1 ширхэг эсвэл 1 кг)
  discountPct: int(0), // ЦС-ын кг-ийн хөнгөлөлт
  total: int(),
  weighedKg: decimal('weighedKg', { allowNull: true }),
});
