const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const h = require('./helpers');

before(h.setup);
after(h.teardown);

const tomorrow = () => h.dates.addDays(h.realToday, 1);

test('cart preview: server prices options, kg, packs and the delivery fee', async () => {
  const z1 = await h.product('z1');
  const p8 = await h.product('p8');
  const p6 = await h.product('p6');
  const res = await h.api('POST', '/api/app/cart/preview', {
    body: {
      items: [
        { productId: z1.id, quantity: 1, options: [z1.option('Хэмжээ', 'Том'), z1.option('Нэмэлт', 'Мөөг')] },
        { productId: p8.id, kg: 1.5 },
        { productId: p6.id, pieces: 100 },
        // Клиентээс ирсэн үнийг үл тооно
        { productId: z1.id, quantity: 1, price: 1, total: 1 },
      ],
    },
  });
  assert.equal(res.status, 200);
  assert.deepEqual(res.body.lines.map((l) => l.total), [32900 + 10000 + 2000, 59850, 4 * 26000, 32900]);
  assert.deepEqual(res.body.lines[2].packs, { 5: 0, 2: 2, 1: 0 });
  assert.equal(res.body.subtotal, 44900 + 59850 + 104000 + 32900);
  assert.equal(res.body.deliveryFee, 5000);
  assert.equal(res.body.total, res.body.subtotal + 5000);
  assert.equal(res.body.approximate, true);
  assert.equal(res.body.openNow, true);
});

test('preview flags unavailable items; promo; points only when logged in', async () => {
  const z2 = await h.product('z2');
  const c3 = await h.product('c3');
  await h.db.Product.update({ inStock: false }, { where: { id: c3.id } });
  const guest = await h.api('POST', '/api/app/cart/preview', {
    body: { items: [{ productId: z2.id }, { productId: c3.id }], promoCode: 'NANDIN10', usePoints: true },
  });
  await h.db.Product.update({ inStock: true }, { where: { id: c3.id } });
  assert.equal(guest.body.lines.length, 1);
  assert.match(guest.body.unavailable[0].reason, /дууссан/);
  assert.equal(guest.body.discount, 2990);
  assert.equal(guest.body.pointsUsed, 0);

  await h.api('POST', '/api/app/auth/send-code', { body: { phone: '55501234' } });
  const token = (await h.api('POST', '/api/app/auth/verify', { body: { phone: '55501234', code: '1234' } })).body.token;
  const withPts = await h.api('POST', '/api/app/cart/preview', { token, body: { items: [{ productId: z2.id }], usePoints: true } });
  assert.equal(withPts.body.pointsUsed, 1200);
  assert.equal(withPts.body.total, 29900 - 1200 + 5000);

  const badPromo = await h.api('POST', '/api/app/cart/preview', { body: { items: [{ productId: z2.id }], promoCode: 'FREE' } });
  assert.equal(badPromo.status, 400);
  assert.equal((await h.api('POST', '/api/app/cart/preview', { body: { items: [] } })).status, 400);
});

test('create order: totals, snapshot, OrderEvent, points spent', async () => {
  const c = await h.customer();
  await h.db.Customer.update({ points: 500 }, { where: { id: c.id } });
  const z1 = await h.product('z1');
  const o = await h.order(c, {
    items: [{ productId: z1.id, quantity: 2, options: [z1.option('Зах', 'Бяслагтай зах')] }],
    paymentMethod: 'qpay',
    usePoints: true,
    promoCode: 'nandin10',
    note: 'Орцны код 21',
    total: 1, // үл тооно
  });
  assert.equal(o.status, 'new');
  assert.equal(o.statusLabel, 'Шинэ');
  assert.ok(o.number >= 1001);
  assert.equal(o.subtotal, (32900 + 5000) * 2);
  assert.equal(o.discount, 7580);
  assert.equal(o.pointsUsed, 500);
  assert.equal(o.deliveryFee, 5000);
  assert.equal(o.total, 75800 - 7580 - 500 + 5000);
  assert.equal(o.promoCode, 'NANDIN10');
  assert.equal(o.addressText, 'Хан-Уул, 15-р хороо');
  assert.equal(o.asap, true);
  assert.equal(o.canCancel, true);
  assert.equal(o.items[0].unitPrice, 37900);
  assert.deepEqual(o.items[0].options.map((x) => x.name), ['Дунд', 'Бяслагтай зах']);
  assert.equal(o.events.length, 1);
  assert.equal(o.events[0].toStatus, 'new');
  assert.equal(o.events[0].actorType, 'customer');
  assert.equal((await h.db.Customer.findByPk(c.id)).points, 0);

  // Хаягаа засахад захиалга өөрчлөгдөхгүй
  await h.api('PUT', `/api/app/addresses/${c.addressId}`, { token: c.token, body: { text: 'Шинэ хаяг' } });
  assert.equal((await h.api('GET', `/api/app/orders/${o.id}`, { token: c.token })).body.addressText, 'Хан-Уул, 15-р хороо');
});

test('order numbers are sequential and unique', async () => {
  const c = await h.customer();
  const z2 = await h.product('z2');
  const a = await h.order(c, { items: [{ productId: z2.id }] });
  const b = await h.order(c, { items: [{ productId: z2.id }] });
  assert.equal(b.number, a.number + 1);
});

test('create order validation', async () => {
  const c = await h.customer();
  const other = await h.customer();
  const z2 = await h.product('z2');
  const uuts = await h.product('uuts0');
  const cases = [
    [{ items: [] }, 400, /хоосон/],
    [{ items: [{ productId: 999999 }] }, 400, /олдсонгүй/],
    [{ items: [{ productId: z2.id }], paymentMethod: 'bitcoin' }, 400, /Төлбөр/],
    [{ items: [{ productId: z2.id }], addressId: other.addressId }, 400, /Хаяг олдсонгүй/],
    [{ items: [{ productId: uuts.id }] }, 400, /Цагаан сарын урьдчилсан/],
  ];
  for (const [body, status, msg] of cases) {
    const res = await h.api('POST', '/api/app/orders', { token: c.token, body: { addressId: c.addressId, paymentMethod: 'cash', ...body } });
    assert.equal(res.status, status, JSON.stringify(body));
    assert.match(res.body.message, msg);
  }

  const noName = await h.customer({ name: '' });
  const r = await h.api('POST', '/api/app/orders', { token: noName.token, body: { addressId: noName.addressId, paymentMethod: 'cash', items: [{ productId: z2.id }] } });
  assert.equal(r.status, 400);
  assert.match(r.body.message, /нэр/);
});

test('delivery time: required, slot validated (format, opening hours, today-later or tomorrow), stored on the order', async () => {
  const c = await h.customer();
  const z2 = await h.product('z2');
  const today = h.realToday;
  const post = (when) => h.api('POST', '/api/app/orders', {
    token: c.token, body: { addressId: c.addressId, paymentMethod: 'cash', items: [{ productId: z2.id }], ...when },
  });
  const bads = [
    [{}, /Хүргэх цагаа сонгоно уу/],
    [{ asap: false }, /Хүргэх цагаа сонгоно уу/],
    [{ timeSlot: '18:00–19:00' }, /Хүргэх цагаа сонгоно уу/],
    [{ deliveryDate: today }, /Хүргэх цагаа сонгоно уу/],
    [{ deliveryDate: today, timeSlot: '25:00–26:00' }, /цаг буруу/],
    [{ deliveryDate: today, timeSlot: '08:00–09:00' }, /цаг буруу.*10:00–21:00/],
    [{ deliveryDate: today, timeSlot: '21:00–22:00' }, /цаг буруу/],
    [{ deliveryDate: today, timeSlot: '18:00–20:00' }, /цаг буруу/],
    [{ deliveryDate: today, timeSlot: 'Маргааш 18:00–19:00' }, /цаг буруу/],
    [{ deliveryDate: today, timeSlot: '12:00–13:00' }, /өнгөрсөн/], // одоо 12:00
    [{ deliveryDate: h.dates.addDays(today, 2), timeSlot: '18:00–19:00' }, /өнөөдөр эсвэл маргаашаас/],
    [{ deliveryDate: h.dates.addDays(today, -1), timeSlot: '18:00–19:00' }, /өнөөдөр эсвэл маргаашаас/],
  ];
  for (const [when, msg] of bads) {
    const r = await post(when);
    assert.equal(r.status, 400, JSON.stringify(when));
    assert.match(r.body.message, msg, JSON.stringify(when));
  }

  const asap = await h.order(c, { items: [{ productId: z2.id }], asap: true });
  assert.equal(asap.asap, true);
  assert.equal(asap.timeSlot, '');
  assert.equal(asap.deliveryDate, null);

  const later = await h.order(c, { items: [{ productId: z2.id }], asap: false, deliveryDate: today, timeSlot: '13:00–14:00' });
  assert.equal(later.asap, false);
  assert.equal(later.deliveryDate, today);
  assert.equal(later.timeSlot, '13:00–14:00');
  assert.equal(later.type, 'normal');

  const next = await h.order(c, { items: [{ productId: z2.id }], asap: false, deliveryDate: tomorrow(), timeSlot: '10:00–11:00' });
  assert.equal(next.deliveryDate, tomorrow());

  // Дэлгүүр болон хүргэлтийн ажилтан цагийг харна
  const store = await h.api('GET', `/api/staff/orders/${later.id}`, { token: await h.staff('D-01') });
  assert.equal(store.body.timeSlot, '13:00–14:00');
  assert.equal(store.body.deliveryDate, today);
  const admin = await h.api('GET', `/api/admin/orders/${next.id}`, { token: await h.admin() });
  assert.equal(admin.body.timeSlot, '10:00–11:00');
});

test('ASAP only while open; scheduled slots outside hours or when closed; Tsagaan Sar pre-orders still allowed', async () => {
  const c = await h.customer();
  const z2 = await h.product('z2');
  const buuz = await h.product('buuz0');
  const post = (when) => h.api('POST', '/api/app/orders', {
    token: c.token, body: { addressId: c.addressId, paymentMethod: 'cash', items: [{ productId: z2.id }], ...when },
  });
  const slots = async () => (await h.api('GET', '/api/app/settings')).body.slotDays;
  try {
    for (const time of ['09:59', '21:00', '23:30']) {
      h.at(time);
      const res = await post({ asap: true });
      assert.equal(res.status, 409, time);
      assert.match(res.body.message, /10:00–21:00/);
      assert.match(res.body.message, /цагаа сонгоно уу/);
    }
    // Нээхээс өмнө өнөөдрийн цагийг товлоно
    h.at('09:59');
    assert.equal((await slots())[0].times[0], '10:00–11:00');
    assert.equal((await post({ deliveryDate: h.realToday, timeSlot: '10:00–11:00' })).status, 201);
    // Хаасны дараа: өнөөдөр цаг үлдээгүй, маргааш болно
    h.at('21:00');
    const late = await slots();
    assert.deepEqual(late[0].times, []);
    assert.equal(late[1].times.length, 11);
    assert.match((await post({ deliveryDate: h.realToday, timeSlot: '20:00–21:00' })).body.message, /өнгөрсөн/);
    assert.equal((await post({ deliveryDate: tomorrow(), timeSlot: '10:00–11:00' })).status, 201);
    // 14:30 үед 14:00–15:00 өнгөрсөн, 15:00–16:00 болно
    h.at('14:30');
    assert.equal((await slots())[0].times[0], '15:00–16:00');
    assert.match((await post({ deliveryDate: h.realToday, timeSlot: '14:00–15:00' })).body.message, /өнгөрсөн/);
    assert.equal((await post({ deliveryDate: h.realToday, timeSlot: '15:00–16:00' })).status, 201);

    h.at('10:00');
    await h.order(c, { items: [{ productId: z2.id }] });
    h.at('23:30');
    const ts = await h.order(c, { type: 'ts', deliveryDate: tomorrow(), items: [{ productId: buuz.id, kg: 5 }] });
    assert.equal(ts.type, 'ts');
    assert.equal(ts.deliveryDate, tomorrow());
    assert.equal(ts.items[0].discountPct, 3);

    // Захиалга авахаа түр зогсоосон: "Аль болох хурдан" үгүй, цаг товлосон болно
    h.at('12:00');
    await h.db.Setting.update({ isOpen: false }, { where: { id: 1 } });
    assert.equal((await post({ asap: true })).status, 409);
    assert.equal((await post({ deliveryDate: h.realToday, timeSlot: '15:00–16:00' })).status, 201);
  } finally {
    h.at('12:00');
    await h.db.Setting.update({ isOpen: true }, { where: { id: 1 } });
  }
});

test('Tsagaan Sar order: day only, future, ts products only, kg discount, store confirms', async () => {
  const c = await h.customer();
  const buuz = await h.product('buuz0');
  const uuts = await h.product('uuts1');
  const z2 = await h.product('z2');
  const base = { type: 'ts', items: [{ productId: buuz.id, packs: { 5: 3, 2: 1, 1: 1 } }] };
  const bad = [
    [{ ...base }, /өдрөө сонгоно/],
    [{ ...base, deliveryDate: h.realToday }, /маргаашаас/],
    [{ ...base, deliveryDate: tomorrow(), items: [{ productId: z2.id }] }, /Цагаан сарын захиалгад орохгүй/],
  ];
  for (const [body, msg] of bad) {
    const res = await h.api('POST', '/api/app/orders', { token: c.token, body: { addressId: c.addressId, paymentMethod: 'cash', ...body } });
    assert.equal(res.status, 400);
    assert.match(res.body.message, msg);
  }
  const o = await h.order(c, {
    ...base,
    deliveryDate: h.dates.addDays(h.realToday, 3),
    timeSlot: '18:00–19:00', // ЦС-д цаг сонгохгүй, үл тооно
    items: [...base.items, { productId: uuts.id, quantity: 1, options: [uuts.option('Бэлтгэл', 'Чанасан')] }],
  });
  assert.equal(o.timeSlot, '');
  assert.equal(o.asap, false);
  assert.equal(o.items[0].quantity, 18);
  assert.equal(o.items[0].discountPct, 7);
  assert.equal(o.items[0].total, 435240);
  assert.equal(o.items[1].total, 480000 + 50000);
  assert.equal(o.total, 435240 + 530000 + 5000);

  const store = await h.staff('D-01');
  const conf = await h.api('POST', `/api/staff/orders/${o.id}/confirm`, { token: store });
  assert.equal(conf.status, 200);
  assert.ok(conf.body.confirmedAt);
  assert.equal(conf.body.status, 'new');
  const notes = await h.api('GET', '/api/app/notifications', { token: c.token });
  assert.equal(notes.body.items[0].title, 'Захиалга баталгаажлаа');

  // Хөнгөлөлт захиалгын нийт кг-аар: 3 кг бууз (үхрийн) + 3 кг бууз (хонины) = 6 кг → 3%
  const two = await h.order(c, {
    type: 'ts',
    deliveryDate: tomorrow(),
    items: [
      { productId: buuz.id, kg: 3, options: [buuz.option('Мах', 'Үхрийн')] },
      { productId: buuz.id, kg: 3, options: [buuz.option('Мах', 'Хонины')] },
    ],
  });
  assert.deepEqual(two.items.map((i) => i.discountPct), [3, 3]);
  assert.equal(two.subtotal, 2 * Math.round(78000 * 0.97));
});

test('Tsagaan Sar delivery day must be inside the settings range', async () => {
  const c = await h.customer();
  const buuz = await h.product('buuz0');
  const body = (deliveryDate) => ({
    addressId: c.addressId, paymentMethod: 'cash', type: 'ts', deliveryDate, items: [{ productId: buuz.id, kg: 2 }],
  });
  const s = await h.db.Setting.findByPk(1);
  const saved = { tsFrom: s.tsFrom, tsTo: s.tsTo };
  try {
    await s.update({ tsFrom: h.dates.addDays(h.realToday, 5), tsTo: h.dates.addDays(h.realToday, 7) });
    for (const day of [4, 8, 40]) {
      const res = await h.api('POST', '/api/app/orders', { token: c.token, body: body(h.dates.addDays(h.realToday, day)) });
      assert.equal(res.status, 400, `day +${day}`);
      assert.match(res.body.message, /хооронд хүргэнэ/);
    }
    for (const day of [5, 7]) {
      const ok = await h.api('POST', '/api/app/orders', { token: c.token, body: body(h.dates.addDays(h.realToday, day)) });
      assert.equal(ok.status, 201, ok.body.message);
    }
    // Өнгөрсөн өдөр муж дотор байсан ч маргаашаас хойш л
    await s.update({ tsFrom: h.dates.addDays(h.realToday, -3), tsTo: h.dates.addDays(h.realToday, 3) });
    assert.match((await h.api('POST', '/api/app/orders', { token: c.token, body: body(h.realToday) })).body.message, /маргаашаас/);

    // Тохируулаагүй бол урьдчилсан захиалга авахгүй (энгийн захиалга хэвээр)
    await s.update({ tsFrom: null, tsTo: null });
    const closed = await h.api('POST', '/api/app/orders', { token: c.token, body: body(h.dates.addDays(h.realToday, 1)) });
    assert.equal(closed.status, 400);
    assert.match(closed.body.message, /авахгүй байна/);
    const z2 = await h.product('z2');
    assert.equal((await h.order(c, { items: [{ productId: z2.id }] })).type, 'normal');
  } finally {
    await s.update(saved);
  }
});

test('full flow: store → courier → delivered; every step is an OrderEvent; points added', async () => {
  const c = await h.customer();
  const z2 = await h.product('z2');
  const o = await h.order(c, { items: [{ productId: z2.id, quantity: 2 }], paymentMethod: 'cash' });
  const store = await h.staff('D-01');
  const k1 = await h.staff('K-01');

  const go = (token, status, reason) => h.api('POST', `/api/staff/orders/${o.id}/status`, { token, body: { status, reason } });

  // Хүргэлтийн ажилтан бэлэн болоогүйг авахгүй
  assert.equal((await go(k1, 'on_the_way')).status, 409);
  assert.equal((await h.api('POST', `/api/staff/orders/${o.id}/take`, { token: k1 })).status, 409);
  // Дэлгүүр алхам алгасахгүй
  assert.equal((await go(store, 'ready')).status, 409);

  let r = await go(store, 'preparing');
  assert.equal(r.status, 200);
  assert.deepEqual(r.body.next, ['ready', 'cancelled']);
  // Захиалагч бэлтгэж эхэлсэн захиалгыг цуцлахгүй
  const late = await h.api('POST', `/api/app/orders/${o.id}/cancel`, { token: c.token, body: {} });
  assert.equal(late.status, 409);

  assert.equal((await go(store, 'ready')).status, 200);
  // Дэлгүүр хүргэлтийн ажилтны алхмыг хийхгүй
  assert.equal((await go(store, 'on_the_way')).status, 409);
  assert.equal((await go(store, 'delivered')).status, 409);

  const avail = await h.api('GET', '/api/staff/orders?scope=available', { token: k1 });
  assert.ok(avail.body.some((x) => x.id === o.id));

  r = await h.api('POST', `/api/staff/orders/${o.id}/take`, { token: k1 });
  assert.equal(r.status, 200);
  assert.equal(r.body.courier.code, 'K-01');
  assert.equal(r.body.status, 'ready');

  // Өөр ажилтан авсан захиалгыг авахгүй, хөдөлгөхгүй, харахгүй
  const k2 = await h.staff('K-02');
  assert.equal((await h.api('POST', `/api/staff/orders/${o.id}/take`, { token: k2 })).status, 409);
  assert.equal((await go(k2, 'on_the_way')).status, 409);
  assert.equal((await h.api('GET', `/api/staff/orders/${o.id}`, { token: k2 })).status, 404);
  assert.ok(!(await h.api('GET', '/api/staff/orders?scope=available', { token: k2 })).body.some((x) => x.id === o.id));

  assert.equal((await go(k1, 'delivered')).status, 409);
  assert.equal((await go(k1, 'on_the_way')).status, 200);
  const mine = await h.api('GET', '/api/staff/orders?scope=mine', { token: k1 });
  assert.ok(mine.body.some((x) => x.id === o.id));
  r = await go(k1, 'delivered');
  assert.equal(r.status, 200);
  assert.equal(r.body.status, 'delivered');
  assert.equal(r.body.paymentStatus, 'paid');
  assert.equal(r.body.paidAmount, 64800);
  assert.equal(r.body.pointsEarned, 598); // 59,800₮ / 100
  assert.equal(r.body.collectedAmount, 64800);
  assert.ok(r.body.deliveredAt);

  // Дууссан захиалгыг хэн ч хөдөлгөхгүй
  assert.equal((await go(store, 'cancelled', 'x')).status, 409);
  assert.equal((await go(k1, 'delivered')).status, 409);

  assert.deepEqual(
    r.body.events.map((e) => [e.fromStatus, e.toStatus, e.actorType]),
    [[null, 'new', 'customer'], ['new', 'preparing', 'staff'], ['preparing', 'ready', 'staff'], ['ready', 'ready', 'staff'], ['ready', 'on_the_way', 'staff'], ['on_the_way', 'delivered', 'staff']],
  );
  assert.equal(r.body.events[1].actorName, 'Г. Болормаа');
  assert.equal(r.body.events[5].actorName, 'Э. Бат-Эрдэнэ');

  assert.equal((await h.db.Customer.findByPk(c.id)).points, 598);
  const today = await h.api('GET', '/api/staff/orders?scope=today', { token: k1 });
  assert.ok(today.body.some((x) => x.id === o.id));

  const notes = await h.api('GET', '/api/app/notifications', { token: c.token });
  assert.deepEqual(notes.body.items.map((n) => n.title), ['Захиалга хүргэгдлээ', 'Хүргэлт таны зүг явж байна', 'Хүргэлтэд бэлэн', 'Таны захиалгыг бэлтгэж байна']);
  assert.equal(notes.body.items[0].body, '+598 оноо орлоо');
  assert.equal(notes.body.unread, 4);
  await h.api('POST', '/api/app/notifications/read-all', { token: c.token });
  assert.equal((await h.api('GET', '/api/app/notifications', { token: c.token })).body.unread, 0);
});

test('courier can mark an untaken ready order on the way (takes it); two couriers race → one 409', async () => {
  const c = await h.customer();
  const z2 = await h.product('z2');
  const o = await h.order(c, { items: [{ productId: z2.id }] });
  await h.setOrderStatus(o.id, 'ready');
  const [a, b] = await Promise.all([
    h.api('POST', `/api/staff/orders/${o.id}/status`, { token: await h.staff('K-01'), body: { status: 'on_the_way' } }),
    h.api('POST', `/api/staff/orders/${o.id}/status`, { token: await h.staff('K-02'), body: { status: 'on_the_way' } }),
  ]);
  assert.deepEqual([a.status, b.status].sort(), [200, 409]);
});

test('customer cancels only while new; points come back; store reject needs a reason', async () => {
  const c = await h.customer();
  await h.db.Customer.update({ points: 300 }, { where: { id: c.id } });
  const z2 = await h.product('z2');
  const o = await h.order(c, { items: [{ productId: z2.id }], usePoints: true });
  assert.equal((await h.db.Customer.findByPk(c.id)).points, 0);

  const other = await h.customer();
  assert.equal((await h.api('POST', `/api/app/orders/${o.id}/cancel`, { token: other.token, body: {} })).status, 404);

  const res = await h.api('POST', `/api/app/orders/${o.id}/cancel`, { token: c.token, body: { reason: 'Санамсаргүй захиалсан' } });
  assert.equal(res.status, 200);
  assert.equal(res.body.status, 'cancelled');
  assert.equal(res.body.cancelledBy, 'customer');
  assert.equal(res.body.cancelReason, 'Санамсаргүй захиалсан');
  assert.equal(res.body.canCancel, false);
  assert.equal((await h.db.Customer.findByPk(c.id)).points, 300);
  assert.equal((await h.api('POST', `/api/app/orders/${o.id}/cancel`, { token: c.token, body: {} })).status, 409);

  const o2 = await h.order(c, { items: [{ productId: z2.id }] });
  const store = await h.staff('D-01');
  const noReason = await h.api('POST', `/api/staff/orders/${o2.id}/status`, { token: store, body: { status: 'cancelled' } });
  assert.equal(noReason.status, 400);
  const rej = await h.api('POST', `/api/staff/orders/${o2.id}/status`, { token: store, body: { status: 'cancelled', reason: 'Бүтээгдэхүүн дууссан' } });
  assert.equal(rej.status, 200);
  assert.equal(rej.body.rejectReason, 'Бүтээгдэхүүн дууссан');
  assert.equal(rej.body.cancelledBy, 'store');
  assert.equal(rej.body.events.at(-1).note, 'Бүтээгдэхүүн дууссан');

  // Бэлтгэж байх үед цуцлах → cancelReason
  const o3 = await h.order(c, { items: [{ productId: z2.id }] });
  await h.setOrderStatus(o3.id, 'on_the_way');
  const cx = await h.api('POST', `/api/staff/orders/${o3.id}/status`, { token: store, body: { status: 'cancelled', reason: 'Хаяг олдсонгүй' } });
  assert.equal(cx.body.cancelReason, 'Хаяг олдсонгүй');
  assert.equal(cx.body.rejectReason, '');
  // Хүргэлтийн ажилтан цуцлахгүй
  const o4 = await h.order(c, { items: [{ productId: z2.id }] });
  await h.setOrderStatus(o4.id, 'ready');
  assert.equal((await h.api('POST', `/api/staff/orders/${o4.id}/status`, { token: await h.staff('K-01'), body: { status: 'cancelled', reason: 'x' } })).status, 409);
});

test('weighing: price recalculated from the weighed kg; only kg items, only before ready', async () => {
  const c = await h.customer();
  await h.db.Customer.update({ points: 100000 }, { where: { id: c.id } });
  const p8 = await h.product('p8');
  const z2 = await h.product('z2');
  const o = await h.order(c, { items: [{ productId: p8.id, kg: 1.5 }, { productId: z2.id }], usePoints: true });
  assert.equal(o.subtotal, 59850 + 29900);
  assert.equal(o.pointsUsed, 89750);
  assert.equal(o.total, 5000);
  const store = await h.staff('D-01');
  const [meat, pizza] = o.items;

  const w = (itemId, kg, token = store) => h.api('POST', `/api/staff/orders/${o.id}/items/${itemId}/weigh`, { token, body: { kg } });
  assert.equal((await w(pizza.id, 1)).status, 400);
  assert.equal((await w(meat.id, 0)).status, 400);
  assert.equal((await w(meat.id, 1.55)).status, 400);
  assert.equal((await w(meat.id, 1.4, await h.staff('K-01'))).status, 403);

  const r = await w(meat.id, 1.4);
  assert.equal(r.status, 200);
  assert.equal(r.body.items[0].weighedKg, 1.4);
  assert.equal(r.body.items[0].quantity, 1.5);
  assert.equal(r.body.items[0].total, 55860);
  assert.equal(r.body.subtotal, 55860 + 29900);
  // Дүн буурсан тул илүү ашигласан оноо буцна
  assert.equal(r.body.pointsUsed, 85760);
  assert.equal(r.body.total, 5000);
  assert.equal((await h.db.Customer.findByPk(c.id)).points, 100000 - 89750 + (89750 - 85760));
  assert.match(r.body.events.at(-1).note, /1\.5 → 1\.4 кг/);

  await h.setOrderStatus(o.id, 'ready');
  assert.equal((await w(meat.id, 1.3)).status, 409);
});

test('delivered points use the weighed price', async () => {
  const c = await h.customer();
  const p9 = await h.product('p9');
  const o = await h.order(c, { items: [{ productId: p9.id, kg: 2 }] });
  const store = await h.staff('D-01');
  await h.api('POST', `/api/staff/orders/${o.id}/items/${o.items[0].id}/weigh`, { token: store, body: { kg: 2.3 } });
  await h.setOrderStatus(o.id, 'on_the_way');
  await h.db.Order.update({ courierId: null }, { where: { id: o.id } });
  const r = await h.api('POST', `/api/staff/orders/${o.id}/status`, { token: await h.staff('K-01'), body: { status: 'delivered' } });
  assert.equal(r.status, 200);
  assert.equal(r.body.subtotal, Math.round(23900 * 2.3));
  assert.equal(r.body.pointsEarned, Math.floor(Math.round(23900 * 2.3) / 100));
});

test('customer order list, scopes, other customers cannot see', async () => {
  const c = await h.customer();
  const other = await h.customer();
  const z2 = await h.product('z2');
  const a = await h.order(c, { items: [{ productId: z2.id }] });
  const b = await h.order(c, { items: [{ productId: z2.id }] });
  await h.setOrderStatus(b.id, 'delivered');
  const all = await h.api('GET', '/api/app/orders', { token: c.token });
  assert.deepEqual(all.body.items.map((x) => x.id), [b.id, a.id]);
  assert.deepEqual((await h.api('GET', '/api/app/orders?scope=active', { token: c.token })).body.items.map((x) => x.id), [a.id]);
  assert.deepEqual((await h.api('GET', '/api/app/orders?scope=done', { token: c.token })).body.items.map((x) => x.id), [b.id]);
  assert.equal((await h.api('GET', `/api/app/orders/${a.id}`, { token: other.token })).status, 404);
  assert.equal((await h.api('GET', '/api/app/orders', { token: other.token })).body.total, 0);
});

test('reorder: same items and options, skips what is gone, re-priced', async () => {
  const c = await h.customer();
  const z1 = await h.product('z1');
  const c5 = await h.product('c5');
  const p8 = await h.product('p8');
  const o = await h.order(c, {
    items: [
      { productId: z1.id, quantity: 2, options: [z1.option('Хэмжээ', 'Том')] },
      { productId: c5.id },
      { productId: p8.id, kg: 2.5 },
    ],
  });
  await h.db.Product.update({ inStock: false }, { where: { id: c5.id } });
  await h.db.Product.update({ price: 35000 }, { where: { id: z1.id } });
  try {
    const r = await h.api('POST', `/api/app/orders/${o.id}/reorder`, { token: c.token });
    assert.equal(r.status, 200);
    assert.equal(r.body.items.length, 2);
    assert.deepEqual(r.body.items[0], { productId: z1.id, quantity: 2, options: o.items[0].options.map((x) => x.optionId) });
    assert.deepEqual(r.body.items[1], { productId: p8.id, kg: 2.5, options: o.items[2].options.map((x) => x.optionId) });
    assert.equal(r.body.skipped[0].productId, c5.id);
    assert.equal(r.body.preview.lines[0].total, (35000 + 10000) * 2);
  } finally {
    await h.db.Product.update({ inStock: true }, { where: { id: c5.id } });
    await h.db.Product.update({ price: 32900 }, { where: { id: z1.id } });
  }
});

test('QPay mock: invoice + QR, /pay/mock marks paid; cancelling a paid order refunds', async () => {
  const c = await h.customer();
  const z2 = await h.product('z2');
  const cash = await h.order(c, { items: [{ productId: z2.id }] });
  assert.equal((await h.api('POST', `/api/app/orders/${cash.id}/pay`, { token: c.token })).status, 400);

  const o = await h.order(c, { items: [{ productId: z2.id }], paymentMethod: 'qpay' });
  assert.equal(o.paymentStatus, 'unpaid');
  const inv = await h.api('POST', `/api/app/orders/${o.id}/pay`, { token: c.token });
  assert.equal(inv.status, 200);
  assert.equal(inv.body.mock, true);
  assert.equal(inv.body.amount, 34900);
  assert.match(inv.body.qrText, /MOCK/);
  assert.equal(inv.body.urls.length, 6);

  assert.equal((await h.api('POST', '/api/pay/mock/NOPE')).status, 404);
  const paid = await h.api('POST', inv.body.mockPayPath);
  assert.equal(paid.status, 200);
  assert.equal(paid.body.paymentStatus, 'paid');
  const check = await h.api('GET', `/api/app/orders/${o.id}/payment`, { token: c.token });
  assert.equal(check.body.paymentStatus, 'paid');
  assert.equal(check.body.paidAmount, 34900);
  assert.equal((await h.api('POST', `/api/app/orders/${o.id}/pay`, { token: c.token })).status, 409);

  const cx = await h.api('POST', `/api/app/orders/${o.id}/cancel`, { token: c.token, body: {} });
  assert.equal(cx.body.paymentStatus, 'refunded');
  assert.equal(cx.body.refundAmount, 34900);
});

test('QPay orders cannot start preparing until paid; cash and card can', async () => {
  const c = await h.customer();
  const z2 = await h.product('z2');
  const store = await h.staff('D-01');
  const admin = await h.admin();
  const o = await h.order(c, { items: [{ productId: z2.id }], paymentMethod: 'qpay' });
  const blocked = await h.api('POST', `/api/staff/orders/${o.id}/status`, { token: store, body: { status: 'preparing' } });
  assert.equal(blocked.status, 409);
  assert.match(blocked.body.message, /QPay төлбөр хийгдээгүй/);
  assert.equal((await h.api('POST', `/api/admin/orders/${o.id}/status`, { token: admin, body: { status: 'preparing' } })).status, 409);
  assert.equal((await h.db.OrderEvent.count({ where: { orderId: o.id } })), 1);
  // Төлөгдөөгүй QPay захиалгыг татгалзаж болно
  const inv = await h.api('POST', `/api/app/orders/${o.id}/pay`, { token: c.token });
  await h.api('POST', inv.body.mockPayPath);
  const ok = await h.api('POST', `/api/staff/orders/${o.id}/status`, { token: store, body: { status: 'preparing' } });
  assert.equal(ok.status, 200);

  for (const paymentMethod of ['cash', 'card']) {
    const x = await h.order(c, { items: [{ productId: z2.id }], paymentMethod });
    assert.equal((await h.api('POST', `/api/staff/orders/${x.id}/status`, { token: store, body: { status: 'preparing' } })).status, 200, paymentMethod);
  }
  const unpaid = await h.order(c, { items: [{ productId: z2.id }], paymentMethod: 'qpay' });
  assert.equal((await h.api('POST', `/api/staff/orders/${unpaid.id}/status`, { token: store, body: { status: 'cancelled', reason: 'Хэт завгүй' } })).status, 200);
});

test('weighing a paid order up saves dueAmount; store and courier see it; collected on delivery', async () => {
  const c = await h.customer();
  const p8 = await h.product('p8');
  const store = await h.staff('D-01');
  const k1 = await h.staff('K-01');
  const o = await h.order(c, { items: [{ productId: p8.id, kg: 1.5 }], paymentMethod: 'qpay' });
  const inv = await h.api('POST', `/api/app/orders/${o.id}/pay`, { token: c.token });
  await h.api('POST', inv.body.mockPayPath);
  const paidAmount = 59850 + 5000;

  let r = await h.api('POST', `/api/staff/orders/${o.id}/status`, { token: store, body: { status: 'preparing' } });
  assert.equal(r.body.toCollect, 0);
  r = await h.api('POST', `/api/staff/orders/${o.id}/items/${o.items[0].id}/weigh`, { token: store, body: { kg: 1.7 } });
  assert.equal(r.body.total, Math.round(39900 * 1.7) + 5000);
  assert.equal(r.body.paidAmount, paidAmount);
  assert.equal(r.body.dueAmount, Math.round(39900 * 1.7) - 59850);
  assert.equal(r.body.dueAmount, 7980);
  assert.equal(r.body.refundAmount, 0);
  assert.equal(r.body.toCollect, 7980);

  await h.api('POST', `/api/staff/orders/${o.id}/status`, { token: store, body: { status: 'ready' } });
  const courierView = await h.api('GET', `/api/staff/orders/${o.id}`, { token: k1 });
  assert.equal(courierView.body.dueAmount, 7980);
  assert.equal(courierView.body.toCollect, 7980);
  const adminView = await h.api('GET', `/api/admin/orders/${o.id}`, { token: await h.admin() });
  assert.equal(adminView.body.toCollect, 7980);
  const list = await h.api('GET', '/api/staff/orders?scope=available', { token: k1 });
  assert.equal(list.body.find((x) => x.id === o.id).toCollect, 7980);

  await h.api('POST', `/api/staff/orders/${o.id}/status`, { token: k1, body: { status: 'on_the_way' } });
  const done = await h.api('POST', `/api/staff/orders/${o.id}/status`, { token: k1, body: { status: 'delivered' } });
  assert.equal(done.body.paidAmount, done.body.total);
  assert.equal(done.body.dueAmount, 0);
  assert.equal(done.body.toCollect, 0);
  // Хаалган дээр зөвхөн зөрүүг авсан
  assert.equal(done.body.collectedAmount, 7980);
  const today = await h.api('GET', '/api/staff/orders?scope=today', { token: k1 });
  assert.equal(today.body.find((x) => x.id === o.id).collectedAmount, 7980);
});

test('weighing a paid order down gives a refund, not a due amount; unpaid orders collect the total', async () => {
  const c = await h.customer();
  const p8 = await h.product('p8');
  const store = await h.staff('D-01');
  const o = await h.order(c, { items: [{ productId: p8.id, kg: 1.5 }], paymentMethod: 'qpay' });
  const inv = await h.api('POST', `/api/app/orders/${o.id}/pay`, { token: c.token });
  await h.api('POST', inv.body.mockPayPath);
  await h.api('POST', `/api/staff/orders/${o.id}/status`, { token: store, body: { status: 'preparing' } });
  let r = await h.api('POST', `/api/staff/orders/${o.id}/items/${o.items[0].id}/weigh`, { token: store, body: { kg: 1.8 } });
  assert.equal(r.body.dueAmount, 11970);
  // Дахин жинлээд буурвал зөрүү арилж, буцаалт болно
  r = await h.api('POST', `/api/staff/orders/${o.id}/items/${o.items[0].id}/weigh`, { token: store, body: { kg: 1.4 } });
  assert.equal(r.body.dueAmount, 0);
  assert.equal(r.body.refundAmount, 59850 - 55860);
  assert.equal(r.body.toCollect, 0);
  // Цуцлахад зөрүү үлдэхгүй
  await h.api('POST', `/api/staff/orders/${o.id}/items/${o.items[0].id}/weigh`, { token: store, body: { kg: 1.8 } });
  const cx = await h.api('POST', `/api/staff/orders/${o.id}/status`, { token: store, body: { status: 'cancelled', reason: 'Хаяг буруу' } });
  assert.equal(cx.body.dueAmount, 0);
  assert.equal(cx.body.refundAmount, cx.body.paidAmount);

  const cash = await h.order(c, { items: [{ productId: p8.id, kg: 1.5 }] });
  await h.api('POST', `/api/staff/orders/${cash.id}/status`, { token: store, body: { status: 'preparing' } });
  r = await h.api('POST', `/api/staff/orders/${cash.id}/items/${cash.items[0].id}/weigh`, { token: store, body: { kg: 1.7 } });
  assert.equal(r.body.dueAmount, 0);
  assert.equal(r.body.toCollect, r.body.total);
});

test('store lists active orders and can filter by status/type', async () => {
  const c = await h.customer();
  const z2 = await h.product('z2');
  const o = await h.order(c, { items: [{ productId: z2.id }] });
  const store = await h.staff('D-01');
  const list = await h.api('GET', '/api/staff/orders', { token: store });
  assert.ok(list.body.some((x) => x.id === o.id));
  assert.ok(list.body.every((x) => !['delivered', 'cancelled'].includes(x.status)));
  const ts = await h.api('GET', '/api/staff/orders?type=ts', { token: store });
  assert.ok(ts.body.every((x) => x.type === 'ts'));
  assert.equal((await h.api('GET', '/api/staff/orders?status=bogus', { token: store })).status, 400);
  // Courier-only / store-only routes
  assert.equal((await h.api('POST', `/api/staff/orders/${o.id}/take`, { token: store })).status, 403);
  assert.equal((await h.api('POST', `/api/staff/orders/${o.id}/confirm`, { token: await h.staff('K-01') })).status, 403);
});
