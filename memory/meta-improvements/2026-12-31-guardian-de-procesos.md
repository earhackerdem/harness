---
date: 2026-12-31
status: applied
---

From Saúl Pérez, in GlobalHealth: the agent ran `pkill -f` by pattern and closed their editors and browsers; and the
review of C-37's fixes found two holes in the commit check.

**Why:** no rule covered `pkill`/`killall`/`kill`; the two holes let an agent's commit pass as the person's.

**Where it lives:** 0.9.0, C-39 (`changes/C-39-guardian-de-procesos/`).

**Left open:** kills inside a script, a heredoc or pipe into a shell, a container or `ssh`; whether a literal PID is the
right one; `DELETE FROM`, `DROP COLUMN`, `drop_all()`; `database_problem` does not exempt what a merge brings (read, not
reproduced).

**Rejected, with evidence:** removing the database guard's false positives (8 of 16 innocent strings blocked) by
rewriting `_fed`, `_nested` and `CLEARS_AGENT`. The independent review found six regressions from it, one high
(`… | sudo -iu postgres psql` passed). Over a database with real data, a block too many is the cheaper error.
