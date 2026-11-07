# Evidence — C-26-rastro-de-commits

| AC | Test | Result |
|---|---|---|
| AC1 | install-hooks in a throwaway repo writes an executable `commit-msg` (common-dir path) | ok |
| AC2 | stamp.py over a fixture transcript with an old, a last-real and a synthetic assistant record; same session keeps, other session resets | ok (10 cases) |
| AC3 | garbage stdin, missing transcript, no git repo, missing message file: exit 0, silent | ok (4 cases) |
| AC4 | real `git commit` through the installed hook: 6 trailers + preserved `Co-Authored-By`, read by `git interpret-trailers`; amend does not duplicate | ok |
| AC5 | stale stamp, no stamp, undeclared flow, `HARNESS_FLOW`, `HARNESS_AGENT/MODEL/EFFORT` | ok (9 cases) |
| AC6 | merge commit untouched | ok |
| AC7 | `summary` groups and counts commits without trailers; Makefile recipe | ok |
| AC8 | settings and Copilot hooks register the stamp on three events; doctor warning; orchestrate env; skills, template, AGENTS.md, CLAUDE.md | ok (11 cases) |
| AC9–AC10 | release files; private-name grep | ok |

- `check.sh` → 56 ok · 0 WRONG; against 0.5.4 (`main`) 47 WRONG (red). `make checks` → 17 checks · 1622 ok · 0 WRONG.
- Not only the fixture: the hook was also run against this very session's real transcript and a commit through it read `Flow: fix · Agent: claude-code 2.1.319 (claude-vscode) · Model: claude-sonnet-5-5 · Effort: medium`.
- A bug the check caught in my first run: `"…«$want»"` made bash 3.2 read the variable name with the guillemet in it (unbound variable).
- Not verified: Copilot's and Cursor's real payloads (only the shape the harness already assumes); a headless `claude -p` child was not re-run end to end with the hook; behavior under two sessions in one checkout (documented as unsupported).
