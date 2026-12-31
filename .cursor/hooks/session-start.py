#!/usr/bin/env python3
"""Cursor sessionStart: runs the startup hooks from .claude/hooks and returns their text as
additional_context (Cursor's format). Exits 0 on error.

It also says, every session, that Cursor has no pre-edit gate (C-35, 2026-12-21): Cursor offers no hook before a file
edit, so gate-plan and guard-tests never run here, and an agent reading only the profile line would assume they do.
The net is git: the pre-commit hook (make install-hooks) refuses staged code without an approved plan, and CI's
harness-gates.py judges the pull request."""
import json
import os
import subprocess
import sys

ROOT = os.environ.get("CURSOR_PROJECT_DIR") or os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
HOOKS = [["profile.py"], ["session-guard.py"], ["inbox.py"], ["memory-compaction.py", "notify"]]
NO_EDIT_GATE = ("Cursor: no pre-edit gate. Cursor has no hook before a file edit, so the plan gate (gate-plan) and the "
                "tests barrier (guard-tests) do not run here; only guard-commands runs, before shell commands. The net is "
                "the pre-commit git hook (make install-hooks), which refuses staged code without an approved plan, and "
                "CI's scripts/harness-gates.py on the pull request.")


def main():
    try:
        raw = sys.stdin.read()
    except Exception:
        raw = ""
    parts = []
    for h in HOOKS:
        path = os.path.join(ROOT, ".claude", "hooks", h[0])
        if not os.path.isfile(path):
            continue
        try:
            res = subprocess.run([sys.executable, path, *h[1:]], input=raw, capture_output=True, text=True, timeout=20, cwd=ROOT)
        except Exception:
            continue
        out = (res.stdout or "").strip()
        if not out:
            continue
        try:
            out = (json.loads(out).get("hookSpecificOutput") or {}).get("additionalContext") or ""
        except Exception:
            pass
        if out:
            parts.append(out)
    parts.append(NO_EDIT_GATE)
    print(json.dumps({"additional_context": "\n\n".join(parts)}, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception:
        sys.exit(0)
