const RATES = { US: 0.07, CA: 0.05, DE: 0.19 };

function taxFor(region, amount) {
  const rate = RATES[region] ?? 0;
  return Math.round(amount * rate);
}

module.exports = { taxFor };
