## C-35: the guardrails an agent cannot write for itself

**Origin:** Saúl Pérez (author), 2026-12-21, after an adversarial audit of harness 0.5.12 run *inside* a project
(GlobalHealth), where every claim was probed by feeding payloads to the real hooks: «me interesa que resuelvas todos los
puntos encontrados». The audit, with the probe results, is in this session's transcript; its findings are quoted per
criterion below as **[Fn]**.
**Triage:** change — several hooks, a new hook, scripts, a git hook, a CI workflow, skill lines and a minor release
(2026-12-21).
**Track:** none (the mother has no lane).

### Story
As the person who approves plans and merges PRs, I want the gates that stand for *my* decisions to be ones the agent
cannot satisfy by writing a line, flipping a file or rephrasing a command, so that a drifting or over-eager agent stops
at the gate instead of walking through it, and so that a tired approval from me is not the only thing between a bad
change and `main`.

### Acceptance criteria

**Approval anchored to a human prompt** [F-C1, F-A5]
- **AC1** Given an *attended* session (`CLAUDE_CODE_SESSION_ATTENDED` is not `0` and `CLAUDE_CODE_ENTRYPOINT` does not
  start with `sdk-`; other harnesses, which set neither, count as attended) whose `.epe/active` names a change with a
  plan file, When the person submits a prompt containing «plan approved» (or «plan aprobado»), Then
  `<git common dir>/harness/approvals.jsonl` gets one line `{kind: plan, change, sha256 of the plan without its
  Status:/Approved: lines, ts, session}`. Given a headless prompt (`claude -p`, measured 2026-12-21: `sdk-cli`,
  attended `0`), nothing is recorded.
- **AC2** Given an attended prompt that starts with `/epe-autopilot` or `/epe-orchestrator`, Then a line
  `{kind: delegation, skill, ts, session}` is recorded.
- **AC3** Given `Status: APPROVED` in the active plan but no plan record for its normalized hash and no delegation
  younger than 12 h, When the agent edits a `code` path, Then `gate-plan` blocks (supervised) or warns (autonomous)
  with «the person writes "plan approved"». Given the record, the edit passes. Given the plan edited after approval
  (any line other than Status:/Approved:), it blocks again. Given a delegation younger than 12 h, it passes.
- **AC4** Given `.epe/active` holding an absolute path, a `..` segment, or a path outside `changes_dir` and
  `openspec/changes`, Then `gate-plan` blocks with the reason. Given it names a folder that does not exist, the
  message says so and names the archived folder of the same slug when one exists. An archived plan whose content was
  approved still passes (the hash does not depend on the path; `/epe-6-archive` step 6 keeps working).
- **AC5** Given `epe-autopilot`'s description, Then it no longer triggers on «como los últimos PRs» / «procede como con
  las tareas anteriores»-style phrases, and the skill says the delegation exists only through the literal slash
  command, which `gate-plan` checks.

**The harness does not switch itself off** [F-C2, F-A2]
- **AC6** Given `PROFILE=supervised` at SessionStart, When `.claude/profile.env` changes to `autonomous` during the
  session (by any tool), Then every hook of that session still blocks, and says the change applies from the next
  session. `HARNESS_PROFILE` in the environment keeps working as today.
- **AC7** Given the `harness.json` read at SessionStart, When it changes during the session, Then the hooks use the
  stricter of both: `code`, `tests`, `test_config`, `protected_branches` and `blocked_commands` are the union; `exempt`
  the intersection. Given a `harness.json` that does not parse, Then the snapshot is used and the hooks say so; with no
  snapshot either, `gate-plan` blocks code edits with «harness.json does not parse».
- **AC8** Given a project (it has `.agents/harness-manifest.json`), When the agent edits a file the manifest lists,
  Then `gate-plan` blocks (supervised) or warns (autonomous), pointing at `memory/meta-improvements/`. The mother
  template (no manifest) is untouched.
- **AC9** Given a Bash command that writes `.claude/profile.env`, `.claude/settings*.json` or the approvals ledger
  (redirection, `tee`, `cp`, `mv`, `sed -i`, an interpreter's inline code naming the path), or runs `make profile`,
  Then `guard-commands` blocks it in both profiles.
- **AC10** Given a hook that raises, Then the call proceeds with a visible warning «<hook> crashed (<type>): this call
  was NOT checked», never in silence.

**Pushes and merges, server side first** [F-C3, F-M1]
- **AC11** Given the current branch is protected, When the agent runs `git push`, `git push origin`,
  `git push origin HEAD` or `git push -u origin HEAD`, Then `guard-commands` blocks; on `feat/x` the same commands pass.
- **AC12** Given `python3 -c "…['git','push','--force']…"`, `node -e` with the same, `$g push --force`,
  `git config alias.p push` (an alias for push, merge, reset or branch), `gh api graphql` with `mergePullRequest` or
  `enablePullRequestAutoMerge`, `curl`/`wget` to `…/pulls/<n>/merge`, `git commit --no-verify` or
  `git push --no-verify`, Then it blocks.
- **AC13** Given `grep -n 'git push --force' docs/x.md`, `rg "a|gh pr merge" docs`, `echo "gh pr merge"` and
  `git commit -m "docs: explain git push --force"`, Then they pass (quoted text is data unless it is an interpreter's
  or a shell's inline code). Every earlier change's check keeps passing.
- **AC14** Given `gh` authenticated and the default branch without protection or ruleset, Then `make doctor` warns
  and prints the `gh api` command that adds one; offline or without `gh`, it says it could not check.

**Project rules that work, destructive commands that stop** [F-A1, F-M5]
- **AC15** Given `blocked_commands: ["alembic downgrade"]` (strings), Then `alembic downgrade -1` is blocked with
  «blocked by harness.json»; objects `{pattern, reason}` keep working; an entry that does not compile makes
  `make doctor` fail naming it; `orchestrate.sh deny` reduces string entries too.
- **AC16** Given `rm -rf`, `rm -fr` or `rm -r -f` on `.`, `~`, `*`, the project root or a path holding tracked files,
  Then it blocks; on an untracked path (`node_modules`) or a temp dir it passes. `git clean -f…`,
  `git stash drop|clear`, and `git checkout -- <p>` / `git checkout .` / `git restore <p>` when `<p>` has uncommitted
  changes, block; on a clean path they pass.

**Tests: the barrier and the proof** [F-A3, F-A4]
- **AC17** Given the `implementer` role, When it runs `perl -pi … <test>`, `python3 -c "open('<test>','w')…"`,
  `git apply <patch>`, `git checkout <ref> -- <test>` or `git restore --source=<ref> <test>`, Then it blocks.
- **AC18** Given `harness.json → test_config: ["frontend/playwright.config.ts"]`, Then an implementer editing it is
  blocked like a test, and `make tdd-check` diffs it like a test.
- **AC19** Given a `test:` commit that also touches non-test `code`, Then `make tdd-check` fails. Given a `test:`
  commit after the first implementation commit that modifies or deletes a test file present before it, Then it fails
  unless the change's `evidence.md` cites that commit's short sha. The plain case (red first, tests unchanged since)
  still passes.
- **AC20** Given `make install-hooks`, Then a `pre-commit` git hook refuses a commit with staged `code` paths and no
  approved plan (AC3's rule) under supervised, warns under autonomous, and never blocks without `code` staged.
- **AC21** Given the harness's `.github/workflows/harness-gates.yml` in a project, When a PR runs, Then it runs
  `make doctor` and `scripts/harness-gates.py --base <base>`: `tdd-check` and `validation-check` for each change folder
  the diff touches (as their own rules say: test→impl groups, development flavor, mvp lane skips), and fails when the
  diff touches a manifest-listed file from a branch that is not `improve/*`.

**Review memory and the browser** [F-M2, F-M4, S2]
- **AC22** Given `make closed`, Then by default it prints one line per verdict (date · state · title · path) and
  `FULL=1` prints today's full index; entries added or changed on the current branch against its base are marked
  «new in this branch: not binding for this review». `guard-review-brief` accepts either form.
- **AC23** Given `javascript_tool`, alone or inside `browser_batch`, whose code holds an absolute http(s) URL to a host
  `guard-browser` would not navigate to, or assigns `location` / calls `window.open` with one, Then it blocks in both
  profiles; DOM-only code passes.

**Other IDEs, the pointer, the release** [F-M3, F-M6, F-M7]
- **AC24** Given `make doctor`, Then it prints which guard each configured IDE runs (from `.claude/settings.json`,
  `.github/hooks/guardrails.json`, `.cursor/hooks.json`, `.agents/hooks.json`), and Cursor's session start says it has
  no pre-edit gate (the pre-commit hook of AC20 is the net there).
- **AC25** Given `make track TO=quality APPROVED_BY=…` or `make promote TO=main ACCEPTED_BY=…` run inside an agent
  (`CLAUDECODE=1`), Then it requires an attended prompt recorded in the last 24 h that contains the same name; from the
  person's own terminal nothing changes.
- **AC26** Given the release, Then 0.6.0 in `VERSION` and `harness.json`, a changelog fragment, a meta-improvement
  `applied`, CLAUDE.md's hook table, AGENTS.md and `docs/ides.md` updated, the closed verdict
  `2026-11-03-c22-merge-rule-limits` reopened with the new evidence, and no client or company name in the diff.

### Not in this change (and why)
- **S1** dropping the merge guard: a project without a ruleset would lose its only check (AC14 nags for the ruleset).
- **S3–S5** trimming narrative out of skills, the tester's scenario inventory, `skill-nudge`: opinions, and several
  checks grep the current skill text. Own change, recorded in the inbox.
- Adding rulesets on GitHub: outside the repo, the person decides (AC14 prints the command).
- GlobalHealth's own follow-up (`harness-update` to 0.6.0, `test_config`, its `.epe/active`): its own PR after this one.
