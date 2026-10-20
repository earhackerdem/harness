# Evidence — C-07-lab-fixes

Date: 2026-10-09 · Branch: `main` (no commits) · Executed by: Claude for Saúl Pérez (author)

## Automated tests
| Check | Result | Verdict |
|---|---|---|
| `guard-git-add` matrix, dirty snapshot (14 cases) | pass: `commit -m "feat(add-authors…)"`, `commit -F`, heredoc mentioning a broad add, `-C /tmp/other` broad add, `cd /tmp/other &&` broad add, `add -p`, selective add · block (exit 2): `add -A`, `add .`, `add --all`, `commit -a -m`, `commit -am`, `commit --all`, broad add after `cd` back into the repo | ✅ 14/14 |
| `guard-commands` role rule (12 cases, fake repo with `code`/`tests`) | deny: implementer heredoc into `src/`, tester `tee` into `tests/`, implementer `sed -i` (with `''` and with `-e`), implementer `cp` into `tests/` · pass: implementer `echo`/unittest, redirect to `/tmp`, `sed -n` read, no role heredoc into `src/` · warn in autonomous | ✅ 12/12 (one regex fix on the way: `sed -i ''`) |
| base rule regression | `git push origin main` still blocked | ✅ |
| `tdd-check` groups (fake repo) | tasks with 2 `test→impl` and 1 red → exit 1 naming both numbers · 2 reds → exit 0 with "2 red commit(s) for 2 group(s)" · tasks without tags → unchanged | ✅ |
| `gate-plan` `plan_file` | `plan_file: design.md` with `Status: APPROVED` → edit allowed · default without `plan.md` → blocked | ✅ |
| `skills-check` foreign/shadow (generated copy) | foreign `openspec-propose` real folder → `ℹ foreign skills …`, 0 errors · real folder shadowing `epe-memory` → error | ✅ |
| `project.mk`, generator excludes | `make hello` from `project.mk` runs and shows in `make help` · generated project has no `VERSION` nor `CHANGELOG.md` | ✅ |
| `make doctor` + `make skills-check` ×3 | green, 15 skills · 0 errors | ✅ |

## Red before green
Not applicable (payload and fake-repo checks run by the orchestrator; declared).

## Traceability AC → test
AC1 → guard-git-add matrix · AC2 → role rule matrix + agents text · AC3 → tdd-check groups · AC4 → gate-plan plan_file · AC5 → skills-check, project.mk, excludes · AC6 → checks ×3.

## Cross regression
The old `guard-git-add` blocked the first attempt to write its own replacement (heredoc with the literal patterns); the new one was written with the Write tool and then passed the matrix. The old hook's live false positives in this session: 4.

## Declared debt
- The role write rule parses shell text: unforeseen write forms (`python -c "open(...).write"`, `dd`, `install`) pass; the git check (`tdd-check`) remains the backstop.
- OpenSpec engine and the tasks-template injection are not here (inbox).
