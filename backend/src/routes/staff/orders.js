const router = require('express').Router();
const { Op } = require('sequelize');
const { Order } = require('../../models');
const orders = require('../../services/orders');
const { nextStatuses } = require('../../services/orderStatus');
const { staffRole } = require('../../middleware/auth');
const {
  parseId, queryEnum, validate,
} = require('../../services/validate');
const { notFound } = require('../../services/errors');
const { today, dayStart, dayEnd } = require('../../services/dates');
const { ORDER_STATUSES, ORDER_STATUS_LABELS, ORDER_TYPES } = require('../../config/constants');

const view = (order, role) => ({
  ...order.toJSON(),
  statusLabel: ORDER_STATUS_LABELS[order.status],
  toCollect: orders.toCollect(order),
  next: nextStatuses(role, order.status),
});

const list = (where, order = [['id', 'ASC']]) => Order.findAll({
  where, include: orders.orderInclude, order: [...order, ...orders.orderOrder], limit: 200,
});

// Дэлгүүр: ?status=&type= (анхдагч: дуусаагүй бүх захиалга)
// Хүргэлт: ?scope=available (бэлэн, хэн ч аваагүй эсвэл би авсан) | mine (миний явагдаж буй) | today (өнөөдөр хүргэсэн)
router.get('/', async (req, res) => {
  const { role, id } = req.staff;
  let rows;
  if (role === 'store') {
    const status = queryEnum(req, 'status', ORDER_STATUSES);
    const type = queryEnum(req, 'type', ORDER_TYPES);
    rows = await list({ ...(status ? { status } : orders.activeWhere), ...(type && { type }) });
  } else {
    const scope = queryEnum(req, 'scope', ['available', 'mine', 'today']) || 'available';
    if (scope === 'available') {
      rows = await list({ status: 'ready', [Op.or]: [{ courierId: null }, { courierId: id }] });
    } else if (scope === 'mine') {
      rows = await list({ courierId: id, status: ['ready', 'on_the_way'] });
    } else {
      const d = today();
      rows = await list({
        courierId: id, status: 'delivered', deliveredAt: { [Op.gte]: dayStart(d), [Op.lt]: dayEnd(d) },
      }, [['deliveredAt', 'DESC']]);
    }
  }
  res.json(rows.map((o) => view(o, role)));
});

router.get('/:id', async (req, res) => {
  const order = await orders.loadOrder(parseId(req.params.id));
  const { role, id } = req.staff;
  // Хүргэлтийн ажилтан зөвхөн бэлэн (аваагүй) эсвэл өөрийнхөө захиалгыг харна
  if (role === 'courier' && order.courierId !== id && !(order.status === 'ready' && !order.courierId)) {
    throw notFound('Захиалга олдсонгүй.');
  }
  res.json(view(order, role));
});

router.post('/:id/status', async (req, res) => {
  const body = validate(req.body, {
    status: { label: 'Төлөв', enum: ORDER_STATUSES, required: true },
    reason: { label: 'Шалтгаан', max: 255 },
  });
  const order = await orders.changeStatus(parseId(req.params.id), req.actor, body);
  res.json(view(order, req.staff.role));
});

router.post('/:id/take', staffRole('courier'), async (req, res) => {
  res.json(view(await orders.takeOrder(parseId(req.params.id), req.actor), 'courier'));
});

router.post('/:id/confirm', staffRole('store'), async (req, res) => {
  res.json(view(await orders.confirmOrder(parseId(req.params.id), req.actor), 'store'));
});

router.post('/:id/items/:itemId/weigh', staffRole('store'), async (req, res) => {
  const order = await orders.weighItem(parseId(req.params.id), parseId(req.params.itemId), req.actor, req.body);
  res.json(view(order, 'store'));
});

module.exports = router;
