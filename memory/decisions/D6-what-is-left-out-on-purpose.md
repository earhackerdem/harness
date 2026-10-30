---
id: D6
date: 2026-10-08
status: accepted
---

## D6 — What is left out on purpose
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez
- **Decision:** neither `guard-skill-contenido` nor `guard-worktree-contenido` (course harness) come in, nor `odoo_lint`
  (Odoo harness), nor the course's 20+ `check-*` gates.
- **Why:** `guard-skill-contenido` overlaps with `gate-plan` (two warnings on the first edit) and at the source it is
  measured that it does not see what Bash writes; `guard-worktree-contenido` answers to a specific window topology; the
  `check-*` gates belong to the course content. `lint.py` replaces `odoo_lint` with the generic part (py_compile, json,
  xml, bash -n; node --check since C-13).
