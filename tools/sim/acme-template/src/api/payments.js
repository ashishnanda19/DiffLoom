const { chargeCard } = require("../services/stripe");
const logger = require("../utils/logger");

async function charge(req, res) {
  const { token, amount } = req.body;
  try {
    const charge = await chargeCard(token, amount);
    res.json({ id: charge.id, status: charge.status });
  } catch (error) {
    logger.error("charge failed", { message: error.message });
    res.status(402).json({ error: "card declined" });
  }
}

module.exports = { charge };
