---
date: 2026-10-29
---

# C-13: lint.py checks .js/.mjs; /epe-4-review calibrates its rounds

**Who and intent:** Saúl Pérez (author). After merging odoo-harness PR #13 he asked to verify that the review
calibration proposed there had reached the template. It had not (the proposal was `status: proposed` on the project
side and this skill still said "loop until dry"), so per "Harness first" it came in before the next product story.

**What was done:**
- `lint.py`: `.js/.mjs/.cjs` → `node --check`; without `node` the hook returns 0 (like PyYAML).
- `/epe-4-review` §5: one round of finders + validators; a second only over files with at least one confirmed medium or
  high finding, after the fixes; no third without the person; larger diffs state the plan first. Description, flow
  line, CLAUDE.md hook table, D6 and `memory/research/evaluation.md` updated. Version 0.4.2.

**Verification:** `check.sh`: 2 WRONG before, 6/6 after · C-12 9/9 · C-10 11/11 · `make doctor` clean · no
"loop-until-dry" left outside the journal.

**Debt:** none. `.ts` and ESLint left out on purpose.
