---
date: 2026-10-20
status: done
---

`lint.py` compiles with the system `python3` (3.9 on macOS), so it flags as a syntax error the unparenthesized `except A, B:` (PEP 758) that `ruff format` writes under Python 3.14 (seen in GlobalHealth: `profile.py`, `deps.py`). Option: use the project's interpreter when there is one (`.venv/bin/python`, `uv run python`) or a `harness.json → python` key

**Why it matters:** a false positive on every edit teaches people to ignore the hook

**Status:** done

**Closure:** C-12 (`changes/C-12-lint-project-python/`), 0.4.1: `harness.json → python`, else the nearest `.venv`.
