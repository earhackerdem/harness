# Plan — C-11-memory-per-entry

Status: APPROVED
Approved by: Saúl Pérez (author) on 2026-10-20
Date: 2026-10-20

## Goal
No record in `memory/` (nor the changelog) is shared by two branches: each lives in its own file, read by directory.

## Layout
```
memory/
  README.md
  inbox/YYYY-MM-DD-slug.md            frontmatter: date, status (open | snoozed YYYY-MM-DD | done | discarded)
  closed/YYYY-MM-DD-slug.md           frontmatter: date, state (frozen | reopenable | deferred | partial), anchor
  research/<topic-slug>.md            one topic per file (today's `## Topic <a id="x">` → research/x.md)
  decisions/D18-slug.md               frontmatter: id, date, status (accepted | revised | superseded)
  meta-improvements/YYYY-MM-DD-slug.md frontmatter: date, status (proposed | accepted | rejected | applied)
  journal/YYYY-MM-DD-slug.md          unchanged
changelog.d/YYYY-MM-DD-slug.md        one fragment per archived change; `make changelog` renders CHANGELOG.md
changelog.d/_legacy.md                the old CHANGELOG.md body, kept verbatim below the fragments
```
Each entry body is the same prose the table row had today: title line = the "What"/finding, then "Why it matters",
"Verdict", "Closure", and so on. The emoji states (🔒 ⏸️ ↩️ 🧩, ✅ ❌ 💤) stay in the body for humans; the frontmatter
is what tools read.

## Scope / Out of scope
- **In:**
  - a shared parser `.claude/hooks/_memory.py` (frontmatter, list entries, render an index);
  - the hooks `inbox.py` and `guard-review-brief.py`;
  - the scripts `inbox.py`, `check-memory.py`, `harness-harvest.py`, `doctor.sh`, `new-project.sh` and `adopt.sh`;
  - a new `scripts/memory-migrate.py`;
  - Makefile recipes: `memory-migrate`, `closed`, `changelog`, and `decision-next`, which prints the next free D-id;
  - the skills that write or read these files: epe-memory, epe-4-review, epe-5-apply, epe-6-archive, epe-1-explore,
    epe-2-plan, session-retro, produce-content and product-*, plus the templates;
  - `AGENTS.md`, `CLAUDE.md`, the `.cursor` rule and `docs/` (memory, updating, board, flavors, engines, brownfield);
  - this template's own `memory/` and `CHANGELOG.md`, migrated with the script;
  - VERSION 0.4.0, because the memory layout changes.
- **Out:**
  - the journal, which is already per entry;
  - `product/`;
  - the content of any record, which moves but is never rewritten;
  - `harness-update` touching `memory/`, which it still never does. Projects migrate with `make memory-migrate`, and
    `make doctor` reminds them.

## Design
- **One parser, many readers.** `_memory.py` lives next to `_config.py`, so the hooks import it directly and the
  scripts import it through `sys.path`, as the board already does with `_config`. Frontmatter is plain `key: value`
  lines between `---`, with no YAML dependency.
- **Indexes are printed, never committed.** A committed index would conflict again. `make closed` and `make inbox`
  print on demand. `guard-review-brief` takes its markers from the rendered closed index: the title line plus the
  first frozen entry's title.
- **CHANGELOG.md is generated.** `make changelog` regenerates it from the fragments plus `_legacy.md`. The archive
  step writes only a fragment. Rendering happens on `main` (or in a release PR), never inside a change PR.
- **Decision ids stay `D<n>`.** They are cited everywhere ("D13"). `make decision-next` prints max+1, and
  `memory-check` flags two files with the same id, which is what a parallel collision looks like after a merge.
- **The migration is idempotent and lossless.** It parses the current shapes:
  - inbox: Open/Closed tables plus stray `- [date]` bullets;
  - closed: the table;
  - research: `## ` sections;
  - decisions: `## D<n> —` sections;
  - meta-improvements: `- [date · Status]` bullets and sections;
  - CHANGELOG: the whole body goes to `_legacy.md`.

  Slugs come from the first words of the title, with a numeric suffix on collisions. A self-check runs before the
  monoliths are deleted: every non-empty content line must be found in the new files, or nothing is deleted.
- **Discarded:**
  - `merge=union`: Saúl Pérez chose the root fix. It also silently duplicates a row edited on both sides.
  - Committed generated indexes: they would conflict again.
  - YAML frontmatter through PyYAML: a new dependency the hooks don't have today.

## Tickets (execution: single, by the orchestrator, in this order)
1. **The parser and the migration.** `_memory.py`, then `memory-migrate.py`, then `check.sh` cases for AC2.
2. **Readers.** Hooks and scripts on the new layout, the Makefile recipes, and `check.sh` cases for AC3 and AC4.
3. **Writers.** Skills, templates, `AGENTS.md`/`CLAUDE.md`/`.cursor` and docs: every instruction that says
   "append a row to X.md" becomes "write `memory/X/<date>-<slug>.md`". The new and adopt scripts get the AC5 case.
4. **Dogfood.** Migrate this template's own memory and `CHANGELOG.md`, then run AC1 in `check.sh`: two branches
   adding one record of each kind, merged with no conflict.
5. **Release.** VERSION 0.4.0, a changelog fragment, the journal, and a PR.

## Citer inventory
Every reference to the six monoliths. `git grep -n -E "inbox\.md|closed\.md|research\.md|meta-improvements\.md|decisions\.md|CHANGELOG\.md" -- ':!changes/' ':!memory/journal/'` today returns 43 files. At close it must return only:
- history (`changes/`, journal);
- the migration script and its docs, which name the old files on purpose.

## Test plan
| Criterion | Test |
|---|---|
| AC1 | `check.sh`: throwaway repo, branches A and B add one of each kind, `git merge` exit 0, both present |
| AC2 | `check.sh`: migrate a copy of this template's real monoliths (and GlobalHealth's shapes as fixtures); line-coverage self-check; second run is a no-op; `--dry-run` writes nothing |
| AC3 | `check.sh`: inbox hook output before and after migration (same items); `make inbox`; guard-review-brief blocks without the index and passes with `make closed` output pasted; `make changelog` order |
| AC4 | `check.sh`: duplicate D-id and unknown status reported by memory-check; doctor warns on a monolith |
| AC5 | `check.sh`: `make new` into a temp dir has no monolith, has the directories and READMEs |

## Risks
- **A project half-migrated by hand.** The script refuses when the target directories already hold entries that
  don't come from it, and says what to do.
- **Agents still writing to `inbox.md` from habit.** `memory-check` flags any monolith that reappears, and doctor
  says so.
- **A topic file in research still gets edited by two branches.** That only happens when both add facts to the
  same topic. It is rare, and its merge is an ordinary text merge.

## Then, in GlobalHealth
1. `make harness-update SRC=…`.
2. `make memory-migrate --dry-run`, review it, then run it.
3. Check: `make inbox`, `make closed`, `make doctor`.
4. A PR. Merging stays with Saúl Pérez.

## Gate that closes it
`bash changes/C-11-memory-per-entry/check.sh` exits 0 on this branch and fails against `main`, which is the red
before green. `make doctor` and `make skills-check` are clean.
