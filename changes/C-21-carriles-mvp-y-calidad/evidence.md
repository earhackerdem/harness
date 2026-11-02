# Evidence — C-21-carriles-mvp-y-calidad

macOS (Darwin 25.6), `/bin/bash` 3.2, python3 3.9.6, 2026-11-02. Gate: `bash changes/C-21-carriles-mvp-y-calidad/check.sh .`

## Red before green
| Commit | What | Result |
|---|---|---|
| cb59f40 `test(C-21)` | validation cases written from the story, all pending (`STAGE=cases`) | 37 cases over 7 criteria |
| 1e56d06 `test(C-21)` | the red `check.sh` on 0.4.7 | **160 WRONG**, 54 ok (the 54 are absence checks: no Odoo, a silent hint, research already committed) |
| 52a329d `test(C-21)` | make reports a failed recipe as 2; the check reads it as the script's 1 | no assertion weakened |
| 70dd8b2 `improve(C-21)` | `_track.py`, `track.py`, `design-prompt.py`, the two gates, `epe-new.sh`, the session line, make | 171 ok, 43 WRONG (skills and docs) |
| 1df2f29 `test(C-18)` | C-18's «imports only the standard library» accepts the harness's own stdlib-only modules `_track`, `_config` | C-18 0 WRONG |
| 8180dce `test(C-21)` | red of the agent's own pass: a lane switch in a worktree wrote the main checkout's `harness.json` | 2 WRONG |
| 14782c2 `fix(C-21)` | the lane is read and written in the worktree that runs the command | **218/218** |
| 0efa25e `test(C-21)` | red of the review (3 finders) | **34 WRONG** |
| 6f166b6 `fix(C-21)` | the review applied | **252/252** |
| 72fd60e `test(C-21)` | red against the real C-20 flow, after the merge with `main` | **15 WRONG** |
| fa30d98 `fix(C-21)` | the flow's own validator, the deferred line in the promotion, docs, Saúl's decision, the correction | **274/274** |

## Review (one round, three finders: correctness · safety and gate bypass · criteria and docs; `make closed` in each brief)
23 reproduced, merged to 21. By delegation of Saúl Pérez (author), the agent was the gate: **19 confirmed and fixed** (red
0efa25e → green 6f166b6), **1 deferred**, **1 rejected**.
- **medium** · a quality project skipped this branch's red when `.epe/active` (gitignored) named an old mvp change with an open
  debt row → `tdd-check` relaxes only while the project itself is mvp, and never for a folder outside the repo;
- **medium** · a ledger cell «MVP» in capitals let `make track TO=quality` pass with no name → ledger cells lowercased, a cell
  that is not a lane refuses every switch;
- **medium** · a hand edit quality → mvp relaxed the gates silently, and the documented way back left `track-check` stuck → nothing
  relaxes while `harness.json` and the ledger disagree; the way back is a decision plus a ledger row by hand (docs, skill);
- **medium** · the empty PRD template passed `track-check` → `<…>` placeholders and NFR rows with no measure do not count;
- **medium** · a non-UTF-8 story or debt file crashed `tdd-check` even with no lane → read errors mean «no stamp», never a traceback;
- **medium** · wrapped story and criterion lines were cut → continuation lines joined;
- **medium** · D19 quoted «nunca a escondidas» as Saúl's; it is the orchestrator's brief → attributed;
- **low** · names with no letter («—», a zero-width space), a `\r` in the name, a ledger without its final newline, a ledger cell
  echoed into the session context, an exported `TO` turning `make track` into a switch, `tdd-check` without the stamping hint,
  debt counted but not listed, `PRD=` always stale, `design-prompt` from `product/`, Spanish NFR headings, criteria copied as
  `- AC1` (the story uses `**AC1 —**`), the PRD citers that still said «only when several people agree», triage and autopilot
  without the mvp line, two source URLs on the wrong page → each fixed, a check line per fix (R1-R7, S1-S7, C2-C8, O1-O2).
- **deferred** · an exported `MAKEFLAGS='APPROVED_BY=x'` reads as the command line (C-20's `ACCEPTED_BY` too) →
  `memory/closed/2026-11-02-c21-makeflags-approved-by.md`; declared in `docs/tracks.md` and the skill.
- **rejected** · «`TO=mvp` restores the recorded lane» → `memory/closed/2026-11-02-c21-restore-recorded-lane.md`.
A single round does not prove there is nothing; it proves that round did not see it.

## Truly green (this branch, after the fix)
| Check | Result |
|---|---|
| C-21 `check.sh` | 274 ok · 0 WRONG (218 before the review, 252 before the merge with C-20) |
| C-11 · C-14 · C-15 · C-16 · C-17 · C-18 · C-19 · C-20 | 35 · 24 · 22 · 38 · 212 · 144 · 201 · 202 ok, 0 WRONG each |
| C-10 · C-12 · C-13, argument `.claude/hooks` | 11 · 9 · 6 ok, none failing |
| `make skills-check` | 19 skills · 0 errors |
| `make doctor` | everything checks out |
| `make validation-check CHANGE=changes/C-21-…` | ready — 51 cases, 39 PASS, 12 FIXED |
| python 3.8 grammar (`ast.parse(feature_version=(3, 8))`) | `_track.py`, `track.py`, `design-prompt.py`, `tdd-check.py`, `validation-check.py` parse |

## Merged with `main` at 0.4.9 (C-19 PR #13, C-20 PR #14), 2026-11-02
- `git pull --no-rebase origin main` (merge commit 249f8b7, two parents): conflicts only in `VERSION` and
  `harness.json → harness_version`, resolved to 0.5.0; everything else auto-merged and keeps all three changes.
- AGENTS.md map: only the `harness.json` line (C-19 edited the Makefile, agents and docs lines; C-20 deferred its map lines to
  `memory/closed/` for the same reason).
- **The switch, run against the real flow** in a temp repo whose remote is a bare clone (no push), and now part of `check.sh`
  (`M1`-`M6`):
  - `make track TO=quality APPROVED_BY=…` writes `{"dev": "dev", "staging": "staging", "main": "main"}`;
  - `make flow`: before the branches exist it asks for them; after, `dev → staging → main`, exit 0;
  - `make promote TO=staging DRY_RUN=1` with no `checks`: refused, «branch_flow.checks is not set»;
  - with `checks`: `would open dev → staging`, and the body says `deferred (track mvp …)` next to the mvp change;
  - with its debt row `paid by …` and no break cases: refused.
- **Found by that run** (red 72fd60e): the promotion's body said only «validation.md ready» for a change that still owes its break
  cases → `scripts/branch-flow.py` now carries the deferred line. A default branch called `dev` wrote a flow `make flow` refuses →
  the switch and `track-check` use the flow's own `_config.flow_problems`, and the switch writes nothing.

## Criteria
| AC | Result | Where |
|---|---|---|
| AC1 lane and gates table | ✅ | check `AC1 *` (status mvp/quality/none/no file/invalid ×3/caps/not JSON; `make track`) |
| AC2 mvp relaxes out loud, per change | ✅ | `AC2 *`: `tdd-check: SKIPPED (track mvp)`, `deferred (track mvp)` × 6 categories, unstamped refused with the hint, debt open/paid, epe-new stamps (mvp, quality, none, STORY=), the session line |
| AC3 quality asks for what it promises | ✅ | `AC3 *`: four missing named, complete → ready, checks absent/[], not an object, no Then, Spanish, debt warning, mvp readiness and stale prompt |
| AC4 the switch is explicit, human, recorded | ✅ | `AC4 *`: no/exported/empty APPROVED_BY refused, ledger row with sha, debt rows, branch_flow added/kept/NO_FLOW, twice no-op, quality → mvp refused, hand edit caught, hostile name verbatim, first lane without git, the worktree |
| AC5 design prompt from the PRD | ✅ | `AC5 *`: ids and criteria verbatim, roles, NFR filter, six tool notes, same bytes, warnings, exits 2 and 1, roles from «As a/Como», 4-backtick fence, `--prd/--out`, CRLF, `make design-prompt` |
| AC6 skills, any stack, boring tech | ✅ | `AC6 *` |
| AC7 citers, sources, version | ✅ | `AC7 *` (hint fires for 3, silent for 3) |

## Declared
- **Shell writes.** One `python3` replace on `validation.md` during the cases (fixing the «Not applicable» format), against the
  brief's «Edit/Write only»; everything else in the repo went through Edit/Write. The validation fixture files written by
  `check.sh` live in a temp folder. One `git reset --soft` (local, unpushed) split the first commit so the validation cases got
  their own `test:` commit.
- **What the gate cannot prove**: that the person who typed `APPROVED_BY` is the one who approved; only that the name was given on
  make's command line, for this switch, and is on the record with the commit.
- **Not run here**: Linux and WSL (stdlib only, no GNU-only shell); the real AI design tools (the prompt was not pasted into v0,
  Lovable, Bolt, Figma Make or Stitch; their input formats come from their docs, `memory/research/tracks.md`).
- **Client name out of the tree.** The orchestrator's grep for client names found one on `main`, older than C-21, in five stories
  (C-13 to C-17) and `memory/research/edge-cases.md`: removed. No check keeps it out, because a check would have to name it. It
  stays in the git history of this public repo; rewriting that needs a force push, which is Saúl's call.
- **A correction.** The first delivery reported three older checks as failing on `main`. They take `.claude/hooks` as their
  argument and I had passed `.`; with the right argument they pass. The inbox note that said the same is closed with this
  correction.
