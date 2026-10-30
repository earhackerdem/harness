- 2026-10-29 · 0.4.1 · **`lint.py` compiles with the project's Python** (C-12, from GlobalHealth; Saúl Pérez chose to
  fix it before the next story). The hook compiled with the interpreter that ran it, the system `python3` (3.9 on
  macOS). Every edit of a file with PEP 758 syntax (`except A, B:`, which `ruff format` writes under 3.14) was
  reported as broken. Now it uses `harness.json → python` if set, else the nearest `.venv` between the file and the
  project root, else the old behaviour. Reproducible check in `changes/C-12-lint-project-python/check.sh`: 4 wrong
  before, 9/9 after.
