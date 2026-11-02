---
date: 2026-11-02
status: done
---

**Corrected 2026-11-02 (C-21): the diagnosis below was wrong.** C-10, C-12 and C-13 take the hooks folder as their argument
(`bash changes/C-10-worktree-gate/check.sh .claude/hooks`), not `.`; so called, they pass 11, 9 and 6, with no failure. What still
holds is the last line: nothing runs every check with its own argument.


Three archived changes' checks are red on `main` (0.4.7, b50fd61), measured 2026-11-02 while C-19 ran: C-10-worktree-gate 6
WRONG (gate-plan expected to block, it passes), C-12-lint-project-python 6 WRONG and C-13-lint-mjs-review-calibrated 4 WRONG (lint
expected to pass, it blocks); the same with and without `HARNESS_PROFILE`. C-11 and C-14 to C-19 are green. Likely the checks
read this repo's own `harness.json` (`code: []`) or a lint behaviour that moved since; not investigated

**Why it matters:** a red check nobody runs is no gate; a `make checks` that runs every `changes/*/check.sh` before a release
would have caught it
