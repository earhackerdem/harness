- 2026-11-02 · 0.4.9 · **dev → staging → main, configured per project (`harness.json → branch_flow`), in two models** (asked by
  Saúl Pérez, pointing at Atlassian's Gitflow tutorial, after odoo-harness, whose client repos keep `<version>`, `stage` and `main`
  as Odoo.sh does). Opt-in. `"model": "gitflow"` has permanent `develop` and `main`, with `release/<version>` as the staging stage;
  `"environments"` (the default) has a permanent staging branch. In both:
  - the change PR goes to the dev branch (`python3 scripts/branch-flow.py base`, `main` for a `hotfix/*`);
  - the permanent branches join the protected list, and `release/*` under gitflow (hooks, `orchestrate.sh deny`, also against a
    `+refspec` force push);
  - each step has its gate, read from `harness.json` at the tested SHA:
    - `make promote TO=staging`: every change folder the promotion brings passes `make validation-check`, or its story says
      `Validation: none — <reason>`, and every `branch_flow.checks` command passes in a clean checkout at that SHA. Then a PR
      of dev into staging, or, under gitflow (`VERSION=x.y.z`), `release/x.y.z` cut at that SHA;
    - `make promote TO=main ACCEPTED_BY="<name>"`: a person's acceptance in staging, never delegated, and the new
      `changelog.d/` fragments as release notes. Under gitflow the gate runs again at the release's head.
  - The body records `Tested SHA:` and the merge command `gh pr merge <n> --merge --match-head-commit <sha>`. `promote`
    warns, under environments, when the remote deletes head branches on merge.
  - `make hotfix SLUG=…` starts from main. `make backmerge` opens `backmerge/<stage>-<sha7>` to what lacks main's commits.
  - `make tag [VERSION=x.y.z]`, after a person merges: an annotated `vX.Y.Z` on main, the new fragments as its message.
  - `make flow` reports what waits, any drift with its fix, and the commits since the last tag.
  - `make check-prs` names each PR's kind and flags a change PR on staging or main, a hotfix off main, dev → main, a feature on a
    release branch, and a promotion whose head moved. Promotions are left out of the collision list.
  - `tdd-check`, `worktrees`, `session-guard`, `check-journal`, `install-hooks` and `orchestrate.sh worktree` measure
    against dev.

  **Changes for every project, flow or not:**
  - `worktrees`/`session-guard` now do mark zombies. Their old test could never fire: it asked for «own commits not in base»
    and «ancestor of base» at once. A branch merged through a merge commit is a zombie now, so `make worktrees-clean`
    removes its clean worktree. A protected or stage branch, a fresh branch and any git failure stay LIVE.
  - `branch-flow.py base` without the key prints the default branch that exists (`origin/HEAD`, else `main`, else `master`),
    never a made-up one.

  New skill `/promote`, doc `docs/branch-flow.md` (which model, or none), research `memory/research/branch-flows.md` (the Gitflow
  tutorial and its «legacy» warning, Bitbucket, Marketplace, GitHub flow, trunk-based, GitLab, Fowler, Odoo.sh, 2026-11-02). Check:
  `changes/C-20-flujo-dev-staging-main/check.sh`.
