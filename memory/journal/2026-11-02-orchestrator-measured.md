# 2026-11-02 · C-22 the orchestrator, fixed where real runs measured it

Saúl Pérez (author) brought six frictions measured in that day's headless children and delegated the change to a headless session
under `/epe-autopilot` (0.5.1, branch `improve/C-22-orquestador-medido`). The run was cut by the account's 5-hour limit after
the branch was created and resumed on 2026-11-03 from a clean tree; nothing had been written.

Claude (Opus 5.5) measured before designing:
- `guard-commands` had **no** merge rule. The only stop was the deny list's `git merge *`, which cannot see the branch, so it
  blocked the child's own `git merge main` and let `git pull --no-rebase origin main` through.
- The 12 existing checks are green on `main` with the right argument: 1178 ok, 0 WRONG.

Decided by delegation, his to veto (`story.md § Notes`):
- **The merge rule lives in the hook, not the deny list.** The hook reads the branch the command lands on, following `cd`,
  `git -C` and a `checkout` in the same command. Cost: under `ORCH_HOOKS_PROFILE=autonomous` it warns. The push to main stays
  denied, so the merge cannot leave the machine.
- **A merge whose directory it cannot resolve is refused**, with the reason. One retry is cheaper than a merge onto main.
- **Syncing a protected branch with its own remote passes.** That covers a bare `git pull`, `git pull origin main` and
  `git merge origin/main`, when origin is a remote.
- **A stopped child gets its checkout put back too.** When the checkout was put back, `resume` returns it to the child's branch
  first: its context says it was there.
- **`make checks` reads each check's existing `Usage:` line.** No new declaration format: all 12 already had one. A check without
  it fails unrun, and exit 2 is a failure, not a skip.

What the run taught: the first parser was a regex over segments split without quotes, and it was **less** safe than the
`git merge *` it replaced. The review (one round, three finders) found 16 real defects. The two high ones were a merge onto
main hidden by a heredoc `-m` message, the house style for commit messages, and one hidden by `timeout`/`if`/`!` before
`git`. The hook now tokenizes quote-aware and strips keywords and wrappers (150/150; 53 of the security finder's 55 payloads
blocked, the other 2 are named limits). One real haiku child (0.01 USD), run in a throwaway repo, confirmed the rule end to
end: `git merge main` on its own branch landed, and the merge onto main was refused. A guard moved from a deny glob to a parser
needs an adversarial pass with real payloads before it ships; this change had one.

Out of scope, named in the skill: a protected branch moved without a merge (`branch -f`, `update-ref`, `fetch x:main`, a rebase).
