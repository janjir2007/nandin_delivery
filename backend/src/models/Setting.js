const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');
const { DELIVERY_FEE } = require('../config/constants');
const { int, bool } = require('./fields');

// Нэг л мөр (id = 1). Ажлын цагийг бүхэл цагаар (10 → 10:00).
module.exports = sequelize.define('Setting', {
  openHour: { ...int(10), validate: { min: 0, max: 23 } },
  closeHour: { ...int(21), validate: { min: 1, max: 24 } },
  isOpen: bool(true),
  deliveryFee: { ...int(DELIVERY_FEE), validate: { min: 0 } },
  soundOn: bool(true),
  // Цагаан сарын урьдчилсан захиалгыг хүргэх өдрүүд (хоёулаа орно). null бол урьдчилсан захиалга авахгүй.
  tsFrom: { type: DataTypes.DATEONLY, allowNull: true },
  tsTo: { type: DataTypes.DATEONLY, allowNull: true },
});
