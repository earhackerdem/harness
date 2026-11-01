- 2026-11-01 · 0.4.6 · **`/epe-orchestrator` and `scripts/orchestrate.sh`: one main session, one headless child per request**
  (asked by Saúl Pérez in odoo-harness, where the main session had done it by hand: two children in parallel, 54 and 45 min,
  ~22 USD each, PRs #36 and #37). Each child is a `claude -p` running `/epe-autopilot`, in the main checkout or in
  `../.wt-<repo>-<slug>` (`orchestrate.sh worktree` links `.env`, the profile and `--link` paths, and adds a symlinked dir to
  `info/exclude`). `launch` starts it detached with `--disallowedTools` derived from `harness.json` (merge, force, `reset --hard`,
  `branch -D`, `gh repo create/delete`, each protected branch, `blocked_commands` reduced to globs or an entry's own `deny`)
  and its hooks supervised; it refuses a dirty checkout and a second live child in it. **Every wait has a heartbeat** (Saúl,
  same day: a session waited ~3 hours for a wake-up that never came): `launch`, `wait` and `resume` exit within 15 min with
  `FINISHED`, `STALLED` (`ORCH_STALL_S`) or `HEARTBEAT`; `stop` kills a hung child; `resume` keeps its context and its rules.
  `progress` summarizes the stream-json (tokens once per message, tools, denials, branch left behind) without the raw
  transcript. `guard-commands` now refuses, in both profiles, a Claude Code Bash call that leaves work running (`&`, `nohup`,
  `disown`) without `run_in_background`; `HARNESS_PROFILE` overrides the profile, not the person (NAME/ROLE kept). Citers:
  AGENTS.md, CLAUDE.md, skills README, epe-autopilot, docs/epe-cycle.md, Makefile (`make orchestrate`), a `skill_hints` entry.
  Check: `changes/C-17-orquestador-headless/check.sh` (136 wrong on the red commit, 156/156 after; the review's round
  added 56 cases, 51 red first: 212/212 on macOS bash 3.2 and Linux).
