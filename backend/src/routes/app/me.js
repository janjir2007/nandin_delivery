const router = require('express').Router();
const { validate } = require('../../services/validate');

router.get('/', (req, res) => res.json(req.customer));

// Зөвхөн нэр. Утас, оноог захиалагч өөрчилж чадахгүй.
router.put('/', async (req, res) => {
  const data = validate(req.body, { name: { label: 'Нэр', required: true, min: 2, max: 100 } });
  res.json(await req.customer.update(data));
});

module.exports = router;
