# Evidence — C-17-orquestador-headless

## Red before green
`check.sh .` on the red commits (code of 0.4.5, no implementation):
- `3a8033b` (AC1-AC7): 105 WRONG, 11 ok;
- `test(C-17): rojo AC8` (AC1-AC8): **136 WRONG, 20 ok**, exit 1. Of AC8, 27 of 36 WRONG; the 9 ok are the cases that must
  pass (nothing judged them yet), the silent ones, and `git merge-base` staying allowed.

After the red commits, three test-harness fixes, none of which loosens a criterion:
- `$out` from AC3 was overwritten before AC8 read it (saved as `outA`);
- a `case` inside `$(…)` that bash 3.2 cannot parse gave false oks (rewritten);
- `G.meta` borrowed the check's own pid and would have kept a later `wait` busy for 15 min (removed after use).

## Green
`check.sh .` on this branch: **156/156 ok**, exit 0, run with `/bin/bash`:
- macOS, GNU bash 3.2.57;
- Linux (Debian, `python:3.12-slim` with git, GNU bash 5.2.37), the repo mounted read-only, also 156/156.

WSL is that same Linux userland: it was not run on WSL itself.

| AC | Cases | Result |
|---|---|---|
| AC1 | SKILL.md, skills-check, symlink, brief template (BLOCKED, shared files), 14 things the skill must name | ✅ |
| AC2 | 21 deny rules printed (merge not `merge-base`, force in 6 forms, reset/branch -D/repo, both protected branches, `git -C *`, `just deploy-*`, explicit `deny`); the non-glob regex named on stderr; no harness.json; empty lists under `set -u` | ✅ |
| AC3 | fake `claude` runs in `<cwd>` with `-p <brief>`, bypass, stream-json, verbose, `--disallowedTools` last, hooks `supervised`; `.jsonl/.err/.meta`; budget and model; refuses an existing name, a dirty tree, a second live child; a dead child's meta does not block; a forced profile keeps NAME/ROLE | ✅ |
| AC4 | tokens once per `message.id` (14/14/300/20), tools, last tool and text, session id, result line, denial, branch-left-behind warning, no raw JSON or tool output, `--final`, running child, missing child → exit 1 | ✅ |
| AC5 | `../.wt-proj-c1` on `improve/x` from `main`, `.env`/profile/`datos` linked, `git status` clean, `/datos` in `info/exclude`, existing path refused | ✅ |
| AC6 | `bash -n`; no `mapfile`/`readarray`/`readlink -f`/`sed -i`/`date -I`/`declare -A`/`${x,,}`; summarizer compiles | ✅ |
| AC7 | AGENTS.md (table, map), skills README, epe-autopilot, docs/epe-cycle.md, `make orchestrate`, hint fires ×3 / silent ×2, 0.4.6 in VERSION and harness.json, changelog, meta-improvement `applied` | ✅ |
| AC8 | the cases below | ✅ |

AC8 cases:
- an ending child → `FINISHED A`;
- a hung child → `STALLED H` in ~2 s while it still runs, then `stop` kills it and records `rc=stopped`;
- a writing child → `HEARTBEAT` with `child Q` and no raw JSON; `wait Q` → `FINISHED Q`;
- `wait` with none running → `IDLE`, and a heartbeat of 5000 s is capped at 900;
- `resume A` → `--resume s1`, the same deny list, supervised hooks, appended (2 results); a running child is refused;
- `guard-commands` refuses `… &`, `nohup`, `& disown` in both profiles;
- it lets through `run_in_background: true`, `server &…kill $!`, `a && b`, `echo "… &"`, `… & wait` and a Cursor payload;
- the skill names `nohup`/HEARTBEAT/STALLED/`ORCH_STALL_S`/`orchestrate.sh wait`, and epe-autopilot has the rule.

## Measured on the real tool (Claude Code 2.1.303, 2026-11-01)
A background Bash command that starts a process detached with `setsid` and a plain `( … ) &`:
- **killed by its timeout** (5 s): neither process wrote its file 15 s later;
- **exiting by itself**: both wrote it.

So `launch`/`wait` return within 15 min and run with a 20-min tool timeout. The child outlives them, and `stop` kills its
process group.

## Other checks
- C-10 `check.sh .claude/hooks` 11/11;
- C-11 35/35, C-14 24/24, C-15 22/22, C-16 38/38 (`check.sh .`);
- C-12 9/9 and C-13 6/6 (`check.sh .claude/hooks`);
- `skills-check.py` 18 skills, 0 errors;
- `scripts/doctor.sh` «everything checks out»;
- `check-memory.py` no leads;
- `py_compile` of `guard-commands.py`, `_profile.py`, `orchestrate-progress.py`.
