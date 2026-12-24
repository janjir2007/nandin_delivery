// Зөвхөн локал демо өгөгдөл. Байхгүй мөрийг л нэмнэ, байгаа мөрийг хэзээ ч дарж бичихгүй.
require('./config/env');

const {
  sequelize, Address, Admin, Animal, Category, Customer, Option, OptionGroup, Product, Staff,
} = require('./models');
const { getSettings } = require('./services/hours');
const { MIN_PASSWORD } = require('./services/validate');
const data = require('./seedData');

async function seed(transaction, { admin = true } = {}) {
  const added = {};
  const count = (name, created) => { added[name] = (added[name] || 0) + (created ? 1 : 0); };
  const ensure = async (Model, where, defaults, name) => {
    const [row, created] = await Model.findOrCreate({
      where, defaults: { ...where, ...defaults }, transaction, paranoid: false,
    });
    count(name, created);
    return row;
  };

  if (admin) {
    const email = (process.env.ADMIN_EMAIL || 'admin@nandin.mn').trim().toLowerCase();
    const password = process.env.ADMIN_PASSWORD;
    if (!password) throw new Error('ADMIN_PASSWORD тохируулаагүй байна. backend/.env файлаа шалгана уу.');
    if (password.length < MIN_PASSWORD || password.length > 72) throw new Error(`ADMIN_PASSWORD ${MIN_PASSWORD}-72 тэмдэгт байна.`);
    let row = await Admin.findOne({ where: { email }, transaction });
    count('admins', !row);
    if (!row) {
      row = Admin.build({ email, name: 'Эзэмшигч', role: 'owner' });
      await row.setPassword(password);
      await row.save({ transaction });
    }
  }

  // Цагаан сарын хүргэх өдрүүд (demo TSD: 2/1–2/6). Админ өөрчилсөн бол хөндөхгүй.
  const settings = await getSettings(transaction);
  if (!settings.tsFrom && !settings.tsTo && data.settings) {
    await settings.update({ tsFrom: data.settings.tsFrom, tsTo: data.settings.tsTo }, { transaction });
  }

  const categories = {};
  for (const c of data.categories) categories[c.key] = await ensure(Category, { key: c.key }, c, 'categories');
  const animals = {};
  for (const a of data.animals) animals[a.key] = await ensure(Animal, { key: a.key }, a, 'animals');

  for (const { pin, ...s } of data.staff) {
    let row = await Staff.findOne({ where: { code: s.code }, transaction });
    count('staff', !row);
    if (!row) {
      row = Staff.build(s);
      await row.setPin(pin);
      await row.save({ transaction });
    }
  }

  const { addresses, ...c } = data.customer;
  const [customer, newCustomer] = await Customer.findOrCreate({ where: { phone: c.phone }, defaults: c, transaction });
  count('customers', newCustomer);
  const demoPass = process.env.CUSTOMER_DEMO_PASSWORD || 'demo12345';
  if (!customer.passwordHash) {
    await customer.setPassword(demoPass);
    await customer.save({ transaction });
  }
  if (newCustomer) {
    await Address.bulkCreate(addresses.map((a) => ({ ...a, customerId: customer.id })), { transaction });
  }

  for (const {
    category, animal, optionGroups, ...p
  } of data.products) {
    const exists = await Product.findOne({ where: { code: p.code }, transaction, paranoid: false });
    count('products', !exists);
    if (exists) continue;
    const product = await Product.create({
      ...p, categoryId: categories[category].id, animalId: animal ? animals[animal].id : null,
    }, { transaction });
    for (const [i, g] of optionGroups.entries()) {
      const group = await OptionGroup.create({
        productId: product.id, title: g.title, type: g.type, sortOrder: i,
      }, { transaction });
      await Option.bulkCreate(g.options.map((o, k) => ({ ...o, groupId: group.id, sortOrder: k })), { transaction });
    }
  }
  return added;
}

module.exports = seed;

if (require.main === module) {
  if (process.env.NODE_ENV === 'production') {
    console.error('Seed production орчинд ажиллахгүй. Анхны админыг npm run create-admin-аар үүсгэнэ үү.');
    process.exit(1);
  }
  sequelize.transaction((t) => seed(t))
    .then((added) => {
      console.log('Seed дууслаа. Нэмэгдсэн мөр:');
      for (const [k, v] of Object.entries(added)) console.log(`  ${k}: ${v}`);
      console.log('Ажилтан: D-01 (дэлгүүр), K-01, K-02 (хүргэлт) — PIN 1234. Захиалагч: 55501234 (SMS код 1234).');
    })
    .catch((err) => {
      const noSchema = ['42P01', '42703'].includes(err.original?.code);
      console.error('Seed алдаа:', noSchema ? 'хүснэгтийн бүтэц бэлэн биш байна. Эхлээд npm run migrate ажиллуулна уу.' : err.message);
      process.exitCode = 1;
    })
    .finally(() => sequelize.close());
}
