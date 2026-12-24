// Production-д mock үйлчилгээтэй асахгүй: жинхэнэ төлбөр, SMS-гүйгээр захиалга авч болохгүй.
// Хөгжүүлэлт, тестэд mock анхдагч хэвээр.
function productionProblems(env = process.env) {
  if (env.NODE_ENV !== 'production') return [];
  const problems = [];
  for (const key of ['QPAY_MODE', 'SMS_MODE']) {
    const value = (env[key] || '').trim();
    if (!value || value === 'mock') problems.push(`${key}=${value || '(хоосон)'}: production-д mock биш жинхэнэ горим тохируулна уу.`);
  }
  if (!(env.VERIFY_MN_API_KEY || '').trim()) {
    problems.push('VERIFY_MN_API_KEY=(хоосон): production-д verify.mn түлхүүр заавал.');
  }
  return problems;
}

module.exports = { productionProblems };
