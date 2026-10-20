# 2026-10-20 — The record is anonymized and the public history starts fresh

**Who:** Saúl Pérez (author) with Claude, from GlobalHealth.

## Intent
Saúl Pérez asked to clean the harness memory of every reference to his employer before creating the repo under his
personal GitHub account, then to start a fresh git history. Asked about scope, he chose to remove the clients too,
since nothing from an employer or a client should go public (AGENTS.md). He chose to adjust the entries rather than
delete them, to move the old `.git` to a backup instead of deleting it, and to create a private repo first.

## What was done
- The employer, its course, its repo, the client and its repos, the project folders by owner and the employer e-mail
  are out of `memory/` (decisions D1–D8, research `#evaluation`, inbox, five journal entries), of `CHANGELOG.md` and
  of `changes/C-01`. The neutral names follow the README: "the course harness" (an employer's) and "the Odoo harness"
  (a client's); "the branded copy" for the retired development copy (D7, D8). The decisions, dates, quotes and
  measurements are unchanged.
- This closes the debt declared in `2026-10-08-brand-names-out-private-memory-gone.md`.

## Verification
`grep -rniE` with the employer's, the course's, the client's and the source repos' names over the whole tree,
excluding `.git`: 0 hits. `make doctor` and `make skills-check` green.
