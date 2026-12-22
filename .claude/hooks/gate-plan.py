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
"""
import os
import re
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _approvals import fresh_delegation, ledger_path, plan_hash, plan_recorded, read_ledger, resolve_plan  # noqa: E402
from _config import is_code, load, relative, root, worktree  # noqa: E402
from _harness import file_path, read, respond  # noqa: E402
from _profile import blocks, read_profile  # noqa: E402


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


def main():
    ev = read()
    if not ev:
        return 0
    fp = file_path(ev)
    if not fp:
        return 0
    cfg = load(ev["cwd"])
    rel = relative(fp, ev["cwd"])
    if not rel or not is_code(rel, cfg):
        return 0
    ok, detail = plan_approved([worktree(fp, ev["cwd"]), root(ev["cwd"])], cfg, ev["cwd"])
    if ok:
        return 0
    msg = (f"EPE gate: you are about to edit code ({rel}) but {detail}.\n"
           "Cycle order: /epe-1-explore → /epe-2-plan (the person you work with writes \"plan approved\" in their own "
           "prompt) → /epe-3-execute.")
    profile = read_profile(ev["cwd"]).get("PROFILE")
    if not blocks(profile):
        marker = os.path.join(tempfile.gettempdir(), f"harness-gate-plan-warned-{ev['sid']}")
        if os.path.exists(marker):
            return 0
        open(marker, "w").close()
        return respond(ev, "warn", "Warning (autonomous profile, shown once per session): " + msg)
    return respond(ev, "block", "BLOCKED (supervised profile). " + msg)


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception:
        sys.exit(0)
