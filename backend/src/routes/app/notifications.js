const router = require('express').Router();
const { Notification } = require('../../models');
const { paginate, parseId } = require('../../services/validate');
const { notFound } = require('../../services/errors');

router.get('/', async (req, res) => {
  const result = await paginate(Notification, req, { where: { customerId: req.customer.id }, order: [['id', 'DESC']] });
  const unread = await Notification.count({ where: { customerId: req.customer.id, read: false } });
  res.json({ ...result, unread });
});

router.post('/read-all', async (req, res) => {
  await Notification.update({ read: true }, { where: { customerId: req.customer.id, read: false } });
  res.json({ unread: 0 });
});

router.post('/:id/read', async (req, res) => {
  const row = await Notification.findOne({ where: { id: parseId(req.params.id), customerId: req.customer.id } });
  if (!row) throw notFound();
  res.json(await row.update({ read: true }));
});

module.exports = router;
