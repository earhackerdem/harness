---
date: 2026-10-30
status: applied
---

From odoo-harness (Saúl Pérez): the verdict `applied` goes in the same PR that applies the change, and a gate says when one arrived

**Why:** odoo-harness PR #26 brought `/epe-autopilot` (C-14) and left its local meta-improvement at `accepted`; the agent proposed
flipping it afterwards. Saúl Pérez: «idealmente hay que marcar como applied en el mismo PR que aplica el cambio… si esto es
metamejora también ejecútala». The template already did it in each C-NN PR; projects had neither the rule nor a pointer.

**Where it lives:** 0.4.4, C-15 (`changes/C-15-meta-applied-same-pr/`), `.claude/hooks/_memory.py` (`meta_arrived`, lead in
`problems`), `scripts/harness-sync.py` (list on status/update), AGENTS.md, the meta-improvements README and its seed, docs/updating.md.
This entry is written `applied` in its own PR, by the rule it adds.
