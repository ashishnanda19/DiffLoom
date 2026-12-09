const express = require("express");
const { config } = require("./config");
const { health } = require("./api/health");
const { createOrder, getOrder } = require("./api/orders");
const { charge } = require("./api/payments");
const { getUser } = require("./api/users");
const { stock } = require("./api/inventory");

const app = express();
app.use(express.json());

app.get("/health", health);
app.post("/orders", createOrder);
app.get("/orders/:id", getOrder);
app.post("/payments", charge);
app.get("/users/:id", getUser);
app.get("/inventory/:sku", stock);

app.listen(config.port, () => console.log(`listening on ${config.port}`));
