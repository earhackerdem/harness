---
id: D13
date: 2026-10-08
status: accepted
---

## D13 — The harness layer inside a project is a vendored dependency: manifest, version, explicit update, forks as a listed state
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez (author) ("procede", after the OpenSpec/BMAD research in `research.md#updates`)
- **Decision:** `make new` and `make adopt` write `.agents/harness-manifest.json` (version, mode, sha256 and source per
  file the harness placed and that equalled the source) and `harness.json → harness_version`. `make harness-update
  SRC=<template>` runs the template's `scripts/harness-sync.py`: content-compares every owned file, overwrites the
  untouched ones, adds new ones, removes retired ones, keeps and lists forks (local edit, upstream unchanged) and
  conflicts (both changed; exit 1 until resolved), preserves the `harness:context` block of `AGENTS.md`, never touches
  memory, changes, product, harness.json, README, code or files adopt skipped. `FORCE=1` overwrites forks with a
  `.harness-bak`. Rule for projects: owned files are not edited in place; improvements go upstream via
  meta-improvements. The template carries `VERSION` and `CHANGELOG.md`.
- **Why:** Saúl wants to keep improving the harness without disturbing products built on it. Splitting `changes/` would
  not do it: the separation is by file ownership, and what was missing was the update path. OpenSpec and BMAD both draw
  the same ownership line and both overwrite or `.bak` local edits; neither keeps a fork as a first-class state nor
  records the update as a reviewable change. A project that forks a hook does it on purpose and should see it listed
  every time.
- **Discarded:** a second `changes/` folder; version-only freshness (OpenSpec documents the failure); git subtree or
  submodule for the layer (IDEs need plain files at fixed paths); running the project's old copy of the updater.
- **Change:** `changes/C-04-harness-update/`.
