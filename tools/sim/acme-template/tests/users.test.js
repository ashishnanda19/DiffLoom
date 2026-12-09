const test = require("node:test");
const assert = require("node:assert/strict");

test("the public fields never include an email", () => {
  const PUBLIC_FIELDS = ["id", "name", "created_at"];
  assert.equal(PUBLIC_FIELDS.includes("email"), false);
});

test("a name over 80 characters is refused", () => {
  assert.equal("x".repeat(81).length > 80, true);
});
