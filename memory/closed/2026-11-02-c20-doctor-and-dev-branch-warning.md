---
date: 2026-11-02
state: deferred
anchor: journal: 2026-11-02 · C-20 branch flow dev → staging → main
---
C-20 review: `make doctor` does not validate `branch_flow` (only `make flow` does), and `session-guard` warns about working on `main`/`master` but not on the dev or staging branch under the flow

**Verdict and why:** deferred. Both are a line each, in files C-19/C-21 may also touch (`doctor.sh`) or that run on every session
start. A broken key already falls back to today's behaviour and `make flow` names it; a direct push to a stage branch is blocked
by `guard-commands`. Add both once the flow has a first real project (odoo-harness).
