## C-17: a main session that orchestrates headless sessions, each running one request through /epe-autopilot

**Origin:** odoo-harness (DIC Consultores), 2026-11-01. Saúl Pérez (author): «Noto que te sueles llenar tu ventana de contexto,
entonces tenía la siguiente idea: configurar una Skill de autonomía con modo headless, es decir tú serías una sesión principal que
en modo headless pide a otra que se encargue de las peticiones, es decir tú serías el orquestador de orquestadores … procede de
forma autónoma». The same day the main session did it by hand and it worked: one brief per request, `claude -p` in the background,
two children in parallel (A, panel, main checkout: 54 min, 257 turns, 21.76 USD, PR #37 reviewed and archived; C, skills,
worktree: 45 min, 253 turns, 22.62 USD, PR #36), and the main session spent a few thousand tokens per child (the brief, three-line
progress summaries, the final check). The pieces lived in that session's scratchpad (`lanzar.sh`, `avance.py`, two briefs); an
earlier, narrower one exists in odoo-harness (`scripts/delegar.sh`, only for its `odoo-caso` skill, with `acceptEdits`).
**Triage:** change, bounded: a new skill (`epe-orchestrator`), a generic `scripts/orchestrate.sh` with its summarizer, one fix in
`_profile.py` (a forced profile keeps the person), citers. Harness first: done in the mother, brought to projects with
`make harness-update`.

### Story
As the person who drives several requests from one main session, I want that session to hand each request to a headless
session that runs `/epe-autopilot`, read its progress as a few lines and verify its PR before reporting, so that the main
session's context stays small, the children cannot do the irreversible, and each child's cost and outcome are measured.

### Acceptance criteria
**AC1 — The skill says when, where and how.** Given `.agents/skills/epe-orchestrator/SKILL.md`, When an agent reads it, Then it
finds: when to use it and when not (one small request does not pay ~20 USD and ~50 min); where each child runs (the main checkout,
or a worktree in a folder starting with «.», and what to link); the shape of the brief and the delivery contract (a brief template
next to it); launch in the background and wait for the notification without polling; how it reads progress and verifies before
reporting; concurrency (one child per checkout, shared resources, shared files declared in every brief); the measured cost; and
that the child runs `/epe-autopilot` while the main session orchestrates. `skills-check` passes and the symlink exists.
**AC2 — The forbidden list comes from harness.json.** Given a `harness.json` with `protected_branches: ["main", "release"]` and
`blocked_commands` with `\bjust\s+deploy-` and a regex that cannot be a glob, When `orchestrate.sh deny` runs, Then it prints
merge (`gh pr merge`, `git merge`, not `git merge-base`), force push (`--force`, `-f`, `+refspec`), `git reset --hard`,
`git branch -D`, `gh repo create/delete`, a push to each protected branch, `just deploy-*`, the same git rules with `git -C *`, and
on stderr names the regex it could not convert; an entry's explicit `deny` globs are used verbatim; with no `harness.json`, or
with `blocked_commands: []`, it still prints the base list (bash 3.2, `set -u`).
**AC3 — Launch, deterministic.** Given a fake `claude` in the PATH, When `orchestrate.sh launch <cwd> <brief> A` runs, Then the
fake runs in `<cwd>` with `-p <brief text>`, `--permission-mode bypassPermissions`, `--output-format stream-json`, `--verbose` and
`--disallowedTools` followed by every deny pattern, with `HARNESS_PROFILE=supervised` in its environment (the hooks block, not
warn); stdout lands in `$ORCH_DIR/A.jsonl`, stderr in `A.err`, and `A.meta` records cwd, branch at start and at the end, dirty
files and exit code. It refuses a dirty `<cwd>` and a second live child in the same `<cwd>`.
**AC4 — Progress without the raw transcript.** Given that `A.jsonl` (two events with the same `message.id`, tool uses, a
`result` with turns, duration, cost and a permission denial) and its `A.meta`, When `orchestrate.sh progress A` runs, Then it
prints tokens counted once per `message.id`, tools by count, the last tool and last text, the result line (turns, minutes, USD),
the denials, and a warning when the child ended on another branch or with a dirty tree; `--final` adds the child's final message;
no line of the raw JSON is printed; a missing child is a clear error, exit 1.
**AC5 — Worktree with what git does not carry.** Given a repo with `.env`, `.claude/profile.env` and an ignored `datos/`
directory, When `orchestrate.sh worktree c1 improve/x --link datos` runs, Then it creates `../.wt-<repo>-c1` on a new branch
`improve/x` from the default branch, links `.env`, `.claude/profile.env` and `datos`, and `git status` there is clean (the link is
added to `info/exclude`, because a `datos/` pattern does not ignore a symlink); an existing path is refused.
**AC6 — Portable.** Given macOS (bash 3.2), Linux and WSL, When the check runs the script with `/bin/bash`, Then everything above
passes, and the script uses no `mapfile`, `readlink -f`, `sed -i`, `date -I` or `declare -A`.
**AC7 — Written where people look.** Given AGENTS.md (map and skill table), the skills README, `epe-autopilot`, `docs/epe-cycle.md`,
the Makefile and `harness.json → skill_hints`, When someone looks for how to delegate a request headless, Then each points to
`epe-orchestrator`; the hint fires for «orquestador de orquestadores» and «modo headless» and stays silent for «revisa el PR 12»;
version 0.4.6, a changelog fragment and the meta-improvement are in place.

**AC8 — No wait without a heartbeat** (added mid-cycle, Saúl Pérez, 2026-11-01: «en esta misma sesión pasaste casi 3 horas
esperando a una respuesta … ¿hay forma de exigir que cuando espere respuestas valide cada 15 minutos para no frenarse por esperar
una respuesta que nunca llega?»). Given a fake `claude`, When `launch` starts it, Then the child runs detached and `launch` itself
waits at most 15 min and exits with ONE line: `FINISHED <n>` (a fake that ends), `STALLED <n>` (a fake that hangs, its jsonl
silent for `ORCH_STALL_S`, configurable), or `HEARTBEAT` with a summary line per live child (a fake that keeps writing, after
`ORCH_HEARTBEAT_S`); `orchestrate.sh wait [<name>...]` does the same for children already running, says `IDLE` when none runs,
and caps a heartbeat above 900 s at 900 s; `stop <n>` kills a stalled child and records it; `resume <n> <follow-up.md>` runs
`claude -p --resume <session id>` with the same deny list and hooks profile, appends to the same jsonl and refuses a running
child. And Given a Claude Code `Bash` call that leaves work running past the command (`… &` at the end with no `wait`/`kill`,
`nohup`, `disown`) without `run_in_background: true`, When `guard-commands` runs, Then it is refused in both profiles naming
`run_in_background`; with `run_in_background: true`, `server & curl …; kill $!`, `a && b`, an `echo "… &"`, or a Cursor payload,
it passes. The skill and `/epe-autopilot` say it in one line each.

### Notes — exploration (accepted by delegation of Saúl Pérez, author)
| AC | State | Anchor |
|---|---|---|
| AC1 | ❌ new | no skill mentions headless or `claude -p` (`grep -rn "headless\|claude -p" AGENTS.md docs .agents memory`: none, 2026-11-01) |
| AC2 | 🟡 partial | the rules exist as regex in `.claude/hooks/guard-commands.py:26-43`; the scratchpad `lanzar.sh` hard-coded them per project |
| AC3 | 🟡 partial | `lanzar.sh` (scratchpad, 2026-11-01) with `exec`: no meta, no lock, no dirty check |
| AC4 | 🟡 partial | `avance.py` (scratchpad): tokens per `message.id`, tools, last text, result; no denials, no branch check |
| AC5 | ❌ new | done by hand in odoo-harness (`../.wt-skills-por-version`) |
| AC6, AC7 | ❌ new | — |

Re-measured here, not remembered:
- **[VERIFIED] the result event** (odoo-harness `A.jsonl`, last line, 2026-11-01): `type: result`, `subtype`, `num_turns`,
  `duration_ms`, `total_cost_usd`, `result`, `is_error`, `permission_denials`, `usage`. The docs only say «a result message with
  the final response text, cost, and session metadata» (code.claude.com/docs/en/headless, read 2026-11-01).
- **[VERIFIED, docs 2026-11-01]** `*` may stand mid-pattern (`Bash(git * main)`) and `Bash(ls *)` also matches bare `ls`;
  deny rules apply when any subcommand matches; «deny rules block in every mode, including `bypassPermissions`»; a `-p` session
  runs the project's hooks even in an untrusted folder, and project `permissions.allow` apply only after the trust dialog
  (code.claude.com/docs/en/permissions, /permission-modes, /headless). Matching is on the literal text, hence the `git -C *`
  variants; `Bash(git merge*)` would also match `git merge-base`, which `/epe-autopilot` step 0 runs, hence `git merge *`.
- **[VERIFIED] the trust warning**: `A.err` and `C.err` (2026-11-01) say «Ignoring 31 permissions.allow entries from
  .claude/settings.json: this workspace has not been trusted».
- **[VERIFIED] a worktree's hooks read the main checkout's `profile.env` and `harness.json`** (`.claude/hooks/_config.py:59-70`,
  `root()` uses `--git-common-dir`): a temp repo with the profile only in the main checkout, `profile.py` run with the worktree as
  cwd, prints «You work with Prueba (tester) · PROFILE=autonomous» (2026-11-01). So, in the mother at 0.4.5, «without the profile
  the child starts supervised» does not reproduce; linking it stays harmless and helps a project whose fork reads it from the cwd.
  The flip side, written in the skill: a child's own change to `harness.json` does not reach its hooks until merged.
- **[VERIFIED] `HARNESS_PROFILE` drops the person**: `_profile.read_profile` returns only `{"PROFILE": …}` when it is forced
  (`.claude/hooks/_profile.py:19-21`), so a child forced to supervised would lose NAME and ROLE.

Citers of the forbidden list and the profile: `guard-commands.py`, `_profile.py`, `profile.py`, C-10 `check.sh` (forces
`HARNESS_PROFILE=supervised`; unaffected: it only needs the block).

### Notes — plan (Status: APPROVED)
Approved: 2026-11-01, by delegation of Saúl Pérez (author): «Corre el ciclo con /epe-autopilot de punta a punta y sin pausas».
- **Touches:** `.agents/skills/epe-orchestrator/{SKILL.md,brief.md}`, `.claude/skills/epe-orchestrator` (symlink),
  `scripts/orchestrate.sh`, `scripts/orchestrate-progress.py`, `.claude/hooks/_profile.py` (a forced profile keeps NAME/ROLE),
  `epe-autopilot`, AGENTS.md, skills README, `docs/epe-cycle.md`, Makefile, `harness.json`, VERSION, changelog.d, journal,
  meta-improvement.
- **Does not touch:** `guard-commands.py` (its regex stay the second layer), the other hooks, odoo-harness (it gets this with
  `make harness-update`), `scripts/delegar.sh` there.
- **Decision affected:** none in `memory/decisions/`; no `memory/closed/` verdict covers headless sessions (`make closed`).
- **Gate:** `changes/C-17-orquestador-headless/check.sh .`, red on 0.4.5, green here, run with `/bin/bash`.
- **Tickets:** single (red committed as `test:`, then green by the same session).

### Notes — assumptions by delegation
- **Skill name `epe-orchestrator`** (Saúl's suggestion); the alternative `epe-headless` names the mechanism, not the role.
- **The child's hooks run supervised** (`HARNESS_PROFILE=supervised`, `ORCH_HOOKS_PROFILE=autonomous` to opt out): with
  autonomous they only warn, so the deny list was the only gate; supervised turns `guard-commands` (which also reads
  `blocked_commands` as regex) into a second, blocking layer. `/epe-autopilot` already approves its plan by delegation, so
  `gate-plan` does not stop it. Lost: nothing the delegation covers. The alternative (deny list only) was what was measured.
- **The forbidden list is globs derived from the regex, not the regex**: Claude Code's deny rules are globs. A regex that does
  not reduce to one (alternation, classes) is named on stderr and left to the hook; an entry may carry `deny: [globs]`.
- **Outputs in `$ORCH_DIR`** (default `.harness/orchestrate/` of the orchestrating checkout, already ignored): the orchestrator's
  scratchpad also works; never inside the child's checkout.
- **Worktree folder `../.wt-<repo>-<slug>`**: as both measured runs did (odoo-harness `../.wt-skills-por-version`, this repo's
  `../.wt-harness-c18`); the leading dot keeps it out of listings of the projects folder.
- **No real model call in the check**: a fake `claude` writes a sample stream-json; the deny syntax rests on the docs above.
