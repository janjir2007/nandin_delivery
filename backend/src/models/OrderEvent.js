const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');
const { ORDER_STATUSES } = require('../config/constants');
const { str, oneOf } = require('./fields');

// Төлөвийн түүх: хэн, хэзээ, хаанаас хаашаа. created_at = хэзээ.
module.exports = sequelize.define('OrderEvent', {
  fromStatus: { type: DataTypes.STRING, allowNull: true },
  toStatus: oneOf(ORDER_STATUSES),
  actorType: oneOf(['customer', 'staff', 'admin', 'system']),
  actorId: { type: DataTypes.INTEGER, allowNull: true },
  actorName: str(),
  note: str(),
}, { updatedAt: false });
