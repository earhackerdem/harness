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

The review ran one round with three finders. They confirmed 20 findings and deferred 3. The one that stung was mine: the
new wait rule blocked the finders' own `grep "…nohup"` calls and commit messages about this change. It now judges a
skeleton of the command with no quotes and no comments. The other telling one: the deny globs, anchored at the start,
covered none of odoo-harness's alternations. Now 4 of 8 convert; the 4 with a lookaround stay with the hook.
Result 212/212 on macOS and Linux.
