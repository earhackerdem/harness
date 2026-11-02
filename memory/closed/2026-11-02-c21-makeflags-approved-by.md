---
date: 2026-11-02
state: deferred
anchor: journal: 2026-11-02 · C-21 two lanes: mvp and quality
---
C-21 review: `MAKEFLAGS='APPROVED_BY=x' make track TO=quality` passes the MVP gate, because GNU make reports a variable from an exported `MAKEFLAGS` with origin «command line»

**Verdict and why:** deferred. Reproduced on GNU Make 3.81. C-20's `ACCEPTED_BY` uses the same `$(origin …)` guard and has
the same gap, so the fix belongs to both recipes at once. Inside a recipe, make offers no reliable way to tell a real
command-line variable from one that came in through `MAKEFLAGS`. The guard was never meant to stop an agent, since an agent's
Bash call is a command line too; it stops a name left sitting in the environment. The real guards are the rule in `/track` and
`/promote`, plus the ledger row a person reads in the PR. `docs/tracks.md` and the `track` skill now say so. Reopen if a name
ever reaches `product/track.md` without a person giving it.
