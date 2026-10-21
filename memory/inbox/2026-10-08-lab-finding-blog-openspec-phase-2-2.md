---
date: 2026-10-08
status: done
---

Lab finding (blog-openspec, phase 2): the implementer subagent wrote `src/` through a Bash heredoc in one group, so `gate-plan`, `guard-tests` and `lint` saw nothing; the barrier held only because the orchestrator ran `make tdd-check` and reviewed the diff. Fix in `tester.md`/`implementer.md`: "write files only with Edit/Write, never with shell redirection"; and consider `guard-commands` warning on `cat >`/`tee`/`sed -i` into `tests`/`code` paths inside a role (deterministic, cheap)

**Why it matters:** the known limit of the edit hooks (CLAUDE.md) becomes a hole in the tester/implementer barrier

**Status:** ✅ done: C-07, role write rule in guard-commands + agents
