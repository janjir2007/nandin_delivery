const sequelize = require('../config/database');
const { need, str, int } = require('./fields');
const { tokenVersionField } = require('./account');

const Customer = sequelize.define('Customer', {
  phone: need(),
  name: str(),
  points: { ...int(0), validate: { min: 0 } },
  tokenVersion: tokenVersionField(),
}, { indexes: [{ unique: true, name: 'customers_phone_uq', fields: ['phone'] }] });

Customer.prototype.toJSON = function () {
  const data = { ...this.get({ plain: true }) };
  delete data.tokenVersion;
  return data;
};

module.exports = Customer;
