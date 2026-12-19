const { Setting } = require('../models');
const { ubNow, addDays } = require('./dates');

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

const pad = (n) => String(n).padStart(2, '0');
const slotText = (h) => `${pad(h)}:00–${pad(h + 1)}:00`;

// Хүргэх цагийн завсрууд (УБ цагаар, ажлын цагаас): өнөөдрийн үлдсэн (одоогийн цагаас хойших), маргаашийн бүх.
// Дэлгүүр хаалттай (isOpen=false) үед ч цаг товлосон захиалга авна; зөвхөн "Аль болох хурдан" нээлттэй үед.
function deliverySlots(s, now) {
  const { date, time } = ubNow(now);
  const hour = Number(time.slice(0, 2));
  const times = (from) => {
    const out = [];
    for (let h = Math.max(s.openHour, from); h < s.closeHour; h += 1) out.push(slotText(h));
    return out;
  };
  return [
    { date, label: 'Өнөөдөр', times: times(hour + 1) },
    { date: addDays(date, 1), label: 'Маргааш', times: times(s.openHour) },
  ];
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
  // Хүргэх цаг: [{ date, label: 'Өнөөдөр'|'Маргааш', times: ['15:00–16:00', …] }]
  slotDays: deliverySlots(s, now),
});

// Энэ өдөр Цагаан сарын захиалга хүргэх боломжтой эсэх
const tsDayAllowed = (s, ymd) => Boolean(s.tsFrom && s.tsTo && ymd >= s.tsFrom && ymd <= s.tsTo);

module.exports = {
  getSettings, isOpenNow, publicSettings, tsDayAllowed, deliverySlots,
};
