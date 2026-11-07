# Plan — C-28-flujo-harness-update

Status: APPROVED
Approved: 2026-11-06, by Saúl Pérez (author): «ve con la receta de actualización», under the standing authorization to take harness improvements first (push and PR; he merges).

## Goal
`scripts/harness-sync.py update` ends by running `stamp.py flow harness-update` in the project; 0.5.7.

## What gets touched
`scripts/harness-sync.py` (`declare_flow`, one call), `docs/updating.md` (one paragraph), `Makefile` (`.PHONY` duplicate), `changes/C-27-install-hooks-sin-prek/check.sh` (version «or later»), release files, this folder.

## What does NOT get touched
`stamp.py` and `commit-trailers.py` (they already take any flow name), the `harness-status` path, the conflict handling of the updater (see Debt), any derived project.

## Debt (recorded, not done here)
A file kept as «conflict» stays a conflict on every later update: the manifest keeps the old upstream hash even after the project merged the file by hand, so the same two files reappear each time. A `--resolved <file>` that records the current upstream hash would end it. Inbox in the project.

## Decisions affected
None in `memory/decisions/`; no `memory/closed/` verdict on this.

## Tests: one per criterion (`check.sh`)
A throwaway git repo brought up to date from the harness under test: status writes no stamp, update does, a commit through the hook carries the trailer, a second update takes the flow back, the exception guard (by reading the function: weaker than a behavior test, said so in the evidence), docs and release by grep. Red against 0.5.6.

## Tickets
1. story, plan; 2. check.sh red; 3. updater, docs, `.PHONY`; 4. release; 5. `make checks`, evidence; 6. PR.
