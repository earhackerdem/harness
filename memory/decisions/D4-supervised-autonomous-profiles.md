---
id: D4
date: 2026-10-08
status: accepted
---

## D4 — `supervised` / `autonomous` profiles
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez
- **Decision:** `PROFILE=supervised` blocks, `PROFILE=autonomous` warns, no profile means supervised. The names
  describe the session's mode, not the person or their level.
- **Why:** the Odoo harness uses `arquitecto/desarrollador` (a type of person; Saúl rejected `junior/senior` on
  2026-10-02 because «hasta dónde llega cada dev es tema humano» — "how far each dev goes is a human matter"). For a
  generic harness, the type of person changes per project; the mode does not. A project may rename them in its
  `AGENTS.md`, but the hooks only distinguish two values.
- **Amended by C-35** (2026-12-21, Saúl Pérez: «resuelve todos los puntos encontrados», plan approved): the profile is
  read once per session (SessionStart snapshot) and frozen for it, so an agent writing `profile.env` mid-session changes
  nothing until the next session a person starts. Still two values; supervised still blocks.
- **Amended by C-36** (2026-12-30, Saúl Pérez): the mock gate is the exception to «autonomous warns»: in a project with
  `harness.json → mock` it blocks in both profiles. The person can skip it for one change by writing «sin mock».
- **Amended by C-37** (2026-12-30, Saúl Pérez): with `harness.json → database` in `persistent`, rewriting a published
  migration and destructive database commands block in both profiles too.
- **Amended by C-39** (2026-12-31, Saúl Pérez): a process kill nobody identified (`pkill`, `killall`, a `kill` fed by
  a listing) blocks in both profiles.
