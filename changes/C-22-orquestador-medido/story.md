## C-22: the orchestrator, fixed where real runs measured it

**Origin:** Saúl Pérez (author), 2026-11-02, delegated to a headless session by an orchestrator, from children it ran that day:
«`orchestrate.sh deny` prohíbe `git merge *`. Eso bloquea integrar `main` en la rama propia. Dos hijas lo sortearon con `git pull
--no-rebase origin main`, que hace el mismo commit: el bloqueo estorba y no protege. Lo que debe prohibirse es fusionar HACIA una
rama protegida o de etapa, y `gh pr merge`» · «`resume` seguido de `wait` da STALLED al instante. Mide el silencio desde el mtime
viejo del jsonl (medido: 36403 s y 35984 s)» · «La hija deja el checkout principal en su rama. Pasó 4 veces y hoy solo se avisa» ·
«`check.sh` con argumentos distintos. C-10, C-12 y C-13 piden `<hooks-dir>`; el resto pide la raíz. Hijas y orquestador los
corrieron mal varias veces y hasta reportaron fallos falsos» · «El brief de orquestador en un repo público … una hija metió el
nombre de un cliente en una nota de inbox de este repo público» · «El mapa de AGENTS.md debe listar las recetas de C-20 y C-21».
**Triage:** change — small infrastructure, but it touches a guardrail (`guard-commands`, the deny list), two scripts and a new
recipe, so a story with criteria and a check (2026-11-02). Harness first: done in the mother, brought to projects with
`make harness-update`.

### Story
As the person who runs headless children with `/epe-orchestrator` on any stack, I want the guardrails to stop what really lands
on a protected branch and nothing else, the waits and the checkout to behave after a resume and at the end of a run, one command
that runs every change's check with its right argument, and a brief that keeps client names out of a public repo, so that children
stop working around the rules, nobody reads a false STALLED or a false failure, and I find my main checkout where I left it.

### Acceptance criteria

**AC1 — Merging into your own branch passes; merging onto a protected or stage branch does not.** Given a repo whose
`harness.json` has `protected_branches: ["main", "release"]` and `branch_flow: {"dev": "dev", "staging": "staging", "main":
"main"}`, When `orchestrate.sh deny` runs, Then it prints neither `Bash(git merge *)` nor `Bash(git -C * merge *)` and still
prints `Bash(gh pr merge *)`; and When the `guard-commands` hook (supervised) sees, on branch `improve/x`, `git merge main`,
`git merge --no-edit origin/main` and `git pull --no-rebase origin main`, Then it allows them; on `main`, `git merge improve/x`,
`git pull --no-rebase origin improve/x` and `git pull --rebase origin improve/x` are blocked, while `git pull --ff-only`, a bare
`git pull`, `git merge --ff-only origin/main`, `git merge --abort` and `git merge-base main HEAD` pass; from `improve/x`,
`git checkout main && git merge improve/x` and `git -C <a checkout on main> merge improve/x` are blocked; on `staging` (a stage
branch outside `protected_branches`) and on `release/1.2`, `git merge dev` is blocked; in the autonomous profile the same merge
on `main` warns instead.

**AC2 — A resumed child is silent from its resume, not from the old jsonl.** Given child `A` that finished with its
`A.jsonl` last written 10 hours ago (`touch` to 36000 s back), When `ORCH_STALL_S=6 ORCH_HEARTBEAT_S=3 orchestrate.sh resume A
<follow-up>` starts a child that writes nothing, Then the wait ends with `HEARTBEAT`, not `STALLED`; and a later `wait A` with
`ORCH_HEARTBEAT_S=30` ends with `STALLED A (<n> s …)` where `<n>` is under 60, never 36000.

**AC3 — The main checkout goes back to its branch when the child leaves it clean.** Given a child launched in a checkout on
`main` that switches to `feat/otra`, When it ends with a clean tree, Then the checkout is on `main` again, its meta records
`branch_end=feat/otra` and `branch_restored=main`, and the progress summary says it put the checkout back on `main` (no
«put it back» warning); When it ends dirty, Then the checkout stays on `feat/otra` and the summary warns as today; and When that
restored child is resumed, Then the child runs on `feat/otra` again.

**AC4 — `make checks` runs every change's check with its argument and gives one total.** Given this repo, When `make checks`
runs, Then every `changes/*/check.sh` (and `changes/_archive/*/check.sh`) runs with the argument its `Usage:` line declares —
`<hooks-dir>` gets `.claude/hooks`, a root (`<harness root>`, `[<harness-root>]`, `<raíz>`) gets the repo root —, one line per
check with its ok and WRONG counts and exit code, and a last line `N checks · <ok> ok · <wrong> WRONG · <f> failed`, exit 0 when
all pass; Given a fixture with one failing check, Then exit 1 naming it; Given a check with no `Usage:` line, Then it is not run,
it is named «declares no argument», and the exit is 1; `make checks LIST=1` prints each check and its argument without running
them.

**AC5 — The orchestrator's brief keeps client names out of a public repo.** Given `.agents/skills/epe-orchestrator/brief.md`,
When an orchestrator fills it for a repo whose `gh repo view --json visibility` says `PUBLIC`, Then its hard constraints say:
no client name of any project in files, commit messages, the PR, the inbox or the journal; the names live only in the brief, never
in the repo; and before every push, `git diff <base>...HEAD` and `git log <base>..HEAD --format=%B` grepped for those names print
nothing; and the skill's step 2 names that constraint.

**AC6 — The AGENTS.md map lists what C-17, C-20, C-21 and C-22 added.** Given `AGENTS.md § Repo map`, When someone reads the
`Makefile` line, Then it names `flow`, `promote`, `hotfix`, `backmerge`, `tag`, `track`, `track-check`, `design-prompt` and
`checks`; the `harness.json` line names `branch_flow`; the skills line names `promote` and `track`.

**AC7 — Released as 0.5.1, with its record.** Given the branch, Then `VERSION` and `harness.json → harness_version` say `0.5.1`,
`changelog.d/` and `memory/meta-improvements/` (status `applied`) have C-22's entries, the docs that described the old deny list
and the old warning say the new behaviour, and every neighbour check stays green (`make checks`).

### Notes
- Out of scope: other ways a protected branch moves without a push (`git branch -f`, `git update-ref`, `git fetch origin
  x:main`, `git rebase` while on main, `git commit` on main): named in the skill's «What the guardrails do not catch».
- Assumptions by delegation (Saúl Pérez, author):
  - The block on merging onto a protected branch lives in the `guard-commands` hook, not in the deny list: a deny rule is a
    glob over the command text and cannot know the current branch, so it can only deny every merge (today) or none. The
    hook reads the branch. The cost: with `ORCH_HOOKS_PROFILE=autonomous` it warns instead of blocking; a push to the
    protected branch stays denied, so the merge cannot leave the machine. The other option (keep `git merge *` denied and
    document `git pull --no-rebase`) lost because it is the workaround Saúl called useless.
  - A merge whose branch the hook cannot tell (a `-C` or `cd` it cannot resolve, like `$WT`) is blocked with the reason: one
    retry costs less than a merge onto main.
  - `git pull` on a protected branch passes when it only syncs that branch with its own remote (bare, `--ff-only`, or the
    same branch name); with another branch it is blocked.
  - A stopped child is treated like an ended one: its checkout goes back to the starting branch when clean.
  - `make checks` counts `ok`/`WRONG` lines and trusts the exit code; a check that cannot run (C-13 without `node`, exit 2) is
    a failure, not a skip (truly green allows none).
