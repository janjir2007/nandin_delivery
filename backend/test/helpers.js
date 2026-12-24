// Тест бүр үргэлж nandin_delivery_test сан дээр ажиллана. .env-ийн DB_NAME-ийг дарж бичнэ.
const os = require('os');
const path = require('path');
const crypto = require('crypto');

const TEST_DB = 'nandin_delivery_test';
process.env.DB_NAME = TEST_DB;
process.env.NODE_ENV = 'test';
process.env.TRUST_PROXY = '1'; // X-Forwarded-For-оор IP солиж, хязгаарлалтыг тусад нь шалгана
process.env.UPLOAD_DIR = path.join(os.tmpdir(), 'nandin-test-uploads');
process.env.JWT_SECRET = process.env.JWT_SECRET || crypto.randomBytes(32).toString('hex');
process.env.QPAY_MODE = 'mock';
process.env.SMS_MODE = 'mock';

const createDatabase = require('../src/createDb');
const db = require('../src/models');
const migrate = require('../src/migrate');
const seed = require('../src/seed');
const app = require('../src/app');
const dates = require('../src/services/dates');

if (db.sequelize.config.database !== TEST_DB) {
  throw new Error(`Тест зөвхөн ${TEST_DB} дээр ажиллана (одоо: ${db.sequelize.config.database}).`);
}

// Цагийг УБ-ын өнөөдрийн 12:00 болгоно (ажлын цагт). Тест бүр хэрэгтэй бол өөрчилнө.
const realToday = dates.today(new Date());
const at = (hhmm, ymd = realToday) => {
  dates.clock.now = () => new Date(`${ymd}T${hhmm}:00+08:00`);
};
at('12:00');

let server;
let seededTs;
let base;
let ipSeq = 0;
let phoneSeq = 0;

const nextIp = () => `10.${(ipSeq >> 16) & 255}.${(ipSeq >> 8) & 255}.${(ipSeq++ & 255) + 1}`;
const nextPhone = () => String(80000000 + (process.pid % 1000) * 1000 + (phoneSeq++));

async function setup() {
  await createDatabase(TEST_DB);
  await migrate({ force: true });
  await db.sequelize.transaction((t) => seed(t, { admin: false }));
  // Seed нь demo-ийн өдрүүдийг (2027-02-01–06) тавьсан эсэх, дараа нь тестэд өнөөдрөөс 30 хоног нээнэ
  const s = await db.Setting.findByPk(1);
  seededTs = { tsFrom: s.tsFrom, tsTo: s.tsTo };
  await s.update({ tsFrom: realToday, tsTo: dates.addDays(realToday, 30) });
  await new Promise((resolve) => {
    server = app.listen(0, '127.0.0.1', resolve);
  });
  base = `http://127.0.0.1:${server.address().port}`;
}

async function teardown() {
  await new Promise((resolve) => server.close(resolve));
  await db.sequelize.close();
}

async function api(method, url, {
  token, body, ip = nextIp(), form,
} = {}) {
  const headers = { 'X-Forwarded-For': ip };
  if (token) headers.Authorization = `Bearer ${token}`;
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  const res = await fetch(base + url, { method, headers, body: form ?? (body === undefined ? undefined : JSON.stringify(body)) });
  const text = await res.text();
  let data;
  try {
    data = JSON.parse(text);
  } catch {
    data = text;
  }
  return { status: res.status, body: data, headers: res.headers };
}

const expectOk = (res, status = 200) => {
  if (res.status !== status) throw new Error(`expected ${status}, got ${res.status} ${JSON.stringify(res.body)}`);
  return res.body;
};

const DEMO_PASSWORD = 'demo12345';

async function registerCustomer({ phone = nextPhone(), password = DEMO_PASSWORD, name = 'Тест Захиалагч' } = {}) {
  const start = expectOk(await api('POST', '/api/app/auth/verify/start', { body: { phone } }));
  const poll = expectOk(await api('GET', `/api/app/auth/verify/${start.sessionId}`));
  if (!poll.registerToken) throw new Error('registerToken алга');
  return expectOk(await api('POST', '/api/app/auth/register', {
    body: { registerToken: poll.registerToken, password, name },
  }));
}

// Verify.mn + нууц үгээр бүртгэж, хаяг нэмсэн захиалагч
async function customer({ name = 'Тест Захиалагч', phone = nextPhone() } = {}) {
  const v = await registerCustomer({ phone, name });
  const addr = expectOk(await api('POST', '/api/app/addresses', {
    token: v.token,
    body: { label: 'Гэр', text: 'Хан-Уул, 15-р хороо' },
  }), 201);
  return { id: v.customer.id, phone, token: v.token, addressId: addr.id };
}

const tokens = {};
async function staff(code) {
  tokens[code] ??= api('POST', '/api/staff/login', { body: { code, pin: '1234' } }).then((r) => expectOk(r).token);
  return tokens[code];
}

let adminToken;
async function admin(role = 'owner') {
  if (role === 'owner') {
    adminToken ??= (async () => {
      const a = db.Admin.build({ email: 'owner@test.mn', name: 'Тест эзэмшигч', role: 'owner' });
      await a.setPassword('test-password-1');
      await a.save();
      return expectOk(await api('POST', '/api/admin/login', { body: { email: 'owner@test.mn', password: 'test-password-1' } })).token;
    })();
    return adminToken;
  }
  const email = `staff${phoneSeq++}@test.mn`;
  const a = db.Admin.build({ email, name: 'Тест ажилтан', role });
  await a.setPassword('test-password-1');
  await a.save();
  return expectOk(await api('POST', '/api/admin/login', { body: { email, password: 'test-password-1' } })).token;
}

// demo-ийн кодоор (z1, p8 …) бараа + сонголтууд
async function product(code) {
  const p = await db.Product.findOne({
    where: { code },
    include: [{ model: db.OptionGroup, as: 'optionGroups', include: [{ model: db.Option, as: 'options' }] }],
    order: [[{ model: db.OptionGroup, as: 'optionGroups' }, 'sortOrder', 'ASC'], [{ model: db.OptionGroup, as: 'optionGroups' }, { model: db.Option, as: 'options' }, 'sortOrder', 'ASC']],
    paranoid: false,
  });
  const option = (group, name) => p.optionGroups.find((g) => g.title === group).options.find((o) => o.name === name).id;
  return { id: p.id, price: p.price, option };
}

async function order(c, body) {
  return expectOk(await api('POST', '/api/app/orders', {
    // Энгийн захиалгад цаг заавал: тестүүд өөрөөр заагаагүй бол "Аль болох хурдан"
    token: c.token, body: { addressId: c.addressId, paymentMethod: 'cash', asap: true, ...body },
  }), 201);
}

const setOrderStatus = (id, status, reason) => db.Order.update({ status, ...(reason && { cancelReason: reason }) }, { where: { id } });

module.exports = {
  setup, teardown, seededTs: () => seededTs, api, expectOk, customer, registerCustomer, DEMO_PASSWORD, staff, admin, product, order, setOrderStatus, nextIp, nextPhone, at, realToday, db, dates,
  base: () => base,
};
