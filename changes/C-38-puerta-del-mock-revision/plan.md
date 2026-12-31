# Plan — C-38-puerta-del-mock-revision

Status: APPROVED
Date: 2026-12-30 · Approved by: Earvin Saúl Pérez Ramos (author) on 2026-12-30, por chat: «cuando termines las review
consideralas suficientes, esto implica un nuevo PR para la 29»

## Goal
Fix the confirmed findings of the adversarial review of PR #29, in a new PR.

## Scope / Out of scope
- In: approval and waiver phrases, the `Screens:` line, archived changes, malformed key, merges, mid-session edits,
  accented slugs, «archive» in a name; the missing test cases. 0.8.1.
- Out: forging the ledger through the shell (C-35's stated limit); case-different paths and rewriting `Screens:` to
  `none` under a delegation (memory/closed/).

## Gate
`bash changes/C-38-puerta-del-mock-revision/check.sh .`, plus the checks of C-36 and C-37.
