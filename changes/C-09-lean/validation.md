# Validation — C-09-lean

For: Saúl Pérez (author).

## What changes, in one sentence
The harness costs about half of what it did for a first change, with the same gate, commits and checks.

## Check steps
1. Open `.agents/skills/epe-2-plan/SKILL.md` § Plan contents.
- [ ] The Execution rule names the threshold (3+ criteria or 2+ implementation files) and `harness.json → roles`.
2. In a project, plan a small ticket (1 criterion, 1 file).
- [ ] It is `single`; the orchestrator still commits the red as `test:` before the green.
3. `memory/research.md#lab-blog-lean`.
- [ ] harness-lean ≈ $4.4 per run vs $8.5 before; openspec-engine ≈ $4.5 with 5/5 strict validation.
