## C-28: the update declares its own flow

**Origin:** Saúl Pérez (author), 2026-11-06: «ve con la receta de actualización», after two `harness-update` PRs whose commits read `Flow: unknown`.
**Triage:** change — touches the updater and ships a release (2026-11-06).
**Track:** none (the mother has no lane).

### Story
As someone reading the provenance trailers of a project's history, I want the commits of a `harness-update` to say `Flow: harness-update`, so that an update is not confused with unlabelled work.

### Acceptance criteria
- **AC1** Given a project, When `harness-update` is applied, Then the session's flow is `harness-update` (also when the update itself brings `stamp.py`); When only `harness-status` runs, Then nothing is declared.
- **AC2** Given the update has run, When a commit is made through the `commit-msg` hook, Then its trailers include `Flow: harness-update`; a later update takes the flow back from whatever it was.
- **AC3** Given a project that cannot run the stamp, Then the update is not affected (the label is best effort: exception swallowed, 15 s timeout).
- **AC4** Given `docs/updating.md`, Then it says it.
- **AC5** Given the release, Then 0.5.7, a changelog fragment, a meta-improvement `applied`, and `.PHONY` lists `provenance` once (a leftover of C-26).
- **AC6** Given the changed files and commit messages, Then no client or company name appears.
