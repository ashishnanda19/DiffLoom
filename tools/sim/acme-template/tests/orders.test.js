const test = require("node:test");
const assert = require("node:assert/strict");
const { cartTotal } = require("../src/services/pricing");

test("an empty cart totals zero", () => {
  assert.equal(cartTotal({ items: [] }), 0);
});
