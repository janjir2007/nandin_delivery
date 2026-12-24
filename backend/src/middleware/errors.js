const multer = require('multer');
const { ApiError } = require('../services/errors');

function uniqueMessage(err) {
  const fields = Object.keys(err.fields || {}).join(',');
  if (fields.includes('email')) return 'Энэ имэйл бүртгэлтэй байна.';
  if (fields.includes('phone')) return 'Энэ утасны дугаар бүртгэлтэй байна.';
  if (fields.includes('code')) return 'Ийм код аль хэдийн бүртгэлтэй байна.';
  return 'Ийм мэдээлэл аль хэдийн бүртгэлтэй байна.';
}

function status(err) {
  if (err instanceof multer.MulterError) {
    return err.code === 'LIMIT_FILE_SIZE'
      ? [400, 'Зургийн хэмжээ 5MB-аас хэтрэхгүй.']
      : [400, 'Зураг илгээх хүсэлт буруу байна.'];
  }
  if (err.type === 'entity.parse.failed') return [400, 'JSON бүтэц буруу байна.'];
  if (err.type === 'entity.too.large') return [413, 'Илгээсэн мэдээлэл хэт том байна.'];
  switch (err.name) {
    case 'SequelizeUniqueConstraintError':
      return [409, uniqueMessage(err)];
    case 'SequelizeForeignKeyConstraintError':
      return [409, 'Холбоотой мэдээлэл байгаа тул энэ үйлдлийг хийх боломжгүй.'];
    case 'SequelizeDatabaseError': {
      const pg = err.original?.code;
      if (pg === '23001') return [409, 'Холбоотой мэдээлэл байгаа тул энэ үйлдлийг хийх боломжгүй.'];
      if (pg === '42703') {
        return [503, 'Өгөгдлийн сангийн бүтэц хуучин байна. Сервер дээр npm run migrate ажиллуулна уу.'];
      }
      break;
    }
    case 'SequelizeValidationError':
      return [400, 'Илгээсэн мэдээлэл буруу байна.'];
    default:
  }
  if (err instanceof ApiError && err.status >= 400 && err.status < 600) {
    return [err.status, err.message];
  }
  if (err.status >= 400 && err.status < 600 && err.status !== 500) {
    // Монгол бус (express, body-parser г.м-ийн) мессежийг гаргахгүй
    return [err.status, /[а-яөү]/i.test(err.message) ? err.message : 'Хүсэлт буруу байна.'];
  }
  return [500, 'Серверийн алдаа гарлаа. Дахин оролдоно уу.'];
}

// eslint-disable-next-line no-unused-vars
module.exports = (err, req, res, next) => {
  const [code, message] = status(err);
  if (code === 500) console.error(err);
  if (res.headersSent) return next(err);
  res.status(code).json({ message });
};
