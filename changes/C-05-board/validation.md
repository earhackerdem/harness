# Validation — C-05-board

For: Saúl Pérez (author). Where: this repo, a terminal and a browser.

## What changes, in one sentence
`make board` shows what is being worked on, from the change folders, as a table or a page you can send to anyone.

## Check steps

### AC1, AC2 — The board
1. `make board`.
- [ ] A table with C-01…C-05, C-05 marked ▶ in Executing, the others in Validating with their task counts and ●●●●●●.

### AC3 — Page and server
1. `open .harness/board.html` (or double-click it).
- [ ] Six columns, cards with title, criteria, progress bar, file chips; follows your light/dark setting; works offline.
2. `make board-serve`, open the printed URL, click a card title.
- [ ] The story file opens. Ctrl-C stops it.

### AC4 — Empty project
1. In a project created with `make new`: `make board`.
- [ ] The hint to open the first change.

### AC5 — Green
- [ ] `make doctor && make skills-check` here and in the two content projects.

## What it does NOT do yet (boundary)
- No live view of the agent working; no editing; no Jira.
- Nothing is published automatically: the HTML is a file you send or host.

## How to report a problem
AC number and the output.
