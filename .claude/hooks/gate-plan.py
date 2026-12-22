#!/usr/bin/env python3
"""PreToolUse edit hook (Edit|Write|MultiEdit; also VS Code and Copilot CLI): the deterministic gate of
the EPE cycle. Cursor has no pre-edit event: there the gate is discipline.

Editing a `code` path (harness.json) requires an active change with a plan the PERSON approved:
  1. `.epe/active` at the root holds a relative path under `<changes_dir>/` or `openspec/changes/`, with no `..`
     segment (e.g. changes/C-01-slug). A folder that does not exist is named, with its archived sibling if any.
  2. `<change>/<plan_file>` exists (harness.json → plan_file, default plan.md; set it to design.md or an OpenSpec
     artifact when the plan lives there: no bridge file needed).
  3. The plan has the line `Status: APPROVED`.
  4. The approvals ledger (`_approvals.py`, written by the approvals.py UserPromptSubmit hook from the person's own
     prompt) has a `plan` record for the plan's current normalized sha256, or a /epe-autopilot | /epe-orchestrator
     delegation younger than 12 h.
Why 3 is not enough (C-35): in the adversarial audit of 2026-12-21 the agent wrote `Status: APPROVED` itself, and
pointed `.epe/active` at an absolute folder holding a plan it wrote; both opened the gate. The hash leaves out the
`Status:` / `Approved…` lines, so /epe-2-plan can still flip Status after the person's words; editing anything else
in the plan closes the gate until they approve again. An archived plan keeps its approval (the path is not hashed).
PROFILE=supervised → blocks. PROFILE=autonomous → warns once per session.
/epe-2-plan writes Status on "plan approved"; /epe-6-archive removes `.epe/active`. Exit is always 0.
Also (C-35, 2026-12-21, same audit), whatever the path:
  - the approvals ledger itself is never edited by Edit/Write, in both profiles (an agent's line would be a forged
    approval; what Bash writes is guard-commands' business);
  - in a project (`.agents/harness-manifest.json` exists), a file the manifest lists is harness-owned: blocks
    (supervised) or warns (autonomous) and points at memory/meta-improvements/. The mother has no manifest;
  - harness.json that does not parse, with no session snapshot to fall back on: any edit outside `exempt` and the
    harness layer blocks (supervised) or warns, «harness.json does not parse» (breaking it no longer empties `code`).
The profile and harness.json come from the session snapshot when there is one (_config.load, _profile.read_profile).
"""
import json
import os
import re
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _approvals import fresh_delegation, ledger_path, plan_hash, plan_recorded, read_ledger, resolve_plan  # noqa: E402
from _config import is_code, is_exempt, is_harness, load, relative, root, worktree  # noqa: E402
from _harness import file_path, guarded, read, respond  # noqa: E402
from _profile import blocks, later_note, read_profile  # noqa: E402


def plan_approved(bases, cfg, cwd):
    """`bases`: the worktree of the edited file first, then the main one. `.epe/active` is per worktree (it is
    git-ignored); the first one found wins, and its plan is looked for in the same order (the change folder lives
    on the branch checked out in the file's worktree). The ledger is the repo's, shared by every worktree.
    Returns (ok, detail)."""
    plan_file = cfg.get("plan_file") or "plan.md"
    change, plan, problem = resolve_plan(bases, cfg)
    if problem:
        return False, problem
    if not re.search(r"^Status:\s*APPROVED", open(plan, encoding="utf-8").read(), re.M):
        return False, f"{change}/{plan_file} has no line `Status: APPROVED`"
    records = read_ledger(cwd)
    if plan_recorded(records, plan_hash(plan)) or fresh_delegation(records):
        return True, ""
    where = ledger_path(cwd) or "<git common dir>/harness/approvals.jsonl, and there is no git here"
    return False, (f"{change}/{plan_file} says `Status: APPROVED`, but the approvals ledger ({where}) has no record of "
                   "the person's \"plan approved\" for its current text, nor a /epe-autopilot or /epe-orchestrator "
                   "delegation younger than 12 h. The line alone is not an approval: the person writes \"plan approved\" "
                   "in their own prompt (the approvals.py hook records it); if the plan changed after they approved it, "
                   "they approve it again")


def is_ledger(fp, cwd):
    """Is `fp` the approvals ledger (of the session's repo, or of the repo holding the file)?"""
    target = os.path.realpath(fp if os.path.isabs(fp) else os.path.join(cwd, fp))
    folder = os.path.dirname(target)
    while folder and not os.path.isdir(folder):
        parent = os.path.dirname(folder)
        folder = "" if parent == folder else parent
    for where in {cwd, folder} - {""}:
        p = ledger_path(where)
        if p and os.path.realpath(p) == target:
            return True
    return False


def manifest_listed(rel, bases):
    """The project's `.agents/harness-manifest.json` (the worktree of the file first, then the main one) lists `rel`.
    The mother template has no manifest, so nothing is listed there."""
    for base in bases:
        if not base:
            continue
        try:
            with open(os.path.join(base, ".agents", "harness-manifest.json"), encoding="utf-8") as f:
                files = json.load(f).get("files")
        except Exception:
            continue
        return isinstance(files, dict) and rel in files
    return False


def main():
    ev = read()
    if not ev:
        return 0
    fp = file_path(ev)
    if not fp:
        return 0
    cwd, sid = ev["cwd"], ev["sid"]
    if is_ledger(fp, cwd):  # both profiles: the ledger stands for the person's words, never the agent's
        return respond(ev, "block", (
            "BLOCKED (both profiles). The approvals ledger is written only by the approvals.py hook, from the person's "
            "own prompt: an agent's line in it would be an approval nobody gave. Ask the person to write \"plan "
            "approved\" (or /epe-autopilot) themselves."))
    cfg = load(cwd, sid)
    rel = relative(fp, cwd)
    if not rel:
        return 0
    p = read_profile(cwd, sid)
    supervised = blocks(p.get("PROFILE"))
    note = "".join("\n" + n for n in [cfg.get("_note")] if n) + later_note(p)
    bases = [worktree(fp, cwd), root(cwd)]
    if cfg.get("_broken") and not is_exempt(rel, cfg) and not is_harness(rel):
        msg = (f"harness.json does not parse, and this session has no copy of it from SessionStart, so the harness "
               f"cannot tell whether {rel} is code. Fix harness.json first (it is editable); then the edit is "
               "checked as usual.")
        if supervised:
            return respond(ev, "block", "BLOCKED (supervised profile). " + msg + note)
        return respond(ev, "warn", "Warning (autonomous profile): " + msg + note)
    if manifest_listed(rel, bases):
        msg = (f"{rel} is a harness-owned file in this project (.agents/harness-manifest.json lists it). It is not edited "
               "in place: record the improvement in memory/meta-improvements/, take it upstream to the template, and "
               "it comes back with the next `make harness-update`. A deliberate fork is a listed state, not an accident.")
        if supervised:
            return respond(ev, "block", "BLOCKED (supervised profile). " + msg + note)
        return respond(ev, "warn", "Warning (autonomous profile): " + msg + note)
    if not is_code(rel, cfg):
        return 0
    ok, detail = plan_approved(bases, cfg, cwd)
    if ok:
        return 0
    msg = (f"EPE gate: you are about to edit code ({rel}) but {detail}.\n"
           "Cycle order: /epe-1-explore → /epe-2-plan (the person you work with writes \"plan approved\" in their own "
           "prompt) → /epe-3-execute.")
    if not supervised:
        marker = os.path.join(tempfile.gettempdir(), f"harness-gate-plan-warned-{sid}")
        if os.path.exists(marker):
            return 0
        open(marker, "w").close()
        return respond(ev, "warn", "Warning (autonomous profile, shown once per session): " + msg + note)
    return respond(ev, "block", "BLOCKED (supervised profile). " + msg + note)


if __name__ == "__main__":
    sys.exit(guarded(main, "gate-plan"))
