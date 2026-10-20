# 2026-10-08 — Brand names leave the published surface; the private memory is deleted

**Who:** Saúl Pérez (author) with Claude.

## Intent
Saúl, after C-01: delete the agent's private memory layer unless that loses information, and remove every employer
reference as it stood in the README (the "born from two harnesses" paragraph) together with the "Projects generated
from here" table.

## What was done
- Private memory (`~/.claude/projects/<slug>/memory/`, 6 memories + index) checked file by file against the repo:
  identities → D8 and `harness.json`; location of the three repos → D1/D8 and inbox; English → D9; no publication
  without authorization → inbox row (bold) and D8 pending; `make` and payload-in-a-file → D5 and `docs/ides.md`;
  origin harnesses → `research.md#evaluation`. The seven files were deleted; the directory stays empty.
- The one fact without a home in the repo (Saúl's employer e-mail applies only to the employer's repos) was dropped
  on purpose: it belongs to those repos' own config, and this repo is shedding the employer's brand.
- The rule "memory in any language, hook markers in English" now lives in `docs/memory.md` instead of a private memory.
- README: the origin paragraph names no company or course ("one for a course's content and one for an Odoo
  development environment"); the "Projects generated from here" table is gone.
- `Origin:` lines naming the two source harnesses and their owners removed from 3 skills, 7 hooks and `scripts/check-memory.py`;
  copied to `marca-earhackerdem` and `curso-procesos-devs`.

## Verification
`grep -ri` for the employer's and the two source repos' names over the three repos, excluding `memory/` and
`changes/`: 0 hits.
`py_compile` on the hooks: ok. `make doctor` and `make skills-check` (14 skills · 0 errors) green in the three repos.

## Declared debt
- `memory/` still names the employer and the two source repos in the dated record (D1, D2, D5–D8, `research.md#evaluation`,
  three journal entries, two open inbox rows) and `changes/C-01-product-layer/exploration.md` once. It was not rewritten:
  an ADR that changes its past lies. Before the first public commit Saúl decides whether the record ships as is,
  is purged, or the repo starts its public history with a fresh `memory/`.
- **Resolved 2026-10-20** (inline correction): Saúl Pérez chose to anonymize the record before the first public
  commit, with names out and decisions intact, and to start a fresh git history. See `2026-10-20-public-history.md`.
