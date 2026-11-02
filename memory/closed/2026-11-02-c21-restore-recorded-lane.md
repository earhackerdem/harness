---
date: 2026-11-02
state: frozen
anchor: journal: 2026-11-02 · C-21 two lanes: mvp and quality
---
C-21 review: with `harness.json` hand-edited to quality while the ledger's last row says mvp, `make track TO=mvp` «puts back» mvp instead of refusing quality → mvp; a forged ledger row `quality → mvp` also flips the lane

**Verdict and why:** rejected (frozen).
- **Restoring the recorded lane.** The ledger is the record. A lane that was never switched through `make track` was never
  quality, so restoring mvp relaxes nothing that was approved.
- **The forged ledger row.** A hand-written row in `product/track.md` is a visible diff in its PR, just like an edit to
  `harness.json`. Since the review, a hand row is the documented way back to mvp: a decision, then the row with its `D<n>`.
- **The same review closed the dangerous half.** While `harness.json` and the ledger disagree, `_track.relaxed()` relaxes
  nothing (check `C2`).
