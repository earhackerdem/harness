# Plan — C-05-board

Status: APPROVED
Date: 2026-10-08 · Approved by: Saúl Pérez (author) on 2026-10-08 ("procede" to tier 1 of the GUI proposal)

## Goal
`make board` turns `changes/` into a kanban (terminal and HTML) in one command, with no state outside the repo.

## Scope / Out of scope
- In: `scripts/board.py`, `make board` / `make board-serve`, `.harness/` git-ignored, `docs/board.md`, README and AGENTS pointers, D14, inbox update, sync to the content projects.
- Out: live monitor (tier 2), running agents from the board (tier 3), editing from the board (the files are edited by the cycle), publishing (the HTML can be published by whoever wants; not automated).

## Design
Parser per change folder → dict (slug, title, origin, triage, ac_count, files present, plan_status, approver, tasks done/total, exec tags, active, archived). Column = first rule that matches in order: archived → Done; no story → Backlog (flagged); all tasks ticked and evidence and validation → Validating; APPROVED → Executing; plan present → Planning; exploration present → Exploring; else Backlog. Renderers: markdown table (terminal), HTML (inline CSS with tokens, `prefers-color-scheme`, phone width). `--serve` uses `http.server` on 127.0.0.1 serving the repo root so card links open the files.

## Interface contract
```
python3 scripts/board.py [--root .] [--format md|html|both] [--out .harness/board.html] [--serve PORT]
make board            # md to terminal + .harness/board.html
make board-serve      # serves on http://127.0.0.1:8765/.harness/board.html (PORT=…)
```

## Files to touch and citer inventory
| File | What changes | Anchor | Who cites it |
|---|---|---|---|
| `scripts/board.py` | new | — | Makefile, docs/board.md |
| `Makefile` | 2 targets | `## --- EPE cycle ---` | skills-check |
| `.gitignore` | `.harness/` | `.epe/` | docs/board.md |
| `docs/board.md`, `README.md`, `AGENTS.md` | section / lines | repo map, cycle block | — |
| `memory/decisions.md` D14, `memory/inbox.md` | record | after D13 | — |

## Tickets
| ID | Type | Description | AC | Execution |
|---|---|---|---|---|
| T-01 | development | `board.py` + runs on this repo and an empty project + serve check | AC1–AC4 | single (no runner in this repo; declared) |
| T-02 | configuration | Makefile, .gitignore | AC3 | single |
| T-03 | docs | board.md, README, AGENTS, D14, inbox | — | single |
| T-04 | configuration | sync + checks ×3 | AC5 | single |

## Test plan
| AC | Test |
|---|---|
| AC1 | this repo: C-01…C-05 land in Validating/Executing per their files; a scratch folder with story only → Backlog; one under `_archive/` → Done; active marked |
| AC2 | md output shows the fields; HTML contains the same strings (grep) |
| AC3 | `.harness/board.html` has no `http://`/`https://` except in a footer-free page (grep); `make board-serve` answers 200 on 127.0.0.1 and the HTML is served |
| AC4 | `make new` → `make board` prints the empty hint |
| AC5 | doctor + skills-check ×3 |

## Risks and regressions
HTML injection from file contents: escape everything. A change folder without story.md must not crash the board.

## Gate that closes the work
The tests above green.

## Delivery phases
1. Script + tests. 2. Wiring. 3. Docs + memory. 4. Sync.
