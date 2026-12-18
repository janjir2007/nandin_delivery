const router = require('express').Router();
const { Address } = require('../../models');
const { validate, parseId } = require('../../services/validate');
const { notFound, bad } = require('../../services/errors');

const schema = {
  label: { label: 'Гарчиг', max: 50 },
  text: { label: 'Хаяг', required: true, max: 500 },
  lat: {
    label: 'Өргөрөг', type: 'number', min: -90, max: 90, nullable: true,
  },
  lng: {
    label: 'Уртраг', type: 'number', min: -180, max: 180, nullable: true,
  },
  note: { label: 'Тэмдэглэл', max: 255 },
};
const MAX = 20;

const own = async (req) => {
  const row = await Address.findOne({ where: { id: parseId(req.params.id), customerId: req.customer.id } });
  if (!row) throw notFound('Хаяг олдсонгүй.');
  return row;
};

router.get('/', async (req, res) => {
  res.json(await Address.findAll({ where: { customerId: req.customer.id }, order: [['id', 'ASC']] }));
});

router.post('/', async (req, res) => {
  const data = validate(req.body, schema);
  if (await Address.count({ where: { customerId: req.customer.id } }) >= MAX) throw bad(`${MAX}-аас олон хаяг хадгалахгүй.`);
  res.status(201).json(await Address.create({ ...data, customerId: req.customer.id }));
});

router.put('/:id', async (req, res) => {
  const row = await own(req);
  res.json(await row.update(validate(req.body, schema, { partial: true })));
});

router.delete('/:id', async (req, res) => {
  await (await own(req)).destroy();
  res.json({ message: 'Хаяг устгагдлаа.' });
});

module.exports = router;
