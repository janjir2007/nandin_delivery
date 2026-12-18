// Захиалгын төлвийн машин (CLAUDE.md):
// new → preparing → ready → on_the_way → delivered; аль ч үед cancelled.
// Захиалагч зөвхөн new үед цуцална. Дэлгүүр new үед шалтгаантай татгалзана, дараа нь ч цуцалж болно.
// Хүргэлтийн ажилтан зөвхөн ready-г авч, on_the_way, delivered болгоно.
const { ORDER_STATUS_LABELS } = require('../config/constants');
const { conflict } = require('./errors');

const STORE = {
  new: ['preparing', 'cancelled'],
  preparing: ['ready', 'cancelled'],
  ready: ['cancelled'],
  on_the_way: ['cancelled'],
};

const RULES = {
  customer: { new: ['cancelled'] },
  store: STORE,
  admin: STORE,
  courier: { ready: ['on_the_way'], on_the_way: ['delivered'] },
};

const FINAL = ['delivered', 'cancelled'];

const canTransition = (role, from, to) => Boolean(RULES[role]?.[from]?.includes(to));

function assertTransition(role, from, to) {
  if (canTransition(role, from, to)) return;
  const fromLabel = ORDER_STATUS_LABELS[from] || from;
  const toLabel = ORDER_STATUS_LABELS[to] || to;
  if (FINAL.includes(from)) throw conflict(`Захиалга аль хэдийн «${fromLabel}» төлөвтэй байна.`);
  throw conflict(`«${fromLabel}» төлөвөөс «${toLabel}» руу шилжүүлэх эрхгүй.`);
}

// Тухайн хүн одоогийн төлвөөс хаашаа шилжүүлж болох вэ (UI-д товч харуулахад)
const nextStatuses = (role, from) => RULES[role]?.[from] || [];

module.exports = {
  RULES, FINAL, canTransition, assertTransition, nextStatuses,
};
