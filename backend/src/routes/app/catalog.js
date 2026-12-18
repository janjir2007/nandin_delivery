const router = require('express').Router();
const { Animal, Category, Product } = require('../../models');
const { productInclude, productOrder } = require('../../services/catalog');
const { getSettings, publicSettings } = require('../../services/hours');
const { clock } = require('../../services/dates');
const { queryEnum, searchWhere, parseId } = require('../../services/validate');
const { notFound } = require('../../services/errors');
const { CATEGORY_KEYS, ANIMAL_KEYS } = require('../../config/constants');

// Ажлын цаг, нээлттэй эсэх, хүргэлтийн төлбөр
router.get('/settings', async (req, res) => {
  res.json(publicSettings(await getSettings(), clock.now()));
});

router.get('/categories', async (req, res) => {
  res.json(await Category.findAll({ order: [['sortOrder', 'ASC'], ['id', 'ASC']] }));
});

// Амьтан бүр, түүний хэсгүүд (шинэ махны бараа)
router.get('/animals', async (req, res) => {
  const animals = await Animal.findAll({
    include: [{
      model: Product, as: 'products', where: { active: true }, required: false, attributes: ['id', 'name', 'cut', 'price', 'unit', 'inStock', 'image'],
    }],
    order: [['sortOrder', 'ASC'], ['id', 'ASC'], [{ model: Product, as: 'products' }, 'sortOrder', 'ASC'], [{ model: Product, as: 'products' }, 'id', 'ASC']],
  });
  res.json(animals);
});

// ?category=hot&animal=cow&q=пицца&featured=true
router.get('/products', async (req, res) => {
  const category = queryEnum(req, 'category', CATEGORY_KEYS);
  const animal = queryEnum(req, 'animal', ANIMAL_KEYS);
  const featured = queryEnum(req, 'featured', ['true']);
  const include = productInclude.map((inc) => {
    if (inc.as === 'category' && category) return { ...inc, where: { key: category } };
    if (inc.as === 'animal' && animal) return { ...inc, where: { key: animal } };
    return inc;
  });
  const products = await Product.findAll({
    where: {
      active: true, ...(featured && { featured: true }), ...searchWhere(req, ['name', 'subtitle', 'cut']),
    },
    include,
    order: productOrder,
  });
  res.json(products);
});

router.get('/products/:id', async (req, res) => {
  const product = await Product.findOne({
    where: { id: parseId(req.params.id), active: true }, include: productInclude, order: productOrder,
  });
  if (!product) throw notFound('Бараа олдсонгүй.');
  res.json(product);
});

module.exports = router;
