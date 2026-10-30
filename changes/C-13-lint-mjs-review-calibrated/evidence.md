# Evidence — C-13-lint-mjs-review-calibrated

## Red before green
`check.sh <hooks of main, 0.4.1>`: **2 WRONG**, exit 1. A broken `.mjs` under `code/` and a broken `.js` under
`scripts/` both passed (the hook had no branch for them). The other 4 cases were already right: valid files pass,
a file outside the gated paths is ignored, and without `node` nothing blocks.

## Green
`check.sh .claude/hooks` on this branch: **6/6 ok**, exit 0 (node v24.16.0, hook run by the system python3 3.9.6).

| AC | Cases | Result |
|---|---|---|
| AC1 | broken `.mjs` under `code/` · broken `.js` under `scripts/` | BLOCK ✅ |
| AC2 | valid `.mjs` under `code/` · valid `.cjs` under `scripts/` | pass ✅ |
| AC3 | broken `.mjs` with a `PATH` that has python3 and bash but no node | pass (silent) ✅ |
| AC4 | broken `.mjs` under `docs/` (outside `code` and the agentic layer) | pass (ignored) ✅ |
| AC5 | `grep -rn 'loop-until-dry\|until a dry round\|until one comes out dry'` over the skill, CLAUDE.md and `memory/research/evaluation.md` | nothing left; §5 of the skill prescribes one round, a second only over files with confirmed medium/high findings, no third without the person ✅ |

Other checks:
- `changes/C-12-lint-project-python/check.sh .claude/hooks`: 9/9 ok (the Python branch did not change).
- `changes/C-10-worktree-gate/check.sh .claude/hooks`: 11/11 ok.
- `python3 -m py_compile .claude/hooks/lint.py` under 3.9.6: ok.
- `make doctor`: everything checks out.
- **The real case.** In odoo-harness, `scripts/captura/*.mjs` and `changes/_archive/panel-ramas/pase/pase.mjs` were
  written with no hook watching them; PR #13's second review round (one extra round only over the files with confirmed
  medium/high findings) found 2 more medium findings and cost one round instead of two.

## Debt
None new. Not done on purpose: `node --check` on `.ts` (needs a transpiler) and ESLint (a project linter, not a hook).
