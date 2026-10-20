# Validation — C-03-triage

For: Saúl Pérez (author). Where: this repo, a terminal and the agent.

## What changes, in one sentence
Before any work, `/triage` tells you in four lines which rung a request needs and why, and the story records it.

## Check steps

### AC1, AC4 — The skill answers in four lines
1. In the agent, type `/triage fix the typo in README`.
- [ ] You get `Triage: nothing — …`, `Next: edit and verify`, no files created.
2. Type `/triage build a login endpoint with rate limiting for the API`.
- [ ] `Triage: change — …` (or `brief` with the condition named), `Next: make epe-new SLUG=…`, `Execution hint: test→impl`.

### AC2 — The story carries the verdict
1. Open `.agents/skills/epe-0-new/templates/development/story.md` and `…/content/story.md`.
- [ ] Both have a `**Triage:**` line under `**Origin:**`.

### AC3 — The hint fires only when it is skipped
1. In a project generated with `make new`, with no `.epe/active`, write "please add a login endpoint".
- [ ] The hook suggests `Skill(triage)`.
2. Run `make epe-new SLUG=x` and write the same prompt in a new session.
- [ ] No triage hint.

### AC5 — Everything green
1. `make doctor && make skills-check` here and in the two content projects.
- [ ] 15 skills · 0 errors; doctor green.

## What it does NOT do yet (boundary)
- It does not block anything: a request can still skip triage. The gate stays `gate-plan` on `code`.
- The skill has not been exercised on a real request in a real project yet; the first one is the test.

## How to report a problem
AC number and the output.
