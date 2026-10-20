# 2026-10-20 — Archive inside the change's PR (0.3.2)

**Who:** Saúl Pérez (author) with Claude, from GlobalHealth.

## Intent
Saúl Pérez had merged two PRs and proposed archiving in the same PR that brings the change in: if the merge is
accepted, the docs land updated with it. He asked whether the harness had defined this. It had: "after the merge"
(epe-6-archive step 1, docs/epe-cycle.md), with no written why.

## What was done
- `epe-6-archive`: the default is the last commit of the change's PR, after green and a clean exploratory pass,
  before the human validates. The fallback is archiving after the merge, with its own PR. `.epe/active` points at the
  archived folder instead of being deleted, because otherwise `gate-plan` would block a fix that comes out of the
  validation. A scope rework reverts the archive commit.
- `epe-5-apply` step 6 archives; return and antipatterns updated. `epe-3-execute` sends to it.
- Citers: AGENTS.md cycle table, docs/epe-cycle.md (archive now comes before validate), README, skills README,
  changes-README template, the OpenSpec `archive` rule template.

## Verification
`grep` for "after the merge" / "on merge" / "already-merged" outside memory: only the new antipattern, which names it
on purpose. `make doctor`, `make skills-check`, YAML of the OpenSpec rules parsed.

## Declared debt
- Projects with `engine: openspec` copied the archive rule into their own `openspec/config.yaml`, which the harness
  does not own: `harness-update` does not refresh it, and each project fixes its copy by hand.
