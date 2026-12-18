// SMS илгээх адаптер. SMS_MODE=mock бол console-д хэвлэнэ (код үргэлж 1234), live бол 6 оронтой санамсаргүй код.
// Жинхэнэ провайдер ирэхэд зөвхөн sendLive-г бичнэ.
const crypto = require('crypto');
const { smsMode } = require('../config/env');
const { MOCK_SMS_CODE } = require('../config/constants');
const { ApiError } = require('./errors');

const isMock = () => (process.env.SMS_MODE || smsMode) === 'mock';

const generateCode = () => (isMock() ? MOCK_SMS_CODE : String(crypto.randomInt(0, 1000000)).padStart(6, '0'));

// eslint-disable-next-line no-unused-vars
async function sendLive(phone, text) {
  throw new ApiError(503, 'SMS үйлчилгээ одоогоор тохируулагдаагүй байна.');
}

async function send(phone, text) {
  if (isMock()) {
    if (process.env.NODE_ENV !== 'test') console.log(`[SMS mock] ${phone}: ${text}`);
    return { mock: true };
  }
  return sendLive(phone, text);
}

module.exports = { send, generateCode, isMock };
