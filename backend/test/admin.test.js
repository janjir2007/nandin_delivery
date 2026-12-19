const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const h = require('./helpers');

before(h.setup);
after(h.teardown);

const PNG = Buffer.from('89504e470d0a1a0a0000000d49484452000000010000000108060000001f15c4890000000d4944415478da63f8cfc0f01f0005000201a1b4ad3c0000000049454e44ae426082', 'hex');

test('product CRUD with soft delete and restore', async () => {
  const token = await h.admin();
  const created = await h.api('POST', '/api/admin/products', {
    token,
    body: {
      name: 'Хонины шинэ хавирга', category: 'raw', animal: 'sheep', cut: 'Хавирга', unit: 'kg', price: 21900, description: 'Шинэ',
    },
  });
  assert.equal(created.status, 201);
  assert.equal(created.body.category.key, 'raw');
  assert.equal(created.body.animal.key, 'sheep');
  assert.equal(created.body.inStock, true);
  const id = created.body.id;

  const bad = await h.api('POST', '/api/admin/products', { token, body: { name: 'x', category: 'nope', unit: 'kg', price: 1 } });
  assert.equal(bad.status, 400);
  assert.equal((await h.api('POST', '/api/admin/products', { token, body: { name: 'x', category: 'hot', unit: 'piece', price: -5 } })).status, 400);

  const upd = await h.api('PUT', `/api/admin/products/${id}`, { token, body: { price: 22900, inStock: false } });
  assert.equal(upd.body.price, 22900);
  assert.equal(upd.body.inStock, false);
  assert.equal(upd.body.name, 'Хонины шинэ хавирга');

  // Захиалгатай барааг ч устгаж болно (soft delete)
  const c = await h.customer();
  await h.api('PUT', `/api/admin/products/${id}`, { token, body: { inStock: true } });
  const o = await h.order(c, { items: [{ productId: id, kg: 1 }] });

  assert.equal((await h.api('DELETE', `/api/admin/products/${id}`, { token })).status, 200);
  assert.equal((await h.api('GET', `/api/app/products/${id}`)).status, 404);
  assert.ok(!(await h.api('GET', '/api/admin/products', { token })).body.some((p) => p.id === id));
  const deleted = await h.api('GET', '/api/admin/products?deleted=true', { token });
  assert.deepEqual(deleted.body.map((p) => p.id), [id]);
  assert.ok(deleted.body[0].deletedAt);
  // Захиалгын түүх хэвээр
  assert.equal((await h.api('GET', `/api/app/orders/${o.id}`, { token: c.token })).body.items[0].productName, 'Хонины шинэ хавирга');
  // Устгасан барааг захиалахгүй
  const r = await h.api('POST', '/api/app/orders', { token: c.token, body: { addressId: c.addressId, paymentMethod: 'cash', items: [{ productId: id, kg: 1 }] } });
  assert.equal(r.status, 400);

  const restored = await h.api('POST', `/api/admin/products/${id}/restore`, { token });
  assert.equal(restored.status, 200);
  assert.equal(restored.body.deletedAt, null);
  assert.equal((await h.api('GET', `/api/app/products/${id}`)).status, 200);
  assert.equal((await h.api('POST', `/api/admin/products/${id}/restore`, { token })).status, 400);
});

test('replace option groups; prices follow the new options', async () => {
  const token = await h.admin();
  const p = await h.product('c3');
  const bad = await h.api('PUT', `/api/admin/products/${p.id}/options`, {
    token, body: { groups: [{ title: 'Хэмжээ', type: 'single', options: [{ name: 'A', isDefault: true }, { name: 'B', isDefault: true }] }] },
  });
  assert.equal(bad.status, 400);
  const res = await h.api('PUT', `/api/admin/products/${p.id}/options`, {
    token,
    body: {
      groups: [
        { title: 'Хэмжээ', type: 'single', options: [{ name: 'Хагас', priceDelta: -15000 }, { name: 'Бүтэн', priceDelta: 0, isDefault: true }] },
        { title: 'Соус', type: 'multi', options: [{ name: 'Сармис', priceDelta: 1500 }] },
      ],
    },
  });
  assert.equal(res.status, 200);
  assert.deepEqual(res.body.optionGroups.map((g) => g.title), ['Хэмжээ', 'Соус']);
  const half = res.body.optionGroups[0].options[0].id;
  const preview = await h.api('POST', '/api/app/cart/preview', { body: { items: [{ productId: p.id, options: [half] }] } });
  assert.equal(preview.body.lines[0].unitPrice, 35900 - 15000);
});

test('image upload: only real images', async () => {
  const token = await h.admin();
  const p = await h.product('z8');
  const form = new FormData();
  form.append('image', new Blob([PNG], { type: 'image/png' }), 'pizza.png');
  const ok = await h.api('POST', `/api/admin/products/${p.id}/image`, { token, form });
  assert.equal(ok.status, 200);
  assert.match(ok.body.image, /^\/uploads\/.+\.png$/);
  const file = await fetch(h.base() + ok.body.image);
  assert.equal(file.status, 200);

  const fake = new FormData();
  fake.append('image', new Blob(['<script>'], { type: 'image/png' }), 'x.png');
  const no = await h.api('POST', `/api/admin/products/${p.id}/image`, { token, form: fake });
  assert.equal(no.status, 400);
  assert.match(no.body.message, /JPG, PNG, WEBP/);
});

test('staff management (owner only); new staff can log in; PIN change logs out', async () => {
  const owner = await h.admin();
  const plain = await h.admin('staff');
  assert.equal((await h.api('GET', '/api/admin/staff', { token: plain })).status, 403);

  const list = await h.api('GET', '/api/admin/staff', { token: owner });
  assert.deepEqual(list.body.map((s) => s.code).sort(), ['D-01', 'K-01', 'K-02']);
  assert.ok(!JSON.stringify(list.body).includes('pinHash'));

  assert.equal((await h.api('POST', '/api/admin/staff', { token: owner, body: { code: 'K-03', name: 'Шинэ', role: 'courier', pin: '12' } })).status, 400);
  const created = await h.api('POST', '/api/admin/staff', { token: owner, body: { code: 'k-03', name: 'Б. Тэмүүжин', role: 'courier', pin: '4321' } });
  assert.equal(created.status, 201);
  assert.equal(created.body.code, 'K-03');
  assert.equal((await h.api('POST', '/api/admin/staff', { token: owner, body: { code: 'K-03', name: 'Давхар', role: 'store', pin: '1111' } })).status, 409);

  const login = await h.api('POST', '/api/staff/login', { body: { code: 'K-03', pin: '4321' } });
  assert.equal(login.status, 200);
  await h.api('PUT', `/api/admin/staff/${created.body.id}`, { token: owner, body: { pin: '9999' } });
  assert.equal((await h.api('GET', '/api/staff/me', { token: login.body.token })).status, 401);
  assert.equal((await h.api('POST', '/api/staff/login', { body: { code: 'K-03', pin: '9999' } })).status, 200);
});

test('settings: open/close, hours, delivery fee; fee applies to new orders', async () => {
  const owner = await h.admin();
  const plain = await h.admin('staff');
  assert.equal((await h.api('PUT', '/api/admin/settings', { token: plain, body: { deliveryFee: 0 } })).status, 403);
  assert.equal((await h.api('PUT', '/api/admin/settings', { token: plain, body: { isOpen: true } })).status, 200);
  assert.equal((await h.api('PUT', '/api/admin/settings', { token: owner, body: { openHour: 22, closeHour: 21 } })).status, 400);

  const s = await h.api('PUT', '/api/admin/settings', { token: owner, body: { openHour: 9, closeHour: 22, deliveryFee: 3000 } });
  assert.equal(s.status, 200);
  assert.equal(s.body.hours, '09:00–22:00');
  try {
    const c = await h.customer();
    const z2 = await h.product('z2');
    h.at('21:30');
    const o = await h.order(c, { items: [{ productId: z2.id }] });
    assert.equal(o.deliveryFee, 3000);
    assert.equal(o.total, 29900 + 3000);
  } finally {
    h.at('12:00');
    await h.api('PUT', '/api/admin/settings', { token: owner, body: { openHour: 10, closeHour: 21, deliveryFee: 5000 } });
  }
});

test('settings: Tsagaan Sar delivery days (owner only, validated, shown to the app)', async () => {
  const owner = await h.admin();
  const plain = await h.admin('staff');
  const put = (token, body) => h.api('PUT', '/api/admin/settings', { token, body });
  const before = (await h.api('GET', '/api/admin/settings', { token: owner })).body;
  try {
    assert.equal((await put(plain, { tsFrom: '2027-02-01', tsTo: '2027-02-06' })).status, 403);
    const bads = [
      [{ tsFrom: '2027-02-06', tsTo: '2027-02-01' }, /эхний өдрөөс хойш/],
      [{ tsFrom: '2027-02-01', tsTo: null }, /хоёуланг нь/],
      [{ tsFrom: '2027-01-01', tsTo: '2027-04-01' }, /90 хоногоос/],
      [{ tsFrom: '2027-02-30', tsTo: '2027-03-01' }, /YYYY-MM-DD/],
    ];
    for (const [body, msg] of bads) {
      const r = await put(owner, body);
      assert.equal(r.status, 400, JSON.stringify(body));
      assert.match(r.body.message, msg);
    }
    // 90 хоног яг болно (1/1 – 3/31)
    assert.equal((await put(owner, { tsFrom: '2027-01-01', tsTo: '2027-03-31' })).status, 200);
    const ok = await put(owner, { tsFrom: '2027-01-31', tsTo: '2027-02-06' });
    assert.equal(ok.status, 200);
    assert.equal(ok.body.tsFrom, '2027-01-31');
    // Нэгийг нь л солих (нөгөө нь хадгалагдсан хэвээр)
    assert.equal((await put(owner, { tsTo: '2027-02-05' })).body.tsTo, '2027-02-05');
    const app = (await h.api('GET', '/api/app/settings')).body;
    assert.equal(app.tsFrom, '2027-01-31');
    assert.equal(app.tsTo, '2027-02-05');
    // Хоёуланг цэвэрлэх = урьдчилсан захиалга хаах
    const off = await put(owner, { tsFrom: null, tsTo: null });
    assert.equal(off.status, 200);
    assert.equal(off.body.tsFrom, null);
    assert.equal((await h.api('GET', '/api/app/settings')).body.tsTo, null);
    // Бусад талбар өөрчлөхөд хөндөгдөхгүй
    assert.equal((await put(plain, { isOpen: true })).status, 200);
  } finally {
    await put(owner, { tsFrom: before.tsFrom, tsTo: before.tsTo });
  }
});

test('admin works orders like the store; reports and history', async () => {
  const token = await h.admin();
  const c = await h.customer();
  const z1 = await h.product('z1');
  const z2 = await h.product('z2');
  const a = await h.order(c, { items: [{ productId: z1.id, quantity: 2 }] });
  const b = await h.order(c, { items: [{ productId: z2.id }] });

  const go = (id, status, reason) => h.api('POST', `/api/admin/orders/${id}/status`, { token, body: { status, reason } });
  assert.equal((await go(a.id, 'preparing')).status, 200);
  assert.equal((await go(a.id, 'ready')).status, 200);
  assert.equal((await go(a.id, 'on_the_way')).status, 409);
  const k1 = await h.staff('K-01');
  await h.api('POST', `/api/staff/orders/${a.id}/status`, { token: k1, body: { status: 'on_the_way' } });
  await h.api('POST', `/api/staff/orders/${a.id}/status`, { token: k1, body: { status: 'delivered' } });
  const rej = await go(b.id, 'cancelled', 'Хэт завгүй');
  assert.equal(rej.body.cancelledBy, 'admin');
  assert.equal(rej.body.events.at(-1).actorType, 'admin');

  const list = await h.api('GET', `/api/admin/orders?q=${a.number}`, { token });
  assert.deepEqual(list.body.items.map((x) => x.id), [a.id]);

  const sum = await h.api('GET', '/api/admin/reports/summary', { token });
  assert.equal(sum.status, 200);
  assert.ok(sum.body.delivered >= 1);
  assert.ok(sum.body.cancelled >= 1);
  assert.ok(sum.body.revenue >= 65800 + 5000);
  const day = sum.body.byDay.find((d) => d.date === h.realToday);
  assert.ok(day && day.count >= 1);
  const top = sum.body.topProducts.find((p) => p.productId === z1.id);
  assert.equal(top.name, 'Махан пицца');
  assert.ok(top.quantity >= 2);

  const hist = await h.api('GET', '/api/admin/reports/history?status=delivered', { token });
  assert.ok(hist.body.items.some((x) => x.id === a.id));
  assert.ok(hist.body.items.every((x) => x.status === 'delivered'));
  assert.equal((await h.api('GET', '/api/admin/reports/summary?from=2026-13-01', { token })).status, 400);
});
