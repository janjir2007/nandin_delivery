// Үнийн бүх тооцоо энд. Апп, админ зөвхөн харуулна (CLAUDE.md).
// Цэвэр функцууд: DB-гүй, тестэд шууд дуудна. product нь plain объект:
// { id, name, unit, price, piecesPerKg, category: { key }, optionGroups: [{ id, title, type, options: [...] }] }
const {
  PACK_SIZES, TS_DISCOUNT_TIERS, KG_MIN, KG_MAX, PIECE_MAX, PACK_KG_MAX, POINT_PER, PROMO_CODES,
} = require('../config/constants');
const { bad } = require('./errors');

const round1 = (n) => Math.round(n * 10) / 10;

// Нийт кг-ийг хамгийн цөөн уутаар: 5 → 2 → 1. Үр дүн { 5: n, 2: n, 1: n }
function packsForKg(kg) {
  let rest = kg;
  const packs = {};
  for (const size of PACK_SIZES) {
    packs[size] = Math.floor(rest / size);
    rest -= packs[size] * size;
  }
  return packs;
}

// Хүссэн ширхэгт хүрэх хамгийн бага бүхэл кг (900 гр = 26 бууз). Дор хаяж 1 кг.
const kgForPieces = (pieces, perKg) => Math.max(1, Math.ceil(pieces / perKg - 1e-6));

const packsKg = (packs) => PACK_SIZES.reduce((sum, size) => sum + (packs[size] || 0) * size, 0);

// Цагаан сарын кг-ийн хөнгөлөлт: 5кг+ 3%, 9кг+ 5%, 18кг+ 7%, 35кг+ 10%
const tsDiscountPct = (kg) => TS_DISCOUNT_TIERS.reduce((pct, [min, p]) => (kg >= min ? p : pct), 0);

// demo-ийн price(l): эхлээд бүтэн дүнг бүхэлчилж, дараа нь хөнгөлөлтийг
const lineTotal = (unitPrice, quantity, discountPct = 0) => {
  const full = Math.round(unitPrice * quantity);
  return Math.round((full * (100 - discountPct)) / 100);
};

const isInt = (v) => Number.isInteger(v);
const num = (v) => (typeof v === 'string' && /^\d+(\.\d+)?$/.test(v) ? Number(v) : v);

// Сонголтуудыг шалгаж, бүлэг бүрийн сонгосныг буцаана.
// single: нэгээс олныг сонгож болохгүй; сонгоогүй бол default (байхгүй бол эхнийх).
function pickOptions(product, selectedIds = []) {
  if (!Array.isArray(selectedIds) || selectedIds.some((id) => !isInt(id))) {
    throw bad('Сонголт буруу байна.');
  }
  const groups = product.optionGroups || [];
  const known = new Set(groups.flatMap((g) => g.options.map((o) => o.id)));
  const unknown = selectedIds.find((id) => !known.has(id));
  if (unknown !== undefined) throw bad(`«${product.name}»-д ийм сонголт байхгүй.`);

  const chosen = [];
  for (const group of groups) {
    const picked = group.options.filter((o) => selectedIds.includes(o.id));
    if (group.type === 'single') {
      if (picked.length > 1) throw bad(`«${group.title}»-оос зөвхөн нэгийг сонгоно.`);
      const option = picked[0] || group.options.find((o) => o.isDefault) || group.options[0];
      if (option) picked.splice(0, picked.length, option);
    }
    for (const o of picked) {
      chosen.push({
        groupId: group.id, group: group.title, optionId: o.id, name: o.name, priceDelta: o.priceDelta,
      });
    }
  }
  return chosen;
}

// Нэг мөрийн тоо хэмжээг нэгжээс хамаарч шалгана.
// piece: quantity (1–20 ширхэг); kg: kg (0.5–5, 0.1 нарийвчлал);
// pack: packs { 5, 2, 1 } эсвэл kg (бүхэл) эсвэл pieces (ширхэг → хамгийн цөөн уут)
function measure(product, input) {
  if (product.unit === 'piece') {
    const q = num(input.quantity ?? 1);
    if (!isInt(q) || q < 1 || q > PIECE_MAX) throw bad(`«${product.name}»: тоо 1–${PIECE_MAX} байна.`);
    return { quantity: q, packs: {}, pieces: 0 };
  }
  if (product.unit === 'kg') {
    const kg = num(input.kg ?? input.quantity);
    if (typeof kg !== 'number' || !Number.isFinite(kg) || kg < KG_MIN - 1e-9 || kg > KG_MAX + 1e-9
      || Math.abs(round1(kg) - kg) > 1e-9) {
      throw bad(`«${product.name}»: жин ${KG_MIN}–${KG_MAX} кг, 0.1 кг-ийн нарийвчлалтай байна.`);
    }
    return { quantity: round1(kg), packs: {}, pieces: 0 };
  }
  // pack
  let packs;
  let pieces = 0;
  if (input.packs !== undefined) {
    if (!input.packs || typeof input.packs !== 'object' || Array.isArray(input.packs)) throw bad('Савлагаа буруу байна.');
    const keys = Object.keys(input.packs);
    if (keys.some((k) => !PACK_SIZES.includes(Number(k)))) throw bad('Зөвхөн 1, 2, 5 кг уут байна.');
    packs = {};
    for (const size of PACK_SIZES) {
      const n = num(input.packs[size] ?? 0);
      if (!isInt(n) || n < 0) throw bad('Уутны тоо буруу байна.');
      packs[size] = n;
    }
  } else if (input.pieces !== undefined) {
    pieces = num(input.pieces);
    if (!isInt(pieces) || pieces < 1) throw bad('Ширхэгийн тоо буруу байна.');
    if (!product.piecesPerKg) throw bad(`«${product.name}»-г ширхэгээр захиалахгүй.`);
    packs = packsForKg(kgForPieces(pieces, product.piecesPerKg));
  } else {
    const kg = num(input.kg ?? input.quantity ?? 1);
    if (!isInt(kg) || kg < 1) throw bad(`«${product.name}»: 1, 2, 5 кг-ын уутаар, бүхэл кг-аар захиална.`);
    packs = packsForKg(kg);
  }
  const kg = packsKg(packs);
  if (kg < 1) throw bad(`«${product.name}»: дор хаяж 1 кг.`);
  if (kg > PACK_KG_MAX) throw bad(`«${product.name}»: нэг удаад ${PACK_KG_MAX} кг-аас ихгүй.`);
  return { quantity: kg, packs, pieces };
}

// Нэг мөрийн үнэ. weighedKg өгвөл (кг-ийн бараа) жинлэсэн жингээр тооцно.
function priceLine(product, input = {}, { weighedKg = null } = {}) {
  const options = pickOptions(product, input.options || []);
  const unitPrice = product.price + options.reduce((s, o) => s + o.priceDelta, 0);
  if (unitPrice < 0) throw bad(`«${product.name}»-ийн үнэ буруу байна.`);
  const m = measure(product, input);
  const discountPct = product.unit === 'pack' && product.category?.key === 'ts' ? tsDiscountPct(m.quantity) : 0;
  const billedQty = product.unit === 'kg' && weighedKg != null ? weighedKg : m.quantity;
  return {
    productId: product.id,
    productName: product.name,
    category: product.category?.key,
    unit: product.unit,
    ...m,
    options,
    unitPrice,
    discountPct,
    // Хөнгөлөлтгүй дүн: апп "хуучин үнэ"-г зурж харуулна (өөрөө тооцохгүй)
    fullTotal: lineTotal(unitPrice, billedQty),
    total: lineTotal(unitPrice, billedQty, discountPct),
  };
}

// Цагаан сарын хөнгөлөлтийг захиалгын бүх ЦС-ын уутны (бууз, банш) нийт кг-аар тооцож,
// тэдгээр мөр бүрт ижил хувиар хэрэглэнэ. Шинэ мөрүүдийг буцаана.
function applyTsDiscount(lines) {
  const isTsPack = (l) => l.category === 'ts' && l.unit === 'pack';
  const kg = lines.filter(isTsPack).reduce((s, l) => s + l.quantity, 0);
  const pct = tsDiscountPct(kg);
  return lines.map((l) => (isTsPack(l)
    ? { ...l, discountPct: pct, total: lineTotal(l.unitPrice, l.quantity, pct) }
    : l));
}

function promoPct(code) {
  if (!code) return 0;
  const pct = PROMO_CODES[String(code).trim().toUpperCase()];
  if (!pct) throw bad('Урамшууллын код буруу байна.');
  return pct;
}

// Захиалгын нийт дүн. Оноо: 1 оноо = 1₮, бүтээгдэхүүний (хөнгөлөлтийн дараах) дүнгээс хэтрэхгүй.
function totals(lineTotals, {
  deliveryFee = 0, promo = 0, points = 0, usePoints = false,
} = {}) {
  const subtotal = lineTotals.reduce((s, t) => s + t, 0);
  const discount = Math.round((subtotal * promo) / 100);
  const goods = subtotal - discount;
  const pointsUsed = usePoints ? Math.max(0, Math.min(points, goods)) : 0;
  return {
    subtotal,
    promoPct: promo,
    discount,
    pointsUsed,
    deliveryFee,
    total: goods - pointsUsed + deliveryFee,
    pointsEarned: pointsFor(goods - pointsUsed),
  };
}

// Хүргэгдсэн захиалгын бүтээгдэхүүний (төлсөн) дүнгийн 100₮ тутамд 1 оноо
const pointsFor = (goodsAmount) => Math.max(0, Math.floor(goodsAmount / POINT_PER));

module.exports = {
  packsForKg, kgForPieces, packsKg, tsDiscountPct, lineTotal, pickOptions, measure, priceLine, applyTsDiscount, promoPct, totals, pointsFor,
};
