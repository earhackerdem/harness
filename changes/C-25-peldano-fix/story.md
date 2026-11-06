## C-25: a rung for the small fix

**Origin:** Saúl Pérez (author), 2026-11-06: «investiga ODD … alternativa para casos como fixes … compáralo con el ciclo actual … has lo de los 3 brazos y lo del peldaño».
**Triage:** change — edits a skill and the ladder in AGENTS.md and ships a release (2026-11-06).
**Track:** none (the mother has no lane).

### Story
As someone who fixes defects with the harness, I want a rung between «nothing» and «change» for a defect whose expected behavior is already
stated, so that a one-line fix does not pay for a story, exploration, plan, evidence, validation and journal, without losing the question the
full cycle did ask: what did the old behavior leave behind.

### Acceptance criteria
- **AC1** Given `.agents/skills/triage/SKILL.md`, When read, Then the ladder has a **fix** row between «nothing» and «change» whose signals say the expected behavior is stated and the cause apparent, and step 5 lists what moves it up (not reproducible, unclear cause, security or access, a decision, more than one module, schema or migration, no stated correct behavior).
- **AC2** Given the same skill, When read, Then the fix recipe has: reproduce red first (and «0 of 0 tests» is not red or green), the boundary tested with a neighbor, the line `Stale data: none | …` (never a silent migration), one `[FIX]` commit with no folder, and a report of at most 15 lines.
- **AC3** Given `AGENTS.md`, When read, Then the calibration table has the fix row pointing to the recipe, autonomous profile.
- **AC4** Given the skill, When read, Then it states that `supervised` keeps the fix on **change** because `gate-plan` blocks, and that a stale `.epe/active` of another client blocks too.
- **AC5** Given the evidence note, When read, Then it carries the table of the four-per-arm runs and the figures quoted in the recipe (0.205 against 0.36 USD, 4 of 4 against 0 of 4) match it.
- **AC6** Given the release, Then `VERSION` and `harness.json` say 0.5.4, there is a changelog fragment and a meta-improvement entry `applied`.
- **AC7** Given the changed files and commit messages, Then no client or company name appears.
