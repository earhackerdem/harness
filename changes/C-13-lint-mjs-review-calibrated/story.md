## C-13: `lint.py` checks `.js/.mjs` with `node --check`, and `/epe-4-review` calibrates its rounds by the diff

**Origin:** odoo-harness (DIC Consultores), 2026-10-29, `memory/meta-improvements/2026-10-29-lint-mjs-y-revision-calibrada.md`
(status: proposed). Two things seen in the adversarial review of its PR #12 and confirmed in PR #13:
- the tooling layer gained `scripts/captura/*.mjs` and no hook saw them: a syntax error would only show when running the
  recipe; the project covered it meanwhile with `just captura-check`;
- the review of a 730-line PR took 3 rounds, 14 subagents, ~2.0 M tokens and ~2.5 h without a dry round, and Saúl Pérez
  (architect) flagged the cost. PR #13 then ran one round plus a second only over the files with confirmed medium/high
  findings: the second round found 2 more medium ones and nothing in the untouched files.
Saúl Pérez asked on 2026-10-29 to check whether the template already had it ("verifica que ya contemos con eso"): it did
not, so it goes in before the next product story (AGENTS.md "Harness first").

**Triage:** change, bounded: `.claude/hooks/lint.py`, `.agents/skills/epe-4-review/SKILL.md`, their citers, a check.

### Story
As the author of a project on this harness, I want the edit hook to catch a broken `.mjs`/`.js` the way it catches a
broken `.py` or `.sh`, and the adversarial review to stop at one round unless confirmed medium/high findings justify a
second, so that tooling written in JavaScript is covered and a review costs what the diff deserves.

### Acceptance criteria
**AC1 — A broken `.mjs` or `.js` blocks.** Given a file under `code` or the agentic layer (`scripts/`), When a `.mjs`
(or `.js`, `.cjs`) with a syntax error is written, Then `lint.py` exits 2 with `node --check`'s message.
**AC2 — A valid one passes.** Given the same paths, When a valid `.mjs` is written, Then `lint.py` exits 0.
**AC3 — Silent without node.** Given a machine with no `node` in `PATH`, When a broken `.mjs` is written, Then
`lint.py` exits 0 (like PyYAML: the hook never breaks the flow for a missing tool).
**AC4 — Outside the gated paths nothing changes.** Given a `.mjs` outside `code` and the agentic layer, Then it is
ignored as before.
**AC5 — Rounds calibrated.** Given a diff under ~1000 lines, Then the skill prescribes one round of finders +
validators, a second only over files with at least one confirmed medium/high finding after the fixes, and no third
without the person; the descriptions and flow line of the skill and of the hook table say so (no "loop-until-dry"
left in the skill, CLAUDE.md or `memory/research/evaluation.md`).
