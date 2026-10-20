# Plan — C-03-triage

Status: APPROVED
Date: 2026-10-08 · Approved by: Saúl Pérez (author) on 2026-10-08 ("procede" to the proposal: one skill, decision written in the story, nudge only without an active change)

## Goal
`/triage` exists, is cheap, writes its verdict into the story, and is suggested exactly when the ladder tends to be skipped.

## Scope / Out of scope
- In: skill `triage` (+ symlink), `Triage:` line in both story templates, `skill-nudge.py` condition `only_without_active`, hint in `harness.json`, `new-project.sh`, `adopt.sh`; AGENTS.md (ladder → `/triage`, skills table, repo map), docs/epe-cycle.md, README, skills README, epe-0-new (copies the Triage line); D12; sync to the content projects.
- Out: a blocking gate; triage of inbox items (different meaning of the word, already covered by `inbox.md`).

## Design
Skill = the ladder as a procedure with explicit signals per rung and a fixed 4-line output. Hook: a `skill_hints` rule may carry `"only_without_active": true`; the hook skips it when `.epe/active` exists. Discarded: a separate hook (one more process for one condition).

## Interface contract
`skill_hints[]: {skill, pattern, only_without_active?: bool}`. Skill output exactly: `Triage:` · `Next:` · `Execution hint:` · `Open questions:`.

## Files to touch and citer inventory
| File | What changes | Anchor | Who cites it |
|---|---|---|---|
| `.agents/skills/triage/SKILL.md` | new | — | AGENTS.md, README, skills README, docs/epe-cycle.md |
| `.claude/hooks/skill-nudge.py` | `only_without_active` | `for rule in` | `_config.py` docstring (skill_hints) |
| `templates/{development,content}/story.md` | `**Triage:**` line | `**Origin:**` | epe-0-new SKILL |
| `harness.json`, `scripts/new-project.sh`, `scripts/adopt.sh` | hint | `skill_hints` | — |
| `AGENTS.md`, `docs/epe-cycle.md`, `README.md`, `.agents/skills/README.md`, `.agents/skills/epe-0-new/SKILL.md` | one line / row each | § Calibrate, tables | — |
| `memory/decisions.md` | D12 | after D11 | — |

## Tickets
| ID | Type | Description | AC | Execution |
|---|---|---|---|---|
| T-01 | development | skill-nudge condition + payload tests | AC3 | single (hook, 2 payloads; no test runner in this repo) |
| T-02 | configuration | skill, templates, hints | AC1, AC2, AC4 | single |
| T-03 | docs | AGENTS, docs, README, skills README, epe-0-new, D12 | all | single |
| T-04 | configuration | skills-link, checks ×3, sync | AC5 | single |

## Test plan
| AC | Test | Manual |
|---|---|---|
| AC1, AC4 | dod-checker over the skill text | read it |
| AC2 | grep `**Triage:**` in both templates | — |
| AC3 | 3 payloads: new-work prompt without `.epe/active` → hint; with `.epe/active` → silent for triage; `/command` → silent | — |
| AC5 | doctor + skills-check ×3 | — |

## Risks and regressions
`skill-nudge` runs on every prompt: the new branch must be inside the per-rule try/except. The template repo has `.epe/active` set, so the nudge test uses a scratchpad cwd.

## Gate that closes the work
doctor + skills-check green ×3; the three payloads.

## Delivery phases
1. Hook. 2. Skill + templates + hints. 3. Docs + D12. 4. Link, verify, sync.
