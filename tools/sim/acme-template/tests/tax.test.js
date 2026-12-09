const test = require("node:test");
const assert = require("node:assert/strict");
const { taxFor } = require("../src/services/tax");

test("US tax is seven percent", () => {
  assert.equal(taxFor("US", 1000), 70);
});

test("an unknown region pays no tax", () => {
  assert.equal(taxFor("ZZ", 1000), 0);
});
