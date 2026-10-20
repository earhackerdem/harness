# Validation — C-08-openspec-engine

For: Saúl Pérez (author). Where: a terminal with Node.js.

## What changes, in one sentence
A project can put its change layer on OpenSpec with one command and keep every harness guarantee.

## Check steps
1. `make new DEST=/tmp/x FLAVOR=development NAME=x AUTHOR=you EMAIL=e OWNER=o ENGINE=openspec`, then `cd /tmp/x && make doctor`.
- [ ] Doctor prints `engine=openspec · schema harness-epe present`.
2. `make epe-new SLUG=add-thing`; open `openspec/changes/add-thing/`.
- [ ] The folder exists and `.epe/active` points at it.
3. In the agent: `/opsx:propose "…"`; open `design.md` and `tasks.md`.
- [ ] `design.md` starts with `Status: DRAFT` and has an Interface contract; `tasks.md` groups end with `· single` / `· test→impl`.
4. Try to edit a file under `src/` before writing "plan approved".
- [ ] Blocked (supervised) or warned (autonomous).

## What it does NOT do yet
- No measured run with the engine; the manual test is the first.
