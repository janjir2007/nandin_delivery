const router = require('express').Router();
const { Favorite, Product } = require('../../models');
const { productInclude } = require('../../services/catalog');
const { parseId } = require('../../services/validate');
const { notFound } = require('../../services/errors');

router.get('/', async (req, res) => {
  const rows = await Favorite.findAll({
    where: { customerId: req.customer.id },
    include: [{
      model: Product, as: 'product', where: { active: true }, include: productInclude,
    }],
    order: [['id', 'DESC']],
  });
  res.json(rows.map((f) => f.product));
});

router.put('/:productId', async (req, res) => {
  const productId = parseId(req.params.productId);
  if (!await Product.findOne({ where: { id: productId, active: true } })) throw notFound('Бараа олдсонгүй.');
  await Favorite.findOrCreate({ where: { customerId: req.customer.id, productId } });
  res.json({ productId, favorite: true });
});

router.delete('/:productId', async (req, res) => {
  const productId = parseId(req.params.productId);
  await Favorite.destroy({ where: { customerId: req.customer.id, productId } });
  res.json({ productId, favorite: false });
});

module.exports = router;
