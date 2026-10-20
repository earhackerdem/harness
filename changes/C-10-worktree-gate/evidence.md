# Evidence — C-10-worktree-gate

## Red before green
`check.sh` against the hooks of `main` (0.3.2): 5 WRONG.
- Cases 2, 3, 4 and 7: code in the secondary worktree passed without a plan, or with a DRAFT plan.
- Case 11: `lint.py` stayed silent on a broken file.
- Exit 1.

## Green
`check.sh .claude/hooks` on this branch: 11/11 ok, exit 0.

| AC | Cases | Result |
|---|---|---|
| AC1 | 2 (session in main), 3 (session in the worktree), 4 (new folder) | BLOCK ✅ |
| AC2 | 7 DRAFT → BLOCK, 8 APPROVED → pass, 9 main still blocked, 10 main's active + worktree's plan → pass | ✅ |
| AC3 | 1 main blocked, 5 docs pass, 6 outside pass | ✅ |
| AC4 | 11 lint reports | ✅ |

Other checks:
- `make doctor`: clean.
- `make skills-check`: 16 skills, 0 errors.
- `guard-tests.py` with an implementer payload on `backend/tests/` of GlobalHealth: still BLOCKED.
- `py_compile` with the system Python 3.9: ok.

## Debt
None new. `harness.json` per worktree stays out on purpose: a branch that changes the config is read from the
main worktree until it merges.
