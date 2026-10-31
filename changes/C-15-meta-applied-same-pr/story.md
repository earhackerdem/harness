## C-15: a meta-improvement is marked `applied` in the same PR that applies it, and a gate says when one arrived

**Origin:** odoo-harness (DIC Consultores), 2026-10-30. Its PR #26 brought `/epe-autopilot` (C-14) with `make harness-update` but
left the local meta-improvement at `accepted`, and the agent proposed flipping it afterwards with a separate commit. Saúl Pérez
(architect): «idealmente hay que marcar como applied en el mismo PR que aplica el cambio… si esto es metamejora también ejecútala».
The mother already does it (each C-NN PR writes its entry as `applied`); the project side has no rule and nothing points at the
entries that just arrived. AGENTS.md: «a rule that gets skipped isn't fixed by writing it again: it's fixed with a gate».
**Triage:** change, bounded: `_memory.py` (lead), `harness-sync.py` (list on update), docs and the seeded README, a check.

### Story
As the person who merges a harness update in a project, I want the update itself to tell me which local meta-improvements it
applies, and doctor/memory-check to flag one left behind, so that the `applied` verdict lands in the same PR as the change it
describes and a merge never leaves memory saying "accepted" about something that is already running.

### Acceptance criteria
**AC1 — A lead for an arrived entry.** Given a project on 0.4.3 and a meta-improvement `accepted` whose «Where it lives» /
«Dónde vive» line cites 0.4.3 (or an older version), When `_memory.problems` runs (doctor, memory-check), Then it reports that file
with «mark it `applied` in the PR that brought it».
**AC2 — Only the «where it lives» field counts.** Given an entry `proposed` that mentions 0.4.0 in its «Why» or in a later field
but cites 0.5.0 (or nothing) where it lives, or an entry already `applied` or `rejected`, When the leads are computed, Then none of
them gets one. The field is read as people and `memory-migrate` write it («**Where it lives (PR, file):**», «**Dónde vive**:», a
bullet, several lines).
**AC3 — A C-NN of the template counts.** Given an entry citing `C-99` where it lives and a template whose `changes/` holds
`C-99-…`, When the arrivals are computed against that template, Then the entry is listed — unless the project's own `changes/`
also has a `C-99-…` (then it is the project's change, not the template's).
**AC4 — The update says it.** Given a project with such an entry, When `harness-sync.py status` or `update` runs (what `make
harness-status` / `harness-update` run), Then the output lists it under «mark `applied` in this same PR» and `update` ends saying
so; an unreadable entry is skipped, never a reason to stop the update.
**AC5 — The rule is written where people read it.** Given AGENTS.md § Meta-improvement, `memory/meta-improvements/README.md` (and
its seed in the template) and `docs/updating.md`, When someone reads how a meta-improvement is recorded, Then each says the verdict
`applied` goes in the same PR as the change.
