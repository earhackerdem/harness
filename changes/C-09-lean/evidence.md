# Evidence — C-09-lean

Date: 2026-10-10 · Executed by: Claude for Saúl Pérez (author)

| Check | Result | Verdict |
|---|---|---|
| Skill text (AC1–AC3) | `epe-2-plan`: roles threshold (3+ criteria or 2+ files; `roles: auto/always/never`); `epe-1-explore`: headings-only Phase 0, greenfield shortcut; `epe-3-execute`: read once | ✅ |
| `make skills-check` ×3 · `make doctor` ×3 | green | ✅ |
| Runner, `harness-lean` ×5 (AC4) | cost $4.4 (3.6–5.4) vs $8.5 before vs $2.6 bare → **1.7× bare**; turns 62 vs 104; compliant 5/5 by intent, 4/5 by the strict label rule (one `feat:` scaffold before the first `test:`); `tdd-check` ✓ 5/5 | ✅ |
| Runner, `openspec-engine` ×5 (C-08 measured) | cost $4.5; compliant 5/5; contract 29 scenarios; tests 31; `validate --all --strict` 5/5; 8 min median | ✅ |

## Declared debt
- The scaffold-label case: suggest `chore:` for non-behaviour tickets in the execute skill (one line; not done here).
- Variance of test counts under `roles: auto` (17–89).
