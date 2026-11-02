## Branching with environment branches: dev → staging → main (verified 2026-11-02)
Verified by a research subagent against the primary sources on 2026-11-02, for C-20 (`changes/C-20-flujo-dev-staging-main/`).
Every URL below was read on 2026-11-02. Quotes marked (curl) were read raw; the rest through a summarizing fetch.

### Atlassian (the flow Saúl Pérez asked to follow)
- **Fact:** Atlassian calls Gitflow legacy: «Gitflow is a legacy Git workflow… Gitflow has fallen in popularity in favor of
  trunk-based workflows, which are now considered best practices»; the page «details Gitflow for historical purposes». A Gitflow
  hotfix is «based on main instead of develop… it should be merged into both main and develop (or the current release branch)».
- **Source:** https://www.atlassian.com/git/tutorials/comparing-workflows/gitflow-workflow (curl) · consulted 2026-11-02
- **Confidence:** [VERIFIED]
- **Fact:** Long-lived branches «have a higher risk of deviating from the trunk branch and introducing conflicting updates»;
  «trunk-based development is a required practice of CI/CD».
- **Source:** https://www.atlassian.com/continuous-delivery/continuous-integration/trunk-based-development (curl) · consulted
  2026-11-02 · **Confidence:** [VERIFIED]
- **Fact:** Bitbucket Cloud's branching model has a development branch («Usually the integration branch for feature work») and a
  production branch («Used for deploying a release. Branches from, and merges back into, the development branch»), with prefixes
  `feature/`, `bugfix/`, `hotfix/`, `release/`; hotfixes «are usually merged into the production and development branches».
- **Source:** https://support.atlassian.com/bitbucket-cloud/docs/configure-a-projects-branching-model/ · consulted 2026-11-02
- **Confidence:** [VERIFIED]
- **Fact:** To promote, «create a pull request going from the staging branch to the production branch», and use «branch
  permissions to only allow merges via pull requests». Bitbucket Pipelines creates «three default environments» (Test, Staging,
  Production), in that order; limiting which branches deploy to an environment is a Premium feature.
- **Source:** https://support.atlassian.com/bitbucket-cloud/docs/deploy-with-pull-requests/ and
  https://support.atlassian.com/bitbucket-cloud/docs/set-up-and-monitor-deployments/ · consulted 2026-11-02
- **Confidence:** [VERIFIED]
- **Fact:** Merge checks: minimum approvals, default-reviewer approvals, successful builds, no unresolved tasks, «Maximum number of
  commits behind destination branch»; enforcing them («Prevent a merge with unresolved merge checks») is Premium, otherwise users
  are warned but «still be able to merge». Merge strategies include «Fast forward» (`--ff-only`).
- **Source:** https://support.atlassian.com/bitbucket-cloud/docs/suggest-or-require-checks-before-a-merge/ and
  https://support.atlassian.com/bitbucket-cloud/docs/merge-a-pull-request/ · consulted 2026-11-02 · **Confidence:** [VERIFIED]
- **Fact:** Atlassian recommends «manual steps with artifact promotion» as «a safer method»: «Rebuilding the branch for each
  deployment can result in slight differences of code».
- **Source:** https://support.atlassian.com/bitbucket-cloud/docs/bitbucket-deployment-guidelines/ · consulted 2026-11-02
- **Confidence:** [VERIFIED]
- **Fact:** Bitbucket Data Center's «Cascading merge» (formerly «Automatic branch merging») is off by default, needs a branching
  model with release branches or a production branch, orders branches by the semantic version in their names, ends at the
  development branch, and on a conflict «creates a new pull request for the failed merge, and the cascade… stops». A branch named
  `staging` carries no version, so the cascade cannot order it (inferred).
- **Source:** https://confluence.atlassian.com/bitbucketserver103/cascading-merge-1822721292.html (modified 2026-07-21) ·
  consulted 2026-11-02 · **Confidence:** [VERIFIED]; the `staging` inference is [OPINION]
- **Fact:** Bitbucket Cloud has no native cascading merge (an open feature request).
- **Source:** https://jira.atlassian.com/browse/BCLOUD-14286 (search snippet only) · consulted 2026-11-02 · **Confidence:**
  [NOT VERIFIED]

### The Gitflow tutorial: what Saúl Pérez meant
Saúl Pérez, 2026-11-02: «Me refería a esto: https://www.atlassian.com/git/tutorials/comparing-workflows/gitflow-workflow». Read raw
with curl on 2026-11-02; WebFetch only returned the site's navigation.
- **Fact:** the page opens: «Gitflow is a legacy Git workflow … Gitflow has fallen in popularity in favor of trunk-based workflows,
  which are now considered best practices for modern continuous software development and DevOps practices. Gitflow also can be
  challenging to use with CI/CD. This post details Gitflow for historical purposes.» It closes: «The workflow is great for a
  release-based software workflow.»
- **Fact:** «The main branch stores the official release history, and the develop branch serves as an integration branch for
  features. It's also convenient to tag all commits in the main branch with a version number.» Features branch off `develop`, and
  «Features should never interact directly with main».
- **Fact:** a release branch forks off `develop` when it «has acquired enough features for a release»; «no new features can be
  added after this point—only bug fixes, documentation generation, and other release-oriented tasks should go in this branch.
  Once it's ready to ship, the release branch gets merged into main and tagged with a version number. In addition, it should be
  merged back into develop». Then «the release branch will be deleted», and «If your organization stresses code review, this
  would be an ideal place for a pull request».
- **Fact:** a hotfix is «based on main instead of develop»; «it should be merged into both main and develop (or the current release
  branch), and main should be tagged with an updated version number».
- **Fact:** `git flow init` asks for the two branch names, the prefixes `feature/`, `release/`, `hotfix/`, `support/` and a «Version tag
  prefix». The page gives no procedure for `support/`.
- **Source:** https://www.atlassian.com/git/tutorials/comparing-workflows/gitflow-workflow · consulted 2026-11-02 · **Confidence:**
  [VERIFIED]
- **The plugin:** the page uses «the git-flow extension library» throughout (`git flow release start`, `git flow release finish`).
  That is most likely the «plugin» Saúl mentioned, not a Marketplace app. **Confidence:** [OPINION] until he confirms.

### Marketplace apps (searched before Saúl pointed at the tutorial)
- **Fact:** No Marketplace app found that runs a whole dev → staging → main promotion flow. The closest: **Flowie** (Saxea,
  v1.3.5-AC, 2025-11-18, Cloud), «Advanced merge cascade support, with cascaded visibility using Flowie linked pull requests and
  labels»; **Workzone: PullRequest Workflow** (Izymes), automatic reviewers by branch or file and «block a manual merge based on
  merge conditions», auto-merge; **Control Freak** (Bit-Booster), protected branches, naming rules, no force-push. «Git Flow for
  Bitbucket», «Release Hub» and «Pull Request Merge Flow» were not found as products.
- **Source:** https://marketplace.atlassian.com/apps/1231101/flowie ·
  https://marketplace.atlassian.com/apps/1211303/workzone-pullrequest-workflow ·
  https://marketplace.atlassian.com/apps/1217635/control-freak-commit-checks-and-jira-hooks-for-bitbucket · consulted 2026-11-02
- **Confidence:** [VERIFIED] for what each page says. None of them is what the harness follows.

### The boring alternatives
- **Fact (GitHub flow):** «a lightweight, branch-based workflow»: branch → PR → review → merge → delete. GitHub's merge methods:
  a merge commit (`--no-ff`), squash, rebase («creates new commit SHAs»); there is no fast-forward-only option for a PR.
- **Source:** https://docs.github.com/en/get-started/using-github/github-flow and
  https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/configuring-pull-request-merges/about-merge-methods-on-github
  · consulted 2026-11-02 · **Confidence:** [VERIFIED]
- **Fact (GitHub environments):** deployments can require reviewers, «prevent self-reviews» and restrict deployment branches;
  required reviewers on private repos need a paid plan.
- **Source:** https://docs.github.com/en/actions/reference/workflows-and-actions/deployments-and-environments · consulted
  2026-11-02 · **Confidence:** [VERIFIED]
- **Fact (trunk-based):** «resist any pressure to create other long-lived development branches»; release branches are «cut from
  the trunk on a just-in-time basis»; «Cascade» and «Mainline» are listed as anti-patterns («An upstream butterfly is a
  downstream Tsunami of unmergability»); a release fix is made on trunk first, then cherry-picked («reproduce the bug on the
  trunk, fix it there with a test… then cherry-pick that to the release branch»).
- **Source:** https://trunkbaseddevelopment.com/ · https://trunkbaseddevelopment.com/alternative-branching-models/ ·
  https://trunkbaseddevelopment.com/branch-for-release/ (curl) · consulted 2026-11-02 · **Confidence:** [VERIFIED]
- **Fact (Gitflow, its author):** note of 2020-03-05: «If your team is doing continuous delivery of software, I would suggest to
  adopt a much simpler workflow (like GitHub flow)».
- **Source:** https://nvie.com/posts/a-successful-git-branching-model/ · consulted 2026-11-02 · **Confidence:** [VERIFIED]
- **Fact (GitLab flow):** the docs page on GitLab Flow is gone (its redirect was removed on 2025-11-17, commit bde9b920); the
  environment-branch version survives on a marketing page: users «merge it [main] into the production branch», «Commits flow
  downstream to ensure that every line of code is tested in all environments». Current docs: «The `main` branch is your production
  branch» and «Avoid creating long-lived branches, unless you have contractual obligations to use them».
- **Source:** https://about.gitlab.com/topics/version-control/what-is-gitlab-flow/ (undated) ·
  https://docs.gitlab.com/user/project/repository/branches/strategies/ · consulted 2026-11-02 · **Confidence:** [VERIFIED]
- **Fact (Fowler):** an environment branch is «the classic example of an Anti Pattern»; a maturity branch is «copy rather than a
  merge, as we want the production code to be exactly the same as what was tested»; «many organizations find tagging to work
  perfectly well». DORA: «Have three or fewer active branches».
- **Source:** https://martinfowler.com/articles/branching-patterns.html (2020-05-28) · https://dora.dev/capabilities/trunk-based-development/
  · consulted 2026-11-02 · **Confidence:** [VERIFIED]

### Odoo.sh (where the three branches of odoo-harness come from)
- **Fact:** development branches run the unit tests on «new databases using demo data»; staging runs on «neutralized duplicates
  of the production database» (the page says unit tests run on development branches only, so neither staging nor production
  runs them); in production «unit tests are not performed». «Merging a staging branch into the production
  branch only merges the source code. Any changes made to the staging database are not passed to the production database.»
- **Source:** https://www.odoo.com/documentation/18.0/administration/odoo_sh/getting_started/branches.html (curl) · consulted
  2026-11-02 · **Confidence:** [VERIFIED]

### What the harness took, and why ([OPINION], C-20)
- **Saúl Pérez's decision, 2026-11-02:** «entonces toma el flujo de main, staging y dev, y toma lo mejor de GitFlow». He had been
  told: the environment flow by default, because it matches Odoo.sh (a permanent staging branch with a copy of production) and how
  the BA validates, and is simpler for a small team; from Gitflow, the version tag on main, the hotfix with a mandatory back-merge
  and the branch names; full Gitflow only for products with scheduled releases or several supported versions at once. A `gitflow`
  model had been built and was retired the same day (commit f93f428, in the branch's history).
- Taken from Gitflow: `make tag`, the hotfix from main with a back-merge the next promotion demands, the names `feature/` and `hotfix/`
  (and `fix/`). Left out: `release/*` as a stage, `support/*`, the `git-flow` extension (its `finish` merges locally; here a person merges
  by PR).
- Projects that already have three long-lived branches (Odoo.sh-style, or a client contract) keep them; every source above
  prefers fewer branches, so the harness does not push the flow on anyone: `branch_flow` is opt-in, and a project
  without it stays on GitHub flow. Atlassian's own «legacy» warning is quoted in the doc.
- Staging and main are treated as Fowler's maturity branches: nothing is committed on them; a promotion is a PR of the whole
  stage branch (Atlassian's «pull request going from the staging branch to the production branch»), merged with a merge commit so
  the tested tree is what lands (GitHub has no fast-forward PR; the merge commit's second parent is the tested SHA, and
  `gh pr merge --match-head-commit <sha>` refuses a moved head: https://cli.github.com/manual/gh_pr_merge, read 2026-11-02),
  and a promotion behind its target is refused (Bitbucket's «commits behind» check, as drift).
- The gate before staging is the agent-run validation (C-18) plus the project's suites; the gate before main is a person's
  acceptance and the changelog (Bitbucket's approvals, GitHub's required reviewers, without assuming a paid plan enforces them).
- Hotfix the Gitflow/Atlassian way (from main, back down by PRs from main), checked by the drift report rather than automated
  by a cascade. Upstream-first (fix on trunk, cherry-pick down) is the safer option when the fix can wait: in this flow that is
  simply a change PR to dev, promoted as usual. The hotfix path is for what cannot wait, and its cherry-pick-free back-merge keeps
  one SHA per fix on every branch.
