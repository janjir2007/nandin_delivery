// Захиалга үүсгэх, үнэ тооцох, төлөв шилжүүлэх, жинлэх. Бүх мөнгөн дүн энд, серверт.
const { Op } = require('sequelize');
const {
  sequelize, Address, Customer, Notification, Order, OrderEvent, OrderItem, Product, Staff,
} = require('../models');
const {
  ORDER_STATUS_TITLES, ORDER_STATUS_LABELS, PAYMENT_METHODS, KG_MIN, KG_MAX,
} = require('../config/constants');
const pricing = require('./pricing');
const { assertTransition } = require('./orderStatus');
const { productInclude, sellable } = require('./catalog');
const {
  getSettings, isOpenNow, tsDayAllowed, deliverySlots,
} = require('./hours');
const { clock, today } = require('./dates');
const { validate } = require('./validate');
const { bad, conflict, notFound } = require('./errors');

const MAX_LINES = 50;

// ---------- Сагс → үнэ ----------

function readItems(items) {
  if (!Array.isArray(items) || !items.length) throw bad('Сагс хоосон байна.');
  if (items.length > MAX_LINES) throw bad(`Нэг захиалгад ${MAX_LINES}-аас олон мөр байж болохгүй.`);
  return items.map((it) => {
    if (!it || typeof it !== 'object' || Array.isArray(it)) throw bad('Сагсны мөр буруу байна.');
    if (!Number.isInteger(it.productId)) throw bad('Бараа сонгоно уу.');
    return it;
  });
}

async function loadProducts(ids, transaction) {
  const rows = await Product.findAll({
    where: { id: [...new Set(ids)] }, include: productInclude, paranoid: false, transaction,
  });
  return new Map(rows.map((p) => [p.id, p.get({ plain: true })]));
}

// Мөр бүрийн үнэ. strict = true (захиалга үүсгэх) бол зарагдахгүй бараанд алдаа өгнө,
// false (preview) бол тэр мөрийг unavailable-д хийж, дүнд оруулахгүй.
async function priceCart(body, { strict, transaction } = {}) {
  const type = body.type ?? 'normal';
  if (!['normal', 'ts'].includes(type)) throw bad('Захиалгын төрөл буруу байна.');
  const items = readItems(body.items);
  const products = await loadProducts(items.map((i) => i.productId), transaction);
  const lines = [];
  const unavailable = [];
  for (const input of items) {
    const p = products.get(input.productId);
    let reason = null;
    if (!sellable(p)) reason = 'Бараа олдсонгүй.';
    else if (!p.inStock) reason = `«${p.name}» дууссан байна.`;
    else if ((p.category.key === 'ts') !== (type === 'ts')) {
      reason = type === 'ts'
        ? `«${p.name}» Цагаан сарын захиалгад орохгүй.`
        : `«${p.name}»-г Цагаан сарын урьдчилсан захиалгаар авна.`;
    }
    if (reason) {
      if (strict) throw bad(reason);
      unavailable.push({ productId: input.productId, reason });
      continue;
    }
    lines.push(pricing.priceLine(p, input));
  }
  return { type, lines: pricing.applyTsDiscount(lines), unavailable };
}

async function cartTotals(body, customer, { strict, transaction } = {}) {
  const settings = await getSettings(transaction);
  const { type, lines, unavailable } = await priceCart(body, { strict, transaction });
  const promo = pricing.promoPct(body.promoCode);
  const usePoints = body.usePoints === true;
  const sum = pricing.totals(lines.map((l) => l.total), {
    deliveryFee: settings.deliveryFee, promo, points: customer?.points || 0, usePoints: usePoints && Boolean(customer),
  });
  // kg-ийн бараа жинлэсний дараа үнэ бага зэрэг өөрчлөгдөнө
  const approximate = lines.some((l) => l.unit === 'kg');
  return {
    type, lines, unavailable, ...sum, approximate, settings,
  };
}

async function preview(body, customer) {
  const { settings, ...result } = await cartTotals(body, customer, { strict: false });
  return { ...result, openNow: isOpenNow(settings, clock.now()) };
}

// ---------- Захиалга үүсгэх ----------

const SLOT = /^(\d{2}):00–(\d{2}):00$/;
const hhmm = (n) => `${String(n).padStart(2, '0')}:00`;

function checkWhen(type, data, settings) {
  if (type === 'ts') {
    if (!data.deliveryDate) throw bad('Цагаан сарын захиалгад хүргэх өдрөө сонгоно уу.');
    if (data.deliveryDate <= today()) throw bad('Хүргэх өдөр маргаашаас хойш байна.');
    if (!settings.tsFrom || !settings.tsTo) throw bad('Цагаан сарын урьдчилсан захиалга одоогоор авахгүй байна.');
    if (!tsDayAllowed(settings, data.deliveryDate)) {
      throw bad(`Цагаан сарын захиалгыг ${settings.tsFrom}–${settings.tsTo} хооронд хүргэнэ.`);
    }
    return { deliveryDate: data.deliveryDate, asap: false, timeSlot: '' };
  }
  const now = clock.now();
  const hours = `${hhmm(settings.openHour)}–${hhmm(settings.closeHour)}`;
  // Аль болох хурдан: зөвхөн одоо нээлттэй үед
  if (data.asap === true) {
    if (!isOpenNow(settings, now)) {
      throw conflict(`Одоо дэлгүүр хаалттай байна (ажлын цаг ${hours}). Хүргэх цагаа сонгоно уу.`);
    }
    return { deliveryDate: null, asap: true, timeSlot: '' };
  }
  // Цаг товлосон: өнөөдрийн дараагийн цагууд эсвэл маргааш, ажлын цагт, 1 цагийн завсар
  if (!data.timeSlot || !data.deliveryDate) throw bad('Хүргэх цагаа сонгоно уу.');
  const m = SLOT.exec(data.timeSlot);
  const from = m && Number(m[1]);
  if (!m || Number(m[2]) !== from + 1 || from < settings.openHour || from + 1 > settings.closeHour) {
    throw bad(`Хүргэх цаг буруу байна. Ажлын цаг ${hours} доторх 1 цагийн завсар сонгоно уу.`);
  }
  const day = deliverySlots(settings, now).find((d) => d.date === data.deliveryDate);
  if (!day) throw bad('Хүргэх цагийг өнөөдөр эсвэл маргаашаас сонгоно уу.');
  if (!day.times.includes(data.timeSlot)) throw bad('Энэ цаг өнгөрсөн байна. Өөр цаг сонгоно уу.');
  return { deliveryDate: data.deliveryDate, asap: false, timeSlot: data.timeSlot };
}

async function nextNumber(transaction) {
  const [[row]] = await sequelize.query("SELECT nextval('order_number_seq') AS n", { transaction });
  return Number(row.n);
}

async function createOrder(customerId, body) {
  const data = validate(body, {
    addressId: { label: 'Хаяг', type: 'int', required: true },
    paymentMethod: { label: 'Төлбөрийн хэлбэр', enum: PAYMENT_METHODS, required: true },
    deliveryDate: { label: 'Хүргэх өдөр', type: 'date' },
    asap: { label: 'Аль болох хурдан', type: 'bool' },
    timeSlot: { label: 'Хүргэх цаг', max: 40 },
    note: { label: 'Тэмдэглэл', max: 500 },
    promoCode: { label: 'Урамшууллын код', max: 40 },
  });

  return sequelize.transaction(async (transaction) => {
    const customer = await Customer.findByPk(customerId, { transaction, lock: transaction.LOCK.UPDATE });
    if (!customer.name) throw bad('Эхлээд нэрээ оруулна уу.');
    const address = await Address.findOne({ where: { id: data.addressId, customerId }, transaction });
    if (!address) throw bad('Хаяг олдсонгүй.');

    const priced = await cartTotals(body, customer, { strict: true, transaction });
    const when = checkWhen(priced.type, data, priced.settings);

    const order = await Order.create({
      number: await nextNumber(transaction),
      customerId,
      type: priced.type,
      status: 'new',
      addressLabel: address.label,
      addressText: address.text,
      addressNote: address.note,
      lat: address.lat,
      lng: address.lng,
      phone: customer.phone,
      customerName: customer.name,
      note: data.note || '',
      ...when,
      paymentMethod: data.paymentMethod,
      subtotal: priced.subtotal,
      promoCode: priced.promoPct ? String(data.promoCode).trim().toUpperCase() : '',
      promoPct: priced.promoPct,
      discount: priced.discount,
      pointsUsed: priced.pointsUsed,
      deliveryFee: priced.deliveryFee,
      total: priced.total,
    }, { transaction });

    await OrderItem.bulkCreate(priced.lines.map((l) => ({
      orderId: order.id,
      productId: l.productId,
      productName: l.productName,
      unit: l.unit,
      quantity: l.quantity,
      packs: l.packs,
      pieces: l.pieces,
      options: l.options,
      unitPrice: l.unitPrice,
      discountPct: l.discountPct,
      total: l.total,
    })), { transaction });

    if (priced.pointsUsed) {
      customer.points -= priced.pointsUsed;
      await customer.save({ transaction });
    }
    await OrderEvent.create({
      orderId: order.id, fromStatus: null, toStatus: 'new', actorType: 'customer', actorId: customer.id, actorName: customer.name,
    }, { transaction });
    return order.id;
  }).then((id) => loadOrder(id));
}

// ---------- Унших ----------

const orderInclude = [
  { model: OrderItem, as: 'items' },
  { model: Staff, as: 'courier', attributes: ['id', 'code', 'name', 'phone'] },
];

const orderOrder = [[{ model: OrderItem, as: 'items' }, 'id', 'ASC']];

async function loadOrder(id, { events = true, transaction } = {}) {
  const order = await Order.findByPk(id, {
    include: [...orderInclude, ...(events ? [{ model: OrderEvent, as: 'events' }] : [])],
    order: [...orderOrder, ...(events ? [[{ model: OrderEvent, as: 'events' }, 'id', 'ASC']] : [])],
    transaction,
  });
  if (!order) throw notFound('Захиалга олдсонгүй.');
  return order;
}

// ---------- Дүнг дахин тооцох (жинлэсний дараа) ----------

async function recalc(order, transaction) {
  const items = await OrderItem.findAll({ where: { orderId: order.id }, transaction });
  const subtotal = items.reduce((s, i) => s + i.total, 0);
  const discount = Math.round((subtotal * order.promoPct) / 100);
  const goods = subtotal - discount;
  // Дүн буурвал илүү ашигласан оноог буцаана
  const pointsUsed = Math.min(order.pointsUsed, goods);
  const back = order.pointsUsed - pointsUsed;
  if (back > 0) {
    await Customer.increment({ points: back }, { where: { id: order.customerId }, transaction });
  }
  order.subtotal = subtotal;
  order.discount = discount;
  order.pointsUsed = pointsUsed;
  order.total = goods - pointsUsed + order.deliveryFee;
  const paid = order.paymentStatus === 'paid';
  order.refundAmount = paid ? Math.max(0, order.paidAmount - order.total) : 0;
  order.dueAmount = paid ? Math.max(0, order.total - order.paidAmount) : 0;
}

// ---------- Төлөв шилжүүлэх ----------

// actor: { role: 'customer'|'store'|'courier'|'admin', id, name }
const actorType = (role) => ({ customer: 'customer', admin: 'admin' }[role] || 'staff');

async function lockOrder(id, transaction) {
  const order = await Order.findByPk(id, { transaction, lock: transaction.LOCK.UPDATE });
  if (!order) throw notFound('Захиалга олдсонгүй.');
  return order;
}

async function notify(order, title, body, transaction) {
  await Notification.create({
    customerId: order.customerId, orderId: order.id, title, body,
  }, { transaction });
}

async function changeStatus(orderId, actor, { status, reason = '' }, { customerId } = {}) {
  await sequelize.transaction(async (transaction) => {
    const order = await lockOrder(orderId, transaction);
    if (customerId !== undefined && order.customerId !== customerId) throw notFound('Захиалга олдсонгүй.');
    const from = order.status;
    assertTransition(actor.role, from, status);
    const why = String(reason || '').trim().slice(0, 255);

    if (actor.role === 'courier') {
      // Өөр ажилтны авсан захиалгыг хөдөлгөхгүй. Аваагүй бэлэн захиалгыг "Замд явна" болгоход өөртөө авна.
      if (order.courierId && order.courierId !== actor.id) throw conflict('Энэ захиалгыг өөр хүргэлтийн ажилтан авсан.');
      order.courierId = actor.id;
    }

    if (status === 'cancelled') {
      if (actor.role !== 'customer' && !why) throw bad('Шалтгаанаа бичнэ үү.');
      // Дэлгүүр шинэ захиалгыг татгалзана, бусад үед цуцална
      if (actor.role !== 'customer' && from === 'new') order.rejectReason = why;
      else order.cancelReason = why;
      order.cancelledBy = actor.role === 'customer' ? 'customer' : actor.role === 'admin' ? 'admin' : 'store';
      if (order.pointsUsed) {
        await Customer.increment({ points: order.pointsUsed }, { where: { id: order.customerId }, transaction });
      }
      if (order.paymentStatus === 'paid') {
        order.paymentStatus = 'refunded';
        order.refundAmount = order.paidAmount;
      }
      order.dueAmount = 0;
    }

    // QPay захиалгыг төлөгдөхөөс өмнө бэлтгэж эхлэхгүй (бэлэн мөнгө, карт хүргэлтийн үед төлнө)
    if (status === 'preparing' && order.paymentMethod === 'qpay' && order.paymentStatus !== 'paid') {
      throw conflict('QPay төлбөр хийгдээгүй байна. Төлөгдсөний дараа бэлтгэж эхэлнэ.');
    }

    if (status === 'preparing' && order.type === 'ts' && !order.confirmedAt) order.confirmedAt = clock.now();

    if (status === 'delivered') {
      order.deliveredAt = clock.now();
      order.pointsEarned = pricing.pointsFor(order.subtotal - order.discount - order.pointsUsed);
      if (order.pointsEarned) {
        await Customer.increment({ points: order.pointsEarned }, { where: { id: order.customerId }, transaction });
      }
      order.collectedAmount = toCollect(order);
      // Бэлэн мөнгө, карт хүргэлтийн үед төлөгдөнө
      if (order.paymentStatus === 'unpaid') {
        order.paymentStatus = 'paid';
        order.paidAmount = order.total;
        order.paidAt = clock.now();
      } else if (order.dueAmount > 0) {
        // Жинлэсний дараах зөрүүг хүргэлтийн үед авсан
        order.paidAmount += order.dueAmount;
        order.dueAmount = 0;
      }
    }

    order.status = status;
    await order.save({ transaction });
    await OrderEvent.create({
      orderId: order.id, fromStatus: from, toStatus: status, actorType: actorType(actor.role), actorId: actor.id, actorName: actor.name || '', note: why,
    }, { transaction });

    if (actor.role !== 'customer') {
      let body = '';
      if (status === 'cancelled') body = why + (order.paymentStatus === 'refunded' ? '. Мөнгийг буцаан олгоно' : '');
      if (status === 'delivered' && order.pointsEarned) body = `+${order.pointsEarned} оноо орлоо`;
      await notify(order, ORDER_STATUS_TITLES[status], body, transaction);
    }
  });
  return loadOrder(orderId);
}

// Хүргэлтийн ажилтан бэлэн захиалгыг өөртөө авна (төлөв ready хэвээр)
async function takeOrder(orderId, actor) {
  await sequelize.transaction(async (transaction) => {
    const order = await lockOrder(orderId, transaction);
    if (order.status !== 'ready') throw conflict(`«${ORDER_STATUS_LABELS[order.status]}» төлөвтэй захиалгыг авах боломжгүй.`);
    if (order.courierId && order.courierId !== actor.id) throw conflict('Энэ захиалгыг өөр хүргэлтийн ажилтан авсан.');
    if (order.courierId === actor.id) return;
    order.courierId = actor.id;
    await order.save({ transaction });
    await OrderEvent.create({
      orderId: order.id, fromStatus: 'ready', toStatus: 'ready', actorType: 'staff', actorId: actor.id, actorName: actor.name, note: 'Хүргэлтийн ажилтан авлаа',
    }, { transaction });
  });
  return loadOrder(orderId);
}

// Цагаан сарын урьдчилсан захиалгыг дэлгүүр баталгаажуулна (төлөв new хэвээр)
async function confirmOrder(orderId, actor) {
  await sequelize.transaction(async (transaction) => {
    const order = await lockOrder(orderId, transaction);
    if (order.type !== 'ts') throw bad('Зөвхөн Цагаан сарын захиалгыг баталгаажуулна.');
    if (order.status !== 'new') throw conflict('Зөвхөн шинэ захиалгыг баталгаажуулна.');
    if (order.confirmedAt) return;
    order.confirmedAt = clock.now();
    await order.save({ transaction });
    await OrderEvent.create({
      orderId: order.id, fromStatus: 'new', toStatus: 'new', actorType: actorType(actor.role), actorId: actor.id, actorName: actor.name, note: 'Баталгаажуулсан',
    }, { transaction });
    await notify(order, 'Захиалга баталгаажлаа', `Хүргэх өдөр: ${order.deliveryDate}`, transaction);
  });
  return loadOrder(orderId);
}

// kg-ийн барааг жинлээд жинхэнэ жингээр үнийг шинэчилнэ (хүргэлтийн өмнө)
async function weighItem(orderId, itemId, actor, body) {
  const { kg } = validate(body, {
    kg: {
      label: 'Жин', type: 'number', required: true, min: 0.1, max: KG_MAX * 2, step: 0.1,
    },
  });
  await sequelize.transaction(async (transaction) => {
    const order = await lockOrder(orderId, transaction);
    if (!['new', 'preparing'].includes(order.status)) throw conflict('Зөвхөн бэлтгэж дуусахаас өмнө жинлэнэ.');
    const item = await OrderItem.findOne({ where: { id: itemId, orderId }, transaction });
    if (!item) throw notFound('Захиалгын мөр олдсонгүй.');
    if (item.unit !== 'kg') throw bad('Зөвхөн кг-аар зарагддаг барааг жинлэнэ.');
    const weighed = Math.round(kg * 10) / 10;
    item.weighedKg = weighed;
    item.total = pricing.lineTotal(item.unitPrice, weighed, item.discountPct);
    await item.save({ transaction });
    await recalc(order, transaction);
    await order.save({ transaction });
    await OrderEvent.create({
      orderId: order.id,
      fromStatus: order.status,
      toStatus: order.status,
      actorType: actorType(actor.role),
      actorId: actor.id,
      actorName: actor.name,
      note: `Жинлэсэн: ${item.productName} ${item.quantity} → ${weighed} кг`,
    }, { transaction });
  });
  return loadOrder(orderId);
}

// Хуучин захиалгаас сагсны мөрүүд (одоо зарагдаж буй барааг л)
async function reorderItems(order) {
  const items = order.items.map((i) => {
    const base = { productId: i.productId, options: i.options.map((o) => o.optionId) };
    if (i.unit === 'piece') return { ...base, quantity: i.quantity };
    if (i.unit === 'kg') return { ...base, kg: Math.min(KG_MAX, Math.max(KG_MIN, i.quantity)) };
    return { ...base, packs: i.packs };
  });
  const products = await loadProducts(items.map((i) => i.productId));
  const ok = [];
  const skipped = [];
  for (const it of items) {
    const p = products.get(it.productId);
    if (!sellable(p) || !p.inStock) {
      skipped.push({ productId: it.productId, reason: p ? `«${p.name}» одоогоор байхгүй.` : 'Бараа олдсонгүй.' });
      continue;
    }
    // Устсан сонголтыг хасна
    const known = new Set(p.optionGroups.flatMap((g) => g.options.map((o) => o.id)));
    ok.push({ ...it, options: it.options.filter((id) => known.has(id)) });
  }
  return { type: order.type, items: ok, skipped };
}

// Хүргэлтийн үед захиалагчаас авах мөнгө: төлөөгүй бол бүх дүн, төлсөн бол жинлэсний зөрүү
const toCollect = (order) => {
  if (['delivered', 'cancelled'].includes(order.status)) return 0;
  return order.paymentStatus === 'unpaid' ? order.total : order.dueAmount;
};

const activeWhere = { status: { [Op.notIn]: ['delivered', 'cancelled'] } };

module.exports = {
  preview, createOrder, loadOrder, changeStatus, takeOrder, confirmOrder, weighItem, reorderItems, recalc,
  orderInclude, orderOrder, activeWhere, priceCart, toCollect,
};
