---
date: 2026-12-30
status: applied
---

From Saúl Pérez, in GlobalHealth: correction migrations were written for a product that has not left their machine; a
variable for that. Then a second opinion from another model they asked to follow.

**Why:** the first plan used «released or not» as the criterion and added no gate. The second opinion moved it to «did the
migration run on a database that cannot be deleted», declared, safe when missing, never changed by the agent, with a real
block besides the rule. Saúl Pérez has real data in their local database, so «not launched» alone would have destroyed it.

**Where it lives:** 0.8.0, C-37 (`changes/C-37-etapa-pre-lanzamiento/`, `docs/database-stage.md`).

**Left open:** API compatibility; GlobalHealth's `scripts/test.sh` and `test-local.sh` wipe the volume and need
`blocked_commands` there.
