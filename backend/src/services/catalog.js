const {
  Animal, Category, Option, OptionGroup, Product,
} = require('../models');

// Барааг ангилал, амьтан, сонголттой нь дараалуулан ачаална
const productInclude = [
  { model: Category, as: 'category', attributes: ['id', 'key', 'name'] },
  { model: Animal, as: 'animal', attributes: ['id', 'key', 'name'] },
  {
    model: OptionGroup,
    as: 'optionGroups',
    attributes: ['id', 'title', 'type', 'sortOrder'],
    include: [{ model: Option, as: 'options', attributes: ['id', 'name', 'note', 'priceDelta', 'isDefault', 'sortOrder'] }],
  },
];

const productOrder = [
  ['sortOrder', 'ASC'],
  ['id', 'ASC'],
  [{ model: OptionGroup, as: 'optionGroups' }, 'sortOrder', 'ASC'],
  [{ model: OptionGroup, as: 'optionGroups' }, 'id', 'ASC'],
  [{ model: OptionGroup, as: 'optionGroups' }, { model: Option, as: 'options' }, 'sortOrder', 'ASC'],
  [{ model: OptionGroup, as: 'optionGroups' }, { model: Option, as: 'options' }, 'id', 'ASC'],
];

// Захиалагчид зарагдаж буй бараа: идэвхтэй, устгаагүй (дууссан ч харагдана, "Дууссан" гэж)
const sellable = (p) => p && p.active && !p.deletedAt;

module.exports = { productInclude, productOrder, sellable };
