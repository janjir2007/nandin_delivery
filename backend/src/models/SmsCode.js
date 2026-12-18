const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');
const { need, int } = require('./fields');

// Утас бүрд нэг идэвхтэй код. Код өөрөө биш, hash-ыг нь хадгална.
module.exports = sequelize.define('SmsCode', {
  phone: need(),
  codeHash: need(),
  expiresAt: need(DataTypes.DATE),
  attempts: int(0),
  // Өдрийн хязгаар (УБ-ын өдрөөр): тухайн өдөр хэдэн код илгээсэн
  sentDay: { type: DataTypes.DATEONLY, allowNull: true },
  sentCount: int(0),
}, { indexes: [{ unique: true, name: 'sms_codes_phone_uq', fields: ['phone'] }] });
