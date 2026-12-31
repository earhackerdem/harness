---
date: 2026-12-30
---

`make checks`: C-12 gives 2 WRONG on `main` (0.6.0, ea3fa44) on this Mac, seen while doing C-36: AC4 and AC5 expect the
hook's python to reject 3.14-only syntax and it passes (the hook's python now accepts it). Not fixed there.
