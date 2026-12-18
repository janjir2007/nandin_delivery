const router = require('express').Router();
const { Staff } = require('../../models');
const { validate, findOr404 } = require('../../services/validate');
const { STAFF_ROLES } = require('../../config/constants');

const schema = {
  code: { label: 'Код', required: true, max: 20 },
  name: { label: 'Нэр', required: true, max: 100 },
  phone: { label: 'Утас', max: 20 },
  role: { label: 'Үүрэг', enum: STAFF_ROLES, required: true },
  active: { label: 'Идэвхтэй', type: 'bool' },
};
const pin = { label: 'PIN', type: 'pin', raw: true };

router.get('/', async (req, res) => {
  res.json(await Staff.findAll({ order: [['role', 'DESC'], ['code', 'ASC']] }));
});

router.post('/', async (req, res) => {
  const { pin: plain, ...data } = validate(req.body, { ...schema, pin: { ...pin, required: true } });
  const s = Staff.build(data);
  await s.setPin(plain);
  await s.save();
  res.status(201).json(s);
});

// PIN өгвөл солино (тухайн ажилтны бүх төхөөрөмж гарна)
router.put('/:id', async (req, res) => {
  const s = await findOr404(Staff, req.params.id, undefined, 'Ажилтан олдсонгүй.');
  const { pin: plain, ...data } = validate(req.body, { ...schema, pin }, { partial: true });
  s.set(data);
  if (plain) await s.setPin(plain);
  await s.save();
  res.json(s);
});

module.exports = router;
