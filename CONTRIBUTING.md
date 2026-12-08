# Contributing to the harness

Thank you for helping. The harness improves itself with the same cycle it gives to projects, so the rules below are
the ones in [AGENTS.md](AGENTS.md), applied to this repo.

## Before you start
- `git`, `python3` (3.8 or later), `make`. Optional: `gh`, Node.js for the OpenSpec engine.
- `make doctor` must be green and `make profile` must know who you are.
- Read `AGENTS.md`, `harness.json`, the decisions in `memory/decisions/` and `make inbox`: the idea may already be
  there, decided or rejected.

## Kinds of contribution
| Kind | How |
|---|---|
| Typo, broken link, docs-only fix | Branch `docs/<slug>`, PR. No change folder needed. |
| Bug in a hook or script | Branch `fix/<slug>`, change folder, a check that fails before the fix and passes after. |
| New behaviour (skill, hook, gate, adapter, flavor) | Branch `improve/<slug>`, full EPE cycle. Open an issue first if it changes a default. |
| A lesson from a project that runs the harness | `make harness-harvest SRC=<project>` shows its meta-improvements; bring one as an `improve/` change and name the project it came from. |

## The cycle for a change
1. `make epe-new SLUG=C-nn-slug` and fill in `story.md` with criteria in Given/When/Then.
2. `/epe-1-explore`, then `/epe-2-plan`: one test per criterion. A person approves the plan.
3. `/epe-3-execute`: tests first, then the change. A behaviour change ships `changes/<slug>/check.sh`, reproducible,
   that prints how many cases were wrong before and how many pass after. `make checks` runs every one.
4. `/epe-4-review` from another session, then `/epe-5-apply`, which ends with `/epe-6-archive` in the same PR.
5. A changelog fragment in `changelog.d/` ([changelog.d/README.md](changelog.d/README.md)). Do not render
   `CHANGELOG.md` inside a change PR.

## Rules that reviewers check
- The repo is in English (decision D9). A project's memory can be in any language.
- The harness stays domain-free: anything specific to a stack goes in a project's `phase_skills`, not here.
- No secrets, no client data, no `--force`, no rewriting published history.
- `make doctor` green and `make checks` passing before asking for review.
- Merges are always done by a person.
