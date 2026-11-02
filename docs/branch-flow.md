# Branch flow: dev → staging → main

For a project of any stack whose repo keeps three long-lived branches: one where changes land (development), one a person
tries before production (staging), and production. Odoo.sh works this way; so do teams with a staging environment a client
signs off on. Without this, the harness uses GitHub flow: one branch per task, a PR to the default branch, a person merges.
That stays the default, and it is the better choice when nothing forces three branches: every primary source we read prefers
fewer long-lived branches ([research](../memory/research/branch-flows.md), 2026-11-02).

## Turning it on
In `harness.json`:

```json
"branch_flow": {
  "dev": "develop",
  "staging": "staging",
  "main": "main",
  "checks": ["make test"]
}
```

- `dev`, `staging`, `main`: your branch names. A project whose development branch is a version keeps it, e.g.
  `{"dev": "20.0", "staging": "stage", "main": "main"}`.
- `checks`: the commands that run your suites before staging, in your checkout (`npm test`, `pytest`, `just test`,
  `mvn verify`…). `[]` declares there are none, and the promotion PR says so. While the key is absent, `make promote
  TO=staging` refuses.
- `make flow` validates it and names a broken key. Without `branch_flow`, nothing changes.

The three branches join `protected_branches` on their own: `guard-commands` blocks a direct push to any of them (supervised)
or warns (autonomous), and `scripts/orchestrate.sh deny` gives headless children the same list.

## The four kinds of PR
| PR | How it is opened | Gate | Merged by |
|---|---|---|---|
| change → dev | the EPE cycle, against `python3 scripts/branch-flow.py base` | the change's own: truly green, `make validation-check` | a person |
| promotion dev → staging | `make promote TO=staging` | each change folder it brings passes `make validation-check` (C-18), and each `checks` command passes in a clean checkout at the tested SHA | a person |
| release staging → main | `make promote TO=main ACCEPTED_BY="<name>" [VERSION=…]` | a person accepted it in staging; at least one new `changelog.d/` fragment, which becomes the release notes | a person |
| hotfix → main, then main → staging and main → dev | `make hotfix SLUG=…`, the cycle, then `make backmerge` | the change's own | a person |

A promotion PR's head is the stage branch itself, so the commit tested is the commit shipped. Its body records
`Tested SHA: <sha>`; `make check-prs` warns when the head moves past it. Merging it is the person's step. The agent never
writes `ACCEPTED_BY` for them, not even under `/epe-autopilot`. The `/promote` skill is the agent's procedure.

## Merge strategy
Promotions and back-merges use a **merge commit**, never squash or rebase. GitHub has no fast-forward PR, so a merge commit
whose second parent is the tested SHA is the closest thing. A squash leaves a commit on the later branch that the earlier one
never gets. From then on, `make flow` reports it as drift and `make promote` refuses until it is brought back. Change PRs into
dev can use whatever strategy the project prefers.

## Hotfix
1. `make hotfix SLUG=fix-x` creates `hotfix/fix-x` from the remote `main`, with no upstream, on a clean tree.
2. Run the normal cycle with its test. `branch-flow.py base` prints `main` for a `hotfix/*` branch, so the PR goes there.
3. Once a person merges it, run `make backmerge`. It opens main → staging and main → dev, skips a branch that already has the
   fix, and names any back-merge PR already open. The PRs come from `main` and not from the hotfix branch, because GitHub's
   «delete branch on merge» would close them.
4. `make flow` shows nothing missing once both are merged.

A fix that can wait goes the safe way: as a change to dev, promoted as usual.

## What `make flow` reports
- How many commits wait to be promoted from each stage to the next.
- **Drift**: non-merge commits a later stage has and an earlier one lacks. Each is listed with its fix: `make backmerge` for
  main, or a PR from staging to dev with a merge commit. The merge commits that promotions leave behind do not count.

## How an existing project adopts it
1. Bring the harness in: `make harness-update SRC=<harness>`. It adds `scripts/branch-flow.py`, the recipes and the
   `promote` skill. Your `harness.json` is yours and is not touched.
2. Make sure the three branches exist on `origin`. A person creates any missing one once, usually from `main`.
3. Add `branch_flow` to `harness.json`, with your names and your suite commands. Run `make flow`.
4. Set the remote's **default branch** to the dev branch. A `gh pr create` without `--base` then lands there too, and so do
   the tools that read `origin/HEAD`.
5. Turn on server-side **protection** for the three branches: changes only by PR, required status checks, and approvals on
   staging and main. On GitHub that is a branch ruleset; on Bitbucket, branch permissions and merge checks (enforcing merge
   checks is a Premium feature there). The harness's guard is local; the remote's protection is the one that holds.
6. Retarget open change PRs to dev: `make check-prs` prints `gh pr edit <n> --base <dev>` for each one on staging or main.

## What it does not do
It does not deploy, tag or publish releases. Tag `main` after the merge if your project uses tags. It does not configure
the remote's protection, and it cannot prove someone looked at staging. It records the name given and the tested SHA where
the person merging reads them.
