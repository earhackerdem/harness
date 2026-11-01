---
date: 2026-11-01
state: deferred
anchor: journal: 2026-11-01 · C-18 the agent runs validation.md before the human
---
C-18 review (opinion): nothing ties a row's `PASS` to an actual run; the gate could read Playwright's JSON report under `validation/` and require a passed test titled with each case id

**Verdict and why:** deferred. A real gap, declared in `docs/validation.md` («it cannot prove the agent really ran the case») and
softened by C-18's review fixes (the evidence must be a file that reaches the PR; the summary no longer claims every case was
run). Reading a report stays within «the gate only reads files», but it ties the method to one runner and one report format, and
projects also run cases with the browser tool. Reopen with the numbers of odoo-harness PR #37's first real run: if its `PASS` rows
and its runs disagree, this becomes the next change (an optional `Report:` line in `## Setup`).
