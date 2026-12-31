#!/usr/bin/env python3
"""The plan gate at commit time: what the git `pre-commit` hook (`make install-hooks`) runs.

Why (C-35, 2026-12-21): gate-plan.py only sees the Edit/Write tools. In the adversarial audit the agent wrote `code`
through Bash (heredoc, sed, python -c) and nothing stopped it; git sees every path, whoever wrote it. So when a commit
stages `code` paths (harness.json → code, minus exempt) and gate-plan's rule does not hold (a valid .epe/active, its
plan with `Status: APPROVED`, and the approvals ledger's record of the person's "plan approved" or a fresh
delegation: `_approvals.plan_approved`, the same function, never a copy):
  supervised  → exit 1 with the reason on stderr (git refuses the commit);
  autonomous  → exit 0 with a warning on stderr.
Before that, the mock gate (C-36, `_approvals.mock_gate`) exits 1 in both profiles.
No `code` staged → silent exit 0. The profile is HARNESS_PROFILE, else .claude/profile.env (supervised without it);
there is no session here, so no snapshot: the files are read. An internal error never blocks a commit: exit 0 with
one stderr line saying the commit was NOT checked (the CI gate, harness-gates.py, is the net behind it).
Usage (cwd = the worktree's top level, as git runs hooks): python3 scripts/precommit-gate.py
"""
import json
import os
import re
import subprocess
import sys

HOOKS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), ".claude", "hooks")


def staged_paths(cwd):
    """Paths the commit adds, modifies or deletes (renames as delete + add), relative to the top level."""
    p = subprocess.run(["git", "diff", "--cached", "--name-only", "--no-renames", "-z"], cwd=cwd,
                       capture_output=True, text=True, timeout=10)
    if p.returncode != 0:
        raise RuntimeError("git diff --cached failed: " + p.stderr.strip()[:200])
    return [x for x in p.stdout.split("\0") if x]


def database_problem(cwd, cfg, paths, _approvals, _config):
    """Why this commit cannot go in a persistent database project, "" when it can: it rewrites or deletes a migration a
    protected branch already holds, or (inside an agent session) it relaxes the declaration itself."""
    def git(*args):
        p = subprocess.run(["git", *args], cwd=cwd, capture_output=True, text=True, timeout=10)
        return p.stdout.strip() if p.returncode == 0 else ""

    def raw(spec):
        try:
            data = json.loads(git("show", spec) or "{}")
        except ValueError:
            data = {}
        return data if isinstance(data, dict) else {}

    def declared(spec):
        return _config.database(raw(spec))

    def protected(data):
        v = _config._build(data).get("protected_branches")  # without the key: the defaults
        return [b for b in v if isinstance(b, str)] if isinstance(v, list) else []

    was, frozen, _ = declared("HEAD:harness.json")
    known = protected(raw("HEAD:harness.json"))  # the working tree cannot un-protect a branch for this check
    cfg = dict(cfg, protected_branches=sorted(set(known) | set(protected(cfg))))
    now, mine, _ = _config.database(cfg)
    if was == "persistent" and "harness.json" in paths and _approvals.under_agent():
        staged, listed, _ = declared(":harness.json")
        if staged != "persistent" or set(frozen) - set(listed) or set(known) - set(protected(raw(":harness.json"))):
            return ("this commit takes harness.json → database out of persistent (or drops migration paths or "
                    "protected branches). That is "
                    "the person's decision: they commit it from their own terminal.")
    if "persistent" not in (was, now):
        return ""
    for rel in paths:
        if not _config.matches(rel, frozen + mine):
            continue
        held = _config.released_in(rel, cfg, cwd)
        if held and git("rev-parse", "--verify", "-q", ":" + rel) not in [blob for _, blob in held]:
            return (f"this commit rewrites or deletes {rel}, a migration already on {held[0][0]}, and the database is "
                    "persistent (harness.json → database): write a new migration instead.")
    return ""


def mock_problem(cwd, paths, _approvals):
    """An agent's commit cannot drop or widen HEAD's `mock`: that would open the gate for the next commit."""
    if "harness.json" not in paths or not _approvals.under_agent() or "harness.json" in merged_in(cwd):
        return ""

    def mock(spec):
        p = subprocess.run(["git", "show", spec], cwd=cwd, capture_output=True, text=True, timeout=10)
        try:
            data = json.loads(p.stdout or "{}") if p.returncode == 0 else {}
        except ValueError:
            data = {}
        return data if isinstance(data, dict) else {}

    head, staged = mock("HEAD:harness.json"), mock(":harness.json")
    if not head.get("mock"):
        return ""
    old, new = _approvals.mock_paths(head), _approvals.mock_paths(staged)
    if new and all(any(n.startswith(o) for o in old) for n in new) and all(any(o.startswith(n) for n in new) for o in old):
        return ""
    return ("this commit drops or widens harness.json → mock. That is the person's decision: they commit it from their "
            "own terminal.")


def mock_config(cwd, cfg, _approvals, _config):
    """Inside an agent session, a commit cannot loosen the mock gate by editing the harness.json it has not committed."""
    p = subprocess.run(["git", "show", "HEAD:harness.json"], cwd=cwd, capture_output=True, text=True, timeout=10)
    try:
        head = json.loads(p.stdout or "{}") if p.returncode == 0 else {}
    except ValueError:
        head = {}
    if not isinstance(head, dict) or not head.get("mock") or not _approvals.under_agent():
        return cfg
    return dict(cfg, mock=head["mock"], changes_dir=head.get("changes_dir") or cfg.get("changes_dir"))


def merged_in(cwd):
    """The staged paths a merge brings by itself: identical to MERGE_HEAD's, or to git's own merge of both sides; empty
    outside a merge."""
    def names(*args):
        p = subprocess.run(["git", *args], cwd=cwd, capture_output=True, text=True, timeout=10)
        return set(p.stdout.split("\0")) - {""} if p.returncode == 0 else None

    differs = names("diff", "--cached", "--name-only", "-z", "MERGE_HEAD")
    staged = names("diff", "--cached", "--name-only", "-z")
    if differs is None or staged is None:
        return set()

    def rev(spec):
        p = subprocess.run(["git", "rev-parse", "--verify", "-q", spec], cwd=cwd, capture_output=True, text=True, timeout=10)
        return p.stdout.strip()

    # git >= 2.38; the tree comes first in the output, conflicts or not. A conflicted file holds markers there.
    out = subprocess.run(["git", "merge-tree", "--write-tree", "HEAD", "MERGE_HEAD"], cwd=cwd, capture_output=True,
                         text=True, timeout=30).stdout.split("\n", 1)[0].strip()
    clean = set()
    if re.fullmatch(r"[0-9a-f]{40,64}", out):
        clean = {x for x in staged if rev(":" + x) and rev(":" + x) == rev(f"{out}:{x}")}
    return (staged - differs) | clean


def main():
    sys.path.insert(0, HOOKS)
    import _approvals
    import _config
    import _profile
    cwd = _approvals.toplevel(os.getcwd()) or os.getcwd()
    cfg = _config.load(cwd)
    paths = staged_paths(cwd)
    reason = database_problem(cwd, cfg, paths, _approvals, _config)  # C-37, both profiles
    reason = reason or mock_problem(cwd, paths, _approvals)
    if reason:
        print("BLOCKED (both profiles). " + reason, file=sys.stderr)
        return 1
    if cfg.get("_broken"):  # gate-plan's rule: without a readable harness.json, anything outside exempt/harness may be code
        code = [x for x in paths if not _config.is_exempt(x, cfg) and not _config.is_harness(x)]
        detail = "harness.json does not parse, so the harness cannot tell which staged paths are code"
        ok = not code
    else:
        code = [x for x in paths if _config.is_code(x, cfg)]
        gated = mock_config(cwd, cfg, _approvals, _config)
        verdicts = {x: _approvals.mock_gate(x, [cwd, _config.root(cwd)], gated, cwd) for x in code}
        incoming = merged_in(cwd)  # a merge of main: what arrives unchanged from the other side is not this change's work
        blocked = [x for x in code if verdicts[x][0] == "block" and x not in incoming]
        if blocked:  # C-36: both profiles
            print(f"BLOCKED (mock gate, both profiles): this commit stages {blocked[0]} but {verdicts[blocked[0]][1]}.",
                  file=sys.stderr)
            return 1
        code = [x for x in code if verdicts[x][0] == "pass"]
        if not code:
            return 0
        ok, detail = _approvals.plan_approved([cwd, _config.root(cwd)], cfg, cwd)
    if ok:
        return 0
    shown = ", ".join(code[:3]) + (f" and {len(code) - 3} more" if len(code) > 3 else "")
    msg = (f"pre-commit (harness plan gate): this commit stages code ({shown}) but {detail}.\n"
           "Cycle order: /epe-1-explore → /epe-2-plan (the person writes \"plan approved\" in their own prompt) → "
           "/epe-3-execute. The gate reads git, so what the shell wrote is judged too (C-35).")
    if _profile.blocks(_profile.read_profile(cwd).get("PROFILE")):
        print("BLOCKED (supervised profile). " + msg, file=sys.stderr)
        return 1
    print("Warning (autonomous profile): " + msg, file=sys.stderr)
    return 0


if __name__ == "__main__":
    try:
        rc = main()
    except Exception as e:  # never break a commit on our own bug: say so instead
        print(f"pre-commit (harness plan gate) crashed ({type(e).__name__}: {e}): this commit was NOT checked.",
              file=sys.stderr)
        rc = 0
    sys.exit(rc)
