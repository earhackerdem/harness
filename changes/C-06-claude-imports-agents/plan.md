# Plan — C-06-claude-imports-agents

Status: APPROVED
Date: 2026-10-08 · Approved by: Saúl Pérez (author) on 2026-10-08 ("ok sigamos tu recomendación")

## Goal
`AGENTS.md` is loaded by Claude Code through an import, in the template, in generated projects and in adopted ones.

## Scope / Out of scope
- In: `CLAUDE.md` head, `adopt.sh` blocks, `docs/ides.md` row, D15, sync.
- Out: `.claude/rules/`; the symlink variant.

## Design
`@AGENTS.md` as the first line of `CLAUDE.md`. Adopt: the appended `AGENTS.md` block ends with `@docs/harness/AGENTS.md`; the appended `CLAUDE.md` block starts with `@AGENTS.md`. Chain: CLAUDE.md → AGENTS.md → docs/harness/AGENTS.md.

## Tickets
| ID | Type | Description | AC | Execution |
|---|---|---|---|---|
| T-01 | configuration | CLAUDE.md, adopt.sh, docs/ides.md, D15 | AC1, AC2 | single |
| T-02 | configuration | adopt smoke on a repo with own AGENTS.md/CLAUDE.md; sync; checks ×3 | AC2, AC3 | single |

## Test plan
| AC | Test |
|---|---|
| AC1 | `head -3 CLAUDE.md` in the three repos shows `@AGENTS.md` |
| AC2 | `make adopt` on a scratch repo with own `AGENTS.md` and `CLAUDE.md`: grep the two imports in the appended blocks |
| AC3 | doctor + skills-check ×3 |

## Gate that closes the work
The tests above.
