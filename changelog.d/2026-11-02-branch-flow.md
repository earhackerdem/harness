- 2026-11-02 · 0.4.9 · **dev → staging → main, configured per project (`harness.json → branch_flow`)** (asked by Saúl Pérez,
  after odoo-harness, whose client repos keep `<version>`, `stage` and `main` as Odoo.sh does). Off by default: without the key,
  everything is as before. With it, the change PR goes to the dev branch (`python3 scripts/branch-flow.py base`, `main` for a
  `hotfix/*`), the three branches join the protected list (hooks and `orchestrate.sh deny`), and each promotion is a PR of the
  stage branch itself with its gate: `make promote TO=staging` (every change folder it brings passes `make validation-check`,
  every `branch_flow.checks` command passes in a clean checkout at the tested SHA) and `make promote TO=main
  ACCEPTED_BY="<name>"` (a person's acceptance in staging, never delegated; the new `changelog.d/` fragments become the release
  notes). The body records `Tested SHA:`; merge with a merge commit. `make hotfix SLUG=…` starts from main, `make backmerge`
  opens main → staging and main → dev, `make flow` reports what waits and any drift. `make check-prs` names each PR's kind and
  flags a change PR on staging/main, a hotfix off main and a promotion whose head moved. `tdd-check`, `worktrees`,
  `session-guard`, `check-journal`, `install-hooks` and `orchestrate.sh worktree` measure against dev. Found on the way:
  `worktrees`/`session-guard` never marked a branch as zombie (their test needed «own commits not in base» and «ancestor of
  base» at once); now a branch merged through a merge commit is one. New skill `/promote`, doc `docs/branch-flow.md`, research
  `memory/research/branch-flows.md` (Atlassian, Bitbucket, Marketplace, GitHub flow, trunk-based, Gitflow, GitLab, Fowler,
  Odoo.sh, 2026-11-02). Check: `changes/C-20-flujo-dev-staging-main/check.sh`.
