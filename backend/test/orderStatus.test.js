// Захиалгын төлвийн машин: хэн аль төлвөөс аль рүү
const { test } = require('node:test');
const assert = require('node:assert/strict');
const { canTransition, assertTransition } = require('../src/services/orderStatus');
const { ORDER_STATUSES } = require('../src/config/constants');

const allowed = {
  customer: [['new', 'cancelled']],
  store: [
    ['new', 'preparing'], ['new', 'cancelled'], ['preparing', 'ready'], ['preparing', 'cancelled'],
    ['ready', 'cancelled'], ['on_the_way', 'cancelled'],
  ],
  courier: [['ready', 'on_the_way'], ['on_the_way', 'delivered']],
};
allowed.admin = allowed.store;

test('exactly the allowed transitions, for every role and every pair', () => {
  for (const [role, pairs] of Object.entries(allowed)) {
    for (const from of ORDER_STATUSES) {
      for (const to of ORDER_STATUSES) {
        const expected = pairs.some(([f, t]) => f === from && t === to);
        assert.equal(canTransition(role, from, to), expected, `${role}: ${from} → ${to}`);
      }
    }
  }
});

test('no skipping steps, no going back, nothing after delivered or cancelled', () => {
  assert.equal(canTransition('store', 'new', 'ready'), false);
  assert.equal(canTransition('store', 'ready', 'preparing'), false);
  assert.equal(canTransition('store', 'ready', 'on_the_way'), false);
  assert.equal(canTransition('courier', 'preparing', 'on_the_way'), false);
  assert.equal(canTransition('courier', 'ready', 'delivered'), false);
  assert.equal(canTransition('customer', 'preparing', 'cancelled'), false);
  for (const role of Object.keys(allowed)) {
    for (const to of ORDER_STATUSES) {
      assert.equal(canTransition(role, 'delivered', to), false);
      assert.equal(canTransition(role, 'cancelled', to), false);
    }
  }
  assert.equal(canTransition('nobody', 'new', 'cancelled'), false);
});

test('refusals are 409 with a Mongolian message', () => {
  assert.throws(() => assertTransition('customer', 'preparing', 'cancelled'), (e) => e.status === 409 && /Бэлтгэж байна/.test(e.message));
  assert.throws(() => assertTransition('store', 'delivered', 'cancelled'), (e) => e.status === 409 && /аль хэдийн/.test(e.message));
  assert.doesNotThrow(() => assertTransition('courier', 'ready', 'on_the_way'));
});
