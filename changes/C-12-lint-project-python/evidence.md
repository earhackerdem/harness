# Evidence — C-12-lint-project-python

## Red before green
`check.sh .claude/hooks` against the hooks of `main` (0.4.0), with `PY_NEW` = a Python 3.14 and the hook run by the
system `python3` 3.9.6: **4 WRONG**, exit 1. The root `.venv`, the nested `.venv` and both forms of the `python` key
still blocked a valid PEP 758 file. The other 5 cases were already right: without a project interpreter, a real
syntax error, and the fallback.

## Green
`check.sh .claude/hooks` on this branch: **9/9 ok**, exit 0.

| AC | Cases | Result |
|---|---|---|
| AC1 | root `.venv` · `.venv` between the file and the root | pass ✅ |
| AC2 | real syntax error with the `.venv` | BLOCK ✅ |
| AC3 | `python` absolute · relative to the root | pass ✅ |
| AC4 | no project interpreter: 3.14-only syntax BLOCK, valid old syntax pass (as before) | ✅ |
| AC5 | `python` key that does not exist: falls back, a valid file passes | ✅ |

Other checks:
- `changes/C-10-worktree-gate/check.sh .claude/hooks`: 11/11 ok (lint in a secondary worktree still reports).
- `python3 -m py_compile .claude/hooks/lint.py` under the system 3.9.6: ok (the hook itself still runs there).
- `make doctor`: everything checks out.
- **The real case.** On GlobalHealth `backend/app/api/routes/profile.py` (PEP 758 at `:224`), with the project's
  cwd, the 0.4.0 hook exits 2 and this hook exits 0. It used the repo's `.venv/bin/python` (3.14.7).

## Debt
None new. Not done on purpose: `uv run python` as a fallback. It can sync or download an environment inside a hook,
which is slow and has side effects. A project without a `.venv` sets `harness.json → python`.
