const sequelize = require('../config/database');
const Address = require('./Address');
const Admin = require('./Admin');
const Animal = require('./Animal');
const Category = require('./Category');
const Customer = require('./Customer');
const Favorite = require('./Favorite');
const Notification = require('./Notification');
const Option = require('./Option');
const OptionGroup = require('./OptionGroup');
const Order = require('./Order');
const OrderEvent = require('./OrderEvent');
const OrderItem = require('./OrderItem');
const Product = require('./Product');
const Setting = require('./Setting');
const SmsCode = require('./SmsCode');
const Staff = require('./Staff');

const link = (name, onDelete, allowNull = false) => ({ foreignKey: { name, allowNull }, onDelete });

Customer.hasMany(Address, { as: 'addresses', ...link('customerId', 'CASCADE') });
Address.belongsTo(Customer, { as: 'customer', ...link('customerId', 'CASCADE') });

Category.hasMany(Product, { as: 'products', ...link('categoryId', 'RESTRICT') });
Product.belongsTo(Category, { as: 'category', ...link('categoryId', 'RESTRICT') });
Animal.hasMany(Product, { as: 'products', ...link('animalId', 'SET NULL', true) });
Product.belongsTo(Animal, { as: 'animal', ...link('animalId', 'SET NULL', true) });

Product.hasMany(OptionGroup, { as: 'optionGroups', ...link('productId', 'CASCADE') });
OptionGroup.belongsTo(Product, { as: 'product', ...link('productId', 'CASCADE') });
OptionGroup.hasMany(Option, { as: 'options', ...link('groupId', 'CASCADE') });
Option.belongsTo(OptionGroup, { as: 'group', ...link('groupId', 'CASCADE') });

// Захиалгатай хэрэглэгч, барааг устгахгүй (бараа soft delete хийгддэг)
Customer.hasMany(Order, { as: 'orders', ...link('customerId', 'RESTRICT') });
Order.belongsTo(Customer, { as: 'customer', ...link('customerId', 'RESTRICT') });
Staff.hasMany(Order, { as: 'deliveries', ...link('courierId', 'SET NULL', true) });
Order.belongsTo(Staff, { as: 'courier', ...link('courierId', 'SET NULL', true) });

Order.hasMany(OrderItem, { as: 'items', ...link('orderId', 'CASCADE') });
OrderItem.belongsTo(Order, { as: 'order', ...link('orderId', 'CASCADE') });
Product.hasMany(OrderItem, { as: 'orderItems', ...link('productId', 'RESTRICT') });
OrderItem.belongsTo(Product, { as: 'product', ...link('productId', 'RESTRICT') });

Order.hasMany(OrderEvent, { as: 'events', ...link('orderId', 'CASCADE') });
OrderEvent.belongsTo(Order, { as: 'order', ...link('orderId', 'CASCADE') });

Customer.hasMany(Favorite, { as: 'favorites', ...link('customerId', 'CASCADE') });
Favorite.belongsTo(Customer, { as: 'customer', ...link('customerId', 'CASCADE') });
Product.hasMany(Favorite, { as: 'favorites', ...link('productId', 'CASCADE') });
Favorite.belongsTo(Product, { as: 'product', ...link('productId', 'CASCADE') });

Customer.hasMany(Notification, { as: 'notifications', ...link('customerId', 'CASCADE') });
Notification.belongsTo(Customer, { as: 'customer', ...link('customerId', 'CASCADE') });
Order.hasMany(Notification, { as: 'notifications', ...link('orderId', 'CASCADE', true) });
Notification.belongsTo(Order, { as: 'order', ...link('orderId', 'CASCADE', true) });

module.exports = {
  sequelize,
  Address,
  Admin,
  Animal,
  Category,
  Customer,
  Favorite,
  Notification,
  Option,
  OptionGroup,
  Order,
  OrderEvent,
  OrderItem,
  Product,
  Setting,
  SmsCode,
  Staff,
};
