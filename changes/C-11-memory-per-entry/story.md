## C-11: Memory is one file per entry, so parallel branches never conflict on it

**Origin:** GlobalHealth, 2026-10-20. PR #27 (research) conflicted with PR #26 (crónicas) on `memory/inbox.md` and
`memory/research.md`: two branches appended rows to the same spot. The same day two branches could both have created
`D18` in `decisions.md`, and every archive appends to `CHANGELOG.md`. The journal already solved this in the first
version of the harness (one file per entry, `docs/memory.md:11`); the rest of `memory/` never followed. Saúl Pérez
(author) chose the root fix over `merge=union` ("Lo prefiero de fondo"), with the whole memory in scope and the
CHANGELOG built from fragments.

**Triage:** change, wide: hooks, scripts, skills, docs, templates and a migration for existing projects.

### Story
As the author of a project on this harness, I want every memory record (inbox item, closed verdict, research topic,
decision, meta-improvement, changelog entry) to live in its own file, so that two branches that each add a record merge
without conflicts and I never resolve memory by hand again.

### Acceptance criteria
**AC1 — Two branches that add records merge clean.** Given a project on the new layout, When branch A adds an inbox
item, a closed verdict, a research topic, a decision, a meta-improvement and a changelog fragment, and branch B adds a
different one of each, Then `git merge` of A and B finishes with no conflict and both sets are present.

**AC2 — The migration is lossless.** Given a project with the monolithic files (`inbox.md`, `closed.md`, `research.md`,
`decisions.md`, `meta-improvements.md`, `CHANGELOG.md`), When `make memory-migrate` runs, Then every record becomes
its own file. Every non-empty content line of the old files appears in the new ones, the monoliths are removed, and a
second run changes nothing. `--dry-run` writes nothing and says what it would do.

**AC3 — The readers keep working.** Given the new layout:
- the SessionStart inbox hook shows the same open items (oldest first, snoozed honoured) as before;
- `make inbox` lists open, snoozed and closed;
- `guard-review-brief` still requires the closed index in a review prompt;
- `make closed` prints the whole index as one document to paste into a review prompt;
- `make changelog` renders `CHANGELOG.md` from the fragments, newest first, followed by the legacy text.

**AC4 — Mistakes are caught.** Given two decision files with the same id (`D18`), or an entry with an unknown status,
When `make memory-check` runs, Then it reports them. Given a project still on monolithic files, When `make doctor`
runs, Then it says to run `make memory-migrate`.

**AC5 — New and adopted projects start on the new layout.** Given `make new` or `make adopt`, Then `memory/` is seeded
as directories with their README, and no monolithic file is created.
