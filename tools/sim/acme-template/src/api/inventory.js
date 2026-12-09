const { query } = require("../db");

async function stock(req, res) {
  const result = await query("SELECT quantity FROM inventory WHERE sku = $1", [req.params.sku]);
  if (result.rows.length === 0) return res.sendStatus(404);
  res.json({ sku: req.params.sku, quantity: result.rows[0].quantity });
}

module.exports = { stock };
