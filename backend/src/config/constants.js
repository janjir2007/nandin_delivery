// reference/demo.html болон CLAUDE.md-ийн бизнесийн дүрмээс авсан утгууд
module.exports = {
  ADMIN_ROLES: ['owner', 'staff'],
  STAFF_ROLES: ['store', 'courier'],
  CATEGORY_KEYS: ['hot', 'frozen', 'raw', 'ts'],
  ANIMAL_KEYS: ['cow', 'sheep', 'chicken', 'pig'],
  UNITS: ['piece', 'kg', 'pack'],
  OPTION_TYPES: ['single', 'multi'],

  ORDER_TYPES: ['normal', 'ts'],
  ORDER_STATUSES: ['new', 'preparing', 'ready', 'on_the_way', 'delivered', 'cancelled'],
  ORDER_STATUS_LABELS: {
    new: 'Шинэ',
    preparing: 'Бэлтгэж байна',
    ready: 'Хүргэлтэд бэлэн',
    on_the_way: 'Замд явна',
    delivered: 'Хүргэсэн',
    cancelled: 'Цуцалсан',
  },
  // Захиалагчид очих мэдэгдлийн гарчиг (demo-ийн TT)
  ORDER_STATUS_TITLES: {
    new: 'Захиалга дэлгүүрт очлоо',
    preparing: 'Таны захиалгыг бэлтгэж байна',
    ready: 'Хүргэлтэд бэлэн',
    on_the_way: 'Хүргэлт таны зүг явж байна',
    delivered: 'Захиалга хүргэгдлээ',
    cancelled: 'Захиалга цуцлагдлаа',
  },
  PAYMENT_METHODS: ['qpay', 'card', 'cash'],
  PAYMENT_METHOD_LABELS: { qpay: 'QPay', card: 'Банкны карт', cash: 'Бэлнээр' },
  PAYMENT_STATUSES: ['unpaid', 'paid', 'refunded'],
  // demo-ийн CXR / RJR
  CANCEL_REASONS: ['Санамсаргүй захиалсан', 'Хаяг буруу', 'Удаж байна', 'Өөр шалтгаан'],
  REJECT_REASONS: ['Бүтээгдэхүүн дууссан', 'Хэт завгүй', 'Хүргэх боломжгүй'],

  // Үнэ тооцооны дүрэм
  DELIVERY_FEE: 5000,
  PACK_SIZES: [5, 2, 1], // бууз, банш: зөвхөн 5, 2, 1 кг уут, хамгийн цөөн уутаар
  BUUZ_PER_KG: 26 / 0.9, // 900 гр = 26 бууз
  BANSH_PER_KG: 80,
  // Цагаан сарын кг-ийн хөнгөлөлт: [доод кг, хувь]
  TS_DISCOUNT_TIERS: [[5, 3], [9, 5], [18, 7], [35, 10]],
  KG_MIN: 0.5,
  KG_MAX: 5,
  PIECE_MAX: 20,
  PACK_KG_MAX: 200,
  POINT_PER: 100, // 100₮ тутамд 1 оноо
  // Урамшууллын код → хувь (demo: NANDIN10)
  PROMO_CODES: { NANDIN10: 10 },
  MOCK_SMS_CODE: '1234',
  SMS_PER_DAY: 10, // нэг утсанд өдөрт илгээх кодын дээд тоо
};
