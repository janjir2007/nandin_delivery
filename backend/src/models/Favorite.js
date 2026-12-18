const sequelize = require('../config/database');

module.exports = sequelize.define('Favorite', {}, {
  updatedAt: false,
  indexes: [{ unique: true, name: 'favorites_customer_product_uq', fields: ['customer_id', 'product_id'] }],
});
