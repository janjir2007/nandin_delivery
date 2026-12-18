const sequelize = require('../config/database');
const { OPTION_TYPES } = require('../config/constants');
const { need, int, oneOf } = require('./fields');

// single: яг нэгийг сонгоно (сонгоогүй бол isDefault-ийг авна), multi: 0 эсвэл хэд хэдийг
module.exports = sequelize.define('OptionGroup', {
  title: need(),
  type: oneOf(OPTION_TYPES, 'single'),
  sortOrder: int(0),
});
