# 2026-10-20 — exploratory pass, harness first, local prototypes (0.3.1)

**Who:** Saúl Pérez (author) with Claude, from GlobalHealth (`sandbox`) while closing the review of PR #20.

## Intent
Saúl Pérez noticed that the Chrome exploration he had asked for on 2026-10-18 did not run after `/epe-5-apply`.
It lived only in GlobalHealth's inbox. He set the order: the agent explores first and, if it finds no defects,
hands the validation to him; if it finds some, the agent redoes the work, or stops when it needs human judgment.
He also restated that prototypes are local, versioned HTML, not Claude artifacts, and that harness improvements
come before product work.

## What was done
- `epe-3-execute` Final verification step 2: exploratory pass, agent first, with the gate order and what to do with
  each kind of defect. The chat wrap-up lists it.
- `epe-5-apply` step 3 runs it again over what the fixes touched; return and antipatterns mention it.
- `AGENTS.md` § Meta-improvement: "Harness first". Saúl suggested CLAUDE.md. It went to AGENTS.md because the rule
  holds for every agent, and CLAUDE.md imports AGENTS.md.
- `product-discovery` and `epe-2-plan`: no hosted copy of the prototype unless the person asks. The repo rule
  already existed since 2911d83; GlobalHealth had not run `make harness-update` since.
- `VERSION` and `harness.json` 0.3.1, CHANGELOG, inbox (browser row partly closed), meta-improvements.

## Declared debt
- Branch `improve/exploracion-navegador-y-harness-primero`, no remote: Saúl merges it into `main` himself.
- Still open: the `navigate` guard to local/dev URLs, and a nudge when the template is newer than the project.
