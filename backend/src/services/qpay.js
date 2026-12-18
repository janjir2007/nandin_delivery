// QPay адаптер. QPAY_MODE=mock бол жишээ invoice + QR текст буцаана,
// POST /api/pay/mock/:invoiceId дуудахад төлөгдсөн болно.
// Жинхэнэ данс ирэхэд зөвхөн createLive/checkLive-г QPay v2-оор бичнэ.
const crypto = require('crypto');
const { qpayMode } = require('../config/env');
const { ApiError } = require('./errors');

const isMock = () => (process.env.QPAY_MODE || qpayMode) === 'mock';

// demo-ийн BK: банкны апп-ууд
const BANKS = [
  ['khanbank', 'Хаан банк'],
  ['golomt', 'Голомт банк'],
  ['tdb', 'ХХБ'],
  ['statebank', 'Төрийн банк'],
  ['xacbank', 'Хас банк'],
  ['mbank', 'M банк'],
];

function createMock(order) {
  const invoiceId = `MOCK-${order.number}-${crypto.randomBytes(4).toString('hex')}`;
  const amount = order.total - order.paidAmount;
  return {
    mock: true,
    invoiceId,
    amount,
    // Апп QR-ийг энэ текстээс зурна (qr_flutter г.м). Жишээ тул банк уншихгүй.
    qrText: `NANDINMEAT-MOCK|${invoiceId}|${amount}`,
    urls: BANKS.map(([key, name]) => ({ key, name, link: `${key}://q?qPay_QRcode=${invoiceId}` })),
    mockPayPath: `/api/pay/mock/${invoiceId}`,
  };
}

async function createInvoice(order) {
  if (isMock()) return createMock(order);
  throw new ApiError(503, 'QPay одоогоор тохируулагдаагүй байна.');
}

module.exports = { createInvoice, isMock, BANKS };
