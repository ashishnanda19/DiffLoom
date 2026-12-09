const test = require("node:test");
const assert = require("node:assert/strict");
const { cartTotal, lineTotal } = require("../src/services/pricing");

test("a line is price times quantity", () => {
  assert.equal(lineTotal({ price: 250, quantity: 3 }), 750);
});

test("a cart is the sum of its lines", () => {
  const cart = { items: [{ price: 100, quantity: 2 }, { price: 50, quantity: 1 }] };
  assert.equal(cartTotal(cart), 250);
});
