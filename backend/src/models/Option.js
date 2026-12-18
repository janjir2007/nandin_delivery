const sequelize = require('../config/database');
const { need, str, int, bool } = require('./fields');

// priceDelta сөрөг байж болно (жижиг пицца −8,000₮)
module.exports = sequelize.define('Option', {
  name: need(),
  note: str(),
  priceDelta: int(0),
  isDefault: bool(false),
  sortOrder: int(0),
});
