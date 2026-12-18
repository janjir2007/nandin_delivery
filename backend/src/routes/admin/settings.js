const router = require('express').Router();
const { getSettings, publicSettings } = require('../../services/hours');
const { clock } = require('../../services/dates');
const { validate } = require('../../services/validate');
const { bad, forbidden } = require('../../services/errors');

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
  });
  if (['openHour', 'closeHour', 'deliveryFee'].some((k) => k in data) && req.admin.role !== 'owner') {
    throw forbidden('Ажлын цаг, хүргэлтийн төлбөрийг зөвхөн эзэмшигч өөрчилнө.');
  }
  const s = await getSettings();
  const open = data.openHour ?? s.openHour;
  const close = data.closeHour ?? s.closeHour;
  if (open >= close) throw bad('Хаах цаг нээх цагаас хойш байна.');
  res.json(view(await s.update(data)));
});

module.exports = router;
