const { sequelize } = require('./models');

// Хүснэгтийн бүтцийг шинэчилнэ. Өгөгдөл устгахгүй. force зөвхөн тестэд (бүх хүснэгтийг дахин үүсгэнэ).
async function applySchemaPatches() {
  // Production дээр alter:true ажиллуулаагүй үед шинэ багана дутуу үлдэх тохиолдол их. IF NOT EXISTS аюулгүй.
  await sequelize.query(
    'ALTER TABLE customers ADD COLUMN IF NOT EXISTS password_hash VARCHAR(255);',
  );
}

async function migrate({ force = false } = {}) {
  if (!force) await applySchemaPatches();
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
