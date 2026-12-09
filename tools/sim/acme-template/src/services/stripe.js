const Stripe = require("stripe");
const { config } = require("../config");

const client = new Stripe(config.stripeKey);

async function chargeCard(token, amount) {
  return client.charges.create({ amount, currency: "usd", source: token });
}

module.exports = { chargeCard };
