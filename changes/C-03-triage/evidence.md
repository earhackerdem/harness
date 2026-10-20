# Evidence — C-03-triage

Date: 2026-10-08 · Branch: `main` (no commits; no PR) · Executed by: Claude for Saúl Pérez (author)

## Automated tests
| Command | Result (numbers) | Errors in log | Skipped | Truly-green verdict |
|---|---|---|---|---|
| `skill-nudge.py` × 5 payloads on a freshly generated project | new-work prompt without `.epe/active` → `Skill(triage)` hint · same with `.epe/active` → silent · `review the pull request` with active → `epe-4-review` hint (other rules unaffected) · `/triage …` → silent · a question → silent | 0 | 0 | ✅ |
| `py_compile` skill-nudge, _config · `bash -n` new-project, adopt | ok | 0 | 0 | ✅ |
| `make new FLAVOR=development` → scratchpad | `skill_hints[0] = triage` with `only_without_active` | 0 | 0 | ✅ |
| `make doctor` ×3 | everything checks out; 15 skills linked | 0 | 0 | ✅ |
| `make skills-check` ×3 | 15 skills · 0 errors | 0 | 0 | ✅ |
| `dod-checker` over `triage/SKILL.md` + both story templates (10 boxes) | 10 pass, 0 fail, 0 n/a, 0 unverifiable | 0 | 0 | ✅ |

## Red before green
Not applicable: no `test→impl` ticket (the repo has no test runner; the hook change was verified with payloads).

## Traceability AC → test
| AC | Test(s) | File:line | Status |
|---|---|---|---|
| AC1, AC4 | dod boxes 1-6, 8-10 | `.agents/skills/triage/SKILL.md` | ✅ |
| AC2 | dod box 7; `grep Triage` in both templates (and in the synced content projects) | `templates/*/story.md:4` | ✅ |
| AC3 | nudge payloads 1-5 | `.claude/hooks/skill-nudge.py:30-34` | ✅ |
| AC5 | doctor + skills-check ×3; hints seeded by `make new` and `make adopt` | runs above | ✅ |

## Cross regression
Other `skill_hints` rules unaffected by `only_without_active` (payload 2b). `epe-0-new` still copies the template;
the extra line is prose. Content projects: 15 skills, green.

## Declared debt
- Not exercised on a real request; first use is the test.
- Nudge pattern is a verb list (EN/ES): false negatives accepted.
