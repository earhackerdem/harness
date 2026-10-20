# Evidence — C-01-product-layer

Date: 2026-10-08 · Branch: `main` (repo has no commits yet; Saúl decides the first commit) · PR: none (local repo, no remote by Saúl's rule)

## Automatic checks
| Command | Result | Errors | Skipped | Verdict |
|---|---|---|---|---|
| `make doctor` | everything checks out (14 skills linked, 11 hooks registered, memory complete) | 0 | 0 | truly green |
| `make skills-check` | 14 skills checked · 0 errors (after fixing the checker: `make x` now only counts inside code spans; it flagged "make you"/"make them" in prose) | 0 | 0 | truly green |
| `python3 -m py_compile` hooks + scripts; `bash -n` scripts | all compile | 0 | 0 | truly green |
| `dod-checker` agent over 12 boxes (skills, templates, epe-1-explore, story template, AGENTS.md) | 11 PASS, 0 FAIL, 1 cannot verify (frontmatter of 2 skills not in its list; checked by `skills-check`) | 0 | 0 | truly green |

## Traceability AC → test
| AC | Test | Where | Status |
|---|---|---|---|
| AC1 | template has the six sections + next step; `make product-init` creates `product/README.md` | `product-brief/template.md`, smoke run | ✅ |
| AC2 | FR-/NFR- tables, MoSCoW, epics, traceability; `make epe-new SLUG=C-99-smoke STORY=product/us-01.md` copied the story with the origin comment | `product-prd/template.md`, smoke run | ✅ |
| AC3 | step 1 blocking team question, "an existing stack wins", ISO 25010 + operational list, stimulus→response→measure, ADR instruction | `product-tech-brief/SKILL.md` (dod-checker boxes 5-7) | ✅ |
| AC4 | markers, exclusion list, "smaller or equal, never larger", shows before writing, one bounded change; `make adopt` on a fake repo with its own `AGENTS.md` + `Makefile`: block appended, `harness.mk` created, nothing replaced, `make -f harness.mk doctor` green | `codebase-context/SKILL.md`, `scripts/adopt.sh` smoke | ✅ |
| AC5 | `epe-1-explore` Phase 0 step 4 and Phase 3 read `product/`; `Origin:` in both story templates; ladder + section + markers in `AGENTS.md`; gate-plan silent on `product/brief.md` with `code=["src/"]` and still blocks `src/app.py` | dod-checker boxes 9-11, hook payload tests | ✅ |

## Cross regression
- Content projects re-synced (agentic layer only): `make doctor` green in both, 14 skills linked, `harness:context` markers present, their Spanish memory untouched.
- `grep` for Spanish identifiers outside the historical record: 0.

## Declared debt
- Skills not exercised in a real interview yet; `make adopt` not tried on a real monorepo.
- No PR: the repo has no commits and no remote by decision.
