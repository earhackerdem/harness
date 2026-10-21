---
id: D17
date: 2026-10-10
status: accepted
---

## D17 — `engine: openspec` puts the change layer on OpenSpec; the harness rules travel through its forked schema
- **Status:** Accepted · 2026-10-10 · decided by: Saúl Pérez (author) ("haz las primeras 2")
- **Decision:** `harness.json → engine` (`epe` default, `openspec`). `make engine-openspec` runs a pinned `openspec init`,
  forks `spec-driven` as `harness-epe` with the harness's `design.md` (Status gate, Interface contract, one test per
  scenario) and `tasks.md` (Execution per group) templates plus injected instructions, and appends rules and
  operations guidance to `openspec/config.yaml`. `make epe-new` → `openspec new change`; `.epe/active` points into
  `openspec/changes/`; the gate reads `design.md` (`plan_file`); board, doctor and tdd-check understand the layout;
  archive is `openspec archive` then the harness steps. The forked schema and config are project-owned.
- **Why:** the lab (5+5+5+5 runs): OpenSpec raises the behaviour contract ~3× and the tests ~2× at the same cost; the
  harness keeps what OpenSpec lacks (gate, barrier, memory, roles, product layer); two OpenSpec runs collapsed all
  tests into one red, so Execution and one-red-per-group travel inside OpenSpec's own instruction surface and are
  verified by `tdd-check`. Building our own validate/status/archive (C-07's first draft) would duplicate a known tool.
- **Discarded:** replacing the harness with OpenSpec (no memory, gate, roles, content); two skill sets per engine (the
  trap of two parallel copies); exploration as an OpenSpec DAG artifact (kept as a harness file for now).
- **Cost accepted:** Node.js for the openspec engine; OpenSpec's pace (pinned version, `harness-update` leaves the
  schema alone); five skills with an engine section each.
- **Change:** `changes/C-08-openspec-engine/`.
