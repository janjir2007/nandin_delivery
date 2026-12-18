const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const h = require('./helpers');

before(h.setup);
after(h.teardown);

const expectSend = (res) => assert.equal(res.status, 200, JSON.stringify(res.body));

const hidden = (obj) => {
  const json = JSON.stringify(obj);
  return !/pinHash|passwordHash|tokenVersion|codeHash/.test(json);
};

test('customer SMS login: new phone → isNew, then name; mock code is 1234', async () => {
  const phone = h.nextPhone();
  const sent = await h.api('POST', '/api/app/auth/send-code', { body: { phone } });
  assert.equal(sent.status, 200);
  assert.equal(sent.body.mock, true);
  const wrong = await h.api('POST', '/api/app/auth/verify', { body: { phone, code: '0000' } });
  assert.equal(wrong.status, 401);
  assert.match(wrong.body.message, /Код буруу/);

  const ok = await h.api('POST', '/api/app/auth/verify', { body: { phone, code: '1234' } });
  assert.equal(ok.status, 200);
  assert.equal(ok.body.isNew, true);
  assert.equal(ok.body.customer.points, 0);
  assert.ok(hidden(ok.body));

  // Код нэг удаа л хүчинтэй
  assert.equal((await h.api('POST', '/api/app/auth/verify', { body: { phone, code: '1234' } })).status, 401);

  const me = await h.api('PUT', '/api/app/me', { token: ok.body.token, body: { name: 'Б. Номин', points: 99999, phone: '11111111' } });
  assert.equal(me.status, 200);
  assert.equal(me.body.name, 'Б. Номин');
  assert.equal(me.body.points, 0);
  assert.equal(me.body.phone, phone);

  // Дахин нэвтрэхэд нэртэй тул isNew = false
  await h.api('POST', '/api/app/auth/send-code', { body: { phone } });
  const again = await h.api('POST', '/api/app/auth/verify', { body: { phone, code: '1234' } });
  assert.equal(again.body.isNew, false);
  assert.equal(again.body.customer.id, ok.body.customer.id);
});

test('seeded test customer 55501234 with points and addresses', async () => {
  await h.api('POST', '/api/app/auth/send-code', { body: { phone: '55501234' } });
  const v = await h.api('POST', '/api/app/auth/verify', { body: { phone: '55501234', code: '1234' } });
  assert.equal(v.status, 200);
  assert.equal(v.body.isNew, false);
  assert.equal(v.body.customer.name, 'Санаа');
  assert.equal(v.body.customer.points, 1200);
  const addrs = await h.api('GET', '/api/app/addresses', { token: v.body.token });
  assert.equal(addrs.body.length, 2);
});

test('SMS code expires after 5 minutes and after 5 wrong tries', async () => {
  const phone = h.nextPhone();
  await h.api('POST', '/api/app/auth/send-code', { body: { phone } });
  h.at('12:06');
  const late = await h.api('POST', '/api/app/auth/verify', { body: { phone, code: '1234' } });
  h.at('12:00');
  assert.equal(late.status, 401);
  assert.match(late.body.message, /хугацаа дууссан/);

  await h.api('POST', '/api/app/auth/send-code', { body: { phone } });
  for (let i = 0; i < 5; i += 1) await h.api('POST', '/api/app/auth/verify', { body: { phone, code: '9999' } });
  assert.equal((await h.api('POST', '/api/app/auth/verify', { body: { phone, code: '1234' } })).status, 401);
});

test('phone validation and send-code limit (5 per phone / 15 min)', async () => {
  for (const phone of ['1234567', '1234567a', '']) {
    assert.equal((await h.api('POST', '/api/app/auth/send-code', { body: { phone } })).status, 400);
  }
  const phone = h.nextPhone();
  for (let i = 0; i < 5; i += 1) assert.equal((await h.api('POST', '/api/app/auth/send-code', { body: { phone } })).status, 200);
  const blocked = await h.api('POST', '/api/app/auth/send-code', { body: { phone } });
  assert.equal(blocked.status, 429);
  assert.match(blocked.body.message, /хэт олон/);
});

test('SMS: at most 10 codes per phone per UB day', async () => {
  const phone = h.nextPhone();
  // Өмнө нь өнөөдөр 9 удаа илгээсэн гэж тавина (15 минутын хязгаарт хүрэхгүйн тулд)
  expectSend(await h.api('POST', '/api/app/auth/send-code', { body: { phone } }));
  await h.db.SmsCode.update({ sentCount: 9 }, { where: { phone } });
  expectSend(await h.api('POST', '/api/app/auth/send-code', { body: { phone } }));
  assert.equal((await h.db.SmsCode.findOne({ where: { phone } })).sentCount, 10);
  const blocked = await h.api('POST', '/api/app/auth/send-code', { body: { phone } });
  assert.equal(blocked.status, 429);
  assert.match(blocked.body.message, /Маргааш/);
  // Амжилттай нэвтэрсэн ч тоолуур тэглэгдэхгүй
  assert.equal((await h.api('POST', '/api/app/auth/verify', { body: { phone, code: '1234' } })).status, 200);
  assert.equal((await h.api('POST', '/api/app/auth/send-code', { body: { phone } })).status, 429);
  // Өөр утсанд нөлөөлөхгүй
  expectSend(await h.api('POST', '/api/app/auth/send-code', { body: { phone: h.nextPhone() } }));
  // Дараагийн өдөр (УБ) дахин болно
  h.at('09:00', h.dates.addDays(h.realToday, 1));
  try {
    expectSend(await h.api('POST', '/api/app/auth/send-code', { body: { phone } }));
    assert.equal((await h.db.SmsCode.findOne({ where: { phone } })).sentCount, 1);
  } finally {
    h.at('12:00');
  }
});

test('staff login with code + PIN; code is case-insensitive; inactive staff cannot log in', async () => {
  const ok = await h.api('POST', '/api/staff/login', { body: { code: 'd-01', pin: '1234' } });
  assert.equal(ok.status, 200);
  assert.equal(ok.body.staff.role, 'store');
  assert.equal(ok.body.staff.code, 'D-01');
  assert.ok(hidden(ok.body));
  const courier = await h.api('POST', '/api/staff/login', { body: { code: 'K-01', pin: '1234' } });
  assert.equal(courier.body.staff.role, 'courier');

  const wrong = await h.api('POST', '/api/staff/login', { body: { code: 'D-01', pin: '0000' } });
  assert.equal(wrong.status, 401);
  const unknown = await h.api('POST', '/api/staff/login', { body: { code: 'X-99', pin: '0000' } });
  assert.equal(unknown.body.message, wrong.body.message);

  const s = await h.db.Staff.findOne({ where: { code: 'K-02' } });
  const token = (await h.api('POST', '/api/staff/login', { body: { code: 'K-02', pin: '1234' } })).body.token;
  await s.update({ active: false });
  assert.equal((await h.api('GET', '/api/staff/me', { token })).status, 401);
  assert.equal((await h.api('POST', '/api/staff/login', { body: { code: 'K-02', pin: '1234' } })).status, 403);
  await s.update({ active: true });
});

test('staff login limit: 10 failures per IP + code', async () => {
  const ip = h.nextIp();
  for (let i = 0; i < 10; i += 1) await h.api('POST', '/api/staff/login', { ip, body: { code: 'K-01', pin: '0000' } });
  assert.equal((await h.api('POST', '/api/staff/login', { ip, body: { code: 'K-01', pin: '1234' } })).status, 429);
  assert.equal((await h.api('POST', '/api/staff/login', { body: { code: 'K-01', pin: '1234' } })).status, 200);
});

test('admin login by email; errors are Mongolian JSON', async () => {
  const token = await h.admin();
  const me = await h.api('GET', '/api/admin/me', { token });
  assert.equal(me.status, 200);
  assert.equal(me.body.role, 'owner');
  assert.ok(hidden(me.body));
  const bad = await h.api('POST', '/api/admin/login', { body: { email: 'owner@test.mn', password: 'nope-nope' } });
  assert.equal(bad.status, 401);
  assert.match(bad.body.message, /нууц үг буруу/);
  const nf = await h.api('GET', '/api/nope');
  assert.equal(nf.status, 404);
  assert.match(nf.body.message, /олдсонгүй/);
});

test('each token type works only on its own API', async () => {
  const c = await h.customer();
  const staff = await h.staff('D-01');
  const admin = await h.admin();
  assert.equal((await h.api('GET', '/api/app/me', { token: staff })).status, 401);
  assert.equal((await h.api('GET', '/api/app/me', { token: admin })).status, 401);
  assert.equal((await h.api('GET', '/api/staff/me', { token: c.token })).status, 401);
  assert.equal((await h.api('GET', '/api/staff/me', { token: admin })).status, 401);
  assert.equal((await h.api('GET', '/api/admin/me', { token: c.token })).status, 401);
  assert.equal((await h.api('GET', '/api/admin/me', { token: staff })).status, 401);
  assert.equal((await h.api('GET', '/api/app/me', { token: 'garbage' })).status, 401);
});
