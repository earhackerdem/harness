#!/usr/bin/env python3
"""The harness gates in CI: what a pull request must hold, read from git, so whatever the shell wrote is seen too.

Why (C-35, 2026-12-21): the edit hooks (gate-plan, guard-tests) only see the Edit/Write tools, and in the adversarial
audit an agent wrote harness files and tests through Bash. The pre-commit hook is local and can be skipped
(`--no-verify`, a fresh clone without `make install-hooks`); a check on the pull request cannot. So
`.github/workflows/harness-gates.yml` runs `make doctor` and then this script, which judges the PR's diff:

  manifest     a file listed in `.agents/harness-manifest.json` (the harness's own layer in a project; listed at HEAD
               or at the base, plus the manifest itself, so dropping an entry does not hide the edit) is touched from
               a branch that does not start with `improve/` → fails, naming them. Harness files change upstream and
               come back with `make harness-update` (AGENTS.md § Updating the harness).
  tdd-check    for each change folder the diff touches (`<changes_dir>/<x>/`, `<changes_dir>/_archive/<x>/`,
               `openspec/changes/<x>/`, `openspec/changes/archive/<x>/`) whose tasks.md tags a `test→impl` task:
               `scripts/tdd-check.py --root R --since BASE --tasks <folder>/tasks.md --evidence <folder>/evidence.md`.
               In the mvp lane, a change whose story says `**Track:** mvp` is SKIPPED out loud (C-21, _track.relaxed
               with debt_ok=False, as tdd-check does for .epe/active, which CI does not have).
  validation   for each such folder with a validation.md (flavor development or mixed):
               `scripts/validation-check.py <folder>` (it applies the mvp lane itself).

A folder that was already archived at the base is skipped (a typo fix in an old change is not a new change), and so is
a folder the diff deleted. One line per gate; failing gates add their output, indented. Exit 0 all pass · 1 any fails.
Usage:
  python3 scripts/harness-gates.py --root R --base REF [--branch NAME]
`--branch` defaults to $GITHUB_HEAD_REF (set on pull_request runs), then the current branch. Python ≥ 3.8, stdlib only.
"""
import argparse
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), ".claude", "hooks"))
try:
    import _track  # noqa: E402
except Exception:
    _track = None

MANIFEST = ".agents/harness-manifest.json"
TEST_IMPL = re.compile(r"^\s*- \[[ xX]\].*test(?:→|->)impl", re.M)  # the same pattern tdd-check counts groups with


def git(root, *args):
    r = subprocess.run(["git", *args], cwd=root, capture_output=True, text=True)
    return r.returncode, r.stdout.strip(), r.stderr.strip()


def manifest_files(text):
    try:
        data = json.loads(text)
        files = data.get("files") if isinstance(data, dict) else None
        return set(files) if isinstance(files, dict) else set()
    except Exception:
        return set()


def listed(root, base):
    """Manifest-listed paths at HEAD's working tree and at the base; None when neither has a manifest (the template)."""
    out, found = set(), False
    path = os.path.join(root, MANIFEST)
    if os.path.isfile(path):
        found = True
        try:
            out |= manifest_files(open(path, encoding="utf-8").read())
        except OSError:
            pass
    code, text, _ = git(root, "show", f"{base}:{MANIFEST}")
    if code == 0:
        found = True
        out |= manifest_files(text)
    if found:
        out.add(MANIFEST)
    return out if found else None


def change_folders(paths, changes_dir):
    """The change folders the paths fall in, as relative paths, in first-seen order."""
    roots = [changes_dir.strip("/") or "changes", "openspec/changes"]
    archives = {roots[0]: "_archive", "openspec/changes": "archive"}
    seen = []
    for p in paths:
        for r in roots:
            if not p.startswith(r + "/"):
                continue
            parts = p[len(r) + 1:].split("/")
            if parts[0] == archives[r] and len(parts) >= 3:
                folder = f"{r}/{parts[0]}/{parts[1]}"
            elif parts[0] != archives[r] and len(parts) >= 2:
                folder = f"{r}/{parts[0]}"
            else:
                continue
            if folder not in seen:
                seen.append(folder)
    return seen


def is_archived(folder):
    parts = folder.split("/")
    return len(parts) >= 3 and parts[-2] in ("_archive", "archive")


def run(cmd, root):
    r = subprocess.run(cmd, cwd=root, capture_output=True, text=True)
    return r.returncode, ((r.stdout or "") + (r.stderr or "")).strip()


def report(ok, gate, detail="", output=""):
    print(f"harness-gates: {'✓' if ok else '✗'} {gate}" + (f": {detail}" if detail else ""))
    if output and not ok:
        for line in output.splitlines()[:40]:
            print("    " + line)


def main():
    ap = argparse.ArgumentParser(description="The harness gates over a pull request's diff (C-35)")
    ap.add_argument("--root", default=os.getcwd())
    ap.add_argument("--base", required=True, help="the ref the PR merges into (CI: origin/<base_ref>)")
    ap.add_argument("--branch", default="", help="the PR's branch (default: $GITHUB_HEAD_REF, then the current branch)")
    a = ap.parse_args()
    root = os.path.abspath(a.root)
    branch = a.branch or os.environ.get("GITHUB_HEAD_REF", "") or git(root, "symbolic-ref", "--quiet", "--short", "HEAD")[1]
    code, out, err = git(root, "diff", "--name-only", "--no-renames", f"{a.base}...HEAD")
    if code != 0:
        report(False, "diff", f"git diff {a.base}...HEAD failed, so nothing was checked: {err[:200]} "
                              "(in CI, check out with fetch-depth: 0)")
        return 1
    paths = [p for p in out.splitlines() if p]
    try:
        cfg = json.load(open(os.path.join(root, "harness.json"), encoding="utf-8"))
        cfg = cfg if isinstance(cfg, dict) else {}
    except Exception:
        cfg = {}
    failed = False

    owned = listed(root, a.base)
    if owned is None:
        report(True, "manifest", "no .agents/harness-manifest.json (the template itself): nothing harness-owned to guard")
    else:
        hit = sorted(p for p in paths if p in owned)
        if hit and not branch.startswith("improve/"):
            failed = True
            report(False, "manifest", f"branch {branch or '(unknown)'} touches harness-owned file(s): {', '.join(hit[:10])}"
                                      + (" …" if len(hit) > 10 else "")
                                      + ". They change upstream (an improve/ branch, memory/meta-improvements/) and come "
                                        "back with make harness-update")
        elif hit:
            report(True, "manifest", f"{len(hit)} harness-owned file(s) touched from {branch}: allowed on improve/*")
        else:
            report(True, "manifest", "no harness-owned file touched")

    folders = change_folders(paths, cfg.get("changes_dir") or "changes")
    if not folders:
        report(True, "changes", "the diff touches no change folder: tdd-check and validation-check do not apply")
    flavor = cfg.get("flavor") or "development"
    for folder in folders:
        full = os.path.join(root, folder)
        if not os.path.isdir(full):
            report(True, f"changes {folder}", "deleted or moved in this diff: nothing to check here")
            continue
        if is_archived(folder) and git(root, "cat-file", "-e", f"{a.base}:{folder}")[0] == 0:
            report(True, f"changes {folder}", "already archived at the base: an edit to a closed change, not a new one")
            continue
        tasks = os.path.join(full, "tasks.md")
        if not os.path.isfile(tasks) and not os.path.isfile(os.path.join(full, "validation.md")):
            report(True, f"changes {folder}", "no tasks.md or validation.md yet: tdd-check and validation-check do not apply")
            continue
        if os.path.isfile(tasks):
            try:
                groups = len(TEST_IMPL.findall(open(tasks, encoding="utf-8").read()))
            except (OSError, UnicodeDecodeError):
                groups = -1
            relaxed, why = (False, "")
            if _track:
                try:
                    relaxed, why = _track.relaxed(_track.top(root), full, debt_ok=False)
                except Exception:
                    relaxed, why = False, ""
            if groups == 0:
                report(True, f"tdd-check {folder}", "no test→impl task in tasks.md: red before green does not apply")
            elif relaxed:
                report(True, f"tdd-check {folder}", f"SKIPPED (track mvp): {why}; the debt goes to product/debt.md at the "
                                                    "MVP gate")
            else:
                rc, text = run([sys.executable, os.path.join(HERE, "tdd-check.py"), "--root", root, "--since", a.base,
                                "--tasks", tasks, "--evidence", os.path.join(full, "evidence.md")], root)
                last = text.splitlines()[-1] if text else ""
                report(rc == 0, f"tdd-check {folder}", last[:300] if rc == 0 else f"exit {rc}", text)
                failed |= rc != 0
        if os.path.isfile(os.path.join(full, "validation.md")):
            if flavor == "content":
                report(True, f"validation-check {folder}", "content flavor: validation-check is for development changes")
            else:
                rc, text = run([sys.executable, os.path.join(HERE, "validation-check.py"), full], root)
                last = text.splitlines()[-1] if text else ""
                report(rc == 0, f"validation-check {folder}", last[:300] if rc == 0 else f"exit {rc}", text)
                failed |= rc != 0
    print(f"harness-gates: {'FAILED' if failed else 'all gates pass'} ({len(paths)} path(s) in {a.base}...HEAD, "
          f"branch {branch or '(unknown)'})")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
