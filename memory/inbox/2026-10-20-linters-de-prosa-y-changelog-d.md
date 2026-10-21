---
date: 2026-10-20
status: open
---

Projects with a prose linter (typos) or ruff in their pre-push trip on what 0.4.0 adds: GlobalHealth's `typos`
flagged Spanish words in `changelog.d/_legacy.md` (it already excluded `memory/` and `CHANGELOG.md`, not the new
folder), and its ruff reformatted the vendored `scripts/*.py` (it already excluded `.claude/hooks/`). Option:
docs/updating.md says which paths a project's linters should exclude (vendored layer, memory, changelog.d), or
`make adopt`/`make new` writes the exclusions when it finds `_typos.toml` or a ruff config

**Why it matters:** every harness-update that touches a new path fails the first push in a project with format
gates; it joins the open item "Harness hooks are not clean under a project's ruff" (2026-10-20)
