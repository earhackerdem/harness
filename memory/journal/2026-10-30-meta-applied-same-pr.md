# 2026-10-30 · C-15 meta-improvement applied in the same PR

Saúl Pérez (architect), from odoo-harness, after its PR #26 left the `epe-autopilot` meta-improvement at `accepted`: the verdict
`applied` belongs in the PR that applies the change, and since that is a rule, it goes in as a meta-improvement with a gate.
Claude (Opus 5.5) added `_memory.meta_arrived` (only the «Where it lives» line counts, to avoid false alarms from versions named in
passing), a lead in `problems` (doctor, memory-check) and a list in `harness-sync.py status/update`, plus the rule in AGENTS.md, the
README and its seed, and docs/updating.md. Check 8 wrong → 14/14; on the real case it flags odoo-harness's entry. Version 0.4.4.
