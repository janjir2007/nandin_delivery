// Төлбөрийн callback. Одоогоор зөвхөн mock: POST /api/pay/mock/:invoiceId → төлөгдсөн.
const router = require('express').Router();
const { sequelize, Order } = require('../models');
const qpay = require('../services/qpay');
const { clock } = require('../services/dates');
const { notFound, conflict } = require('../services/errors');

router.post('/mock/:invoiceId', async (req, res) => {
  if (!qpay.isMock()) throw notFound('Ийм хаяг олдсонгүй.');
  const result = await sequelize.transaction(async (transaction) => {
    const order = await Order.findOne({
      where: { qpayInvoiceId: String(req.params.invoiceId).slice(0, 100) }, transaction, lock: transaction.LOCK.UPDATE,
    });
    if (!order) throw notFound('Нэхэмжлэх олдсонгүй.');
    if (order.status === 'cancelled') throw conflict('Цуцалсан захиалга.');
    if (order.paymentStatus === 'unpaid') {
      order.paymentStatus = 'paid';
      order.paidAmount = order.total;
      order.paidAt = clock.now();
      await order.save({ transaction });
    }
    return { orderId: order.id, number: order.number, paymentStatus: order.paymentStatus, paidAmount: order.paidAmount };
  });
  res.json(result);
});

module.exports = router;
