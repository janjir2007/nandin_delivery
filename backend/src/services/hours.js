const { Setting } = require('../models');
const { ubNow } = require('./dates');

// Тохиргооны ганц мөр (байхгүй бол анхны утгаар үүсгэнэ)
async function getSettings(transaction) {
  const [row] = await Setting.findOrCreate({ where: { id: 1 }, defaults: { id: 1 }, transaction });
  return row;
}

// Одоо (УБ цагаар) захиалга авч байгаа эсэх: нээлттэй, openHour ≤ цаг < closeHour
function isOpenNow(settings, now) {
  if (!settings.isOpen) return false;
  const [h] = ubNow(now).time.split(':').map(Number);
  return h >= settings.openHour && h < settings.closeHour;
}

const publicSettings = (s, now) => ({
  isOpen: s.isOpen,
  openNow: isOpenNow(s, now),
  openHour: s.openHour,
  closeHour: s.closeHour,
  hours: `${String(s.openHour).padStart(2, '0')}:00–${String(s.closeHour).padStart(2, '0')}:00`,
  deliveryFee: s.deliveryFee,
  // Цагаан сарын хүргэх өдрүүд (YYYY-MM-DD, хоёулаа орно) эсвэл null
  tsFrom: s.tsFrom || null,
  tsTo: s.tsTo || null,
});

// Энэ өдөр Цагаан сарын захиалга хүргэх боломжтой эсэх
const tsDayAllowed = (s, ymd) => Boolean(s.tsFrom && s.tsTo && ymd >= s.tsFrom && ymd <= s.tsTo);

module.exports = {
  getSettings, isOpenNow, publicSettings, tsDayAllowed,
};
