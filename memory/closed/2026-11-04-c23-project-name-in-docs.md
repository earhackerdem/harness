---
date: 2026-11-04
state: frozen
anchor: journal: 2026-11-04 · C-23: the effort level in the profile, the launcher and the clicks agent
---
C-23 review: the diff names `odoo-harness` in six added lines (docs/models.md, changelog.d, research, journal), against the public repo's «no client name» rule

**Verdict and why:** rejected (frozen), by delegation of Saúl Pérez (author). `odoo-harness` is the name of a derived harness
project, not a client: the brief's list of forbidden names (kept outside the repo) does not contain it, `origin/main` already
names it 112 times (docs/models.md alone twice, with the same measurements), and the story calls the place of the tests only
«a client-side project». The confidential names are the ones of customers inside such a project; the grep over the diff and the
commit messages for those prints 0. Reopen if Saúl decides the project's own name is private.
