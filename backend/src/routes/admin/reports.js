const router = require('express').Router();
const { Op, fn, col, literal } = require('sequelize');
const {
  sequelize, Order,
} = require('../../models');
const orders = require('../../services/orders');
const {
  paginate, queryText, queryEnum,
} = require('../../services/validate');
const { bad } = require('../../services/errors');
const {
  today, addDays, isDate, dayStart, dayEnd,
} = require('../../services/dates');
const { ORDER_STATUS_LABELS } = require('../../config/constants');

// ?from=YYYY-MM-DD&to=YYYY-MM-DD (анхдагч: сүүлийн 7 хоног). УБ цагаар.
function range(req) {
  const to = queryText(req, 'to') || today();
  const from = queryText(req, 'from') || addDays(to, -6);
  if (!isDate(from) || !isDate(to) || from > to) throw bad('Огнооны муж буруу байна.');
  if (addDays(from, 366) < to) throw bad('Нэг жилээс урт хугацаагаар харахгүй.');
  return { from, to, where: { createdAt: { [Op.gte]: dayStart(from), [Op.lt]: dayEnd(to) } } };
}

// Тойм: захиалгын тоо, орлого (хүргэгдсэн), өдрөөр, шилдэг бараа
router.get('/summary', async (req, res) => {
  const { from, to, where } = range(req);
  const byStatus = await Order.findAll({
    where, attributes: ['status', [fn('COUNT', col('id')), 'count'], [fn('SUM', col('total')), 'total']], group: ['status'], raw: true,
  });
  const get = (s) => byStatus.find((r) => r.status === s) || { count: 0, total: 0 };
  const delivered = get('delivered');
  const ubDay = literal("to_char(\"created_at\" AT TIME ZONE 'Asia/Ulaanbaatar', 'YYYY-MM-DD')");
  const days = await Order.findAll({
    where: { ...where, status: 'delivered' },
    attributes: [[ubDay, 'date'], [fn('COUNT', col('id')), 'count'], [fn('SUM', col('total')), 'revenue']],
    group: [ubDay],
    order: [[ubDay, 'ASC']],
    raw: true,
  });
  const top = await sequelize.query(`
    SELECT i.product_id AS "productId", i.product_name AS "name", i.unit,
           SUM(i.quantity)::float AS "quantity", SUM(i.total)::int AS "revenue", COUNT(DISTINCT o.id)::int AS "orders"
    FROM order_items i JOIN orders o ON o.id = i.order_id
    WHERE o.status = 'delivered' AND o.created_at >= :start AND o.created_at < :end
    GROUP BY i.product_id, i.product_name, i.unit
    ORDER BY "revenue" DESC LIMIT 10`, {
    replacements: { start: dayStart(from), end: dayEnd(to) }, type: sequelize.QueryTypes.SELECT,
  });
  const count = byStatus.reduce((s, r) => s + Number(r.count), 0);
  const revenue = Number(delivered.total) || 0;
  res.json({
    from,
    to,
    orders: count,
    delivered: Number(delivered.count),
    cancelled: Number(get('cancelled').count),
    revenue,
    average: Number(delivered.count) ? Math.round(revenue / Number(delivered.count)) : 0,
    byStatus: Object.fromEntries(Object.keys(ORDER_STATUS_LABELS).map((s) => [s, Number(get(s).count)])),
    byDay: days.map((d) => ({ date: d.date, count: Number(d.count), revenue: Number(d.revenue) })),
    topProducts: top,
  });
});

// Түүх: дууссан (хүргэсэн, цуцалсан) захиалгууд. ?status=delivered|cancelled&from&to
router.get('/history', async (req, res) => {
  const { where } = range(req);
  const status = queryEnum(req, 'status', ['delivered', 'cancelled']);
  res.json(await paginate(Order, req, {
    where: { ...where, status: status || ['delivered', 'cancelled'] },
    include: [...orders.orderInclude],
    order: [['id', 'DESC'], ...orders.orderOrder],
  }));
});


module.exports = router;
