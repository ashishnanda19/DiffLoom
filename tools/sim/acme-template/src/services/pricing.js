// All prices are in cents.
function lineTotal(item) {
  return item.price * item.quantity;
}

function cartTotal(cart) {
  let total = 0;
  for (const item of cart.items) {
    total += lineTotal(item);
  }
  return total;
}

module.exports = { lineTotal, cartTotal };
