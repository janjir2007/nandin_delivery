const router = require('express').Router();
const { Op } = require('sequelize');
const {
  sequelize, Animal, Category, Option, OptionGroup, Product,
} = require('../../models');
const { productInclude, productOrder } = require('../../services/catalog');
const { receive, saveImage, removeImage } = require('../../middleware/upload');
const {
  validate, parseId, queryEnum, searchWhere,
} = require('../../services/validate');
const { bad, notFound } = require('../../services/errors');
const {
  CATEGORY_KEYS, ANIMAL_KEYS, UNITS, OPTION_TYPES,
} = require('../../config/constants');

const schema = {
  name: { label: 'Нэр', required: true, max: 150 },
  subtitle: { label: 'Товч тайлбар', max: 150 },
  category: { label: 'Ангилал', enum: CATEGORY_KEYS, required: true },
  animal: { label: 'Амьтан', enum: ANIMAL_KEYS, nullable: true },
  cut: { label: 'Хэсэг', max: 100 },
  unit: { label: 'Нэгж', enum: UNITS, required: true },
  price: {
    label: 'Үнэ', type: 'int', min: 0, max: 100000000, required: true,
  },
  piecesPerKg: {
    label: '1 кг-д ширхэг', type: 'number', min: 1, max: 1000, nullable: true,
  },
  description: { label: 'Тайлбар', long: true, max: 2000 },
  ingredients: { label: 'Орц', long: true, max: 1000 },
  active: { label: 'Идэвхтэй', type: 'bool' },
  inStock: { label: 'Үлдэгдэлтэй', type: 'bool' },
  featured: { label: 'Онцлох', type: 'bool' },
  sortOrder: { label: 'Дараалал', type: 'int' },
};

// category/animal түлхүүрийг id болгоно
async function resolve(data) {
  const out = { ...data };
  if (data.category !== undefined) {
    out.categoryId = (await Category.findOne({ where: { key: data.category } }))?.id;
    if (!out.categoryId) throw bad('Ангилал олдсонгүй. Эхлээд seed ажиллуулна уу.');
    delete out.category;
  }
  if (data.animal !== undefined) {
    out.animalId = data.animal ? (await Animal.findOne({ where: { key: data.animal } }))?.id ?? null : null;
    delete out.animal;
  }
  if (out.unit && out.unit !== 'pack') out.piecesPerKg = out.piecesPerKg ?? null;
  return out;
}

const load = async (id, paranoid = true) => {
  const p = await Product.findByPk(parseId(id), { include: productInclude, order: productOrder, paranoid });
  if (!p) throw notFound('Бараа олдсонгүй.');
  return p;
};

// ?category=&q=&deleted=true (зөвхөн устгасан) | all
router.get('/', async (req, res) => {
  const category = queryEnum(req, 'category', CATEGORY_KEYS);
  const deleted = queryEnum(req, 'deleted', ['true', 'all']);
  const include = productInclude.map((inc) => (inc.as === 'category' && category ? { ...inc, where: { key: category } } : inc));
  res.json(await Product.findAll({
    where: { ...searchWhere(req, ['name', 'subtitle', 'cut']), ...(deleted === 'true' && { deletedAt: { [Op.ne]: null } }) },
    include,
    order: productOrder,
    paranoid: !deleted,
  }));
});

router.get('/:id', async (req, res) => res.json(await load(req.params.id, false)));

router.post('/', async (req, res) => {
  const data = await resolve(validate(req.body, schema));
  const p = await Product.create(data);
  res.status(201).json(await load(p.id));
});

router.put('/:id', async (req, res) => {
  const p = await load(req.params.id);
  await p.update(await resolve(validate(req.body, schema, { partial: true })));
  res.json(await load(p.id));
});

// Soft delete: захиалгын түүхэнд хэвээр, /restore-оор буцаана
router.delete('/:id', async (req, res) => {
  const p = await load(req.params.id);
  await p.destroy();
  res.json({ message: 'Бараа устгагдлаа.', id: p.id });
});

router.post('/:id/restore', async (req, res) => {
  const p = await load(req.params.id, false);
  if (!p.deletedAt) throw bad('Бараа устгагдаагүй байна.');
  await p.restore();
  res.json(await load(p.id));
});

// Сонголтуудыг бүхэлд нь солино: [{ title, type, options: [{ name, note, priceDelta, isDefault }] }]
router.put('/:id/options', async (req, res) => {
  const p = await load(req.params.id);
  const groups = req.body?.groups;
  if (!Array.isArray(groups) || groups.length > 10) throw bad('Сонголтын бүлгүүд буруу байна.');
  const clean = groups.map((g) => {
    const group = validate(g, {
      title: { label: 'Бүлгийн нэр', required: true, max: 100 },
      type: { label: 'Төрөл', enum: OPTION_TYPES, required: true },
    });
    if (!Array.isArray(g.options) || !g.options.length || g.options.length > 20) throw bad(`«${group.title}»-д 1–20 сонголт байна.`);
    group.options = g.options.map((o) => validate(o, {
      name: { label: 'Сонголтын нэр', required: true, max: 100 },
      note: { label: 'Тайлбар', max: 100 },
      priceDelta: {
        label: 'Үнийн нэмэгдэл', type: 'int', min: -10000000, max: 10000000,
      },
      isDefault: { label: 'Анхдагч', type: 'bool' },
    }));
    if (group.type === 'single' && group.options.filter((o) => o.isDefault).length > 1) {
      throw bad(`«${group.title}»-д нэг л анхдагч сонголт байна.`);
    }
    return group;
  });
  await sequelize.transaction(async (transaction) => {
    await OptionGroup.destroy({ where: { productId: p.id }, transaction });
    for (const [i, g] of clean.entries()) {
      const row = await OptionGroup.create({
        productId: p.id, title: g.title, type: g.type, sortOrder: i,
      }, { transaction });
      await Option.bulkCreate(g.options.map((o, k) => ({ ...o, groupId: row.id, sortOrder: k })), { transaction });
    }
  });
  res.json(await load(p.id));
});

router.post('/:id/image', receive, async (req, res) => {
  const p = await load(req.params.id);
  const url = await saveImage(req.file);
  const old = p.image;
  await p.update({ image: url });
  await removeImage(old);
  res.json(await load(p.id));
});

module.exports = router;
