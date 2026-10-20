# Exploration — C-03-triage

Date: 2026-10-08 · Base branch: `main` (no commits) · Explored by: Claude for Saúl Pérez (author)

## 1. Input validation
All five criteria have an observable Then. AC3 names the hook on purpose (the deterministic part is the requirement).

## 2. Coverage per criterion
| AC | What exists today | Verdict |
|---|---|---|
| AC1 | The ladder exists as a table in `AGENTS.md:36-43` and `docs/epe-cycle.md § Calibrate`; `product-brief/SKILL.md` carries the BMAD PRD rule; no skill applies the ladder to a request. | 🟡 Partial: the rules exist, the procedure does not |
| AC2 | `templates/*/story.md` have `**Origin:**` (C-01); no `Triage:` line. | ❌ New (one line × 2 templates) |
| AC3 | `skill-nudge.py` fires on `harness.json → skill_hints` patterns once per session; no notion of "active change". `gate-plan.py` already reads `.epe/active`. | 🟡 Partial: add a per-rule condition |
| AC4 | Nothing; a rule in the skill. | ❌ New |
| AC5 | `skills-check`, `doctor`, generator and adopt hint lists exist (`new-project.sh:21-28`, `adopt.sh`). | ✅ Exists; add one hint |

## 3. Looked useful and was not
- Two skills (Saúl's first framing): same input read twice, possible contradiction; the PRD question is one rung.
- A hook that blocks work without triage: it would fire on every answer to a question; triage is a hint, the gate stays `gate-plan`.

## 4. Non-functional constraints
No NFR budget. Hook stays exit 0 on error; the skill must be cheap (one message, no files) or it becomes the ritual it tries to prevent.

## 5. Classification
**Extension**. No blocking questions.
