# Exploration — C-18-agent-run-validation

Date: 2026-11-01 · Base branch: `main` (e49a53d, 0.4.5) · Explored by: Claude (Opus 5.5) for Saúl Pérez (author).
**Matrix accepted by delegation of Saúl Pérez (author), via `/epe-autopilot`.**

## 1. Input validation
| Check | Result |
|---|---|
| Story with a concrete role | ✅ the person who validates (Saúl, a client's approver) |
| Every AC in Given/When/Then with concrete data | ✅ case ids, file names, the six categories, commands |
| No imposed technical solution | ⚠️ Playwright is named by Saúl; kept as the **project's** runner, never the harness's (AC6) |

## 2. Coverage matrix
| AC | Coverage | Where | Missing |
|---|---|---|---|
| AC1 | 🟡 Partial | `.agents/skills/epe-0-new/templates/development/validation.md`: steps + one `[ ]` box per AC, a `Before you start` line; no setup commands, no ready check, no agent column, no cases table | the `## Setup` block, the cases table, the agent's column |
| AC2 | ❌ New | nothing reads `validation.md`; `scripts/board.py:89` only checks it exists | the gate |
| AC3 | 🟡 Partial | `.agents/skills/epe-3-execute/SKILL.md:74-82`: «try to break it: odd data (emoji, maximum lengths), double submit, back/forward…», a free list with no minimum per criterion and no record per AC | categories per criterion, each a case or a reason, checked |
| AC4 | ❌ New | `epe-3-execute` writes `validation.md` as a deliverable at the end (`SKILL.md:88`), after the code: the expectation can be read off the result | cases written before the code; a check that `Expected` did not drift |
| AC5 | 🟡 Partial | `epe-3-execute:74-82` (agent first, defects fixed or escalated), `epe-5-apply:21` (re-run it), `epe-autopilot:41-44` (real pass, look at screenshots), `epe-4-review:20` (DoD «validation.md?») | setup first, per-case run, `FIXED`/`ESCALATED`, the gate at each hand-over |
| AC6 | 🟡 Partial | `scripts/doctor.sh:12` (python ≥ 3.8 already required); `scripts/*.py` stdlib only; no doc on validation or edge cases; research only in a scratch note | `docs/validation.md`, `memory/research/edge-cases.md` |

Measured on this machine: `/bin/bash` 3.2.57, `/usr/bin/python3` 3.9.6 (the gate is checked against the 3.8 grammar with
`ast.parse(feature_version=(3, 8))`, since no 3.8 interpreter is installed here).

## 3. Alternatives weighed (and why they lost)
- **Gherkin `.feature` files run by playwright-bdd** (github.com/vitalets/playwright-bdd, 2026-11-01): ties every project to Node
  and to one runner; Markdown-with-Gherkin needs @cucumber/gherkin ≥ 19 and it is not verified that playwright-bdd reads it. The
  approver would read Gherkin instead of plain steps. Lost to: a markdown table the gate parses with the stdlib; the script is
  whatever the project runs (`@playwright/test`, `pytest-playwright`, the browser tool's saved steps).
- **A harness-owned Playwright runner** (`make validation-run`): would make the harness depend on Node or on a pip install, and
  would guess each project's setup. Lost to: `## Setup` written by the project (`just up`, `just ramas-ui` in odoo-harness) and a
  `Run:` line the agent executes.
- **Twelve cases per criterion** (the scratch research list): ritual on a criterion that has no permission or no dependency.
  Lost to: six categories, each a case or a one-line reason; extra techniques (hostile string, uniqueness, state transition, CRUD
  round trip) are free rows, suggested, not counted.
- **A YAML/JSON cases file next to `validation.md`**: the approver would not read it, and two files would drift. Lost to: one
  table inside the AC block the human already reads.
- **Checking the human's box**: who ticked it cannot be known from a file. Out of scope; the agent's column is separate.
- **Failing a case first committed with a result already**: would block the legitimate row the agent adds when free exploration
  finds something. Kept as a printed warning; the hard rule is AC4 (an `Expected` changed after it was committed).

## 4. Non-functional constraints
| # | AC | Finding | Light | Condition for the plan |
|---|---|---|---|---|
| 1 | AC6 | bash 3.2 on macOS: markdown tables are fragile in bash | 🟡 | gate in Python, `check.sh` in bash 3.2 (no arrays-of-arrays, no `${x,,}`) |
| 2 | AC6 | python 3.8 minimum, none installed here | 🟡 | no `match`, no `removeprefix`, no builtin generics at runtime; `ast.parse(feature_version=(3,8))` in the check |
| 3 | AC4 | an archived folder is a rename | 🟡 | history read with `git log --follow` |
| 4 | AC2 | the gate proves a result and its artifact exist, not that the case ran | 🟡 | declared in the docs and the story; AC4 anchors the expectation |

## 5. Classification
**Extension**: a template, a new script + recipe, four skills, docs, research. Hook-in points: `epe-3-execute` (cases before the
first task with `STAGE=cases`; Final verification step 2 runs them), `epe-5-apply` step 3, `epe-autopilot` steps 5 and 7,
`epe-4-review` DoD line.

## 6. Blocking questions
None: answered by delegation in `story.md § Notes`.

## 7. Sources consulted
- Repo: the files above; `memory/decisions/` headings (D6, D9 English, D18 — none contradicted); `memory/closed/` (one verdict, VS
  Code input keys, unrelated); `memory/meta-improvements/2026-10-20-from-globalhealth-saul-perez-1-exploratory.md`.
- External, re-verified 2026-11-01 (subagent, primary sources): recorded in `memory/research/edge-cases.md`.
