# Closed — review verdicts already triaged

Travels into the finders and validators of /epe-4-review (`make closed`: one line per verdict, which they open as
needed; `make closed FULL=1`: every verdict whole) so they do not re-litigate what was already decided.

| State | Meaning |
|---|---|
| 🔒 frozen | not reported; human decision or reproduced false positive |
| ↩️ reopenable | only with new evidence, citing the row |
| ⏸️ deferred | goes to debt, not to findings |
| 🧩 partial | only the instances still missing |

## Writing an entry
One file per verdict, `memory/closed/YYYY-MM-DD-slug.md`:

```
---
date: 2026-10-20
state: frozen
anchor: journal: 2026-10-20 · <journal title>
---
<The finding, in one line>

**Verdict and why:** …
```
`state` is one of `frozen` · `reopenable` · `deferred` · `partial`.
