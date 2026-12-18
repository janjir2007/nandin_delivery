const router = require('express').Router();
const { requireCustomer, optionalCustomer } = require('../../middleware/auth');
const { preview } = require('../../services/orders');

router.use('/auth', require('./auth'));
router.use(require('./catalog'));
// Сагсны үнэ: нэвтрээгүй ч тооцно (оноо ашиглахад нэвтэрсэн байх ёстой)
router.post('/cart/preview', optionalCustomer, async (req, res) => {
  res.json(await preview(req.body || {}, req.customer));
});
router.use(requireCustomer);
router.use('/me', require('./me'));
router.use('/addresses', require('./addresses'));
router.use('/orders', require('./orders'));
router.use('/favorites', require('./favorites'));
router.use('/notifications', require('./notifications'));

module.exports = router;
