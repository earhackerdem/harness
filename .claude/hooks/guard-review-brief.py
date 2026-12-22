#!/usr/bin/env python3
"""PreToolUse hook (Agent|Task): an adversarial-review subagent must carry the closed-verdicts index
(`make closed`, rendered from memory/closed/) INSIDE its prompt: subagents don't inherit context, and if the
index doesn't travel they re-litigate what was already decided. Checks presence, not judgement. Narrow trigger: only prompts that declare themselves a review
(adversarial/finder/validator/epe-4-review). The fixer of /epe-5-apply is exempt.
Escape: "NO-CLOSED: <reason>" in the prompt. Limitation: doesn't see agent() inside a Workflow.
Either form of the index counts (C-35, 2026-12-21): the default headings (`make closed`, one line per verdict) and the
whole document (`make closed FULL=1`); both carry the index title and every verdict title, which is what
`_memory.closed_markers` looks for.
Narrower trigger (C-35, 2026-12-21): a development subagent (implementer, tester, browser-runner) is never a review,
and paths are read as file names, not as a declaration (`.agents/skills/epe-4-review/SKILL.md`,
`.claude/hooks/guard-review-brief.py`): an implementer brief that named the files it had to edit was being blocked.
Blocks via exit 2. Exit 0 on error.
"""
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import _memory  # noqa: E402
from _config import root  # noqa: E402

REVIEW = re.compile(r"adversarial|\bfinders?\b|\bvalidators?\b|epe-4-review|\blens (F-|of )", re.I)
APPLYING = re.compile(r"epe-5-apply|\bfixer\b|apply (each|the|these)\s+(approved\s+)?findings?", re.I)
ESCAPE = "NO-CLOSED:"
# a token that names a file: a segment, then «/…» (skills/epe-4-review/SKILL.md), or a name with an extension
# (guard-review-brief.py). A leading «/» alone is the slash command (/epe-4-review), which still declares a review.
PATHLIKE = re.compile(r"(?<![\w.~/-])[\w.~-]+(?:/[\w.~-]+)+/?|[\w.~-]+\.(?:md|py|sh|json|mjs|js|ts|toml|ya?ml)\b")
NOT_REVIEWERS = ("implementer", "tester", "browser-runner")


def declares_review(prompt, subagent=""):
    """The prompt declares a review (finder, validator, adversarial lens, /epe-4-review), read without its file
    names, and the subagent is not a development role."""
    if str(subagent or "").strip().lower() in NOT_REVIEWERS:
        return False
    return bool(REVIEW.search(PATHLIKE.sub(" ", prompt)))


def main():
    try:
        data = json.load(sys.stdin)
    except Exception:
        return 0
    if data.get("tool_name") not in ("Agent", "Task"):
        return 0
    tool_input = data.get("tool_input") or {}
    prompt = tool_input.get("prompt") or ""
    if not isinstance(prompt, str) or not prompt.strip():
        return 0
    if not declares_review(prompt, tool_input.get("subagent_type")) or ESCAPE in prompt or APPLYING.search(prompt):
        return 0
    cwd = data.get("cwd") or os.environ.get("CLAUDE_PROJECT_DIR") or os.getcwd()
    marks = _memory.closed_markers(root(cwd))
    if not marks or any(m in prompt for m in marks):
        return 0
    sys.stderr.write(
        "🔒 Adversarial-review subagent WITHOUT the closed-verdicts index.\n"
        "The prompt does not contain the output of `make closed` (memory/closed/: one line per verdict; `make closed "
        "FULL=1` for every verdict whole). Paste it as printed with the rule: "
        "🔒 don't report · ↩️ only with new evidence · ⏸️ goes to debt · 🧩 only the missing instances.\n"
        f'If this subagent doesn\'t need it, write "{ESCAPE} <reason>" in the prompt.\n')
    return 2


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception:
        sys.exit(0)
