const router = require('express').Router();
const { getSettings, publicSettings } = require('../../services/hours');
const { clock } = require('../../services/dates');
const { validate } = require('../../services/validate');
const { addDays } = require('../../services/dates');
const { bad, forbidden } = require('../../services/errors');

const OWNER_ONLY = ['openHour', 'closeHour', 'deliveryFee', 'tsFrom', 'tsTo'];
const TS_MAX_DAYS = 31;

const view = (s) => ({ ...publicSettings(s, clock.now()), soundOn: s.soundOn });

router.get('/', async (req, res) => res.json(view(await getSettings())));

// Нээх/хаах, дуу: бүх админ. Ажлын цаг, хүргэлтийн төлбөр: эзэмшигч.
router.put('/', async (req, res) => {
  const data = validate(req.body, {
    isOpen: { label: 'Нээлттэй', type: 'bool' },
    soundOn: { label: 'Дуу', type: 'bool' },
    openHour: {
      label: 'Нээх цаг', type: 'int', min: 0, max: 23,
    },
    closeHour: {
      label: 'Хаах цаг', type: 'int', min: 1, max: 24,
    },
    deliveryFee: {
      label: 'Хүргэлтийн төлбөр', type: 'int', min: 0, max: 50000,
    },
    tsFrom: { label: 'Цагаан сарын эхний өдөр', type: 'date', nullable: true },
    tsTo: { label: 'Цагаан сарын сүүлийн өдөр', type: 'date', nullable: true },
  }, { partial: true });
  if (OWNER_ONLY.some((k) => k in data) && req.admin.role !== 'owner') {
    throw forbidden('Ажлын цаг, хүргэлтийн төлбөр, Цагаан сарын өдрүүдийг зөвхөн эзэмшигч өөрчилнө.');
  }
  const s = await getSettings();
  const open = data.openHour ?? s.openHour;
  const close = data.closeHour ?? s.closeHour;
  if (open >= close) throw bad('Хаах цаг нээх цагаас хойш байна.');
  // Цагаан сар: хоёуланг нь өгөх эсвэл хоёуланг нь цэвэрлэх (null)
  const from = 'tsFrom' in data ? data.tsFrom : s.tsFrom;
  const to = 'tsTo' in data ? data.tsTo : s.tsTo;
  if (Boolean(from) !== Boolean(to)) throw bad('Цагаан сарын эхний ба сүүлийн өдрийг хоёуланг нь сонгоно уу.');
  if (from && to) {
    if (from > to) throw bad('Цагаан сарын сүүлийн өдөр эхний өдрөөс хойш байна.');
    if (addDays(from, TS_MAX_DAYS - 1) < to) throw bad(`Цагаан сарын хүргэлт ${TS_MAX_DAYS} хоногоос урт байж болохгүй.`);
  }
  res.json(view(await s.update(data)));
});

module.exports = router;
