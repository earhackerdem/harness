# Evidence — C-25-peldano-fix

| AC | Test | Result |
|---|---|---|
| AC1–AC4 | `check.sh` greps over `.agents/skills/triage/SKILL.md` and `AGENTS.md` | ok; the same file against 0.5.3 (`main`): 32 WRONG (red) |
| AC5 | the figures in the recipe against the note's table; means recomputed from the per-run costs (0.360 / 0.205) | ok |
| AC6 | `VERSION`, `harness.json`, changelog fragment, meta-improvement `applied` | ok |
| AC7 | private-name grep over changed files and commit messages | ok (it first caught a client word in the meta-improvement; reworded) |

- `bash changes/C-25-peldano-fix/check.sh .` → 33 ok · 0 WRONG.
- `make checks` → 16 checks · 1566 ok · 0 WRONG · 0 failed. C-24's check asserted «exactly 0.5.3»; it now says «0.5.3 or later» (the same move C-23 made).
- Two errors of mine caught by the check before the PR: the arm-B mean cost is 0.205, not 0.21 (rounded in my favor); a client word in a public file.
- Not verified here: the recipe itself on a second defect or a second model (the evidence is one module, one defect, Sonnet 5.5 at medium).
