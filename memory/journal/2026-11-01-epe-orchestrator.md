# 2026-11-01 · C-17 epe-orchestrator

Saúl Pérez (author), from an odoo-harness session acting as orchestrator, delegated this change to a headless session (this one)
under `/epe-autopilot`: generalize the scratchpad pieces (`lanzar.sh`, `avance.py`, the briefs) into a mother skill and script.
Claude (Opus 5.5) re-measured before citing:
- the result event's fields come from the real `A.jsonl`;
- the deny syntax comes from the docs;
- in the mother a worktree's hooks already read the main checkout's profile, so «without the profile the child starts
  supervised» does not reproduce here.

Mid-cycle the orchestrator interrupted on purpose with Saúl's second requirement (heartbeat every 15 min). One measurement
shaped the design: a detached process outlives a background command that exits, and dies with one the tool kills at its
timeout. Hence `launch` starts the child detached and itself returns within 15 min. Decided by delegation:
- the child's hooks run supervised;
- the `&`/`nohup` gate blocks in both profiles;
- `make orchestrate` gets its own `.PHONY` line, to stay off the line C-18 edits.
