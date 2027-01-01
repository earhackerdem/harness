#!/usr/bin/env python3
"""Stop hook: if the session wrote code (`code` paths) or agentic layer and left no entry in
memory/journal/, blocks the close ONCE with a reminder; afterwards it lets it through.
Source: the transcript (Edit/Write and mentions of memory/journal in Bash). No transcript → no journal check.
Known limitation: what is written through the shell (cat, sed, heredoc) is not seen as work.
It also blocks if a memory entry the branch or the working tree touched has a broken frontmatter (C-16), once per set
of problems (a new broken entry later in the session blocks again; the same set does not): the
source is git (against the base branch, plus uncommitted and untracked files), so it sees what the shell wrote too,
and an entry already broken on the base does not count. Same rules as doctor (`_memory.entry_problems`).
And it blocks, once per session and branch, if the current branch holds work that is only on this machine or that has
no PR (C-40): git says what is not on any remote; `gh`, when it answers, says whether a PR carries it.
"""
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _config import is_code, is_harness, load, relative  # noqa: E402
try:
    from _config import base_refs  # noqa: E402
except Exception:  # a project's forked _config.py without it: measure against main, as before C-20
    def base_refs(*_args):
        return None
from _memory import entry_kind, file_problems  # noqa: E402

JOURNAL = re.compile(r"(^|/)memory/journal/[^/]+\.md$")


def written_paths(transcript):
    paths = set()
    with open(transcript, encoding="utf-8", errors="ignore") as f:
        for line in f:
            if '"tool_use"' not in line:
                continue
            try:
                ev = json.loads(line)
            except Exception:
                continue
            for block in ((ev.get("message") or {}).get("content") or []):
                if not isinstance(block, dict) or block.get("type") != "tool_use":
                    continue
                name, inp = block.get("name") or "", block.get("input") or {}
                if name in ("Edit", "Write", "MultiEdit", "NotebookEdit"):
                    fp = inp.get("file_path") or inp.get("notebook_path")
                    if fp:
                        paths.add(fp)
                elif name == "Bash":
                    for m in re.finditer(r"[\w./-]*memory/journal/[\w.-]+\.md", inp.get("command") or ""):
                        paths.add(m.group(0))
    return paths


def _git(cwd, *args):
    r = subprocess.run(["git", *args], cwd=cwd, capture_output=True, text=True, timeout=10)
    return r.stdout.splitlines() if r.returncode == 0 else None


def _git_paths(cwd, *args):
    """Paths from a `-z` git listing, unquoted (git quotes non-ASCII names otherwise: «señal.md»)."""
    r = subprocess.run(["git", *args, "-z"], cwd=cwd, capture_output=True, text=True, timeout=10)
    return [p for p in r.stdout.split("\0") if p] if r.returncode == 0 else []


def base_ref(cwd, top, head):
    """The ref this branch is measured against, or "" (none, or the branch is the base itself)."""
    origin = (_git(top, "symbolic-ref", "--quiet", "--short", "refs/remotes/origin/HEAD") or [""])[0]
    flow = base_refs(load(top), head, top) or []  # under branch_flow the base is dev (main for hotfix/*), C-20
    for base in (*flow, origin, "origin/main", "origin/master", "main", "master"):
        if base and base != head and _git(top, "rev-parse", "--verify", "--quiet", base + "^{commit}"):
            return base
    return ""


def pull_requests(top, branch):
    """This branch's PRs as `gh` lists them; None when it can't say (no gh, no login, no network, not GitHub)."""
    try:
        r = subprocess.run(["gh", "pr", "list", "--head", branch, "--state", "all", "--json", "state,headRefOid"],
                           cwd=top, capture_output=True, text=True, timeout=6)
        return json.loads(r.stdout) if r.returncode == 0 else None
    except Exception:
        return None


def branch_reason(cwd, marker):
    """Why this branch's work is not safe yet, or "". The marker holds "warned" or the commit already found in order,
    so one session is told once per branch and `gh` is not asked again about the same commit."""
    top = (_git(cwd, "rev-parse", "--show-toplevel") or [""])[0]
    if not top or not _git(top, "remote"):
        return ""
    head = (_git(top, "symbolic-ref", "--quiet", "--short", "HEAD") or [""])[0]
    if not head or head in (load(top).get("protected_branches") or []):
        return ""
    marker += "-" + hashlib.sha1(f"{top}\0{head}".encode()).hexdigest()[:12]
    sha = (_git(top, "rev-parse", "HEAD") or [""])[0]
    seen = open(marker, encoding="utf-8").read() if os.path.exists(marker) else ""
    if seen in ("warned", sha):
        return ""
    base = base_ref(cwd, top, head)
    if not base:
        return ""
    # the base and the local protected branches are excluded too: their unpushed commits are not this branch's work
    stages = [b for b in (load(top).get("protected_branches") or [])
              if _git(top, "rev-parse", "--verify", "--quiet", f"refs/heads/{b}")]
    local = int((_git(top, "rev-list", "--count", "HEAD", "--not", base, *stages, "--remotes") or ["0"])[0])
    if (_git(top, "rev-list", "--count", "HEAD", "--not", base, *stages) or ["0"])[0] == "0":
        return ""
    prs = pull_requests(top, head)
    why = ""
    if not any(p.get("headRefOid") == sha for p in prs or []):  # a PR at this commit: it travelled (even if squashed)
        if local:
            why = f"has {local} commit(s) that exist only on this machine"
        elif prs is not None and not any(p.get("state") == "OPEN" for p in prs):
            why = "is pushed but has no open PR"
    if not why and prs is None:
        return ""
    with open(marker, "w", encoding="utf-8") as f:
        f.write("warned" if why else sha)
    if not why:
        return ""
    return (f"Branch {head} {why}. Every piece of work ends in a PR (AGENTS.md, git flow): before closing, push it and "
            "open the PR, as a draft if the change is not finished (plan phase included); memory notes unrelated to "
            "this change go to the base branch instead, announcing it. If it must stay local, say why in one line and "
            "close.")


def touched_entries(cwd):
    """(worktree top, [rel]) of the memory entries this branch changed against its base, plus uncommitted and untracked."""
    top = (_git(cwd, "rev-parse", "--show-toplevel") or [""])[0]
    if not top:
        return "", []
    head = (_git(top, "symbolic-ref", "--quiet", "--short", "HEAD") or [""])[0]
    rels = set()
    base = base_ref(cwd, top, head)
    if base:
        rels.update(_git_paths(top, "diff", "--name-only", "--diff-filter=AMR", base + "...HEAD"))
    rels.update(_git_paths(top, "diff", "--name-only", "--diff-filter=AMR", "HEAD"))
    rels.update(_git_paths(top, "ls-files", "--others", "--exclude-standard"))
    return top, sorted(r for r in rels if entry_kind(r))


def memory_problems(cwd):
    top, rels = touched_entries(cwd)
    return [(r, m) for r in rels for m in file_problems(os.path.join(top, r), r)]


def memory_reason(bad):
    return ("A memory entry this branch touched does not parse as one (make inbox, make closed and doctor read it); "
            "fix its frontmatter before closing: " + "; ".join(f"{r}: {m}" for r, m in bad[:8])
            + (" …" if len(bad) > 8 else "") + ".")


def journal_reason(data, cwd):
    transcript = data.get("transcript_path") or ""
    if not transcript or not os.path.isfile(transcript):
        return ""
    cfg = load(cwd)
    rels = [relative(r, cwd) for r in written_paths(transcript)]
    rels = [r for r in rels if r]
    work = sorted(r for r in rels if is_code(r, cfg) or is_harness(r))
    if not work or any(JOURNAL.search(r) for r in rels):
        return ""
    return ("This session wrote substantial work and left no journal entry. Before closing, create "
            "memory/journal/YYYY-MM-DD-slug.md with: who → intent → what was done → verification → debt. "
            "Files touched: " + ", ".join(work[:8]) + (" …" if len(work) > 8 else "")
            + ". If it really doesn't deserve a journal entry, say so in one line and close.")


def main():
    try:
        data = json.load(sys.stdin)
    except Exception:
        return 0
    if data.get("stop_hook_active"):
        return 0
    sid = data.get("session_id") or "nosession"
    cwd = data.get("cwd") or os.environ.get("CLAUDE_PROJECT_DIR") or os.getcwd()
    tmp = tempfile.gettempdir()
    reasons = []
    # memory: the marker keeps the problems it already reported, so the same set does not block twice but a new one
    # (another entry broken later in the session) does
    marker = os.path.join(tmp, f"harness-memory-warned-{sid}")
    try:
        bad = memory_problems(cwd)
        seen = open(marker, encoding="utf-8").read() if os.path.exists(marker) else ""
        now = "\n".join(f"{r}\t{m}" for r, m in bad)
        if bad and now != seen:
            with open(marker, "w", encoding="utf-8") as f:
                f.write(now)
            reasons.append(memory_reason(bad))
    except Exception:
        pass
    marker = os.path.join(tmp, f"harness-journal-warned-{sid}")
    if not os.path.exists(marker):
        try:
            reason = journal_reason(data, cwd)
        except Exception:
            reason = ""
        if reason:
            open(marker, "w").close()
            reasons.append(reason)
    try:
        reason = branch_reason(cwd, os.path.join(tmp, f"harness-branch-{sid}"))
    except Exception:
        reason = ""
    if reason:
        reasons.append(reason)
    if reasons:
        print(json.dumps({"decision": "block", "reason": "\n\n".join(reasons)}, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
