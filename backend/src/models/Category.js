const sequelize = require('../config/database');
const { CATEGORY_KEYS } = require('../config/constants');
const { need, int, oneOf } = require('./fields');

module.exports = sequelize.define('Category', {
  key: oneOf(CATEGORY_KEYS),
  name: need(),
  sortOrder: int(0),
}, { indexes: [{ unique: true, name: 'categories_key_uq', fields: ['key'] }] });
