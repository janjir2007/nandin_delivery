const sequelize = require('../config/database');
const { need, str, coord } = require('./fields');

module.exports = sequelize.define('Address', {
  label: str('Гэр'),
  text: need(),
  lat: coord('lat'),
  lng: coord('lng'),
  note: str(),
});
