---
date: 2026-10-09
status: done
---

Long background experiments must run detached (`nohup`/`setsid`), because child processes die with the Claude Code session (control batch 4 lost on 2026-10-09)

**Why it matters:** a 90-minute run that dies at minute 60 costs twice

**Status:** ✅ done: runner batches launched with `nohup … & disown` (macOS has no `setsid`); the lean/engine batch of 2026-10-10 runs that way
