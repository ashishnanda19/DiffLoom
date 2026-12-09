// Settings read from the environment once, at start.
const config = {
  port: Number(process.env.PORT || 3000),
  databaseUrl: process.env.DATABASE_URL,
  stripeKey: process.env.STRIPE_API_KEY,
  sendgridKey: process.env.SENDGRID_API_KEY,
};

module.exports = { config };
