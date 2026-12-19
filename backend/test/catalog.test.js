const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const h = require('./helpers');

before(h.setup);
after(h.teardown);

test('seed: categories, animals with cuts, 49 demo products with options', async () => {
  const cats = await h.api('GET', '/api/app/categories');
  assert.deepEqual(cats.body.map((c) => c.key), ['hot', 'frozen', 'raw', 'ts']);
  assert.equal(cats.body[0].name, 'Халуун хоол');

  const animals = await h.api('GET', '/api/app/animals');
  assert.deepEqual(animals.body.map((a) => a.name), ['Үхэр', 'Хонь', 'Тахиа', 'Гахай']);
  const cow = animals.body[0].products.map((p) => p.cut);
  assert.deepEqual(cow.sort(), ['Гуя', 'Машин мах', 'Стейк', 'Хаа', 'Хавирга', 'Өвчүү'].sort());

  const all = await h.api('GET', '/api/app/products');
  assert.equal(all.body.length, 49);

  const pizza = all.body.find((p) => p.code === 'z1');
  assert.equal(pizza.name, 'Махан пицца');
  assert.equal(pizza.price, 32900);
  assert.equal(pizza.unit, 'piece');
  assert.match(pizza.ingredients, /салами/);
  assert.deepEqual(pizza.optionGroups.map((g) => [g.title, g.type]), [['Хэмжээ', 'single'], ['Зах', 'single'], ['Нэмэлт', 'multi']]);
  assert.deepEqual(pizza.optionGroups[0].options.map((o) => o.priceDelta), [-8000, 0, 10000]);

  const wings = all.body.find((p) => p.code === 'c2');
  assert.equal(wings.optionGroups[0].title, 'Хэдийг авах вэ?');
  assert.deepEqual(wings.optionGroups[0].options.map((o) => [o.name, o.priceDelta]), [['8 ширхэг', 0], ['12 ширхэг', 11000], ['16 ширхэг', 21000]]);
  assert.equal(wings.optionGroups[1].options.find((o) => o.isDefault).name, 'Дунд');

  const buuz = all.body.find((p) => p.code === 'p6');
  assert.equal(buuz.category.key, 'frozen');
  assert.equal(buuz.unit, 'pack');
  assert.ok(Math.abs(buuz.piecesPerKg - 26 / 0.9) < 0.01);

  const steak = all.body.find((p) => p.code === 'p8');
  assert.equal(steak.unit, 'kg');
  assert.equal(steak.animal.key, 'cow');
  assert.equal(steak.optionGroups[0].title, 'Яаж бэлдэх вэ?');

  const ts = all.body.filter((p) => p.category.key === 'ts').map((p) => [p.name, p.price]);
  assert.deepEqual(ts.slice(0, 3), [['Хонины ууц, жижиг', 350000], ['Хонины ууц, дунд', 480000], ['Хонины ууц, том', 650000]]);
});

test('filters: category, animal, search; product detail', async () => {
  const hot = await h.api('GET', '/api/app/products?category=hot');
  assert.equal(hot.body.length, 15);
  const pig = await h.api('GET', '/api/app/products?animal=pig');
  assert.ok(pig.body.every((p) => p.animal.key === 'pig'));
  assert.equal(pig.body.length, 4);
  const q = await h.api('GET', `/api/app/products?q=${encodeURIComponent('пицца')}`);
  assert.equal(q.body.length, 8);
  assert.equal((await h.api('GET', '/api/app/products?category=nope')).status, 400);

  const one = await h.api('GET', `/api/app/products/${hot.body[0].id}`);
  assert.equal(one.status, 200);
  assert.ok(one.body.optionGroups.length);
  assert.equal((await h.api('GET', '/api/app/products/999999')).status, 404);
});

test('settings: hours, fee, open now', async () => {
  const s = await h.api('GET', '/api/app/settings');
  assert.deepEqual(s.body, {
    isOpen: true,
    openNow: true,
    openHour: 10,
    closeHour: 21,
    hours: '10:00–21:00',
    deliveryFee: 5000,
    tsFrom: h.realToday,
    tsTo: h.dates.addDays(h.realToday, 30),
    // 12:00 (УБ): өнөөдөр 13:00-аас, маргааш 10:00-аас 21:00 хүртэл
    slotDays: [
      {
        date: h.realToday,
        label: 'Өнөөдөр',
        times: ['13:00–14:00', '14:00–15:00', '15:00–16:00', '16:00–17:00', '17:00–18:00', '18:00–19:00', '19:00–20:00', '20:00–21:00'],
      },
      {
        date: h.dates.addDays(h.realToday, 1),
        label: 'Маргааш',
        times: ['10:00–11:00', '11:00–12:00', '12:00–13:00', '13:00–14:00', '14:00–15:00', '15:00–16:00', '16:00–17:00', '17:00–18:00', '18:00–19:00',
          '19:00–20:00', '20:00–21:00'],
      },
    ],
  });
  // Seed: demo-ийн Цагаан сарын өдрүүд
  assert.deepEqual(h.seededTs(), { tsFrom: '2027-02-01', tsTo: '2027-02-06' });
  h.at('21:30');
  assert.equal((await h.api('GET', '/api/app/settings')).body.openNow, false);
  h.at('12:00');
});

test('favorites', async () => {
  const c = await h.customer();
  const p = await h.product('z2');
  assert.equal((await h.api('PUT', `/api/app/favorites/${p.id}`, { token: c.token })).status, 200);
  assert.equal((await h.api('PUT', `/api/app/favorites/${p.id}`, { token: c.token })).status, 200);
  const list = await h.api('GET', '/api/app/favorites', { token: c.token });
  assert.deepEqual(list.body.map((x) => x.code), ['z2']);
  await h.api('DELETE', `/api/app/favorites/${p.id}`, { token: c.token });
  assert.equal((await h.api('GET', '/api/app/favorites', { token: c.token })).body.length, 0);
  assert.equal((await h.api('PUT', '/api/app/favorites/999999', { token: c.token })).status, 404);
});

test('addresses belong to their owner', async () => {
  const a = await h.customer();
  const b = await h.customer();
  const bad = await h.api('POST', '/api/app/addresses', { token: a.token, body: { text: '' } });
  assert.equal(bad.status, 400);
  const geo = await h.api('POST', '/api/app/addresses', {
    token: a.token, body: { label: 'Ажил', text: 'Сүхбаатар', lat: 47.9184, lng: 106.9177 },
  });
  assert.equal(geo.status, 201);
  assert.equal(geo.body.lat, 47.9184);
  assert.equal((await h.api('PUT', `/api/app/addresses/${geo.body.id}`, { token: b.token, body: { text: 'x' } })).status, 404);
  assert.equal((await h.api('DELETE', `/api/app/addresses/${geo.body.id}`, { token: b.token })).status, 404);
  const upd = await h.api('PUT', `/api/app/addresses/${geo.body.id}`, { token: a.token, body: { note: 'Орцны код 21' } });
  assert.equal(upd.body.note, 'Орцны код 21');
  assert.equal(upd.body.text, 'Сүхбаатар');
});
