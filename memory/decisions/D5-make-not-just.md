---
id: D5
date: 2026-10-08
status: accepted
---

## D5 — `make`, not `just`
- **Status:** Accepted · 2026-10-08 · requested by: Saúl Pérez («prefiero make, salvo razones reales para just» — "I prefer make, unless there are real reasons for just")
- **Decision:** the whole command surface is a `Makefile` with an auto-generated `make help`; arguments go as
  variables (`make epe-new SLUG=…`).
- **Why:** `just` has better argument syntax, but it forces whoever downloads the harness to install one more tool;
  `make` is on any mac or linux and is what the course harness already uses. The only real argument for `just` (named
  positional arguments) does not pay for the dependency. The Odoo harness stays on `just` and is not touched.
