---
date: 2026-11-02
state: deferred
anchor: journal: 2026-11-02 · C-20 branch flow dev → staging → main
---
C-20 review (opinion): a change PR merged into dev can weaken `branch_flow.checks` (to `[]` or `["true"]`) and the next promotion passes; the gate travels with the code it gates

**Verdict and why:** deferred. Reading the gate from the tested SHA (the review's own fix) is the right source; the change that
weakens it is a reviewed PR into dev, and the promotion body states «no suite configured». A warning when the promoted range
touches `harness.json → branch_flow` is cheap; reopen if a project is seen weakening its gate that way.
