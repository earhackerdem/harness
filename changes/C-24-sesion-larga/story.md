## C-24: the long session, said out loud

**Origin:** Saúl Pérez (author), 2026-11-04, via the orchestrating session: he pasted Claude Code's usage report for his machine
(«Start fresh when you switch tasks · run /clear» 73 %, «Stop sessions you no longer need · some ran 8 hours or more» 39 %,
«Give subagents a cheaper model» 49 %, «Run /epe-autopilot on a cheaper model» 21 %, «Turn off skills you don't use · 16k tokens per
request» 18 %) and asked: «revisa que puedes hacer y si esto merece una metamejora procede».
**Triage:** change — touches a hook, a skill and a research record, and adds a check; needs a story with criteria (2026-11-04).
Harness first: done in the mother, brought to projects with `make harness-update`.
**Track:** none (the mother has no lane).

### Story

As the person who steers long Claude Code sessions (an orchestrating main session above all), I want the session to tell me when it
has compacted too many times and to propose `/epe-memory` + `/clear`, so that I stop paying for a context that keeps growing and
re-compacting when everything that matters already lives in the repo.

### Description

Measured 2026-11-04 in a derived project (Claude Code 2.1.317), cost weighted by token type (input 1, cache write 1.25, cache read
0.1, output 5, once per `message.id`): the orchestrating main session, on Opus with **21 compactions**, was 34 % of 24 hours' spend; its
transcript was 111 MB, the next one 8 MB. The headless children already ran on Sonnet (29.5 % and 9 % for the two largest).
`memory-compaction.py notify` already counts compactions but only «since the last memory sweep», across sessions, and never suggests
starting over. The usage report's skill advice, in turn, turned out not to save tokens (see AC3).

### Acceptance criteria

**AC1 — `notify` counts the CURRENT session's compactions and, from a threshold, asks for a fresh start.** Given a fake `HOME` whose
`~/.claude/projects/<slug>/compactions.jsonl` (slug from the resolved cwd) holds 3 rows with `session_id` S and 1 row of session T, When
`memory-compaction.py notify` runs with `{"cwd": …, "session_id": "S"}` on stdin, Then, besides the unchanged sweep notice, a line says
`3 compactions in this session` and asks the agent to tell the person, when it closes the step in progress, to run `/epe-memory` and then
`/clear` or start a new session because the state lives in the repo. With 2 rows of S, no new line. With a sweep recorded after the 3
rows (`last-sweep` newer), the sweep notice is gone and the new line stays. The threshold is the named constant
`LONG_SESSION_COMPACTIONS = 3` (an assumption of the author of this change, see Notes). With no `session_id` on stdin, with a
non-string one, or with no row of that session, nothing new is printed and the output is byte-identical to 0.5.2's (checked against
`git show origin/main:.claude/hooks/memory-compaction.py` on the same fixture). Malformed stdin, garbage lines in the log, or a missing
log: exit 0. `mark` and `swept` are untouched.

**AC2 — `epe-orchestrator` closes the main session too.** Given `.agents/skills/epe-orchestrator/SKILL.md`, Then its report step says:
when reporting a batch, if the session carries ≥ 3 compactions or this is not its first batch, it proposes `/epe-memory` + `/clear`
(only when no child is still live, and naming the `ORCH_DIR` the next session needs), and the next batch starts in a new session that
reads the repo.

**AC3 — The skill-list cap is on record.** Given `memory/research/models-and-cost.md`, Then a dated section holds, with the numbers: the
list is capped (`/context`: «Skills 10k» of 1M, ≈ 1 %); 8 unused skills at `name-only` went from 1 260 to 160 tokens and the total stayed
~10k because truncated descriptions filled the gap; switching a plugin off left 9.9k; hence `skillOverrides: name-only` chooses what is
visible and does not save tokens while the list is full; the source (Claude Code 2.1.317 measurement and
code.claude.com/docs/en/skills), the date 2026-11-04, n = 1, **[VERIFIED]**/**[OPINION]** marked, and the report's «16k per request»
set beside the 10k, not reconciled.

**AC4 — Citers and release.** Then `docs/memory.md` and `CLAUDE.md`'s `memory-compaction.py notify` row say the new behaviour; the hook's
docstring no longer says «only if a sweep is pending»; `VERSION` and `harness.json → harness_version` say `0.5.3`; `changelog.d/` and
`memory/meta-improvements/` (status `applied`) have the entry; the journal has C-24; the older check that pins `0.5.2` accepts later
versions; `make checks` is green with its total.

**AC5 — The repo stays public-clean.** Then the diff against `origin/main` and its commit messages contain no client or company name
(the private ones are listed in the author's global instructions; the check greps for them), and no file under
`.agents/skills/epe-4-review/` or `~/.claude/` is written.

### Notes

**Assumptions by delegation (Saúl Pérez, author):**
- The threshold 3 is the author's guess from one measurement (21 compactions, 34 %); by delegation the constant is named so it is one
  edit to change. Why not 5+: by then the cost is spent; why not 1-2: one compaction is normal.
- The count is by `session_id` of the SessionStart input; when it is absent, or the log has no rows of that session (Cursor's wiring
  here has no PreCompact hook, so nothing writes rows; corrected after the review, which found the first wording unverified), the line
  simply does not appear. The other option, falling back to the transcript path, was rejected: it is not in SessionStart input.
- The notice goes to the agent, not the person (hooks cannot talk to the person), so the line asks the agent to relay it at a natural
  stop rather than interrupt a step.
- Not in scope: cheaper models for subagents (measured in a derived project: no saving; `models-and-cost.md` has the generic part),
  `/epe-autopilot` on a cheaper model (C-19/C-23 already do), turning off skills (AC3 explains why not).
- Hooks exit 0 always; the only new reading is of a file the hook already read.
