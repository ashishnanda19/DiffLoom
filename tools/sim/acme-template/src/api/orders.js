const { cartTotal } = require("../services/pricing");
const { taxFor } = require("../services/tax");
const { insertOrder, query } = require("../db");
const logger = require("../utils/logger");

async function createOrder(req, res) {
  const { userId, cart, region } = req.body;
  const total = cartTotal(cart);
  const tax = taxFor(region, total);
  const id = await insertOrder({ userId, total, tax });
  logger.info("order created", { id });
  res.status(201).json({ id, total, tax });
}

async function getOrder(req, res) {
  const result = await query("SELECT * FROM orders WHERE id = $1", [req.params.id]);
  if (result.rows.length === 0) return res.sendStatus(404);
  res.json(result.rows[0]);
}

module.exports = { createOrder, getOrder };
