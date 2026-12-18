const { sequelize } = require('./models');

// Хүснэгтийн бүтцийг шинэчилнэ. Өгөгдөл устгахгүй. force зөвхөн тестэд (бүх хүснэгтийг дахин үүсгэнэ).
async function migrate({ force = false } = {}) {
  await sequelize.sync(force ? { force: true } : { alter: true });
  // Захиалгын дугаар 1001-ээс. Хэзээ ч буурахгүй, давхардахгүй.
  await sequelize.query('CREATE SEQUENCE IF NOT EXISTS order_number_seq START 1001');
  await sequelize.query(`SELECT setval('order_number_seq', GREATEST(
    (SELECT last_value FROM order_number_seq), (SELECT COALESCE(MAX(number), 1000) FROM orders)))`);
}

module.exports = migrate;

if (require.main === module) {
  migrate()
    .then(() => console.log(`Хүснэгтийн бүтэц шинэчлэгдлээ: ${sequelize.config.database}`))
    .catch((err) => {
      console.error('Migrate алдаа:', err);
      process.exitCode = 1;
    })
    .finally(() => sequelize.close());
}
