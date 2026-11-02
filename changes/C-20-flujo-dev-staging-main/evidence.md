# Evidence — C-20-flujo-dev-staging-main

Gate: `bash changes/C-20-flujo-dev-staging-main/check.sh .` on `/bin/bash` 3.2.57, python 3.9.6, macOS (2026-11-02).
Temporary repos with a local bare `origin` and a fake `gh`: no network, nothing real touched.

## Red → green
| Commit | What | Result |
|---|---|---|
| 1b8de10 `test(C-20)` | validation cases, all `pending` | `make validation-check STAGE=cases` → 43 cases over 8 criteria |
| 8665ee9 `test(C-20)` | the check, red on 0.4.7 | **88 WRONG / 24 ok** (the ok ones are negatives that pass vacuously without the script: «no PR opened», «passes») |
| a later `test(C-20)` | the check's own fixes: hooks imported without stdin (`check-journal` ran `main()` at import and waited), a dirty file that does not break `harness.json`, a two-line ✗, the zombie regression | — |
| 52af3d9 `improve(C-20)` | `_config`, `branch-flow.py`, make, check-prs, helpers | 98 ok, the rest docs |
| this PR | skills, doc, research, citers, version | **113 ok / 0 WRONG** |

## Per criterion
| AC | Check lines | Status |
|---|---|---|
| AC1 | 18: no flow → `main` and exit 2 ×4, `--flow-only`, `make flow` on the mother; fixture `20.0` / `main`; five broken configs named; guard still blocks | ✅ |
| AC2 | 12: four pushes blocked (incl. `refs/heads/stage`), four pass (incl. `feat/stage`, `2000`), autonomous warns, `orchestrate.sh deny`, `_config.load` | ✅ |
| AC3 | 16: pending validation, green with body, failing check, wrong SHA, dirty, existing PR, dry run, `checks` absent / `[]`, nothing to promote, squash drift refused | ✅ |
| AC4 | 9: no / blank `ACCEPTED_BY`, release body, hostile name literal, no fragment, hotfix not back-merged | ✅ |
| AC5 | 14: hotfix branch (SHA, no upstream, current, base), existing / bad slug / dirty, drift 1+1, backmerge with one open, two opened, clean, nothing to do, squash | ✅ |
| AC6 | 9: ✗ change on main, ✗ hotfix on dev, promotions named, moved head, behind vs base, no false ✗, no Tested SHA, no flow as today, no `gh` | ✅ |
| AC7 | 15: worktree base, tdd-check since, check-journal entries, worktrees + session-guard zombie, no-flow zombie and since, skills and brief, install-hooks, promote skill, autopilot «never» | ✅ |
| AC8 | 12: doc, research sources, stdlib + 3.8 grammar, bash 3.2, AGENTS.md, skills README, epe-cycle, `_config`, 0.4.9, fragment, meta, Makefile | ✅ |

The real pass, in the mother (no `branch_flow`): `base` → `main`, `base --ref` → `origin/main`, `make flow` → exit 2 saying so,
`make check-prs` → «nothing to flag» against GitHub, `worktrees.py` → base `origin/main`, nothing marked as zombie
(`validation/check.txt`, end).

Other checks: C-10 (`.claude/hooks`), C-11, C-14 … C-18 `check.sh .`, C-12 and C-13 `check.sh .claude/hooks`: 0 WRONG each;
`scripts/doctor.sh` «everything checks out»; `skills-check.py` 19 skills, 0 errors; `make validation-check` ready (43 PASS).

## Found on the way
- **`worktrees.py` and `session-guard.py` never marked a zombie.** Both asked for «commits of the branch not in base > 0» AND
  «the branch is an ancestor of base», which cannot hold together; a branch merged with a merge commit stayed «unmerged branch»
  (reproduced in the check before the fix, on `main` without a flow). Now: an ancestor of base whose tip is not on base's
  first-parent line (a fresh branch's tip is; a fast-forward or a squash stays LIVE: when in doubt, LIVE).
- `check-journal.py` ran `main()` at import time; it now has the `__main__` guard, so its helpers can be imported (the check does).

## Declared
- The promotion gate runs the project's `checks` in the person's checkout at the tested SHA, not in a fresh worktree (that one
  would lack `.env`, venvs, Docker); it proves they passed there.
- Acceptance in staging is a name passed explicitly; nothing proves the person looked. The tested SHA in the body and
  `check-prs` make a moved head visible, not impossible to merge; server-side protection is the remote's (doc § adoption).
- Linux and WSL were not run here; the script uses git and python's stdlib only, and the check needs no GNU tools.
- Shell writes: one `python3` replace in `validation.md` during the cases (Expected cells given an exact datum) instead of Edit.
  Every other repo file went through Edit/Write.
