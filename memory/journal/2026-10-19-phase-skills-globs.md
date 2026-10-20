# 2026-10-19 — phase_skills and globs in the gate (0.3.0)

**Who:** Saúl Pérez (author) with Claude, while generating an Odoo flavor from this template.

## Intent
Let a stack-specific project teach the generic EPE skills without forking them, and let the plan gate tell code from
docs inside vendored sub-repos (`sh_repos/<client>/docs/` is not code; `sh_repos/<client>/<module>/` is).

## What was done
- `_config.py`: `matches()` accepts prefixes or globs for `code` and `exempt`; new key `phase_skills` documented and defaulted.
- `epe-1-explore`, `epe-2-plan`, `epe-3-execute`, `epe-4-review`: one Phase 0 line each that loads `phase_skills.<phase>`.
- `VERSION` 0.3.0, CHANGELOG entry, `harness.json` version fixed (said 0.1.0 since 0.2.0; `make doctor` flagged it).

## Verification
`python3 -c` over `matches()` with prefix, glob and exempt-inside-code cases; `make doctor`; `make skills-check`.
Numbers in the commit message.

## Declared debt
- Branch `improve/odoo-flavor`, no remote to open a PR against: Saúl merges it into `main` himself.
- `check-journal.py` still only recognises `memory/journal/`; a project whose work lands in a sub-repo with its own
  journal folder gets one spurious nag per session (`journal_globs` candidate, see the Odoo project's inbox).
