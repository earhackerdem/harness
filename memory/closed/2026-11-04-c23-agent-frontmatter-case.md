---
date: 2026-11-04
state: deferred
anchor: journal: 2026-11-04 · C-23: the effort level in the profile, the launcher and the clicks agent
---
C-23 review (opinion): check AC2.3 («nothing validates an agent's frontmatter keys») is a grep over four files, so it would also pass if one of them rejected unknown keys in other words; it could run `lint.py` and `guard-tests.py` on the real agent file and assert exit 0

**Verdict and why:** deferred. Both hooks exit 0 on any error by design (CLAUDE.md: «hooks never break the flow»), so «exit 0» proves nothing about
acceptance, and the real proof is the claim's own evidence: a real session loads the agent (`claude -p` with `browser-runner` at
`effort: low` is the first real use, after the merge). The grep is the honest limit of what a check can say here. Reopen if a
Claude Code release starts rejecting unknown agent keys, or if a hook ever validates frontmatter.
