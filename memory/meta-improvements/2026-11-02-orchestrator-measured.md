---
date: 2026-11-02
status: applied
---

From Saúl Pérez: six frictions of the orchestrator measured in real headless runs, fixed in the mother (C-22, 0.5.1)

**Why:** each one was measured on 2026-11-02, not imagined: the deny list blocked `git merge main` on a child's own branch
and two children worked around it with `git pull --no-rebase origin main` (the same commit: the block got in the way and
protected nothing); `resume` + `wait` said STALLED at 36403 s and 35984 s; four children left the main checkout on their
branch; children and the orchestrator ran `check.sh` with the wrong argument and reported failures that were not there; a
child wrote a client's name into an inbox note of this public repo; the AGENTS.md map had lagged two releases.

**Where it lives:** 0.5.1, C-22 (`changes/C-22-orquestador-medido/`): `.claude/hooks/guard-commands.py`
(`merge_onto_protected`), `scripts/orchestrate.sh` (`deny`, `silent_for`, `finish_checkout`, `resume`),
`scripts/orchestrate-progress.py`, `scripts/checks.py` + `make checks`, `.agents/skills/epe-orchestrator/` (SKILL.md, brief.md),
CLAUDE.md, AGENTS.md map, `changes/README.md`. Projects get it with `make harness-update`.
