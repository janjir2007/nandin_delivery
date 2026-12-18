const router = require('express').Router();
const { Admin, Animal, Category } = require('../../models');
const { adminLogin } = require('../../services/auth');
const { requireAdmin, requireOwner } = require('../../middleware/auth');
const { adminLoginLimit } = require('../../middleware/loginLimit');

router.post('/login', adminLoginLimit(), async (req, res) => {
  res.json(await adminLogin(Admin, req.body));
});
router.use(requireAdmin);
router.get('/me', (req, res) => res.json(req.admin));
router.get('/categories', async (req, res) => res.json(await Category.findAll({ order: [['sortOrder', 'ASC']] })));
router.get('/animals', async (req, res) => res.json(await Animal.findAll({ order: [['sortOrder', 'ASC']] })));
router.use('/products', require('./products'));
router.use('/orders', require('./orders'));
router.use('/reports', require('./reports'));
router.use('/settings', require('./settings'));
router.use('/staff', requireOwner, require('./staff'));

module.exports = router;
