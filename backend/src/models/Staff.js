const sequelize = require('../config/database');
const { STAFF_ROLES } = require('../config/constants');
const {
  need, str, bool, oneOf,
} = require('./fields');
const { tokenVersionField, addSecret } = require('./account');

// Дэлгүүрийн (D-01) болон хүргэлтийн (K-01) ажилтан. Код + 4 оронтой PIN-ээр нэвтэрнэ.
const Staff = sequelize.define('Staff', {
  code: {
    ...need(),
    set(value) {
      this.setDataValue('code', String(value).trim().toUpperCase());
    },
  },
  name: need(),
  phone: str(),
  role: oneOf(STAFF_ROLES),
  pinHash: need(),
  active: bool(true),
  tokenVersion: tokenVersionField(),
}, { tableName: 'staff', indexes: [{ unique: true, name: 'staff_code_uq', fields: ['code'] }] });

addSecret(Staff, {
  hashField: 'pinHash',
  set: 'setPin',
  check: 'checkPin',
  revokeWhen: (s) => (s.changed('active') && !s.active) || s.changed('role'),
});
module.exports = Staff;
