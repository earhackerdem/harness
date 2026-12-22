---
date: 2026-11-03
state: partial
anchor: journal: 2026-11-02 · C-22 the orchestrator, fixed where real runs measured it
---
C-22 review: what still moves a protected branch past `guard-commands`: a merge source read from stdin (`echo x | xargs git -C <main> merge`), `git cherry-pick` on main, and `git pull origin x:main` from your own branch (it fast-forwards main)

**Verdict and why:** deferred, and named in the skill's «What the guardrails do not catch». They are in the same class as the
out-of-scope ones in C-22's story: `branch -f`, `update-ref`, `fetch x:main`, and a rebase or a commit while on main. None of
them leaves the machine, because the push to main stays denied, and the PR is the third layer. Reopen if a child is seen doing
one of them. The likely fix then is a `reference-transaction` git hook, which sees every ref update whatever command made it.

**Reopened by C-35 (2026-12-21), new evidence:** the premise «the push to main stays denied» did not hold. An audit run
inside a project fed `git push` (no refspec) on `main` to the real guard and it passed, and the project's GitHub `main`
had no protection or ruleset, so nothing stood between that push and the remote. C-35 blocks a bare push, `--all` and
`--branches` on a protected branch, and `make doctor` now warns while the default branch has no ruleset and prints the
command to add one. Still open, same class as before (🧩 only these instances): local ref moves (`branch -f`,
`update-ref`, `fetch x:main`, `cherry-pick` or a commit while on main). The server ruleset is the fix that covers them
all, not more parsing.
