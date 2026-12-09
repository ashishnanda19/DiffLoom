const { Pool } = require("pg");
const { config } = require("../config");

const pool = new Pool({ connectionString: config.databaseUrl });

function query(text, params) {
  return pool.query(text, params);
}

async function insertOrder(order) {
  const result = await query(
    "INSERT INTO orders (user_id, total, tax) VALUES ($1, $2, $3) RETURNING id",
    [order.userId, order.total, order.tax],
  );
  return result.rows[0].id;
}

module.exports = { query, insertOrder };
