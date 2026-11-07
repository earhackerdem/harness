## C-26: provenance in the commit

**Origin:** Saúl Pérez (author), 2026-11-06, after the ODD experiment: «dejar rastro en los PRs de la versión del harness, del flujo seguido, del proveedor (claude, copilot), el modelo, el effort … para saber exactamente si un commit añadió un error que no vimos y qué flujo siguió». Asked to proceed with the hook path.
**Triage:** change — a new hook, a git hook, scripts, skill lines and a release (2026-11-06).
**Track:** none (the mother has no lane).

### Story
As someone who finds, weeks later, a defect that no review caught, I want each commit to say which harness version, profile, flow, agent, model and effort made it, so that I can tell whether the defect came from a flow or a model I should stop trusting for that kind of work.

### Acceptance criteria
- **AC1** Given a clone, When `make install-hooks` runs, Then a `commit-msg` git hook exists (also in worktrees, where hooks live in the common dir).
- **AC2** Given a Claude Code session, When the stamp hook runs on SessionStart, UserPromptSubmit or a Bash call, Then `<git dir>/harness-stamp.json` holds the model, effort, Claude Code version and entrypoint of the last real assistant record of the transcript's tail (not the synthetic one, not an older one), and a new session starts without the previous one's model, effort or flow.
- **AC3** Given any failure (garbage input, missing transcript, no git repo, missing message file), Then the hook and the script exit 0 and print nothing: a commit is never blocked by provenance.
- **AC4** Given a fresh stamp with the flow declared, When a commit is made, Then its message ends with the trailers `Harness`, `Profile`, `Flow`, `Agent`, `Model`, `Effort` (git reads them as trailers; an existing `Co-Authored-By` stays) and an amend does not duplicate them.
- **AC5** Given a stamp older than the TTL, or none, Then only `Harness` and `Profile` appear (absent means «not an agent we saw»); given an agent with no declared flow, `Flow: unknown`; `HARNESS_FLOW`, `HARNESS_AGENT`, `HARNESS_MODEL`, `HARNESS_EFFORT` fill what the stamp cannot (other harnesses).
- **AC6** Given a merge commit, Then it gets no trailers.
- **AC7** Given a branch, When `make provenance` runs, Then it prints one line per distinct provenance with its commit count, and the commits with none.
- **AC8** Given the harness, Then the stamp hook is registered in `.claude/settings.json` and `.github/hooks/guardrails.json`; `make doctor` warns when the git hook is missing; `orchestrate.sh` gives the child `HARNESS_FLOW=epe-autopilot`; `epe-new.sh`, `epe-autopilot` and the fix recipe declare their flow; the PR template has a `## Provenance` block; AGENTS.md states the rule and that squash drops the trailers.
- **AC9** Given the release, Then 0.5.5 in `VERSION` and `harness.json`, a changelog fragment, a meta-improvement `applied`.
- **AC10** Given the changed files and commit messages, Then no client or company name appears.
