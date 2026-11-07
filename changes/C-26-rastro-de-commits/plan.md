# Plan — C-26-rastro-de-commits

Status: APPROVED
Approved: 2026-11-06, by Saúl Pérez (author): «procede con el camino del hook», under the standing authorization to take harness improvements first (push and PR; he merges).

## Goal
Every commit carries its provenance as git trailers, written by a git hook from a stamp the session hooks keep, read from the transcript.

## What gets touched
`.claude/hooks/stamp.py` (new), `scripts/commit-trailers.py` (new), `scripts/install-hooks.sh`, `scripts/doctor.sh`, `scripts/orchestrate.sh` (one env var), `scripts/epe-new.sh` (one line), `.claude/settings.json`, `.github/hooks/guardrails.json`, `Makefile` (`provenance`), `epe-autopilot` and `triage` skills (one line each), `epe-3-execute` skill and the PR template, `AGENTS.md`, `CLAUDE.md`, release files, this folder, `changes/C-25-peldano-fix/check.sh` (version «or later»).

## What does NOT get touched
No existing hook's behavior; Cursor's hook wiring (its payload has no transcript; only the env vars reach it); the Stop/check-journal hooks; squash behavior (documented, not fought); any derived project.

## Decisions affected
None in `memory/decisions/`; no `memory/closed/` verdict on this.

## Assumptions, verified 2026-11-06
- The transcript's assistant records carry `message.model`, `effort`/`perTurnEffort`, `version`, `entrypoint` (read on a real session: claude-sonnet-5-5 · medium · 2.1.319 · claude-vscode). A hook receives `transcript_path`.
- `git interpret-trailers --if-exists doNothing` keeps an existing key on amend. `commit-msg` runs for every `git commit`, whoever types it.
- The stamp is per worktree (`--absolute-git-dir`) and last-writer-wins: the rule «one branch per session» makes that safe; two sessions in one checkout would mix, and the harness already forbids that.

## Tests: one per criterion (`check.sh`, `# Usage: check.sh <harness root>`)
A throwaway git repo with copies of the scripts: a fixture transcript (old, last real and synthetic assistant records), real `git commit`s through the installed hook, stale and absent stamps, environment overrides, a merge, an amend, failure-safety. Wiring and release by grep and JSON parse.

## Tickets
1. story, plan; 2. `check.sh` (red on 0.5.4); 3. stamp.py, commit-trailers.py, install-hooks, doctor; 4. wiring, skills, template, docs; 5. release; 6. a commit through a real transcript, `make checks`, evidence; 7. PR.
