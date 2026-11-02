# 2026-11-02 · C-20 branch flow dev → staging → main

Saúl Pérez (author) asked for the flow Atlassian suggests, dev → staging → main, for any stack, «infra del harness más skills»,
born in odoo-harness (client repos with `<version>`, `stage`, `main`). He delegated it from an orchestrator to a headless session
(this one, Claude Opus 5.5) under `/epe-autopilot`, in a worktree, in parallel with C-19 and C-21.

Research first (a subagent, primary sources, `memory/research/branch-flows.md`). Atlassian itself calls Gitflow legacy, and every
source prefers fewer long-lived branches. Bitbucket documents the staging → production PR, and Data Center has a cascading merge.
The «plugin» is most likely Flowie or that cascade: no Marketplace app runs a whole promotion flow. So `branch_flow` is opt-in.
For projects that already have three branches, a promotion is a PR of the exact tested branch, each with its own gate.

Decided by delegation (story § Notes):
- promote the stage branch itself, with a merge commit and the `Tested SHA:` in the body; a release branch lost to that;
- release notes from the `changelog.d/` fragments, in the body;
- acceptance in staging only by an explicit `ACCEPTED_BY`, never delegated;
- the three branches protected, dev too;
- back-merges from `main`, not from the hotfix branch;
- the suites (`checks`) run in the person's checkout at the tested SHA.

Found on the way, and fixed with its regression: `worktrees.py` and `session-guard.py` could never mark a zombie. Their two
conditions contradict each other.

Verification:
- `check.sh` went red at 88 WRONG on 0.4.7 and is now 113/113;
- the C-10…C-18 checks are green (C-18's version check now accepts ≥ 0.4.7);
- doctor and skills-check (19 skills) pass;
- `make validation-check` is ready with 43 PASS.

Debt: Linux and WSL were not run.
