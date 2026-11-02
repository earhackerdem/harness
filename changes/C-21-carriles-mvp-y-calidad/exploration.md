# Exploration — C-21-carriles-mvp-y-calidad

**Matrix accepted by delegation of Saúl Pérez (author), 2026-11-02** (`/epe-autopilot` from the orchestrator's brief).

## 1. Is the story complete?
Yes: seven criteria with concrete data (keys, names, exit codes, file paths). Two readings checked against the request:
- «evitando flujo de testing» = the **test** gates, not the plan gate nor the review (Saúl lists the PRD with criteria as part
  of the MVP, which only a plan uses).
- «se activa el flujo de C-20» = configure `branch_flow`, not create or push branches (outward-facing; C-20's own docs leave
  that to the person).

## 2. Criterion × what exists (measured on `main` b50fd61, 0.4.7, 2026-11-02)
| AC | State | Anchor |
|---|---|---|
| AC1 | ❌ new | no `track` key anywhere: `grep -rn '"track"\|track:' .claude/hooks scripts harness.json` → none (only `--no-track` in `orchestrate.sh`) |
| AC2 | 🟡 partial | the two gates exist and know no lane: `scripts/tdd-check.py:57` (empty `tests` → exit 1), `:72` (no `test:` commit → exit 1); `scripts/validation-check.py:322` (each of the six categories a case or a reason, always). `scripts/epe-new.sh:21-27` copies the template untouched; `.claude/hooks/profile.py` prints only the person and profile |
| AC3 | ❌ new | no lane readiness check; `scripts/doctor.sh` checks tools and wiring, not product artefacts |
| AC4 | ❌ new | nothing writes `harness.json` from a recipe; C-20's `ACCEPTED_BY` (origin «command line» only, through the environment) is the pattern for a human gate (`origin/improve/C-20-flujo-dev-staging-main:Makefile`, PR #14, open) |
| AC5 | 🟡 partial | `product-discovery` step 6 says «emit a ready prompt for Claude Design / v0 / Stitch» (`.agents/skills/product-discovery/SKILL.md:36-40`) with no format and no source: written by hand each time, from discovery, not from the PRD |
| AC6 | 🟡 partial | `product-tech-brief` already asks the team first and quotes BMAD's architect «favoring boring technology» (`SKILL.md:10`, `:33`); no innovation-token count, no version check. `product-prd` says «Acceptance criteria are written at the story, not in the PRD» (`SKILL.md:28-29`): Saúl asks for criteria **in** the PRD in both lanes. `triage` output has four fixed lines (`SKILL.md:40-46`), no lane |
| AC7 | ❌ new | — |

Empirical, not remembered:
- **[VERIFIED] `make tdd-check` in a repo with `tests: ["tests/"]` and no `test:` commit** prints «✗ no `test:` commit in …» and
  exits 1 (temp repo, 2026-11-02): an MVP change today fails it, or the agent stops running it — the hidden relaxation Saúl
  forbids.
- **[VERIFIED] `make validation-check` over a validation.md with only happy cases** prints one «✗ AC1: boundary — no case and no
  «Not applicable…»» per category, six per criterion, and «NOT ready» (`validation-check.py:322-324`).
- **[VERIFIED] baseline of every change check on `main`**: C-11 and C-14 to C-18 green. C-21 must not add a failure.
- **Corrected 2026-11-02:** this baseline first listed three more checks as failing. They take the hooks folder as their argument
  (`check.sh .claude/hooks`), and I had passed `.`; with the right argument C-10, C-12 and C-13 pass 11, 9 and 6.

## 3. Citer inventory
- The «criteria at the story, not in the PRD» rule: `product-prd/SKILL.md:28-29`, `product-prd/template.md § 4`,
  `memory/research/prd.md` (BMAD's PRD carries stories, not ACs). Changed in this PR for both lanes; the story still copies them.
- The prompt for other tools: `product-discovery/SKILL.md:40` (Claude Design / v0 / Stitch) → points to `make design-prompt`.
- Boring technology: `product-tech-brief/SKILL.md:10,33`, `memory/research/tech-nfr.md` (BMAD quote) → extended, not replaced.
- Triage's output format: `triage/SKILL.md:40-46`, AGENTS.md § Calibrate («its verdict goes into the story's `Triage:` line»).
- Shared with C-19/C-20 (open): AGENTS.md (map and table), `.agents/skills/README.md`, Makefile, `docs/epe-cycle.md`, VERSION,
  `harness.json`, `epe-3-execute`, `epe-autopilot`. C-21 adds lines in other places and reorders nothing.

## 4. Non-functional constraints
- **Portability**: Python 3 stdlib only (like `validation-check.py`), bash 3.2 for `epe-new.sh` (no `sed -i`).
- **Any stack**: no template or script assumes a language; the prompt names no framework as the product's stack.
- **Safety**: no script creates branches, pushes or publishes; `APPROVED_BY` never pasted into a shell line (C-20's lesson).
- **Hooks never break the flow**: the SessionStart addition exits 0 on any error.

## 5. Research (dated, primary) → `memory/research/tracks.md`
BMAD Method (how it suggests stack and testing, its tracks), Dan McKinley's «Choose Boring Technology», and the input each AI
design tool accepts. Summary and sources live there; the skills cite only what was read on 2026-11-02.

## 6. Classification
Change on the harness itself (development of scripts + skills), `single` execution: the mother's `harness.json → code` is empty and
its gate is `changes/C-21-…/check.sh`, red committed as `test:` before the green.
