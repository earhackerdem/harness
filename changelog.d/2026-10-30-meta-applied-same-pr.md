- 2026-10-30 · 0.4.4 · **A meta-improvement is marked `applied` in the same PR that applies it** (asked by Saúl Pérez in
  odoo-harness, whose harness-update PR left one at `accepted`): `make harness-update` / `harness-status` list the local entries the
  update applies (their «Where it lives» line cites the version or a C-NN it installs) under «mark them `applied` in this same PR»,
  and `make doctor` / `make memory-check` flag one left behind (`_memory.meta_arrived`). Only that line counts, so a version mentioned
  in passing is not a false alarm. The rule is in AGENTS.md § Meta-improvement, the meta-improvements README (and its seed) and
  docs/updating.md. Check: `changes/C-15-meta-applied-same-pr/check.sh` (8 wrong on 0.4.3, 14/14 after).
