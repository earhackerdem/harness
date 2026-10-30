---
date: 2026-10-29
status: applied
---

From odoo-harness (Saúl Pérez): `lint.py` should see `.mjs/.js`, and `/epe-4-review` should cap its rounds by the diff

**Why:** the Odoo harness put Playwright scripts (`scripts/captura/*.mjs`) in its tooling and no hook checked them; and
its PR #12 review ran 3 rounds, 14 subagents, ~2.0 M tokens, ~2.5 h without a dry round, which Saúl Pérez flagged as
too much. The proposal (odoo-harness `memory/meta-improvements/2026-10-29-lint-mjs-y-revision-calibrada.md`) asked for
`node --check` in the hook and an explicit cap: one round, a second only over files with confirmed medium/high
findings, never more than two without the person. PR #13 there ran exactly that and the second round still found 2
medium findings, so the cap keeps the value and drops the cost.

**Where it lives:** 0.4.2, `changes/C-13-lint-mjs-review-calibrated/`, `.claude/hooks/lint.py`,
`.agents/skills/epe-4-review/SKILL.md` §5, CLAUDE.md hook table, D6.
