---
date: 2026-10-08
status: done
---

The harness layer inside a project as a **vendored dependency**: `harness.json → harness_version`, a manifest of harness-owned files with hashes, `make harness-update SRC=<template>` that replaces owned files, skips locally modified ones (listed as forked), never touches seeded files (harness.json, AGENTS.md context block, memory/, changes/, README, profile.env); each upgrade is one small change folder in the product with `doctor` as evidence; AGENTS.md rule: improvements go upstream via meta-improvements, never edited in place. Asked by Saúl: "update the harness without affecting the product". Subsumes the polyrepo `make sync` row

**Why it matters:** without it every harness improvement either dies in the template or gets hand-merged into N projects

**Status:** ✅ done: D13, C-04 (`make harness-status` / `harness-update`, manifest, VERSION, CHANGELOG, docs/updating.md)
