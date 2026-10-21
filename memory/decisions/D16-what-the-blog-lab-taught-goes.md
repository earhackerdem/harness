---
id: D16
date: 2026-10-09
status: accepted
---

## D16 — What the blog lab taught goes into the template: parse commands, close the shell hole, verify granularity, keep template files in the template
- **Status:** Accepted · 2026-10-09 · decided by: Saúl Pérez (author) ("procede")
- **Decision:** `guard-git-add` parses (shlex, heredocs dropped, `-C`/`cd` honoured, flags read only before `-m`/`-F`
  values) instead of grepping; inside a tester/implementer role `guard-commands` stops shell writes into `code`/`tests`
  and the agents are told to use Edit/Write only; `make tdd-check` requires one `test:` commit per `test→impl` group of
  the active `tasks.md`; the plan gate reads `harness.json → plan_file`; `skills-check` reports foreign real skill
  folders as information; the Makefile ends with `-include project.mk` (project-owned); `make new` no longer copies
  `VERSION` nor the template's `CHANGELOG.md`.
- **Why:** each item is a measured defect from the lab (`research.md#lab-blog`…): four false positives of the commit
  guard, one heredoc that crossed the barrier unseen, two runs that collapsed every test into one red, a bridge
  `plan.md` per OpenSpec change, a red `skills-check` on a supported setup, two orphan files in every generated project,
  and two sessions that could not add `make test`.
- **Not decided here:** the OpenSpec engine and the fixed cost per change (≈ 3× tokens vs bare), both in the inbox.
- **Change:** `changes/C-07-lab-fixes/`.
