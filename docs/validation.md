# Validation the agent runs first

`validation.md` is the script the human approver follows. Since 0.4.7 the agent runs every case in it **before** the human gets
it, and every criterion carries cases that try to break it, not only the happy path. Bugs found here cost an afternoon; found by a
client, they cost time, money, stress and trust (Saúl Pérez, 2026-11-01). `make validation-check` is the gate.

## The three parts of `validation.md`
1. **`## Setup`**, written by the project, never by the harness: the commands that start the system (odoo-harness: `just up`,
   `just ramas-ui`), `Ready when:` (a URL that must answer, or the output that says it is up) and `Run:` (the command that runs
   the agent's cases). No system to start: `Commands: none — <reason>`.
2. **Per criterion**, the human's steps with their `- [ ] You see …` box (the human's, untouched by the agent), then the cases
   table: `Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence`, ids `AC<n>.<m>`.
3. What it does NOT do yet, and how to report a problem.

## When each part is written
- **Before the first task** (`/epe-3-execute`): the setup and the cases, from `story.md` alone, every result `pending`;
  `make validation-check STAGE=cases`; committed with the first `test:` commit. There is no code yet, so the expectation cannot
  be read off a result: tests generated after faulty code detected 14 % of the faults against 25 % generated independently
  (arXiv 2607.05139, `memory/research/edge-cases.md`).
- **After green**: the agent runs `## Setup`, waits for `Ready when:`, runs each case, looks at each screenshot, and writes the
  result and its evidence in the row. Then free exploration beyond the table; each attempt becomes a row.
- **Before the hand-over**: `make validation-check` → ready. `/epe-5-apply` re-runs the cases its fixes touched.

## The six categories, one case or one reason each
Calibrate, don't ritualize: one `happy` case with the criterion's own data, then each category is either a case or one line
`Not applicable: <category> — <reason>`. A criterion with nothing to run beyond its happy case (pure documentation) writes
`Not applicable: all — <reason>`, and the gate names those criteria in its summary.

| Category | Ask of the criterion | Technique (source) |
|---|---|---|
| `boundary` | the limit − 1, the limit, the limit + 1 (length, amount, date, count) | 3-value boundary value analysis (ISTQB CTFL 4.0.1 § 4.2.2) |
| `invalid` | empty, only spaces, wrong type, negative, malformed, another locale's format | equivalence partitions, invalid side (ISTQB § 4.2.1); data type attacks (Ministry of Testing cheat sheet) |
| `zero-many` | none, one, many records in the Given | Zero / One / Many (ZOMBIES; cheat sheet «0, 1, Many») |
| `interruption` (or `concurrency`) | double submit, Back / Refresh mid-form, two tabs on the same record, cancel, session expired | Interruptions (cheat sheet); state transition (ISTQB § 4.2.4) |
| `permission` | a lesser role, the URL typed by hand, another user's record | «Hack the URL» (cheat sheet); Operations (HTSM SFDIPOT) |
| `dependency` | the service it calls down or slow, simulated locally | Platform / Time (HTSM); vary real-world events, minimal blast radius (Principles of Chaos), never production |

Free techniques, suggested and not counted: `hostile-string` (accents, emoji, `<script>`, `' OR 1=1`, > 255 characters),
`uniqueness` (the same value twice), `state` (an invalid transition), `round-trip` (create → read → update → delete leaves no
residue). Sources and dates: `memory/research/edge-cases.md`.

**`Expected` comes from the criterion, never from what was observed.** The gate compares each case's `Expected` with the first
version committed for it (git, renames followed): a change fails unless the cell says `(revised: <reason>)`, which then also
goes in the PR. A row first committed already carrying its result (a finding of the free exploration) passes with a warning.

## Results
`PASS` (with evidence) · `FIXED <commit>` (it failed; a red test, the fix, the re-run passes; with evidence) ·
`ESCALATED <where>` (it needs a human decision: a PR comment, a story question) · `FAIL` and `pending` block. A path in the
evidence (`validation/AC1.2.png`, `![…](validation/AC1.2.png)`, `validation/out.txt#AC1.3`) must exist next to the change.

## How the agent runs a case
- **Playwright**, the project's: `@playwright/test` (Node 22/24/26) or `pytest-playwright` (Python 3.8+). It runs on Windows 11+
  or WSL, macOS 14 or later, Debian 12/13 and Ubuntu 22.04/24.04/26.04, headless by default; `npx playwright install
  --with-deps` brings the browsers and OS packages (playwright.dev/docs/intro, 2026-11-01). Scripts live under
  `<change>/validation/`, so they travel with the change and its archive. The harness never installs or runs it.
- **The browser tool** (Claude in Chrome or the IDE's), when the project has no Playwright: the steps taken are saved under
  `validation/` with the screenshots. Navigation is fenced to local and dev hosts (`guard-browser.py`).
- **Neither at hand**: those cases are `ESCALATED` with that reason, and the wrap-up says so.

## What the gate proves, and what it cannot
It proves that every criterion of the story has its cases, that each category was tried or excused with a reason, that every
case has a result and an artifact on disk, and that no expectation drifted after it was committed. It cannot prove the agent
really ran the case; the screenshots and scripts it leaves are what a reviewer opens. It reads files and git with python3's
standard library only (macOS, Linux, WSL). Content flavor: not used; the cold reader is that flavor's adversary. OpenSpec
engine: there is no `story.md`, so the criteria are taken from `validation.md` itself, and the output says so.

## Property-based and mutation testing: a project's option
Worth recommending in the plan when the case table cannot cover the input space by hand:
- **property-based** (Hypothesis for Python, fast-check for JS/TS; both shrink a failure to a minimal input): parsers,
  money and dates, serialization round trips, anything where «for every valid input, X holds» is the criterion.
- **mutation** (mutmut for Python, inside WSL on Windows; StrykerJS with `--incremental`): criteria backed by unit tests where
  the question is whether the tests would catch a wrong implementation. Prompting with surviving mutants found up to 28 % more
  faulty code (MuTAP, arXiv 2308.16557); at Meta, 49 % of the mutation-guided tests added no line coverage, so a coverage
  filter would have thrown them away (ACH, arXiv 2501.12862).

Neither is a harness rule: a project that adopts one writes its recipe in `project.mk` and cites it in the plan's test table.
