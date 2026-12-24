const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');
const { need, str, int } = require('./fields');
const { tokenVersionField, addSecret } = require('./account');

const Customer = sequelize.define('Customer', {
  phone: need(),
  name: str(),
  points: { ...int(0), validate: { min: 0 } },
  passwordHash: { type: DataTypes.STRING, allowNull: true },
  tokenVersion: tokenVersionField(),
}, { indexes: [{ unique: true, name: 'customers_phone_uq', fields: ['phone'] }] });

addSecret(Customer, {
  hashField: 'passwordHash',
  set: 'setPassword',
  check: 'checkPassword',
});

module.exports = Customer;
