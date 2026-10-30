## C-12: `lint.py` compiles Python with the project's interpreter

**Origin:** GlobalHealth, 2026-10-29. While implementing `perfil-trabajo`, every edit of `backend/app/api/routes/profile.py`
got a false «py_compile FAILED». The hook runs `sys.executable` (the system `python3`, 3.9.6 on macOS); the project
requires 3.14 (`backend/pyproject.toml`) and uses PEP 758 (`except A, B:`, written by `ruff format`). Already in this
repo's inbox since 2026-10-20 (`memory/inbox/2026-10-20-lint-py-compiles-with-the-system.md`). Saúl Pérez (author)
chose to fix it before the next product story («Sí, antes de Android», per AGENTS.md "Harness first").

**Triage:** change, bounded: `.claude/hooks/lint.py` and a reproducible check.

### Story
As the author of a project on this harness, I want `lint.py` to compile Python with the same interpreter the project
runs, so that a syntax the project's Python accepts is never reported as broken, and a real syntax error still is.

### Acceptance criteria
**AC1 — The project's venv wins.** Given a project with a `.venv/bin/python` (3.14) at its root or in a folder between
the edited file and the root, When a file with `except A, B:` is written, Then `lint.py` passes.
**AC2 — Real errors still block.** Given the same project, When a file with a real syntax error is written, Then
`lint.py` reports it (exit 2).
**AC3 — An explicit interpreter wins over the venv.** Given `harness.json → python` with a path (relative to the
project root or absolute), Then that interpreter compiles the file.
**AC4 — Nothing changes without a project interpreter.** Given no venv and no `python` key, Then the hook compiles
with the interpreter that runs it, as before: a 3.14-only file is reported under 3.9, and a valid 3.9 file passes.
**AC5 — A bad `python` key does not break the hook.** Given `harness.json → python` pointing at a file that does not
exist, Then the hook falls back to the venv or the running interpreter instead of failing.
