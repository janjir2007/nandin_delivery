const router = require('express').Router();
const { Staff } = require('../../models');
const { staffLogin } = require('../../services/auth');
const { requireStaff } = require('../../middleware/auth');
const { staffLoginLimits } = require('../../middleware/loginLimit');

// Код (D-01 / K-01) + PIN
router.post('/login', ...staffLoginLimits(), async (req, res) => {
  res.json(await staffLogin(Staff, req.body));
});
router.use(requireStaff);
router.get('/me', (req, res) => res.json(req.staff));
router.use('/orders', require('./orders'));

module.exports = router;
