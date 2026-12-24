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

test('register: verify.mn mock → register → login with password', async () => {
  const phone = h.nextPhone();
  const start = await h.api('POST', '/api/app/auth/verify/start', { body: { phone } });
  assert.equal(start.status, 200);
  const poll = await h.api('GET', `/api/app/auth/verify/${start.body.sessionId}`);
  assert.equal(poll.status, 200);
  assert.ok(poll.body.registerToken);

  const reg = await h.api('POST', '/api/app/auth/register', {
    body: { registerToken: poll.body.registerToken, password: h.DEMO_PASSWORD, name: 'Б. Номин' },
  });
  assert.equal(reg.status, 200);
  assert.equal(reg.body.customer.name, 'Б. Номин');
  assert.ok(hidden(reg.body));

  const bad = await h.api('POST', '/api/app/auth/login', { body: { phone, password: 'wrong-pass' } });
  assert.equal(bad.status, 401);
  const login = await h.api('POST', '/api/app/auth/login', { body: { phone, password: h.DEMO_PASSWORD } });
  assert.equal(login.status, 200);
  assert.equal(login.body.customer.id, reg.body.customer.id);

  assert.equal((await h.api('POST', '/api/app/auth/verify/start', { body: { phone } })).status, 409);
});

test('seeded test customer 55501234: password login, points and addresses', async () => {
  const login = await h.api('POST', '/api/app/auth/login', {
    body: { phone: '55501234', password: h.DEMO_PASSWORD },
  });
  assert.equal(login.status, 200);
  assert.equal(login.body.customer.name, 'Санаа');
  assert.equal(login.body.customer.points, 1200);
  const addrs = await h.api('GET', '/api/app/addresses', { token: login.body.token });
  assert.equal(addrs.body.length, 2);
});

test('verify.mn mock: DELETE /me revokes token', async () => {
  const phone = h.nextPhone();
  const start = await h.api('POST', '/api/app/auth/verify/start', { body: { phone } });
  const poll = await h.api('GET', `/api/app/auth/verify/${start.body.sessionId}`);
  const reg = await h.api('POST', '/api/app/auth/register', {
    body: { registerToken: poll.body.registerToken, password: h.DEMO_PASSWORD, name: 'Устгах тест' },
  });
  assert.equal((await h.api('DELETE', '/api/app/me', { token: reg.body.token })).status, 200);
  assert.equal((await h.api('GET', '/api/app/me', { token: reg.body.token })).status, 401);
});

test('phone validation and verify/start limit', async () => {
  for (const phone of ['1234567', '']) {
    assert.equal((await h.api('POST', '/api/app/auth/verify/start', { body: { phone } })).status, 400);
  }
  const phone = h.nextPhone();
  for (let i = 0; i < 5; i += 1) assert.equal((await h.api('POST', '/api/app/auth/verify/start', { body: { phone } })).status, 200);
  assert.equal((await h.api('POST', '/api/app/auth/verify/start', { body: { phone } })).status, 429);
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