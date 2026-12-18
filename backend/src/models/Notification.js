const sequelize = require('../config/database');
const { need, str, bool } = require('./fields');

module.exports = sequelize.define('Notification', {
  title: need(),
  body: str(),
  read: bool(false),
}, { updatedAt: false });
