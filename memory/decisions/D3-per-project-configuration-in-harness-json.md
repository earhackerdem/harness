---
id: D3
date: 2026-10-08
status: accepted
---

## D3 — Per-project configuration in `harness.json`, generic hooks
- **Status:** Accepted · 2026-10-08 · decided by: Saúl Pérez
- **Decision:** the hooks carry no domain paths or commands: they read `harness.json` (`code`, `exempt`,
  `protected_branches`, `blocked_commands`, `skill_hints`, `changes_dir`, `flavor`). JSON rather than TOML because Python
  3.9 (the system one on macOS) does not ship `tomllib`.
- **Why:** in the Odoo harness `gate-plan` looked for `sh_repos/`, `guard-arquitecto` blocked `just compile-*` recipes and
  `skill_nudge` carried the Odoo map; in the course harness `guard-skill-contenido` carried the course's folder. Each one goes
  silent when the tree is restructured. A downloadable harness cannot depend on that.
