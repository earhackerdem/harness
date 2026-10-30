- 2026-10-29 · 0.4.2 · **`lint.py` runs `node --check` on `.js/.mjs/.cjs`, and `/epe-4-review` calibrates its rounds
  by the diff** (C-13, from odoo-harness; Saúl Pérez asked to bring it in before the next story). JavaScript tooling
  under `code` or the agentic layer was invisible to the edit hook; now a syntax error blocks like a broken `.py`, and
  without `node` the hook stays silent. The review skill drops "loop until dry": one round of finders + validators,
  a second only over the files with confirmed medium or high findings after the fixes, never a third without the
  person (measured: a 730-line PR cost 3 rounds and ~2.5 h; the calibrated second round on the next PR found 2 more
  medium findings). Check in `changes/C-13-lint-mjs-review-calibrated/check.sh`: 2 wrong before, 6/6 after.
