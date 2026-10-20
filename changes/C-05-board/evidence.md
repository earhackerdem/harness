# Evidence — C-05-board

Date: 2026-10-08 · Branch: `main` (no commits; no PR) · Executed by: Claude for Saúl Pérez (author)

## Automated tests
| Command | Result (numbers) | Errors in log | Skipped | Truly-green verdict |
|---|---|---|---|---|
| `python3 scripts/board.py --format md` on this repo | 5 changes: C-05 Executing (▶ active, 0/5), C-01…C-04 Validating with 16/16, 15/15, 7/7, 5/5 and ●●●●●● | 0 | 0 | ✅ |
| Scratch folders: story only · story+exploration · copy under `_archive/` | Backlog 1 · Exploring 1 · Done 1, each in its column | 0 | 0 | ✅ |
| HTML self-contained | `grep -c "http://\|https://"` → 0; `<title>harness board</title>`; card titles present | 0 | 0 | ✅ |
| Escaping | a story titled `<script>alert(1)</script>` → 0 raw occurrences, 1 escaped | 0 | 0 | ✅ |
| Empty project (`make new` output in the scratchpad) | "(no change folders yet: `make epe-new SLUG=C-01-<slug>` opens the first one)" | 0 | 0 | ✅ |
| `--serve 8765` | `GET /.harness/board.html` → 200 · `GET /changes/C-05-board/story.md` → 200 · bound to 127.0.0.1 | 0 | 0 | ✅ |
| `make doctor` + `make skills-check` + `make board` ×3 repos | green; content projects render their (empty) boards | 0 | 0 | ✅ |

## Red before green
Not applicable (no runner in this repo; declared).

## Traceability AC → test
| AC | Test | Status |
|---|---|---|
| AC1 | this repo + scratch folders: six columns exercised (Planning covered by rule order; no fixture had an unapproved plan: declared) | ✅ |
| AC2 | md and html contain slug, title, Triage/Origin, AC count, tasks, plan status, approver, files, Execution | ✅ |
| AC3 | md to terminal, html to `.harness/` (git-ignored), 0 external URLs, 127.0.0.1 serve | ✅ |
| AC4 | empty project hint; five changes here | ✅ |
| AC5 | checks ×3 | ✅ |

## Declared debt
- Planning column not exercised with a fixture (an unapproved plan); the rule is a one-liner.
- Story titles from the untouched template render as `<ID>: <Story title>`; harmless.
- The HTML is not published anywhere; whoever wants an outsider to see it sends or hosts the file.
