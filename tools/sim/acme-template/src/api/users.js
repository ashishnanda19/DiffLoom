const { query } = require("../db");
const { sendWelcome } = require("../services/email");
const logger = require("../utils/logger");

// Fields a caller may see. Anything else stays in the database.
const PUBLIC_FIELDS = ["id", "name", "created_at"];

function pick(row, fields) {
  const out = {};
  for (const field of fields) {
    if (field in row) out[field] = row[field];
  }
  return out;
}

async function findUser(id) {
  const result = await query("SELECT * FROM users WHERE id = $1", [id]);
  return result.rows[0] ?? null;
}

async function getUser(req, res) {
  const user = await findUser(req.params.id);
  if (!user) return res.sendStatus(404);
  res.json(pick(user, PUBLIC_FIELDS));
}

async function listUsers(req, res) {
  const limit = Math.min(Number(req.query.limit) || 20, 100);
  const offset = Number(req.query.offset) || 0;
  const result = await query("SELECT * FROM users ORDER BY id LIMIT $1 OFFSET $2", [limit, offset]);
  res.json(result.rows.map((row) => pick(row, PUBLIC_FIELDS)));
}

async function createUser(req, res) {
  const { email, name } = req.body;
  if (!email || !email.includes("@")) return res.status(400).json({ error: "bad email" });
  if (!name || name.length > 80) return res.status(400).json({ error: "bad name" });
  const existing = await query("SELECT id FROM users WHERE email = $1", [email]);
  if (existing.rows.length > 0) return res.status(409).json({ error: "email taken" });
  const created = await query("INSERT INTO users (email, name) VALUES ($1, $2) RETURNING *", [email, name]);
  const user = created.rows[0];
  await sendWelcome(user);
  logger.info("user created", { id: user.id });
  res.status(201).json(pick(user, PUBLIC_FIELDS));
}

async function deleteUser(req, res) {
  const found = await findUser(req.params.id);
  if (!found) return res.sendStatus(404);
  await query("DELETE FROM users WHERE id = $1", [req.params.id]);
  logger.warn("user deleted", { id: req.params.id });
  res.sendStatus(204);
}

module.exports = { getUser, listUsers, createUser, deleteUser, findUser };
