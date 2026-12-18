const { DataTypes } = require('sequelize');

// Postgres DECIMAL-ийг pg мөр болгож өгдөг тул getter-ээр тоо болгоно
const decimal = (name, { allowNull = false, def, precision = [8, 1] } = {}) => ({
  type: DataTypes.DECIMAL(...precision),
  allowNull,
  ...(def !== undefined && { defaultValue: def }),
  get() {
    const v = this.getDataValue(name);
    return v === null || v === undefined ? v : Number(v);
  },
});

module.exports = {
  str: (def = '') => ({ type: DataTypes.STRING, allowNull: false, defaultValue: def }),
  text: () => ({ type: DataTypes.TEXT, allowNull: false, defaultValue: '' }),
  bool: (def) => ({ type: DataTypes.BOOLEAN, allowNull: false, defaultValue: def }),
  need: (type = DataTypes.STRING) => ({ type, allowNull: false }),
  int: (def) => ({ type: DataTypes.INTEGER, allowNull: false, ...(def !== undefined && { defaultValue: def }) }),
  maybeInt: () => ({ type: DataTypes.INTEGER, allowNull: true }),
  json: (def) => ({ type: DataTypes.JSONB, allowNull: false, defaultValue: def }),
  decimal,
  coord: (name) => decimal(name, { allowNull: true, precision: [10, 7] }),
  // ENUM биш STRING: Postgres ENUM нь sync({ alter: true })-тэй тааруу ажилладаг
  oneOf: (values, def) => ({
    type: DataTypes.STRING,
    allowNull: false,
    ...(def !== undefined && { defaultValue: def }),
    validate: { isIn: [values] },
  }),
};
