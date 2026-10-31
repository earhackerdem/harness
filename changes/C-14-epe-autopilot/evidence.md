# Evidence — C-14-epe-autopilot

## Red before green
`check.sh <a clean export of main, 0.4.2>`: **21 WRONG, 3 ok**, exit 1 (no skill, no citers, no hint; the 3 ok are the
"hint silent" cases plus the absent-hint case that trivially does not fire).

## Green
`check.sh .` on this branch: **24/24 ok**, exit 0.

| AC | Cases | Result |
|---|---|---|
| AC1 | `SKILL.md`, `skills-check.py epe-autopilot`, symlink | ✅ |
| AC2 | names merge, deploy, protected branch, `--force`, `blocked_commands`, delete data, "Stop and ask" | ✅ |
| AC3 | `Approved: … by delegation of <NAME> (<ROLE>)` and "Assumptions by delegation" | ✅ |
| AC4 | step 0 runs `git merge-base --is-ancestor` on the PRs said to be merged | ✅ |
| AC5 | AGENTS.md, skills README, triage, docs/epe-cycle.md; hint fires on 5 delegation phrasings (es/en) and stays silent on "fix a typo" and "revisa el PR 12" | ✅ |

`python3 scripts/skills-check.py`: 17 skills, 0 errors.

## Where the behaviour was measured
odoo-harness (Saúl Pérez), PRs #16-#23 (2026-10-29/30; their journals say «por delegación»): every one ended in a PR with one review round applied,
archived as its last commit, and a report of assumptions. The stacked-PR trap (AC4) happened there on 2026-10-30: #22 and #23
merged into their base branches, `main` only got #21; PR #24 landed them.
