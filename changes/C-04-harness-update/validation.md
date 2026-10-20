# Validation — C-04-harness-update

For: Saúl Pérez (author). Where: a terminal, this repo and a generated project.

## What changes, in one sentence
You can keep improving the harness and bring it into any project with one command that never touches the project's own work.

## Check steps

### AC1 — Install records ownership
1. `make new DEST=/tmp/x FLAVOR=development NAME=x AUTHOR=you EMAIL=e OWNER=o`.
- [ ] Output ends with `harness manifest: N owned files · version 0.1.0 · mode new`; `/tmp/x/.agents/harness-manifest.json` exists.

### AC2–AC4 — Update behaviour
1. Copy this repo somewhere as `T2`, set its `VERSION` to `0.1.1`, append a comment to `T2/.claude/hooks/inbox.py`, create `T2/docs/new.md`, delete `T2/docs/flavors.md`.
2. In `/tmp/x`, fill the `<!-- harness:context -->` block of `AGENTS.md` and append a line to `scripts/worktrees.py`.
3. `make harness-status SRC=T2`, then `make harness-update SRC=T2`.
- [ ] inbox.py updated · docs/new.md added · docs/flavors.md removed · AGENTS.md keeps your block · worktrees.py listed as forked and unchanged · `harness.json` says 0.1.1.

### AC5 — Dry run and version
- [ ] `make harness-status` prints the plan and changes no file; `make doctor` here prints `harness template VERSION 0.1.0`.

### AC6 — Adopt mode
1. A repo with its own `Makefile` and `AGENTS.md`; `make adopt DEST=<it>`; then `make -f harness.mk harness-update SRC=T2`.
- [ ] `docs/harness/*.md` and `harness.mk` refresh; your `Makefile` and `AGENTS.md` do not change.

## What it does NOT do yet (boundary)
- It does not create the change folder or the journal entry for the update: the agent does, as for any change.
- Polyrepo fan-out (one command for N repos) is still an inbox item.

## How to report a problem
AC number and the output.
