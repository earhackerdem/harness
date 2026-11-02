- 2026-11-02 · 0.4.9 · **dev → staging → main, configured per project (`harness.json → branch_flow`)** (asked by Saúl Pérez,
  after odoo-harness, whose client repos keep `<version>`, `stage` and `main` as Odoo.sh does). Opt-in. With the key:
  - the change PR goes to the dev branch (`python3 scripts/branch-flow.py base`, `main` for a `hotfix/*`);
  - the three branches join the protected list (hooks, `orchestrate.sh deny`, also against a `+refspec` force push);
  - each promotion is a PR of the stage branch itself, with its gate, read from `harness.json` at the tested SHA:
    - `make promote TO=staging`: every change folder the promotion brings passes `make validation-check`, or its story says
      `Validation: none — <reason>`, and every `branch_flow.checks` command passes in a clean checkout at that SHA;
    - `make promote TO=main ACCEPTED_BY="<name>"`: a person's acceptance in staging, never delegated, and the new
      `changelog.d/` fragments as release notes.
  - The body records `Tested SHA:` and the merge command `gh pr merge <n> --merge --match-head-commit <sha>`. `promote`
    warns when the remote deletes head branches on merge.
  - `make hotfix SLUG=…` starts from main. `make backmerge` opens `backmerge/<stage>-<sha7>` → staging and → dev.
  - `make flow` reports what waits and any drift, with its fix.
  - `make check-prs` names each PR's kind and flags a change PR on staging or main, a hotfix off main, dev → main, and a
    promotion whose head moved. Promotions are left out of the collision list.
  - `tdd-check`, `worktrees`, `session-guard`, `check-journal`, `install-hooks` and `orchestrate.sh worktree` measure
    against dev.

  **Changes for every project, flow or not:**
  - `worktrees`/`session-guard` now do mark zombies. Their old test could never fire: it asked for «own commits not in base»
    and «ancestor of base» at once. A branch merged through a merge commit is a zombie now, so `make worktrees-clean`
    removes its clean worktree. A protected or stage branch, a fresh branch and any git failure stay LIVE.
  - `branch-flow.py base` without the key prints the default branch that exists (`origin/HEAD`, else `main`, else `master`),
    never a made-up one.

  New skill `/promote`, doc `docs/branch-flow.md`, research `memory/research/branch-flows.md` (Atlassian, Bitbucket,
  Marketplace, GitHub flow, trunk-based, Gitflow, GitLab, Fowler, Odoo.sh, 2026-11-02). Check:
  `changes/C-20-flujo-dev-staging-main/check.sh`.
