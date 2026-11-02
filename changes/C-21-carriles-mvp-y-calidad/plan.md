# Plan — C-21-carriles-mvp-y-calidad

Status: APPROVED
Approved: 2026-11-02, by delegation of Saúl Pérez (author): «Corre `/epe-autopilot` de punta a punta y sin pausas» (orchestrator's
brief for C-21).

## Goal
A project picks `harness.json → track: mvp | quality`; the two test gates relax only for changes stamped mvp and say so; the MVP →
quality switch is a person's, recorded with its debt; the design prompt comes out of the PRD. `check.sh` red on 0.4.7, green here.

## Scope / Out of scope
- In: `_track.py` (one source of what each lane changes), `scripts/track.py` (status · check · set), `scripts/design-prompt.py`,
  the lane in `tdd-check`, `validation-check`, `epe-new.sh` and the SessionStart profile line; skill `track`; lane lines in
  `triage`, `product-discovery`, `product-prd` (+ template), `product-tech-brief` (+ template), `epe-2-plan`, `epe-3-execute`,
  `epe-autopilot`; `docs/tracks.md`; citers; research; D19.
- Out: C-20's code (`branch-flow.py`, `promote`): `track.py` writes and reads `branch_flow` as JSON. `guard-tests.py` (C-19 edits it;
  the barrier is simply unused when a plan runs `single`). Creating or pushing branches, publishing artifacts: printed, not done.
  The OpenSpec engine (no `story.md` to stamp): declared in `docs/tracks.md`.

## Design
- **`.claude/hooks/_track.py`** (stdlib, importable by hooks and scripts like `_memory.py`): `LANES`, `GATES` (gate → state in
  mvp / quality: the table `status` prints, `docs/tracks.md` and the skill copy), `lane(root)` → `"mvp" | "quality" | None` plus
  the problem text for an invalid value, `stamp(folder)` (story's `**Track:**`), `ledger(root)` (rows of `product/track.md`),
  `debt(root)` (`{change folder name: status}` from `product/debt.md`), `relaxed(root, folder)` → `(bool, why)`, `banner(root)`.
- **Relaxed** iff the story says `**Track:** mvp` AND (the lane is mvp OR its `product/debt.md` row is open). Anything else: today's
  gate, plus a note when a mvp project's story is unstamped.
- **`scripts/track.py`**: `status` (lane, gates in that lane, last switch, open debt), `check` (lane readiness: mvp → PRD with
  stories, criteria and NFRs, a mock, a fresh design prompt; quality → PRD, an NFR budget row, `tests`, `branch_flow` with `checks`;
  both → the ledger agrees with `harness.json`; open debt as warnings), `set --to <lane> [--approved-by] [--no-flow]`.
  The «from» lane is the ledger's last `To` (or `harness.json`'s when the ledger is empty), so a hand edit cannot skip the gate.
  mvp → quality needs `--approved-by`; quality → mvp refused; same lane already recorded → no-op. Writes `harness.json`
  (`json.dump(indent=2, ensure_ascii=False)`), `product/track.md`, and on mvp → quality `product/debt.md` and `branch_flow`.
- **`scripts/design-prompt.py`**: parses the PRD (title, §1 context, NFR table, `US-nn` lines with indented `ACn` lines), the roles
  (`roles-permisos.md § Roles` and § Pantallas; else the «As a …» of each story) and the glossary (`dominio.md § Glosario`); writes
  one fenced prompt plus per-tool notes; no date of its own (deterministic).
- **Make**: `track` (TO, APPROVED_BY, NO_FLOW through the environment; APPROVED_BY only from the command line, C-20's pattern),
  `track-check`, `design-prompt`, on their own `.PHONY` line after `orchestrate`.
- Discarded: a hook that blocks test edits in mvp (nothing to block: the gates are scripts); a global relaxation by key (invisible
  in the PR); a skill per lane (two skills would repeat the product layer; one `track` skill routes it).

## Interface contract
```
python3 scripts/track.py [--root DIR] status                 → exit 0 (1: invalid track)
python3 scripts/track.py [--root DIR] check                  → exit 0 ready · 1 problems
python3 scripts/track.py [--root DIR] set --to mvp|quality [--approved-by NAME] [--no-flow REASON] → 0 · 1 refused
python3 scripts/design-prompt.py [--root DIR] [--prd P] [--out O] → 0 · 1 no stories · 2 no PRD
product/track.md   | Date | From | To | Approved by | At commit | Note |
product/debt.md    | Change | Criteria | Owed | Status |       (Status: open | paid by <change>)
story.md           **Track:** mvp — … | **Track:** quality — …
PRD story          - US-01 As a <role>, I want …, so that ….
                     - AC1 — <title>: Given …, When …, Then ….     (Dado/Cuando/Entonces also read)
```

## Files to touch and citer inventory
| File | What changes | Who cites it |
|---|---|---|
| `.claude/hooks/_track.py` (new) | lane, gates, stamp, ledger, debt, relaxed, banner | track.py, tdd-check, validation-check, profile.py |
| `scripts/track.py`, `scripts/design-prompt.py` (new) | as above | Makefile, `track` skill, docs/tracks.md |
| `scripts/tdd-check.py`, `scripts/validation-check.py` | relaxation for mvp-stamped changes | epe-3-execute, docs/validation.md |
| `scripts/epe-new.sh` | stamps `**Track:**` | epe-0-new |
| `.claude/hooks/profile.py` | lane line | CLAUDE.md hooks table |
| `.claude/hooks/_config.py` | `track` in the key list (docstring only) | — |
| skills: `track` (new), triage, product-discovery, product-prd (+template), product-tech-brief (+template), epe-2-plan, epe-3-execute, epe-autopilot | lane lines | AGENTS.md, skills README |
| AGENTS.md, CLAUDE.md, `.agents/skills/README.md`, `docs/tracks.md` (new), `docs/epe-cycle.md`, Makefile, harness.json, VERSION | citers, 0.5.0, hint | — |
| `memory/research/tracks.md`, `memory/decisions/D19-…`, changelog.d, meta-improvement, journal | records | — |

## Affected decisions in `memory/decisions/`
- **D10** (product layer): extended, not contradicted — the PRD now carries Given/When/Then under each story when a project picks
  a lane; D19 records it and D10 gets a «See D19» line.
- **D11** (tests and implementation by different agents): relaxed for mvp-stamped changes only, until the MVP gate; D19 says so and
  D11 gets a «See D19» line.
- New **D19** — two lanes per project.

## Tickets
| ID | Type | Description | AC | Execution |
|---|---|---|---|---|
| T1 | development | `_track.py`, `track.py`, gates, epe-new, profile line, make | AC1-AC4 | single |
| T2 | development | `design-prompt.py` | AC5 | single |
| T3 | docs | skills, templates, docs, citers, research, D19, version | AC6, AC7 | single |

## Test plan (one row per AC, mandatory)
| AC | Check (`check.sh`, temp repos, `/bin/bash`) | Manual validation |
|---|---|---|
| AC1 | `status` over the four `harness.json` variants; `make track` | validation.md AC1 |
| AC2 | tdd-check and validation-check, stamped and not, mvp and quality; `epe-new` stamp; profile line | AC2 |
| AC3 | `check` over a quality project missing four things, then complete; mvp readiness | AC3 |
| AC4 | `make track TO=quality` without / exported / with `APPROVED_BY`; ledger, debt, branch_flow, no-op, refusal, hand edit | AC4 |
| AC5 | `design-prompt` over a fixture PRD: ids, NFR filter, tool notes, same bytes twice, exits 1 and 2 | AC5 |
| AC6 | greps over the skills and templates; skills-check; symlink | AC6 |
| AC7 | greps over the citers; the hint regex; research URLs; version | AC7 |

## Non-functional constraints the plan addresses
| # | How |
|---|---|
| portability | stdlib Python; `epe-new.sh` change in python3, no `sed -i`; check runs with `/bin/bash` |
| any stack | grep over new templates (AC6) |
| safety | no push, no branch creation, no publish; APPROVED_BY via the environment |
| hooks never break | profile.py's lane line inside the existing try; `_track` failures → no line |

## Risks and regressions
- `harness.json` rewrite reformats a hand-formatted file: `track.py` keeps key order and 2-space indent; declared.
- Other change checks: run all `changes/*/check.sh` before and after (baseline: C-10, C-12, C-13 already red).
- Merge with C-19/C-20 on shared files: lines added in new places only.

## Gate that closes the work
`bash changes/C-21-carriles-mvp-y-calidad/check.sh .` — red on 0.4.7, green here; `make validation-check` ready; `make skills-check`.

## Delivery phases
1. `test:` the validation cases (`STAGE=cases`), then the red `check.sh`.
2. T1 + T2 green. 3. T3 docs green. 4. Validation run, review, archive.
