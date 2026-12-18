const sequelize = require('../config/database');
const { ANIMAL_KEYS } = require('../config/constants');
const { need, int, oneOf } = require('./fields');

module.exports = sequelize.define('Animal', {
  key: oneOf(ANIMAL_KEYS),
  name: need(),
  sortOrder: int(0),
}, { indexes: [{ unique: true, name: 'animals_key_uq', fields: ['key'] }] });
