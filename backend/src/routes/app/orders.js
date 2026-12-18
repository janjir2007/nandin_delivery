const router = require('express').Router();
const { Order } = require('../../models');
const orders = require('../../services/orders');
const qpay = require('../../services/qpay');
const { nextStatuses } = require('../../services/orderStatus');
const {
  parseId, paginate, queryEnum, validate,
} = require('../../services/validate');
const { notFound, bad, conflict } = require('../../services/errors');
const { ORDER_STATUS_LABELS } = require('../../config/constants');

const view = (order) => ({
  ...order.toJSON(),
  statusLabel: ORDER_STATUS_LABELS[order.status],
  canCancel: nextStatuses('customer', order.status).includes('cancelled'),
});

const own = async (req) => {
  const order = await orders.loadOrder(parseId(req.params.id));
  if (order.customerId !== req.customer.id) throw notFound('Захиалга олдсонгүй.');
  return order;
};

router.post('/', async (req, res) => {
  res.status(201).json(view(await orders.createOrder(req.customer.id, req.body || {})));
});

// ?scope=active (явагдаж буй) | done (дууссан)
router.get('/', async (req, res) => {
  const scope = queryEnum(req, 'scope', ['active', 'done']);
  const where = { customerId: req.customer.id };
  if (scope === 'active') Object.assign(where, orders.activeWhere);
  if (scope === 'done') where.status = ['delivered', 'cancelled'];
  res.json(await paginate(Order, req, {
    where, include: orders.orderInclude, order: [['id', 'DESC'], ...orders.orderOrder],
  }, (rows) => rows.map(view)));
});

router.get('/:id', async (req, res) => res.json(view(await own(req))));

// Зөвхөн "Шинэ" үед
router.post('/:id/cancel', async (req, res) => {
  const { reason } = validate(req.body || {}, { reason: { label: 'Шалтгаан', max: 255 } });
  const order = await orders.changeStatus(parseId(req.params.id), {
    role: 'customer', id: req.customer.id, name: req.customer.name,
  }, { status: 'cancelled', reason }, { customerId: req.customer.id });
  res.json(view(order));
});

// Дахин захиалах: одоо байгаа бараагаар сагс бэлдэж, үнийг нь тооцоод буцаана
router.post('/:id/reorder', async (req, res) => {
  const order = await own(req);
  if (order.type === 'ts') throw bad('Цагаан сарын захиалгыг дахин захиалахгүй, шинээр сонгоно уу.');
  const cart = await orders.reorderItems(order);
  const priced = cart.items.length ? await orders.preview({ type: cart.type, items: cart.items }, req.customer) : null;
  res.json({ ...cart, preview: priced });
});

// QPay invoice (mock: QR текст + банкны холбоос)
router.post('/:id/pay', async (req, res) => {
  const order = await own(req);
  if (order.paymentMethod !== 'qpay') throw bad('Энэ захиалга QPay-ээр төлөхгүй.');
  if (order.paymentStatus !== 'unpaid') throw conflict('Захиалга аль хэдийн төлөгдсөн.');
  if (order.status === 'cancelled') throw conflict('Цуцалсан захиалгыг төлөхгүй.');
  const invoice = await qpay.createInvoice(order);
  await Order.update({ qpayInvoiceId: invoice.invoiceId }, { where: { id: order.id } });
  res.json(invoice);
});

router.get('/:id/payment', async (req, res) => {
  const order = await own(req);
  res.json({
    paymentStatus: order.paymentStatus, paidAmount: order.paidAmount, total: order.total, paidAt: order.paidAt,
  });
});

module.exports = router;
