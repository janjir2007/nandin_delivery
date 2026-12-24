// Production-д mock-тойгоор асахгүй; SMS код live горимд 6 оронтой
const { test } = require('node:test');
const assert = require('node:assert/strict');
const { productionProblems } = require('../src/config/checks');
const sms = require('../src/services/sms');

test('production refuses mock or unset QPAY_MODE / SMS_MODE / VERIFY_MN_API_KEY', () => {
  const prod = (env) => productionProblems({ NODE_ENV: 'production', ...env });
  assert.equal(prod({}).length, 3);
  assert.equal(prod({ QPAY_MODE: 'mock', SMS_MODE: 'mock' }).length, 3);
  assert.match(prod({ QPAY_MODE: 'live', SMS_MODE: 'mock' })[0], /SMS_MODE=mock/);
  assert.match(prod({ QPAY_MODE: '', SMS_MODE: 'live' })[0], /QPAY_MODE=\(хоосон\)/);
  assert.match(prod({ QPAY_MODE: 'live', SMS_MODE: 'live', VERIFY_MN_API_KEY: '' }).join('\n'), /VERIFY_MN_API_KEY/);
  assert.deepEqual(prod({ QPAY_MODE: 'live', SMS_MODE: 'live', VERIFY_MN_API_KEY: 'key' }), []);
});

test('development and tests keep mock as the default', () => {
  assert.deepEqual(productionProblems({}), []);
  assert.deepEqual(productionProblems({ NODE_ENV: 'development' }), []);
  assert.deepEqual(productionProblems({ NODE_ENV: 'test', QPAY_MODE: 'mock' }), []);
});

test('SMS code: mock is 1234, live is 6 random digits', () => {
  const before = process.env.SMS_MODE;
  try {
    process.env.SMS_MODE = 'mock';
    assert.equal(sms.generateCode(), '1234');
    process.env.SMS_MODE = 'live';
    const codes = Array.from({ length: 50 }, () => sms.generateCode());
    assert.ok(codes.every((c) => /^\d{6}$/.test(c)), codes.join(','));
    assert.ok(new Set(codes).size > 1);
  } finally {
    if (before === undefined) delete process.env.SMS_MODE;
    else process.env.SMS_MODE = before;
  }
});
