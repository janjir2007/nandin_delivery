const router = require('express').Router();
const { Op } = require('sequelize');
const { Order } = require('../../models');
const orders = require('../../services/orders');
const { nextStatuses } = require('../../services/orderStatus');
const {
  parseId, paginate, queryEnum, queryText, searchWhere, validate,
} = require('../../services/validate');
const { bad } = require('../../services/errors');
const { isDate } = require('../../services/dates');
const { ORDER_STATUSES, ORDER_STATUS_LABELS, ORDER_TYPES } = require('../../config/constants');

// Админ дэлгүүрийн ажилтантай ижил эрхээр төлөв солино
const view = (order) => ({
  ...order.toJSON(),
  statusLabel: ORDER_STATUS_LABELS[order.status],
  toCollect: orders.toCollect(order),
  next: nextStatuses('admin', order.status),
});

// ?status=&type=&active=true&deliveryDate=YYYY-MM-DD&q=
router.get('/', async (req, res) => {
  const status = queryEnum(req, 'status', ORDER_STATUSES);
  const type = queryEnum(req, 'type', ORDER_TYPES);
  const active = queryEnum(req, 'active', ['true']);
  const deliveryDate = queryText(req, 'deliveryDate');
  if (deliveryDate && !isDate(deliveryDate)) throw bad('Огноо буруу байна.');
  const q = queryText(req, 'q');
  const where = {
    ...(status && { status }),
    ...(active && orders.activeWhere),
    ...(type && { type }),
    ...(deliveryDate && { deliveryDate }),
    ...(q && /^\d+$/.test(q) ? { [Op.or]: [{ number: Number(q) }, { phone: { [Op.like]: `%${q}%` } }] } : searchWhere(req, ['customerName', 'addressText'])),
  };
  res.json(await paginate(Order, req, {
    where, include: orders.orderInclude, order: [['id', 'DESC'], ...orders.orderOrder],
  }, (rows) => rows.map(view)));
});

router.get('/:id', async (req, res) => res.json(view(await orders.loadOrder(parseId(req.params.id)))));

router.post('/:id/status', async (req, res) => {
  const body = validate(req.body, {
    status: { label: 'Төлөв', enum: ORDER_STATUSES, required: true },
    reason: { label: 'Шалтгаан', max: 255 },
  });
  res.json(view(await orders.changeStatus(parseId(req.params.id), req.actor, body)));
});

router.post('/:id/confirm', async (req, res) => {
  res.json(view(await orders.confirmOrder(parseId(req.params.id), req.actor)));
});

router.post('/:id/items/:itemId/weigh', async (req, res) => {
  res.json(view(await orders.weighItem(parseId(req.params.id), parseId(req.params.itemId), req.actor, req.body)));
});

module.exports = router;
