## C-03: One skill that triages a request before any work starts

**Origin:** a conversation with Saúl Pérez (author) on 2026-10-08, after C-02: "skills whose only job is to evaluate the request: one that decides whether it can go straight to EPE, another whether it must go through a PRD".

### Story

As the person working with the agent on any project of this harness,
I want a cheap `/triage` that reads my request, walks the calibration ladder and tells me the rung, the reason and the next command, and leaves that decision written in the story it opens,
so that the ladder in `AGENTS.md` stops depending on the agent remembering it, and over-process (a PRD for a typo) is as visible as under-process (code without a story).

### Acceptance criteria

**AC1 — One skill walks the whole ladder**
Given a request in chat,
When `/triage` runs,
Then it answers in one message with `Triage: <rung> — <reason>`, `Next: <command or skill>`, an `Execution hint` (development only) and at most two open questions; the rungs are: nothing · change · brief · PRD · codebase-context, plus routing to review, memory or retro when the request is not new work; it does no work and creates no files.

**AC2 — The decision is written where it is reviewed**
Given `/triage` lands on a change,
When the change folder is opened,
Then `story.md` carries a `**Triage:**` line (rung, reason, date) next to `Origin:`, in both flavors' templates.

**AC3 — Suggested only when it is skipped**
Given a prompt that looks like new work (build, add, fix, write, implement…),
When there is no `.epe/active`,
Then the `skill-nudge` hook suggests `Skill(triage)` once per session; with an active change it stays silent for `triage` (other hints unaffected).

**AC4 — Lower rung wins; "nothing" is legitimate**
Given a request that fits two rungs,
When `/triage` decides,
Then it picks the lower rung and names the condition that would move it up; a typo, a question or a memory entry returns `nothing` with the instruction to edit and verify.

**AC5 — Everything stays green**
Given the three repos,
When `make doctor` and `make skills-check` run,
Then 15 skills · 0 errors and doctor green; `new-project.sh` and `adopt.sh` seed the `triage` hint.

### Notes
- Discarded: two skills (EPE yes/no and PRD yes/no). Both are rungs of one ladder; two readings of the same request can disagree, and the PRD question is already BMAD's rule in `product-brief`.
