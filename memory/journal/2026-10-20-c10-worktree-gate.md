# 2026-10-20 — C-10: the gates also cover secondary worktrees (0.3.3)

**Who:** Saúl Pérez (author) with Claude, from GlobalHealth. He chose to fix it before Story B ("Sí, primero").

**What:** `_config.worktree()` finds the worktree of this project that holds a path, and `relative()` measures against
it. `gate-plan` reads `.epe/active` in the file's worktree first, then in the main one. Details, red-before-green and
numbers in `changes/C-10-worktree-gate/`.

**Surprise:** a session started inside the secondary worktree was not gated either (case 3), not only edits reached
from the main one. And `lint.py` was silent there too.
