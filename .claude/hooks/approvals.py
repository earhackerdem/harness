#!/usr/bin/env python3
"""UserPromptSubmit hook (C-35): records the person's approvals in the ledger (`_approvals.py`), so that the gates
that stand for a human decision read a human prompt, not a line the agent wrote.

Measured 2026-12-21 in the adversarial audit of 0.5.12: gate-plan opened on `Status: APPROVED` written by the agent
with no «plan approved» from anyone. Now gate-plan also asks for a record written here.

Records, only when the session is attended (`_approvals.attended`: headless `claude -p` is sdk-cli / attended 0):
  - plan        the prompt contains «plan approved» or «plan aprobado» (any case), `.epe/active` is a valid pointer and
                its plan file exists: the plan's normalized sha256.
  - delegation  the prompt, stripped, starts with /epe-autopilot or /epe-orchestrator (the literal slash command: a
                phrase like «como los últimos PRs» delegates nothing).
  - mock        «apruebo el mock <slug>» / «I approve mock <slug>» as its own sentence, matching the active plan's mock.
  - mock-waiver «sin mock» / «without mock» alone or closing a sentence with no negation; ending an /epe-autopilot
                request (C-36).
  - statement   the prompt names mvp / accept… / acept… / approv… / aprob…: its first 500 characters, for
                track.py and branch-flow.py to find the person's name in.
Prints nothing except an optional additionalContext saying what it recorded. Exit is always 0.
"""
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

PLAN = re.compile(r"plan (approved|aprobado)", re.I)
DELEGATION = re.compile(r"^/(epe-autopilot|epe-orchestrator)(?=\s|$)")
# The mock's words count only as a sentence of their own (adversarial review of C-36): «no te apruebo el mock x»,
# a question, a condition or a quoted gate message approve nothing. After the phrase: only the review layer's trailer.
YES = r"(?:(?:sí|va|ok|okay|vale|listo|perfecto|bien|de acuerdo|yes|good|great|fine)[,:]?[ \t]+|si,[ \t]+)*"
MOCK = re.compile(rf"^{YES}(?:apruebo el mock|i approve(?: the)? mock)[ \t]+[«\"'`]?([^\W_][\w.-]*)[»\"'`]?"
                  r"(?:[ \t]*[·(].*)?[.!]*$", re.I)
ONLY_WAIVER = re.compile(rf"^{YES}(?:(?:hazlo|sigue|continúa|procede)(?: directo)?,?[ \t]+)?(?:sin mock|without mock)[.!]*$", re.I)
ENDS_WAIVER = re.compile(r"[,;:—][ \t]*(?:sin mock|without mock)[.!]*$", re.I)
DELEGATED_WAIVER = re.compile(r"\b(?:sin mock|without mock)[ \t]*[.!]*$", re.I)  # «/epe-autopilot <request> sin mock»
NEGATION = re.compile(r"\b(no|not|nunca|jamás|never|don't|tampoco)\b", re.I)
STATEMENT = re.compile(r"\b(mvp|accept\w*|acept\w*|approv\w*|aprob\w*)\b", re.I)


def sentences(prompt):
    """The prompt's sentences; one that follows a line ending in «no» (broken in two) is dropped."""
    out, before = [], ""
    for part in re.split(r"(?<=[.!?…])\s+|\n+", prompt):
        part = part.strip()
        if not part:
            continue
        if not re.search(r"\b(no|not|nunca|never)$", before, re.I) and not re.search(r"[?¿]", part):
            out.append(part)
        before = part
    return out


def waives(prompt, delegated):
    for part in sentences(prompt):
        if ONLY_WAIVER.match(part) or (ENDS_WAIVER.search(part) and not NEGATION.search(part)):
            return True
    if not delegated:
        return False
    last = (sentences(prompt) or [""])[-1]
    return bool(DELEGATED_WAIVER.search(last)) and not NEGATION.search(last) and prompt.strip().endswith(last)


def main():
    try:
        data = json.load(sys.stdin)
    except Exception:
        return 0
    if not isinstance(data, dict):
        return 0
    from _approvals import append, attended, mock_record, plan_hash, read_active, resolve_plan, stamp, toplevel  # noqa: E402
    from _config import load, root  # noqa: E402
    if not attended():
        return 0
    prompt = data.get("prompt")
    if not isinstance(prompt, str) or not prompt.strip():
        return 0
    cwd = data.get("cwd") or os.environ.get("CLAUDE_PROJECT_DIR") or os.getcwd()
    sid = data.get("session_id") or data.get("sessionId") or "nosession"
    ts = stamp()
    said = []
    if PLAN.search(prompt):
        change, plan, problem = resolve_plan([toplevel(cwd), root(cwd)], load(cwd))
        sha = plan_hash(plan) if plan and not problem else ""
        if sha and append(cwd, {"kind": "plan", "ts": ts, "session": sid, "change": change, "sha256": sha}):
            said.append(f"the plan approval of {change} (sha256 {sha[:12]}…; editing the plan beyond its Status:/Approved "
                        "lines needs a new «plan approved»)")
    m = DELEGATION.match(prompt.strip())
    skip = waives(prompt, bool(m))
    if m:
        record = {"kind": "delegation", "ts": ts, "session": sid, "skill": m.group(1)}
        if skip:
            record["sin_mock"] = True
        if append(cwd, record):
            said.append(f"a /{m.group(1)} delegation, valid 12 h" + (", without mock" if skip else ""))
    elif skip:
        change, _ = read_active([toplevel(cwd), root(cwd)])
        if change and append(cwd, {"kind": "mock-waiver", "ts": ts, "session": sid, "change": change}):
            said.append(f"that {change} goes without mock")
    for found in filter(None, map(MOCK.match, sentences(prompt))):
        slug = found.group(1).rstrip(".")
        record = mock_record([toplevel(cwd), root(cwd)], load(cwd), slug)
        if record and append(cwd, dict(record, ts=ts, session=sid)):
            said.append(f"the approval of the mock «{slug}» of {record['change']}")
    if STATEMENT.search(prompt):
        append(cwd, {"kind": "statement", "ts": ts, "session": sid, "text": prompt[:500]})
    if said:
        text = "Approvals ledger (approvals.py hook): recorded " + "; ".join(said) + "."
        print(json.dumps({"hookSpecificOutput": {"hookEventName": "UserPromptSubmit", "additionalContext": text}},
                         ensure_ascii=False))
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception:
        sys.exit(0)
