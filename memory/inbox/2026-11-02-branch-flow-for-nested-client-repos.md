---
date: 2026-11-02
status: open
---

`branch_flow` (C-20) describes ONE repo's branches, but odoo-harness keeps its three-branch repos nested and gitignored under
one folder per client, with no `harness.json` or `scripts/` of their own and a different dev name per client (`19.0`, `20.0`;
some with no `stage`). Option: `branch-flow.py --repo <path>` reading the stages from the parent's `harness.json` (a
`branch_flows: {"<folder>": {...}}` map), or a per-client `harness.json`

**Why it matters:** the project that motivated C-20 (Saúl Pérez, 2026-11-02) cannot use the recipes on its client repos as they
are; found by C-20's review (house-style finder, reproduced in one of them: `base --flow-only` exit 1).
