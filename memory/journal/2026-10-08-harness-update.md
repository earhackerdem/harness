# 2026-10-08 — The harness as a vendored dependency: manifest, version and `make harness-update` (C-04)

**Who:** Saúl Pérez (author) with Claude.

## Intent
Saúl: keep improving the harness without affecting the product being developed; should `changes/` be split? Claude:
the separation is file ownership, what is missing is the update path. Saúl asked to look at OpenSpec and BMAD first
("no reinventar la rueda"); research recorded in `research.md#updates`; then "procede".

## What was done
- `VERSION` (0.1.0), `CHANGELOG.md`, `harness.json → harness_version` in the three repos.
- `scripts/harness-sync.py` (manifest · status · update) run from the template; `make harness-status` /
  `make harness-update [FORCE=1]`; manifest written by `make new` and `make adopt`; doctor shows the version.
- States per file: up-to-date, update, add, remove, forked, conflict, unmanaged; context block preserved; forks exit 0,
  conflicts exit 1; `FORCE=1` leaves `.harness-bak`.
- `docs/updating.md`, rule in AGENTS.md ("owned files are not edited in place in a project"), README and brownfield
  pointers. D13. Inbox row closed; polyrepo row narrowed to what is left.
- Generator bug found and fixed on the way: `--exclude 'README.md'` also dropped `.agents/skills/README.md`.
- Content projects: files synced and manifests written (`new` mode).

## Verification
Scenarios on scratchpad copies: fresh install (91/92 files), dry run writes nothing (sha256 of every file), update
0.1.0→0.1.1 (2 updates, 2 adds, 1 remove, 1 fork, block preserved), 0.1.2 conflict kept then forced with backup,
outside-block edit flagged, adopt mode with own Makefile/AGENTS.md untouched. doctor + skills-check green ×3.

## Declared debt
- Scenarios used synthetic template copies, not a real second version.
- The appended `<!-- harness:rules -->` block in adopt mode is not rewritten.
- Still no commits, no remote. Saúl's GUI idea (see the next journal entry or inbox) is research first.
