#!/usr/bin/env python3
"""Red before green, verified by git: the tests of a task were committed BEFORE the implementation and were not
touched since.

Finds the newest commit whose subject starts with `test` (`test:` / `test(scope):`) on the current branch since
--since (default: the merge-base with the default branch — the dev branch under harness.json → branch_flow — or the
root commit) and checks that the `tests` paths of
harness.json (or --tests) have no diff between that commit and the working tree. What it cannot check: that the
red run really failed; that is the orchestrator's job and its numbers go to evidence.md.

Also, if the active change's tasks.md (.epe/active, or --tasks) tags N tasks `test→impl`, there must be at least N
`test:` commits since the base: one red per group, so Execution granularity is verified, not remembered (two lab runs
collapsed everything into one red, 2026-10-08).
In the mvp lane (harness.json → track), an active change whose story says `**Track:** mvp` is SKIPPED with a line that says so
and names the debt (C-21, .claude/hooks/_track.py).
Stricter proof (C-35, 2026-12-21). The adversarial audit passed this check with a history it should have refused: the
red only has to be the NEWEST `test:` commit, so a `test:` commit after the implementation could loosen the tests and
become the red the diff is measured from; and a `test:` commit could carry implementation too. Now:
  - `harness.json → test_config` paths (e.g. a Playwright config) are diffed with the tests;
  - a `test:` commit that touches `code` that is not a test path fails;
  - a `test:` commit after the first implementation commit (any other commit touching `code`) that modifies or deletes
    a test path present before it fails, unless --evidence (default `<.epe/active>/evidence.md`) cites that commit's
    short sha (7+ hex chars): a wrong red can be fixed, out loud, never in silence. Adding a new test file passes;
  - after the first `test:` commit, a commit that is NOT a `test:` commit (the branch's own, merges aside) and modifies
    or deletes a test path fails under the same citation rule: otherwise an implementation commit could edit a test and
    a later `test:` commit that only adds a file would become the red the diff is measured from (C-35, 2026-12-22).
Exit 0 clean · 1 failure (no red commit, tests changed after it, fewer reds than groups, a test: commit carrying code,
an unexplained post-implementation test change) · 2 not a git repo. Usage:
  python3 scripts/tdd-check.py [--since REF] [--tests PATH ...] [--tasks FILE] [--evidence FILE] [--root DIR]
"""
import argparse
import json
import os
import subprocess
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), ".claude", "hooks"))
try:
    import _track  # noqa: E402
except Exception:
    _track = None


def git(root, *args):
    r = subprocess.run(["git", *args], cwd=root, capture_output=True, text=True)
    return r.returncode, r.stdout.strip()


def flow_refs(root):
    """Under harness.json → branch_flow the task started from dev (main for hotfix/*), C-20; [] without a flow."""
    try:
        sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".claude", "hooks"))
        import _config
        branch = git(root, "symbolic-ref", "--quiet", "--short", "HEAD")[1]
        return _config.base_refs(_config.load(root), branch, root) or []
    except Exception:
        return []


def default_since(root):
    for base in (*flow_refs(root), "main", "master"):
        code, out = git(root, "merge-base", base, "HEAD")
        if code == 0 and out:
            _, head = git(root, "rev-parse", "HEAD")
            if out != head:
                return out
    code, out = git(root, "rev-list", "--max-parents=0", "HEAD")
    return out.splitlines()[-1] if code == 0 and out else ""


def load_cfg(root):
    """_config.load(root) (no session: the file), or None when the hooks are not importable."""
    try:
        import _config
        return _config.load(root)
    except Exception:
        return None


def commit_changes(root, sha):
    """[(status, path)] of one commit against its first parent (the empty tree for a root commit), renames split."""
    _, out = git(root, "diff-tree", "--root", "-r", "--no-commit-id", "--no-renames", "--name-status", "-m",
                 "--first-parent", sha)
    rows = []
    for line in out.splitlines():
        status, _, path = line.partition("\t")
        if path:
            rows.append((status[:1], path))
    return rows


def cited_shas(evidence):
    """The hex tokens of 7+ chars an evidence file holds (lower-cased); empty when there is no such file."""
    import re
    try:
        text = open(evidence, encoding="utf-8").read()
    except (OSError, UnicodeDecodeError):
        return set()
    return {m.lower() for m in re.findall(r"(?<![0-9A-Za-z])[0-9a-fA-F]{7,40}(?![0-9A-Za-z])", text)}


def history_problems(root, rng, cfg, test_pats, evidence):
    """The C-35 rules over the commits in `rng`, oldest first: one message per failing commit."""
    if cfg is None:
        return ["cannot import .claude/hooks/_config.py, so the C-35 history rules (a test: commit carrying code, a "
                "post-implementation test change) were NOT checked"]
    import _config
    tcfg = dict(cfg, tests=list(test_pats), test_config=[])  # --tests, when given, decides what a test is here too

    def is_test(path):
        return _config.is_test(path, tcfg)

    _, log = git(root, "log", "--reverse", "--format=%H %s", rng)
    # the branch's own non-merge commits: a merge (main into the branch, GitHub's PR merge) diffs against its first
    # parent and would show other people's test edits as if this branch made them
    _, own = git(root, "log", "--first-parent", "--no-merges", "--format=%H", rng)
    own = set(own.split())
    cites = cited_shas(evidence) if evidence else set()
    problems, impl_seen, red_seen = [], "", ""
    for line in log.splitlines():
        sha, _, subject = line.partition(" ")
        rows = commit_changes(root, sha)
        if red_seen and not subject.startswith("test") and sha in own:
            # C-35 extra (2026-12-22): the implementer edits a test, then a later `test:` commit that only adds a file
            # becomes the newest red and the diff from it is clean. Any non-test commit after the first red that
            # modifies or deletes a test is the implementer touching the tests: refused unless cited, like below.
            changed = [p for s, p in rows if s in ("M", "D", "T") and is_test(p)]
            if changed and not any(sha.startswith(c) for c in cites):
                where = evidence or "<.epe/active>/evidence.md (there is no active change)"
                problems.append(
                    f"the commit {sha[:8]} ({subject}) is not a `test:` commit but modifies or deletes test(s) after the "
                    f"first red {red_seen[:8]}: {', '.join(changed[:5])}. Tests change only in the tester's `test:` "
                    f"commits; if this one had to, cite {sha[:7]} in {where} with the reason.")
        if subject.startswith("test"):
            red_seen = red_seen or sha
            carried = [p for _, p in rows if _config.is_code(p, cfg) and not is_test(p)]
            if carried:
                problems.append(f"the `test:` commit {sha[:8]} ({subject}) also touches implementation: "
                                f"{', '.join(carried[:5])}. The red commit carries tests only; code goes in its own commit.")
            if impl_seen:
                changed = [p for s, p in rows if s in ("M", "D", "T") and is_test(p)]
                if changed and not any(sha.startswith(c) for c in cites):
                    where = evidence or "<.epe/active>/evidence.md (there is no active change)"
                    problems.append(
                        f"the `test:` commit {sha[:8]} ({subject}) modifies or deletes test(s) that existed before it, after "
                        f"the implementation began (first implementation commit {impl_seen[:8]}): {', '.join(changed[:5])}. "
                        f"A post-implementation change to the red is allowed only out loud: cite {sha[:7]} in {where} "
                        "with the reason.")
        elif not impl_seen and any(_config.is_code(p, cfg) for _, p in rows):
            impl_seen = sha
    return problems


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--since", default="", help="ref the task started from (default: merge-base with main/master, or the root commit)")
    ap.add_argument("--tests", nargs="*", default=None, help="test paths (default: harness.json → tests)")
    ap.add_argument("--tasks", default="", help="tasks.md to count `test→impl` groups (default: <.epe/active>/tasks.md)")
    ap.add_argument("--evidence", default="", help="evidence.md that cites post-implementation test commits "
                                                   "(default: <.epe/active>/evidence.md)")
    ap.add_argument("--root", default=os.getcwd())
    a = ap.parse_args()
    root = os.path.abspath(a.root)
    if git(root, "rev-parse", "--is-inside-work-tree")[0] != 0:
        print("tdd-check: not a git repository"); return 2
    active = ""
    try:
        active = open(os.path.join(root, ".epe", "active"), encoding="utf-8").read().strip()
    except OSError:
        pass
    if active and _track:  # the mvp lane defers red before green for a change stamped **Track:** mvp, out loud (C-21)
        # debt_ok=False: this gate judges this branch's commits, so an old change's open debt row never excuses them
        ok, why = _track.relaxed(_track.top(root), os.path.join(root, active), debt_ok=False)
        if ok:
            print(f"tdd-check: SKIPPED (track mvp): red before green is deferred for {active} ({why}). It is debt, listed in "
                  "product/debt.md at the MVP gate (make track TO=quality APPROVED_BY=…); docs/tracks.md")
            return 0
        if why:
            print(f"tdd-check: · {why}")
    tests = a.tests
    try:
        raw = json.load(open(os.path.join(root, "harness.json"), encoding="utf-8"))
        raw = raw if isinstance(raw, dict) else {}
    except Exception:
        raw = {}
    if tests is None:
        tests = raw.get("tests") or []
    tests = [t for t in tests if isinstance(t, str) and t]
    test_config = raw.get("test_config") if isinstance(raw.get("test_config"), list) else []
    tests += [t for t in test_config if isinstance(t, str) and t and t not in tests]  # diffed like tests (C-35)
    if not tests:
        print("tdd-check: harness.json → tests is empty; nothing to check (fill it or pass --tests)"); return 1
    since = a.since or default_since(root)
    if not since:
        print("tdd-check: no commits yet; the red commit cannot exist"); return 1
    rng = f"{since}..HEAD" if git(root, "rev-parse", "HEAD")[1] != since else "HEAD"
    code, log = git(root, "log", "--format=%H %s", rng)
    red = ""
    reds = []
    for line in log.splitlines():
        sha, _, subject = line.partition(" ")
        if subject.startswith("test"):
            reds.append(sha)
            if not red:
                red = sha; red_subject = subject
    if not red:
        print(f"tdd-check: ✗ no `test:` commit in {rng}. The tester commits the failing tests before the implementer starts.")
        return 1
    tasks_file = a.tasks
    if not tasks_file:
        try:
            active = open(os.path.join(root, ".epe", "active"), encoding="utf-8").read().strip()
            tasks_file = os.path.join(root, active, "tasks.md")
        except FileNotFoundError:
            tasks_file = ""
    groups = 0
    if tasks_file and os.path.isfile(tasks_file):
        import re
        groups = len(re.findall(r"^\s*- \[[ xX]\].*test(?:→|->)impl", open(tasks_file, encoding="utf-8").read(), re.M))
    if groups and len(reds) < groups:
        print(f"tdd-check: ✗ tasks.md declares {groups} test→impl group(s) but only {len(reds)} `test:` commit(s) since the base "
              f"({rng}). One red commit per group: the plan approved that granularity.")
        return 1
    pathspecs = [t.rstrip("/") if not any(c in t for c in "*?[") else f":(glob){t}" for t in tests]
    code, diff = git(root, "diff", "--stat", red, "--", *pathspecs)
    evidence = a.evidence or (os.path.join(root, active, "evidence.md") if active else "")
    problems = history_problems(root, rng, load_cfg(root), tests, evidence)
    if diff:
        print(f"tdd-check: ✗ test paths changed after the red commit {red[:8]} ({red_subject}):\n{diff}")
        print("The implementer does not touch tests; if a test was wrong, the fix goes back to the tester and gets its own `test:` commit.")
    for p in problems:
        print(f"tdd-check: ✗ {p}")
    if diff or problems:
        return 1
    print(f"tdd-check: ✓ red commit {red[:8]} ({red_subject}); test paths {tests} unchanged since"
          + (f"; {len(reds)} red commit(s) for {groups} test→impl group(s)" if groups else "")
          + ". Red run numbers belong in evidence.md.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
