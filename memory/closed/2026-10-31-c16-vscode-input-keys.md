---
date: 2026-10-31
state: deferred
anchor: journal: 2026-10-31 · C-16 memory format checked when written
---
C-16 review (unverified): under VS Code, `lint.py` reads only `tool_input.file_path` and `check-journal.py` only `session_id`; if VS Code sends `filePath`/`sessionId`, the edit-time memory check is skipped and the close's marker becomes `nosession`

**Verdict and why:** deferred. Not reproducible here (no VS Code input captured), and the journal side already behaved this way
before C-16; the fix belongs to all PostToolUse/Stop hooks at once (`_harness.read()` already normalises PreToolUse input), not
to this change. Reopen with a captured VS Code payload.
