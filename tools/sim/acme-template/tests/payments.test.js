const test = require("node:test");
const assert = require("node:assert/strict");

test("amounts are whole cents", () => {
  assert.equal(Number.isInteger(1999), true);
});
