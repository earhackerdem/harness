---
date: 2026-12-31
status: applied
---

From Saúl Pérez, in GlobalHealth: the agent ran `pkill -f` by pattern and closed their editors and browsers; and the
review of C-37's fixes found the database guard blocking commands that only mention something dangerous.

**Why:** no rule covered `pkill`/`killall`/`kill`; a guard that blocks innocent commands gets worked around.

**Where it lives:** 0.9.0, C-39 (`changes/C-39-guardian-de-procesos/`).

**Left open:** kills inside a script, a container or over `ssh`; whether a literal PID is the right one; `DELETE FROM`,
`DROP COLUMN`, `drop_all()`; `database_problem` does not exempt what a merge brings (read, not reproduced); `fly`,
`heroku` or `pgcli` receiving a pipe.
