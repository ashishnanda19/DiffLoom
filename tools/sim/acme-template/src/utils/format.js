// Money is stored in cents everywhere. Format only at the edge.
function dollars(cents) {
  return (cents / 100).toFixed(2);
}

module.exports = { dollars };
