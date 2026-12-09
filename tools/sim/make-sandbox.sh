#!/bin/bash
# Creates sandbox-shop/, the small git repository the scenarios play in.
# The main repository ignores it, so run this once after cloning.
# An argument creates it somewhere else (the tests do).
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
shop="${1:-$root/sandbox-shop}"

if [ -e "$shop" ]; then
  echo "sandbox-shop already exists, leaving it alone: $shop"
  exit 0
fi

mkdir "$shop"

cat > "$shop/coupon.js" <<'JS'
// Coupon codes the shop accepts. Amounts are in cents.
const coupons = {
  SAVE10: { percent: 10 },
  WELCOME5: { amount: 500 },
};

function findCoupon(code) {
  return coupons[code.trim().toUpperCase()] ?? null;
}

module.exports = { findCoupon };
JS

cat > "$shop/checkout.js" <<'JS'
// Prices are in cents.
function cartTotal(cart) {
  return cart.items.reduce((sum, item) => sum + item.price * item.quantity, 0);
}

function checkout(cart) {
  return { total: cartTotal(cart), items: cart.items.length };
}

module.exports = { cartTotal, checkout };
JS

cat > "$shop/coupon.test.js" <<'JS'
const test = require("node:test");
const assert = require("node:assert/strict");
const { findCoupon } = require("./coupon");

test("finds a coupon whatever the case or spacing", () => {
  assert.deepEqual(findCoupon(" save10 "), { percent: 10 });
});

test("returns null for an unknown code", () => {
  assert.equal(findCoupon("NOPE"), null);
});
JS

git -C "$shop" init -q -b main
git -C "$shop" add .
git -C "$shop" -c user.name="Sandbox" -c user.email="sandbox@example.com" \
  -c commit.gpgsign=false commit -q -m "Initial shop"

echo "Created $shop"
