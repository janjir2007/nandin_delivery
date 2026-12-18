const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');
const { UNITS } = require('../config/constants');
const { need, str, text, int, bool, oneOf, decimal } = require('./fields');

// paranoid: устгахад deleted_at тавигдана (soft delete), restore()-оор сэргээнэ.
// Хуучин захиалгын мөр барааг заасан хэвээр үлдэнэ.
module.exports = sequelize.define('Product', {
  // demo-ийн id (z1, p8, uuts0 …). Seed давтагдахгүй байхад хэрэглэнэ. Шинэ бараанд хоосон байж болно.
  code: { type: DataTypes.STRING, allowNull: true },
  name: need(),
  subtitle: str(),
  cut: str(), // шинэ махны хэсэг: Хаа, Өвчүү, Стейк …
  // piece: ширхэг, kg: кг-аар жинлэнэ (0.5–5), pack: 5/2/1 кг уутаар (бууз, банш)
  unit: oneOf(UNITS, 'piece'),
  price: { ...int(), validate: { min: 0 } }, // piece: 1 ширхэг, kg/pack: 1 кг-ийн үнэ
  piecesPerKg: decimal('piecesPerKg', { allowNull: true, precision: [8, 3] }), // бууз 28.889, банш 80
  description: text(),
  ingredients: text(),
  image: str(), // /uploads/... эсвэл demo-ийн зургийн түлхүүр (pzm, loin …)
  active: bool(true),
  inStock: bool(true),
  featured: bool(false),
  sortOrder: int(0),
}, {
  paranoid: true,
  indexes: [{ unique: true, name: 'products_code_uq', fields: ['code'] }],
});
