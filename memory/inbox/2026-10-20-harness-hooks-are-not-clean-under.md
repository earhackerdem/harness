---
date: 2026-10-20
status: open
---

Harness hooks are not clean under a project's ruff (GlobalHealth: 84 lint errors in `.claude/hooks/`, `_config.py` not format-canonical). prek only checks the diff, so it blows up on the first `harness-update` that touches a hook. GlobalHealth excluded `.claude/hooks/` in its `.pre-commit-config.yaml`. Options: ship the hooks `ruff format`-canonical (as harness-harvest.py already is) and say in docs/updating.md that projects exclude vendored paths from their linters, or have `make new`/`adopt` add that exclusion

**Why it matters:** the first update after 0.3.0 failed the pre-push in a project with a format gate

**Status:** open
