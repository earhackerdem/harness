#!/usr/bin/env python3
"""UserPromptSubmit hook (C-35): records the person's approvals in the ledger (`_approvals.py`), so that the gates
that stand for a human decision read a human prompt, not a line the agent wrote.

Measured 2026-12-21 in the adversarial audit of 0.5.12: gate-plan opened on `Status: APPROVED` written by the agent
with no «plan approved» from anyone. Now gate-plan also asks for a record written here.

Records, only when the session is attended (`_approvals.attended`: headless `claude -p` is sdk-cli / attended 0):
An approval is the whole message: every clause of it is an approval phrase or a listed courtesy, and it asks
nothing. Anything else records nothing, and the hook says so. (Two adversarial reviews showed that looking for the
phrase inside a message, and excluding negations one by one, lets conditions, quotes and refusals through.)
  - plan        «plan approved» / «plan aprobado», `.epe/active` is a valid pointer and its plan file exists: the plan's
                normalized sha256.
  - delegation  the prompt, stripped, starts with /epe-autopilot or /epe-orchestrator (the literal slash command: a
                phrase like «como los últimos PRs» delegates nothing).
  - mock        «apruebo el mock <slug>» / «I approve mock <slug>», matching the active plan's mock; the review layer's
                copied trailer is accepted.
  - mock-waiver «sin mock» / «without mock»; in an /epe-autopilot request, set off as its last clause (C-36).
  - statement   the prompt names mvp / accept… / acept… / approv… / aprob…: its first 500 characters, for
                track.py and branch-flow.py to find the person's name in.
Prints nothing except an optional additionalContext saying what it recorded. Exit is always 0.
"""
import json
import os
import re
import sys
import unicodedata

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

DELEGATION = re.compile(r"^/(epe-autopilot|epe-orchestrator)(?=\s|$)")
STATEMENT = re.compile(r"\b(mvp|accept\w*|acept\w*|approv\w*|aprob\w*)\b", re.I)
# What an editor or the harness wraps around the person's words; it is not part of the message.
WRAPPERS = re.compile(r"<(ide_[a-z_]+|system-reminder)>.*?</\1>", re.S)
# Exactly what the review layer's «Approve mock» button copies after the phrase (scripts/mock-feedback.py).
# Both lines, with the same name in them: a name is free text, so one line alone could carry «… pero todavía no».
TRAILER = re.compile(r"[ \t]*·[ \t]*v\d+[ \t]*\((?:huella|fingerprint)[ \t]+[0-9a-f]{12}\)\.[ \t]*(?:aprobado por|approved by):[ \t]*"
                     r"(?P<who>[^\n\"]{1,80})\.[ \t]*\n(?:registro|record):[ \t]*make mock-aprobar(?:-app[ \t]+SLUG=[\w.-]+|"
                     r"[ \t]+FILE=\S+)[ \t]+APROBADO_POR=\"(?P=who)\"[ \t]*(?=\n|$)", re.I)
SEPARATORS = re.compile(r"(?:[,;:!¡\n—…]|\.(?=\s|$)|:\)|[👍✅👌🙌🎉🚀\ufe0f\U0001F3FB-\U0001F3FF])+")
YES = r"(?:(?:sí|si|va|ok|okay|vale|listo|perfecto|bien|de acuerdo|yes|good|great|fine)[ \t]+)*"
PHRASES = {
    "plan": re.compile(YES + r"(?:el )?plan (?:aprobado|approved)", re.I),
    "mock": re.compile(YES + r"(?:apruebo el mock|i approve(?: the)? mock)[ \t]+[«\"'`“]?([^\W_](?:[\w.-]*?))[»\"'`”]?", re.I),
    "waiver": re.compile(YES + r"(?:(?:hazlo|sigue|continúa|procede)(?: directo)?[ \t]+)?(?:este cambio (?:va )?)?"
                         r"(?:sin mock|without mock)", re.I),
}
COURTESY = re.compile(r"sí|si|va|ok|okay|vale|listo|perfecto|bien|muy bien|genial|excelente|claro|de acuerdo|todo bien|"
                      r"está bien|gracias|muchas gracias|adelante|procede|continúa|sigue|sigue así|hazlo|dale|entonces|"
                      r"ahora sí|ya|aprobado|(?:hazlo|sigue|continúa|procede) directo|se ve bien|ya lo vi|yes|good|great|fine|looks good|thanks|thank you|go ahead",
                      re.I)
WAIVER_ONLY = re.compile(r"no|no hace falta|(?:este cambio )?no tiene pantallas|no te frenes", re.I)  # «No, sin mock»
DELEGATED_WAIVER = re.compile(r"(?:[,.;:—\n]|^/epe-(?:autopilot|orchestrator))[ \t]*(?:sin mock|without mock)[ \t]*[.!…]*$", re.I)
MENTION = re.compile(r"apruebo el mock|i approve(?: the)? mock|sin mock|without mock|plan (?:approved|aprobado)", re.I)


def clean(prompt):
    return WRAPPERS.sub("", unicodedata.normalize("NFC", prompt).replace("\r\n", "\n")).strip()


def approvals(message):
    """[(kind, slug)] when the whole message is an approval; [] otherwise."""
    if re.search(r"[?¿]", message):
        return []
    text = re.sub(r"(?m)^[ \t]*-[ \t]+|\*\*", "", TRAILER.sub("", message))
    found, extra = [], False
    for clause in filter(None, (c.strip() for c in SEPARATORS.split(text))):
        for kind, phrase in PHRASES.items():
            m = phrase.fullmatch(clause)
            if m:
                found.append((kind, m.group(1).rstrip(".") if kind == "mock" else ""))
                break
        else:
            if COURTESY.fullmatch(clause):
                continue
            if not WAIVER_ONLY.fullmatch(clause) or (found and clause.lower() == "no"):
                return []  # «sin mock, no» takes it back
            extra = True
    if extra and any(kind != "waiver" for kind, _ in found):
        return []  # «no, apruebo el mock x» approves nothing
    return found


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
    message = clean(prompt)
    delegated = DELEGATION.match(message)
    found = [] if delegated else approvals(message)
    bases = [toplevel(cwd), root(cwd)]
    if any(kind == "plan" for kind, _ in found):
        change, plan, problem = resolve_plan(bases, load(cwd))
        sha = plan_hash(plan) if plan and not problem else ""
        if sha and append(cwd, {"kind": "plan", "ts": ts, "session": sid, "change": change, "sha256": sha}):
            said.append(f"the plan approval of {change} (sha256 {sha[:12]}…; editing the plan beyond its Status:/Approved "
                        "lines needs a new «plan approved»)")
    if delegated:
        record = {"kind": "delegation", "ts": ts, "session": sid, "skill": delegated.group(1)}
        skip = bool(DELEGATED_WAIVER.search(message))
        if skip:
            record["sin_mock"] = True
            change, base = read_active(bases)
            if change and os.path.exists(os.path.join(base, change, "evidence.md")):
                record["done"] = change  # already executed: the waiver is for the next one
        if append(cwd, record):
            said.append(f"a /{delegated.group(1)} delegation, valid 12 h" + (", without mock" if skip else ""))
    elif any(kind == "waiver" for kind, _ in found):
        change, _ = read_active(bases)
        if change and append(cwd, {"kind": "mock-waiver", "ts": ts, "session": sid, "change": change}):
            said.append(f"that {change} goes without mock")
    for kind, slug in found:
        if kind != "mock":
            continue
        record = mock_record(bases, load(cwd), slug)
        if record and append(cwd, dict(record, ts=ts, session=sid)):
            said.append(f"the approval of the mock «{slug}» of {record['change']}")
    refused = not delegated and not found and MENTION.search(message)
    if STATEMENT.search(prompt):
        append(cwd, {"kind": "statement", "ts": ts, "session": sid, "text": prompt[:500]})
    text = ""
    if said:
        text = "Approvals ledger (approvals.py hook): recorded " + "; ".join(said) + "."
    elif refused:
        text = ("Approvals ledger (approvals.py hook): NOT recorded. An approval counts only when it is the whole message "
                "(short courtesies allowed, no questions). If the person meant to approve, tell them to send "
                "«apruebo el mock <slug>», «sin mock» or «plan aprobado» on its own.")
    if text:
        print(json.dumps({"hookSpecificOutput": {"hookEventName": "UserPromptSubmit", "additionalContext": text}},
                         ensure_ascii=False))
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception:
        sys.exit(0)
