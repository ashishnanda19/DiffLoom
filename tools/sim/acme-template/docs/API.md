# API

| Method | Path | What it does |
| --- | --- | --- |
| GET | /health | Liveness check |
| POST | /orders | Create an order from a cart |
| GET | /orders/:id | Read one order |
| POST | /payments | Charge a card for an order |
| GET | /users/:id | Read a user |
| GET | /inventory/:sku | Stock level for one item |
