// Үнийн тооцоо: DB-гүй цэвэр функцууд
const { test } = require('node:test');
const assert = require('node:assert/strict');
const pr = require('../src/services/pricing');

const groups = (...gs) => gs.map((g, gi) => ({
  id: gi + 1,
  title: g.title,
  type: g.type,
  options: g.options.map(([name, priceDelta, isDefault = false], oi) => ({
    id: (gi + 1) * 100 + oi, name, priceDelta, isDefault,
  })),
}));

// demo-ийн OPZ
const pizza = {
  id: 1,
  name: 'Махан пицца',
  unit: 'piece',
  price: 32900,
  category: { key: 'hot' },
  optionGroups: groups(
    { title: 'Хэмжээ', type: 'single', options: [['Жижиг', -8000], ['Дунд', 0, true], ['Том', 10000]] },
    { title: 'Зах', type: 'single', options: [['Энгийн зах', 0, true], ['Нимгэн зах', 0], ['Бяслагтай зах', 5000]] },
    { title: 'Нэмэлт', type: 'multi', options: [['Бяслаг', 3000], ['Мах', 5000], ['Мөөг', 2000]] },
  ),
};
const steak = {
  id: 2, name: 'Үхрийн гол махан стейк', unit: 'kg', price: 39900, category: { key: 'raw' }, optionGroups: [],
};
const buuzTs = {
  id: 3, name: 'Бууз', unit: 'pack', price: 26000, piecesPerKg: 26 / 0.9, category: { key: 'ts' }, optionGroups: [],
};
const buuzFrozen = { ...buuzTs, id: 4, category: { key: 'frozen' } };

test('packs: 5 → 2 → 1 kg, fewest bags', () => {
  assert.deepEqual(pr.packsForKg(1), { 5: 0, 2: 0, 1: 1 });
  assert.deepEqual(pr.packsForKg(3), { 5: 0, 2: 1, 1: 1 });
  assert.deepEqual(pr.packsForKg(8), { 5: 1, 2: 1, 1: 1 });
  assert.deepEqual(pr.packsForKg(18), { 5: 3, 2: 1, 1: 1 });
  assert.deepEqual(pr.packsForKg(20), { 5: 4, 2: 0, 1: 0 });
  assert.equal(pr.packsKg({ 5: 3, 2: 1, 1: 1 }), 18);
});

test('buuz pieces → kg: 900 g = 26 buuz, at least 1 kg, rounds up', () => {
  const per = 26 / 0.9; // ≈ 28.9 ширхэг/кг
  assert.equal(pr.kgForPieces(1, per), 1);
  assert.equal(pr.kgForPieces(26, per), 1);
  assert.equal(pr.kgForPieces(28, per), 1);
  assert.equal(pr.kgForPieces(30, per), 2);
  assert.equal(pr.kgForPieces(100, per), 4);
  assert.equal(pr.kgForPieces(260, per), 9); // 260 / 28.89 = 9.0 яг
  assert.equal(pr.kgForPieces(80, 80), 1); // банш
  assert.equal(pr.kgForPieces(81, 80), 2);
});

test('Tsagaan Sar kg discount tiers 5/9/18/35 kg → 3/5/7/10%', () => {
  const cases = [[1, 0], [4, 0], [5, 3], [8, 3], [9, 5], [17, 5], [18, 7], [34, 7], [35, 10], [100, 10]];
  for (const [kg, pct] of cases) assert.equal(pr.tsDiscountPct(kg), pct, `${kg} кг`);
});

test('options: defaults, price changes up and down, multi choice', () => {
  const plain = pr.priceLine(pizza, { quantity: 1 });
  assert.equal(plain.unitPrice, 32900); // Дунд + Энгийн зах анхдагч
  assert.deepEqual(plain.options.map((o) => o.name), ['Дунд', 'Энгийн зах']);

  const small = pr.priceLine(pizza, { quantity: 2, options: [100] });
  assert.equal(small.unitPrice, 24900);
  assert.equal(small.total, 49800);

  // Том +10,000, Бяслагтай зах +5,000, Бяслаг +3,000, Мах +5,000
  const big = pr.priceLine(pizza, { quantity: 1, options: [102, 202, 300, 301] });
  assert.equal(big.unitPrice, 32900 + 10000 + 5000 + 3000 + 5000);
  assert.equal(big.total, 55900);
  assert.deepEqual(big.options.map((o) => o.name), ['Том', 'Бяслагтай зах', 'Бяслаг', 'Мах']);
});

test('options: two in a single group, unknown id and bad shape are refused', () => {
  assert.throws(() => pr.priceLine(pizza, { options: [100, 102] }), /зөвхөн нэгийг/);
  assert.throws(() => pr.priceLine(pizza, { options: [999] }), /ийм сонголт байхгүй/);
  assert.throws(() => pr.priceLine(pizza, { options: ['100'] }), /Сонголт буруу/);
  assert.throws(() => pr.priceLine(pizza, { options: 'x' }), /Сонголт буруу/);
});

test('piece quantity 1–20, whole numbers', () => {
  assert.throws(() => pr.priceLine(pizza, { quantity: 0 }), /1–20/);
  assert.throws(() => pr.priceLine(pizza, { quantity: 21 }), /1–20/);
  assert.throws(() => pr.priceLine(pizza, { quantity: 1.5 }), /1–20/);
  assert.equal(pr.priceLine(pizza, { quantity: 3 }).total, 98700);
});

test('kg: 0.5–5 kg with 0.1 kg steps; price × kg rounded to ₮', () => {
  assert.equal(pr.priceLine(steak, { kg: 1.5 }).total, 59850);
  assert.equal(pr.priceLine(steak, { kg: 0.5 }).total, 19950);
  assert.equal(pr.priceLine(steak, { kg: 0.7 }).total, 27930);
  assert.equal(pr.priceLine(steak, { kg: '2.3' }).quantity, 2.3);
  for (const kg of [0.4, 5.1, 1.25, -1, 'a', null]) {
    assert.throws(() => pr.priceLine(steak, { kg }), /0.5–5 кг/, String(kg));
  }
});

test('weighed weight replaces ordered kg in the price', () => {
  const line = pr.priceLine(steak, { kg: 1.5 }, { weighedKg: 1.6 });
  assert.equal(line.quantity, 1.5);
  assert.equal(line.total, 63840);
  assert.equal(pr.lineTotal(39900, 1.4), 55860);
});

test('packs: by kg, by bags or by pieces; frozen has no discount', () => {
  const byKg = pr.priceLine(buuzFrozen, { kg: 8 });
  assert.deepEqual(byKg.packs, { 5: 1, 2: 1, 1: 1 });
  assert.equal(byKg.quantity, 8);
  assert.equal(byKg.discountPct, 0);
  assert.equal(byKg.total, 208000);

  const byBags = pr.priceLine(buuzFrozen, { packs: { 5: 0, 2: 2, 1: 0 } });
  assert.equal(byBags.quantity, 4);
  assert.equal(byBags.total, 104000);

  const byPieces = pr.priceLine(buuzFrozen, { pieces: 100 });
  assert.equal(byPieces.pieces, 100);
  assert.deepEqual(byPieces.packs, { 5: 0, 2: 2, 1: 0 });

  assert.throws(() => pr.priceLine(buuzFrozen, { kg: 1.5 }), /бүхэл кг/);
  assert.throws(() => pr.priceLine(buuzFrozen, { packs: { 3: 1 } }), /1, 2, 5 кг/);
  assert.throws(() => pr.priceLine(buuzFrozen, { packs: { 5: 0, 2: 0, 1: 0 } }), /дор хаяж 1 кг/);
  assert.throws(() => pr.priceLine(buuzFrozen, { pieces: 0 }), /Ширхэг/);
  assert.throws(() => pr.priceLine(buuzFrozen, { kg: 201 }), /200 кг/);
});

test('Tsagaan Sar buuz gets the kg discount (demo: 18 kg = 5×3 + 2 + 1, 7%)', () => {
  const line = pr.priceLine(buuzTs, { packs: { 5: 3, 2: 1, 1: 1 } });
  assert.equal(line.quantity, 18);
  assert.equal(line.discountPct, 7);
  assert.equal(line.total, Math.round(26000 * 18 * 0.93));
  assert.equal(line.total, 435240);
  assert.equal(line.fullTotal, 26000 * 18);
  assert.equal(pr.priceLine(buuzTs, { kg: 4 }).discountPct, 0);
  assert.equal(pr.priceLine(buuzTs, { kg: 35 }).total, Math.round(26000 * 35 * 0.9));
});

test('Tsagaan Sar discount counts total kg of all ts packs in the order', () => {
  const bansh = { ...buuzTs, id: 5, name: 'Банш', price: 24000, piecesPerKg: 80 };
  // 3 кг бууз + 3 кг банш = 6 кг → хоёуланд 3%
  const lines = pr.applyTsDiscount([pr.priceLine(buuzTs, { kg: 3 }), pr.priceLine(bansh, { kg: 3 }), pr.priceLine(pizza, {})]);
  assert.deepEqual(lines.map((l) => l.discountPct), [3, 3, 0]);
  assert.equal(lines[0].total, Math.round(78000 * 0.97));
  assert.equal(lines[1].total, Math.round(72000 * 0.97));
  assert.equal(lines[2].total, 32900);
  assert.deepEqual(lines.map((l) => l.fullTotal), [78000, 72000, 32900]);
  // 10 + 10 кг = 20 кг → 7%
  const big = pr.applyTsDiscount([pr.priceLine(buuzTs, { kg: 10 }), pr.priceLine(bansh, { kg: 10 })]);
  assert.deepEqual(big.map((l) => l.discountPct), [7, 7]);
  // Хөлдөөсөн (ЦС биш) бууз тоологдохгүй
  const mixed = pr.applyTsDiscount([pr.priceLine(buuzTs, { kg: 3 }), pr.priceLine(buuzFrozen, { kg: 5 })]);
  assert.deepEqual(mixed.map((l) => l.discountPct), [0, 0]);
  // Нэг мөр 4 кг → хөнгөлөлтгүй
  assert.equal(pr.applyTsDiscount([pr.priceLine(buuzTs, { kg: 4 })])[0].discountPct, 0);
});

test('totals: delivery fee 5,000₮, promo, points capped at goods, points earned per 100₮', () => {
  const t = pr.totals([32900, 59850], { deliveryFee: 5000 });
  assert.deepEqual(t, {
    subtotal: 92750, promoPct: 0, discount: 0, pointsUsed: 0, deliveryFee: 5000, total: 97750, pointsEarned: 927,
  });

  const promo = pr.totals([10000], { deliveryFee: 5000, promo: 10 });
  assert.equal(promo.discount, 1000);
  assert.equal(promo.total, 14000);

  const pts = pr.totals([10000], {
    deliveryFee: 5000, promo: 10, points: 1200, usePoints: true,
  });
  assert.equal(pts.pointsUsed, 1200);
  assert.equal(pts.total, 10000 - 1000 - 1200 + 5000);
  assert.equal(pts.pointsEarned, 78);

  // Оноо бүтээгдэхүүний дүнгээс хэтрэхгүй, хүргэлтийн төлбөрийг оноогоор төлөхгүй
  const capped = pr.totals([3000], { deliveryFee: 5000, points: 99999, usePoints: true });
  assert.equal(capped.pointsUsed, 3000);
  assert.equal(capped.total, 5000);
  assert.equal(capped.pointsEarned, 0);

  assert.equal(pr.totals([3000], { points: 500 }).pointsUsed, 0); // usePoints асаагүй
});

test('promo codes', () => {
  assert.equal(pr.promoPct(''), 0);
  assert.equal(pr.promoPct('nandin10'), 10);
  assert.throws(() => pr.promoPct('FREE'), /код буруу/);
});
