# Exploration — C-05-board

Date: 2026-10-08 · Base branch: `main` (no commits) · Explored by: Claude for Saúl Pérez (author)

## 1. Input validation
Five criteria, observable. AC1 fixes the column rule on purpose: the board must never ask for a status nobody maintains.

## 2. Coverage per criterion
| AC | What exists today | Verdict |
|---|---|---|
| AC1 | `make epe-status` reads `.epe/active` and lists the six files for one change (`Makefile:34-40`); `epe-6-archive` moves folders to `_archive/`; `plan.md` carries `Status:`; `tasks.md` uses `- [x]`. All the signals exist; nothing aggregates them. | 🟡 Partial |
| AC2 | Story templates have `## <ID>: <title>`, `**Origin:**`, `**Triage:**`, `**AC<n>`; tasks carry `· test→impl` tags (C-02/C-03). | 🟡 Partial: parse only |
| AC3 | No `.harness/` dir yet; `.gitignore` has `.epe/`. `python3 -m http.server` is stdlib. Backlog.md serves on 127.0.0.1 only (research). | ❌ New |
| AC4 | `make new` into the scratchpad is the empty case; this repo has C-01…C-05. | ✅ test material exists |
| AC5 | doctor/skills-check; sync procedure used in C-02…C-04. | ✅ |

## 3. Looked useful and was not
- Backlog.md itself as the viewer: its task model (one `task-<id>.md` with status frontmatter) is not ours; adopting it means a second task system next to `changes/`. The pattern (repo is truth, UI renders) is what we take.
- A JS framework or CDN: the board must open from a file and offline, and be publishable as one page.
- Reading the journal to infer "who": attribution lives in the journal entry, not per change; out of scope.

## 4. Non-functional constraints
Stdlib only, Python ≥ 3.8; HTML escapes every string from the files; server binds 127.0.0.1; the file is git-ignored (it is derived). No new state anywhere.

## 5. Classification
**New** script over existing state. Hints: one `scripts/board.py` with `--format md|html`, `--out`, `--serve PORT`.
