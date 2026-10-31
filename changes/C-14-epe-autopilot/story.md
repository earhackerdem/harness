## C-14: `/epe-autopilot` — one request taken to a reviewed PR, with the gates closed by delegation

**Origin:** odoo-harness (DIC Consultores), 2026-10-30. Saúl Pérez (architect) ran seven changes in a row there (PRs #16-#23)
by writing "no te frenes", "procede como con las tareas anteriores" or "si tienes dudas autorrespóndete": the agent ran story,
exploration, plan approved by delegation, red → green, real pass, PR, one adversarial review round as gate and fixer,
archive, and a final report with the assumptions. It worked, but it lived in the agent's private memory
(`delegacion-no-te-frenes`), not in a skill: another machine, IDE or person had nothing to invoke. On 2026-10-30 he asked
for "una metamejora tipo skill para que pueda pedir de manera rápida que sigas el proceso como en esta sesión".
**Triage:** change, bounded: one new skill plus its citers (skills README, AGENTS.md, triage, docs/epe-cycle.md, a hint),
a check.

### Story
As a person who delegates a whole change to the agent, I want to invoke one skill with the request, so that the agent
runs the full EPE cycle to a reviewed, archived PR without asking between phases, writes every decision it took on my
behalf where I will read it, and never merges or does anything irreversible outside the PR.

### Acceptance criteria
**AC1 — It exists and loads.** Given the harness, When `skills-check` runs, Then `epe-autopilot` passes (frontmatter
name = folder, description ≤ 1024, symlink in `.claude/skills/`).
**AC2 — The delegation has edges.** Given the skill, Then it lists what is delegated (exploration acceptance, plan
approval, review gate, fixer) and what never is (merge, deploy, protected branches, `--force`, `blocked_commands`,
deleting data, repos outside), and when to stop and ask.
**AC3 — Whose delegation is written down.** Given a plan approved under it, Then the skill prescribes
`Approved: <date>, by delegation of <NAME> (<ROLE>)` and an "Assumptions by delegation" list in the story.
**AC4 — Stranded PRs are checked first.** Given previous PRs merged into another PR's branch, Then step 0 checks they
reached the default branch and lands them before starting (measured in odoo-harness: #22 and #23 merged into their bases).
**AC5 — It is reachable.** Given the skill tables (AGENTS.md, skills README), triage and docs/epe-cycle.md, Then each
mentions it; and `harness.json → skill_hints` suggests it for "no te frenes", "hasta dejar el PR", "como los últimos PRs",
"full cycle", and not for "fix a typo".
