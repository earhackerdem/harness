# 2026-10-08 — The publishable harness moves to the personal brand; the branded copy is retired

**Who:** Saúl Pérez (author) with Claude.

## Intent
Saúl, after seeing the structure: «cambio de opinión, me sirve más a mí para mi marca personal el harness» (I changed
my mind, the harness is more useful to me for my personal brand). And he asks whether having the harnesses in English
is worth it.

## What was done
- Deleted the branded development copy (0 commits, 0 remotes; regenerable with `make new`).
- D8 in `decisions.md`: this repo is the publishable harness under earhackerdem; D1 Revised, D7 Discarded.
- README and `harness.json` without references to the employer; inbox items for publication and language added.
- The agent's private memory updated (identities and location).

## Verification
`grep -ri` for the employer's name over the repo leaves only the historical evaluation of the course harness in
`research.md` and the dated record of D1/D7, which is not rewritten (anonymized on 2026-10-20, see
`2026-10-20-public-history.md`).

## Declared debt
- Language: undecided; the recommendation was given in chat (English for the harness if the authority sought is global;
  Spanish for the content projects, which are for their audience).
