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

The review ran one round with three finders (`make closed` in each brief): 42 raw findings, about 33 after dedupe. As gate by
delegation I confirmed 28, deferred 4 and rejected 1. Each confirmed one got its red first.
- The ones that stung: the make recipe ran backticks; the gate's suites came from the main checkout instead of the tested SHA;
  and the motivating project's client repos are nested, so one `branch_flow` per repo does not reach them from the parent
  (inbox).
- The design change: back-merges now come from their own `backmerge/<stage>-<sha7>` branch, because a PR whose head is
  protected `main` cannot take a conflict fix.

Then Saúl Pérez said what he meant, Atlassian's Gitflow tutorial, and I built a `gitflow` model next to the environment flow. Shown
both, with a recommendation, he decided: «entonces toma el flujo de main, staging y dev, y toma lo mejor de GitFlow». The model
left in its own commit, without rewriting history, and three things stayed: `make tag`, the hotfix with a back-merge the next
promotion demands, and the names.

The last pass (one validator) found `make tag` could tag below the last version, and five check lines a mutant passed. It also found
what stung most: my inbox note had put a client folder's name in this public branch's history. The orchestrator took it out of the
tree, but a diff no longer shows it and `git log -p` still does. Fixing it needs a force push or a squash, so it went to Saúl. A diff
grep is not enough for a public repo: the search has to read the history too.

Verification:
- `check.sh` went red at 91 WRONG on 0.4.7, reached 113/113, after the review 143/143, and after Saúl's decision and the last pass 202/202;
- the C-10…C-18 checks are green (C-18's version check now accepts ≥ 0.4.7);
- doctor and skills-check (19 skills) pass;
- `make validation-check` is ready, with one case escalated (the history).

Debt: Linux and WSL were not run.
