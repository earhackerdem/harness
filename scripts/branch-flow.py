#!/usr/bin/env python3
"""dev → staging → main, from `harness.json → branch_flow` (C-20). `make flow | promote | hotfix | backmerge | tag`.

Two models. `environments` (default) has a permanent staging branch; what follows describes it. Under `gitflow` staging is a
short-lived release/<version>: `promote --to staging --version V` runs the gate and cuts it at the tested SHA, with no PR, and
`promote --to main` runs the gate again at its head (fixes land on it) and opens release/<version> → main. After a merge,
`tag` puts the annotated version tag on main, in both models.

Change PRs go to the dev branch. Each promotion is a PR whose head is the stage branch itself (dev → staging, staging → main),
so the SHA tested is the SHA shipped: merge it with a merge commit, never squash or rebase. A hotfix starts from main and goes
back down by PRs from main (main → staging, main → dev). Gates: to staging, every change folder the promotion brings passes the
validation gate (C-18, `scripts/validation-check.py`) and every `branch_flow.checks` command passes in this checkout at the tested
SHA; to main, a person's acceptance in staging (`--accepted-by`) and at least one new `changelog.d/` fragment, whose text becomes
the release notes. The gate is read from `harness.json` as committed at the tested SHA. It opens PRs with `gh` (GitHub); the only
pushes it makes are a back-merge's own `backmerge/<stage>-<sha7>` branch, a gitflow `release/<version>` and a version tag; it
never merges or deploys. Without `branch_flow`, `base`
prints the default branch that exists (nothing, exit 1, when none does) and the rest exit 2. Docs: docs/branch-flow.md.

Usage:
  branch-flow.py base [--branch B] [--ref] [--flow-only]   base of a change PR: dev (main for hotfix/*); without a flow, the
                                                           default branch (--flow-only: nothing, exit 1)
  branch-flow.py status                                    what waits at each stage, and drift between them
  branch-flow.py promote --to staging|main [--accepted-by NAME] [--version V] [--dry-run]
  branch-flow.py hotfix <slug>                             hotfix/<slug> from origin/<main>, no upstream
  branch-flow.py backmerge [--dry-run]                     PRs main → staging and main → dev for what main has and they lack
  branch-flow.py tag [--version V] [--dry-run]             annotated vX.Y.Z on origin/<main>, after a person merged
Exit 0 ok · 1 refused (the reason is printed) · 2 no or broken branch_flow, or a stage branch missing.
"""
import argparse
import datetime
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", ".claude", "hooks"))
import _config  # noqa: E402

REMOTE = "origin"
SLUG = re.compile(r"^[a-z0-9][a-z0-9._-]*$")
MERGE_NOTE = ("Merge it with a **merge commit**, never squash or rebase: the tree tested is the tree that lands (the merge commit's "
              "second parent is the tested SHA), and a squash leaves a commit the earlier stage never gets (`make flow` reports it "
              "as drift).")
VERSION = re.compile(r"^v?(\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?)$")
FRAGMENT_VERSION = re.compile(r"^-\s+\S+\s+·\s+v?(\d+\.\d+\.\d+)\b", re.M)  # «- 2026-11-02 · 1.4.0 · what changed»
NO_VALIDATION = re.compile(r"^\s*(?:[-*]\s*)?\**Validation:?\**:?\s*none\s*[—–-]+\s*\S", re.I | re.M)


class Refused(Exception):
    def __init__(self, message, code=1):
        super().__init__(message)
        self.code = code


def git(*args, cwd=None):
    r = subprocess.run(["git", *args], cwd=cwd, capture_output=True, text=True)
    return r.returncode, r.stdout.strip()


def top():
    rc, out = git("rev-parse", "--show-toplevel")
    if rc != 0 or not out:
        raise Refused("not inside a git repository", 2)
    return out


def current_branch():
    return git("symbolic-ref", "--quiet", "--short", "HEAD")[1]


def exists(ref):
    return git("rev-parse", "--verify", "--quiet", ref + "^{commit}")[0] == 0


def need_flow():
    cfg = _config.load(os.getcwd())
    raw = cfg.get("branch_flow")
    if raw is None:
        raise Refused("no branch_flow in harness.json: change PRs go to the default branch, as before "
                      "(docs/branch-flow.md says how a project turns the flow on)", 2)
    problems = _config.flow_problems(raw)
    if problems:
        raise Refused("harness.json → branch_flow is broken:\n" + "\n".join(f"  ✗ {p}" for p in problems), 2)
    return cfg, _config.flow(cfg)


def fetch(required):
    if git("fetch", "--quiet", REMOTE)[0] != 0:
        if required:
            raise Refused(f"git fetch {REMOTE} failed: without it the tested SHA would be a stale one")
        print(f"ℹ git fetch {REMOTE} failed: what follows is the last fetched state", file=sys.stderr)


def remote(stages, *names):
    """origin/<branch> for each stage name, refusing when one is missing on the remote."""
    out = []
    for s in names:
        ref = f"{REMOTE}/{stages[s]}"
        if not exists(ref):
            raise Refused(f"{ref} not found: the {s} branch `{stages[s]}` must exist on {REMOTE} "
                          f"(a person creates it once, e.g. from {stages['main']}, and protects it)", 2)
        out.append(ref)
    return out


def missing(later, earlier):
    """Non-merge commits of `later` that `earlier` lacks. Merge commits a promotion leaves behind are not drift."""
    rc, out = git("rev-list", "--no-merges", "--count", f"{earlier}..{later}")
    return int(out) if rc == 0 and out.isdigit() else 0


def commits(dst, src, limit=50):
    rc, out = git("log", "--no-merges", "--format=%h %s", f"{dst}..{src}")
    lines = out.splitlines() if rc == 0 and out else []
    return lines[:limit] + ([f"… and {len(lines) - limit} more"] if len(lines) > limit else [])


def changes_in(cfg, dst, src):
    """{change folder (relative to the top): gated} for the folders the range adds or modifies files in. A folder is gated
    when the range brings it (any file added in it) or rewrites its validation.md; a typo in an old change is only
    «touched», so a validation older than C-18 does not hold every promotion hostage. Archived folders count as their own
    (`_archive/<slug>`, OpenSpec's `archive/<date>-<id>`)."""
    base = os.path.normpath((cfg.get("changes_dir") or "changes").strip()).strip("/")
    rc, out = git("-C", top(), "diff", "--name-status", "--no-renames", "--diff-filter=AM", f"{dst}...{src}", "--",
                  f":(top){base}/")
    found = {}
    for line in (out.splitlines() if rc == 0 else []):
        status, _, path = line.partition("\t")
        parts = path[len(base) + 1:].split("/")
        if len(parts) < 2:
            continue
        depth = 2 if parts[0] in ("_archive", "archive") and len(parts) > 2 else 1
        if depth == 1 and parts[0] in ("_archive", "archive"):
            continue
        folder = f"{base}/{'/'.join(parts[:depth])}"
        gated = status.startswith("A") or "/".join(parts[depth:]) == "validation.md"
        found[folder] = found.get(folder, False) or gated
    return found


def flow_at(sha):
    """harness.json → branch_flow and changes_dir as committed at `sha`: the gate is the one the tested code carries,
    not whatever the main checkout's working tree says (another worktree, an uncommitted edit)."""
    rc, text = git("show", f"{sha}:harness.json")
    try:
        cfg = json.loads(text) if rc == 0 else None
    except ValueError:
        cfg = None
    if not isinstance(cfg, dict) or _config.flow(cfg) is None:
        raise Refused(f"harness.json at {sha[:12]} has no valid branch_flow: the gate is read from the tested SHA "
                      "(make flow there names the problem)", 2)
    return cfg, _config.flow(cfg)


def need_gh(dry_run):
    if not dry_run and not shutil.which("gh"):
        raise Refused("`gh` (GitHub CLI) not found: these recipes open PRs on GitHub. Run with DRY_RUN=1 and open the PR "
                      "by hand on another host")


def delete_on_merge_warning():
    """GitHub's «Automatically delete head branches» would delete the stage branch a promotion PR merges from."""
    try:
        r = subprocess.run(["gh", "repo", "view", "--json", "deleteBranchOnMerge"], capture_output=True, text=True,
                           timeout=60)
        if r.returncode == 0 and json.loads(r.stdout or "{}").get("deleteBranchOnMerge"):
            return ("⚠ this repository deletes head branches on merge: merging this PR would delete the stage branch it comes "
                    "from. Restrict deletions on the three branches (a ruleset) or turn that setting off first.")
    except Exception:
        pass
    return ""


def drift_fix(st, later, earlier):
    """How to bring back what `later` has and `earlier` lacks."""
    if later.endswith("/" + st["main"]):
        return "make backmerge"
    rc, out = git("rev-list", "--no-merges", "--count", f"{earlier}..{later}", "--not", f"{REMOTE}/{st['main']}")
    if rc == 0 and out == "0":  # all of it came from main: a back-merge still on its way
        return f"make backmerge (the commits came from {st['main']}: merge its open back-merge PR into {st['dev']})"
    return (f"a promotion merged by squash or rebase, or a direct commit: bring it back with a PR {st['staging']} → "
            f"{st['dev']} (merge commit)")


def open_prs():
    try:
        r = subprocess.run(["gh", "pr", "list", "--state", "open", "--limit", "100", "--json",
                            "number,url,baseRefName,headRefName"], capture_output=True, text=True, timeout=60)
        return json.loads(r.stdout) if r.returncode == 0 else []
    except Exception:
        return []


def find_pr(prs, head, base):
    for pr in prs:
        if pr.get("headRefName") == head and pr.get("baseRefName") == base:
            return pr
    return None


def create_pr(base, head, title, body, dry_run):
    if dry_run:
        print(f"--- dry run: would open {head} → {base}: {title}\n{body}")
        return 0
    with tempfile.NamedTemporaryFile("w", suffix=".md", delete=False, encoding="utf-8") as f:
        f.write(body)
        path = f.name
    try:
        r = subprocess.run(["gh", "pr", "create", "--base", base, "--head", head, "--title", title, "--body-file", path],
                           capture_output=True, text=True, timeout=120)
    except FileNotFoundError:
        raise Refused(f"`gh` not found: open it by hand with gh pr create --base {base} --head {head} (body: {path})")
    if r.returncode != 0:
        raise Refused(f"gh pr create failed: {(r.stderr or r.stdout).strip()} (body kept at {path})")
    os.unlink(path)
    print(f"opened {head} → {base}: {r.stdout.strip()}")
    return 0


def today():
    return datetime.date.today().isoformat()


# ------------------------------------------------------------------------------------------------------------------ commands
def cmd_base(a):
    cfg = _config.load(os.getcwd())
    branch = a.branch or current_branch()
    base = _config.change_base(cfg, branch)
    if base is None and cfg.get("branch_flow") is not None:
        print("⚠ harness.json → branch_flow is broken (make flow): using the default branch", file=sys.stderr)
    if base is None:
        if a.flow_only:
            return 1
        rc, head = git("symbolic-ref", "--quiet", "--short", f"refs/remotes/{REMOTE}/HEAD")
        if rc == 0 and head.startswith(REMOTE + "/"):
            base = head[len(REMOTE) + 1:]
        else:  # the default branch that exists, never a made-up one; nothing when there is none (gh then picks)
            base = next((b for b in ("main", "master") if exists(f"{REMOTE}/{b}") or exists(b)), "")
            if not base:
                return 1
    if a.ref:
        base = next((r for r in (f"{REMOTE}/{base}", base) if exists(r)), base)
    print(base)
    return 0


def cmd_status(_a):
    cfg, st = need_flow()
    fetch(False)
    if st["model"] == "gitflow":
        dev, main = remote(st, "dev", "main")
        opened, merged = split_releases(st)
        print(f"branch flow (gitflow): {st['dev']} → release/* → {st['main']} ({REMOTE})")
        n = missing(dev, main)
        print(f"  {st['dev']}: {n} commit(s) not yet released" + (" (make promote TO=staging VERSION=x.y.z)" if n and not opened else ""))
        for r in opened:
            print(f"  {r}: open, the staging stage, {missing(REMOTE + '/' + r, main)} commit(s) to release "
                  "(make promote TO=main ACCEPTED_BY=\"<name>\", once a person accepts it)")
        for r in merged:
            print(f"  {r}: merged into {st['main']}, the branch is still alive (delete it, or let the remote delete on merge)")
        pairs = [(main, dev)] + [(main, f"{REMOTE}/{r}") for r in opened]
    else:
        dev, staging, main = remote(st, "dev", "staging", "main")
        print(f"branch flow: {st['dev']} → {st['staging']} → {st['main']} ({REMOTE})")
        for src, dst, to in ((dev, staging, "staging"), (staging, main, "main")):
            n = missing(src, dst)
            found = changes_in(cfg, dst, src) if n else []
            what = f"{n} commit(s) to promote" + (f", {len(found)} change folder(s)" if found else "") if n else "nothing to promote"
            print(f"  {src[len(REMOTE) + 1:]} → {dst[len(REMOTE) + 1:]}: {what}" + (f" (make promote TO={to})" if n else ""))
        pairs = [(main, staging), (main, dev), (staging, dev)]
    last = last_tag(main)
    since = missing(main, last) if last else 0
    if since:  # a note, not drift: a person merged and nobody tagged yet, or the project does not tag
        print(f"  · {st['main']} has {since} commit(s) since {last}: make tag [VERSION=x.y.z]")
    drift = []
    for later, earlier in pairs:
        n = missing(later, earlier)
        if not n:
            continue
        fix = drift_fix(st, later, earlier)
        drift.append(f"  ✗ drift: {later[len(REMOTE) + 1:]} has {n} commit(s) missing from {earlier[len(REMOTE) + 1:]} → {fix}")
    print("\n".join(drift) if drift else "  ✓ nothing missing: every later stage's commits are in the earlier ones")
    return 1 if drift else 0


def cmd_promote(a):
    _cfg, st = need_flow()
    if st["model"] == "gitflow":
        return promote_release_start(a, st) if a.to == "staging" else promote_release_finish(a, st)
    src_name, dst_name = (st["dev"], st["staging"]) if a.to == "staging" else (st["staging"], st["main"])
    need_gh(a.dry_run)
    fetch(True)
    src, dst = remote(st, "dev" if a.to == "staging" else "staging", a.to)
    back = missing(dst, src)
    if back:
        if a.to == "main":
            raise Refused(f"{dst_name} has {back} commit(s) {src_name} lacks (a hotfix?): make backmerge first, then test "
                          f"{src_name} again — otherwise what lands on {dst_name} is not what was accepted")
        raise Refused(f"{dst_name} has {back} commit(s) {src_name} lacks. Fix: {drift_fix(st, dst, src)}; then promote")
    sha = git("rev-parse", src)[1]
    if not missing(src, dst):
        print(f"nothing to promote: {dst_name} already has every commit of {src_name}")
        return 0
    prs = open_prs()
    pr = find_pr(prs, src_name, dst_name)
    if pr:
        print(f"already open: {src_name} → {dst_name}: {pr.get('url') or '#' + str(pr.get('number'))} — its body records the "
              "tested SHA; if the head moved since, close it and promote again (make check-prs warns)")
        return 0
    cfg, st_at = flow_at(sha)  # the gate the tested code carries (C-20 review)
    found = changes_in(cfg, dst, src)
    warn = delete_on_merge_warning() if shutil.which("gh") else ""
    if warn:
        print(warn, file=sys.stderr)
    if a.to == "staging":
        gate = suite_gate(st_at, found, src, src_name, sha)
        title = f"promote: {src_name} → {dst_name} ({sha[:7]})"
        head_lines = [f"## Promotion: {src_name} → {dst_name}", "", f"Tested SHA: {sha}", "",
                      f"Kind: promotion (`harness.json → branch_flow`). {MERGE_NOTE}", "", merge_line(sha), "",
                      gate_title(sha)] + gate
    else:
        who, notes = release_gate(a, src, dst, src_name, dst_name)
        version = (a.version or "").strip()
        title = f"release: {src_name} → {dst_name}" + (f" {version}" if version else f" ({sha[:7]})")
        head_lines = release_lines(src_name, dst_name, sha, who, version, notes)
    return open_promotion(head_lines, warn, found, src, dst, src_name, dst_name, title, a.dry_run)


def gate_title(sha):
    return (f"### Gate run by `make promote` ({today()}, in this checkout at {sha[:12]}; `branch_flow` read from harness.json "
            "at that SHA)")


def suite_gate(st_at, found, src, src_name, sha):
    """The gate before staging, in both models, and again before main under gitflow: this checkout clean at the tested SHA,
    the validation of each change folder the range brings, each `checks` command. Returns its lines for the PR body."""
    checks, gate = st_at["checks"], []
    if checks is None:
        raise Refused("harness.json → branch_flow.checks is not set: list the commands that run the suites before staging "
                      "(e.g. [\"make test\"]), or [] to declare there are none")
    head = git("rev-parse", "HEAD")[1]
    if head != sha:
        raise Refused(f"this checkout is at {head[:12]}, not at {src} ({sha}): the suites must run on the SHA that is "
                      f"promoted. git switch {src_name} && git pull --ff-only, then promote again")
    if git("status", "--porcelain", "--untracked-files=no")[1]:
        raise Refused("this checkout is not clean (tracked files modified): commit or stash them; the suites must run on "
                      "the tested SHA")
    root, bad = top(), []
    for c, gated in found.items():
        name = c.split("/", 1)[1] if "/" in c else c
        if not gated:
            gate.append(f"- `{name}` — touched, not brought by this promotion: its validation.md is unchanged, not re-run")
            continue
        if not os.path.isfile(os.path.join(root, c, "validation.md")):
            story = ""
            for f in ("story.md", "proposal.md"):
                try:
                    story += open(os.path.join(root, c, f), encoding="utf-8").read()
                except OSError:
                    pass
            if NO_VALIDATION.search(story):
                gate.append(f"- `{name}` — no validation.md: its story says «Validation: none — …»")
            else:
                bad.append(f"  ✗ {c}: no validation.md — run the cases (C-18), or write «Validation: none — <reason>» "
                           "in its story.md when there is nothing to run")
            continue
        r = subprocess.run([sys.executable, os.path.join(HERE, "validation-check.py"), "--stage", "ready", c], cwd=root,
                           capture_output=True, text=True)
        last = (r.stdout.strip().splitlines() or [""])[-1]
        if r.returncode != 0:
            bad.append(f"  ✗ {c}: {last or 'validation-check exit ' + str(r.returncode)}")
        else:
            gate.append(f"- `{name}` — validation.md ready (`make validation-check`)")
    if bad:
        raise Refused("the validation of a change this promotion brings is not ready (make validation-check CHANGE=…):\n"
                      + "\n".join(bad))
    if not checks:
        gate.append("- no suite configured (`branch_flow.checks: []`)")
    for c in checks:
        print(f"running: {c}", flush=True)
        r = subprocess.run(c, shell=True, cwd=root, capture_output=True, text=True)
        if r.returncode != 0:
            tail = "\n".join(((r.stdout or "") + (r.stderr or "")).strip().splitlines()[-20:])
            raise Refused(f"check failed: `{c}` → exit {r.returncode}" + (f"\n{tail}" if tail else ""))
        gate.append(f"- `{c}` → exit 0")
    return gate


def fragments(old, new):
    """The changelog.d/ fragments `new` adds since `old` (since the start when `old` is empty), as paths."""
    if old:
        rc, out = git("-C", top(), "diff", "--name-only", "--diff-filter=A", old, new, "--", ":(top)changelog.d/")
    else:
        rc, out = git("-C", top(), "ls-tree", "-r", "--name-only", new, "--", ":(top)changelog.d/")
    return [p for p in (out.splitlines() if rc == 0 else [])
            if p.endswith(".md") and not os.path.basename(p).startswith(("README", "_", "."))]


def release_gate(a, src, dst, src_name, dst_name):
    """The gate before main, in both models: a person's acceptance, and the fragments that become the release notes."""
    who = " ".join((a.accepted_by or "").split())
    if not who:
        raise Refused("only a person accepts in staging: once they have said so, pass ACCEPTED_BY=\"<their name>\". The agent "
                      "never accepts on their behalf, not even under /epe-autopilot")
    frags = fragments(git("merge-base", dst, src)[1], src)
    if not frags:
        raise Refused(f"no new changelog.d/ fragment between {dst_name} and {src_name}: the release notes are built from "
                      "them (one per change, docs/memory.md)")
    return who, [git("show", f"{src}:{p}")[1] for p in frags]


def release_lines(src_name, dst_name, sha, who, version, notes):
    return ([f"## Release: {src_name} → {dst_name}" + (f" — {version}" if version else ""), "", f"Tested SHA: {sha}", "",
             f"Accepted in staging by {who}, at {sha[:12]} (recorded {today()} by `make promote TO=main`)."]
            + ([f"Version: {version}"] if version else [])
            + ["", f"Kind: release (`harness.json → branch_flow`). {MERGE_NOTE}", "", merge_line(sha), "",
               "### Release notes"] + notes)


def open_promotion(head_lines, warn, found, src, dst, src_name, dst_name, title, dry_run):
    body = head_lines + (["", warn] if warn else []) + ["", f"### Change folders ({len(found)})"] + \
        ([f"- `{c}`" for c in found] or ["- none"]) + \
        ["", f"### Commits ({missing(src, dst)}, merges left out)"] + [f"- {c}" for c in commits(dst, src)]
    return create_pr(dst_name, src_name, title, "\n".join(body) + "\n", dry_run)


def release_branches():
    """The release/* branches on the remote, as remote refs."""
    rc, out = git("for-each-ref", "--format=%(refname:short)", f"refs/remotes/{REMOTE}/release/")
    return out.splitlines() if rc == 0 and out else []


def split_releases(st):
    """(open, merged into main) release branches, by name."""
    opened, merged = [], []
    for ref in release_branches():
        into_main = git("merge-base", "--is-ancestor", ref, f"{REMOTE}/{st['main']}")[0] == 0
        (merged if into_main else opened).append(ref[len(REMOTE) + 1:])
    return opened, merged


def promote_release_start(a, st):
    """Gitflow, to staging: the gate, then release/<version> cut at the tested SHA. No PR: nothing merges at this step."""
    m = VERSION.match((a.version or "").strip())
    if not m:
        raise Refused(f"a release needs its version: make promote TO=staging VERSION=x.y.z (got {a.version!r})")
    version, branch = m.group(1), f"release/{m.group(1)}"
    fetch(True)
    dev, main = remote(st, "dev", "main")
    opened, _merged = split_releases(st)
    if opened:
        raise Refused(f"{', '.join(opened)} is open: finish it first (make promote TO=main), one release at a time")
    if exists(f"refs/tags/v{version}") or exists(f"{REMOTE}/{branch}"):
        raise Refused(f"{branch} or the tag v{version} already exists: pick the next version")
    back = missing(main, dev)
    if back:
        raise Refused(f"{st['main']} has {back} commit(s) {st['dev']} lacks: make backmerge first, then cut the release — "
                      "otherwise it would not hold them")
    if not missing(dev, main):
        print(f"nothing to release: {st['main']} already has every commit of {st['dev']}")
        return 0
    sha = git("rev-parse", dev)[1]
    cfg, st_at = flow_at(sha)
    for line in suite_gate(st_at, changes_in(cfg, main, dev), dev, st["dev"], sha):
        print(line)
    if a.dry_run:
        print(f"--- dry run: would cut {branch} at {sha}")
        return 0
    if git("push", "-q", REMOTE, f"{sha}:refs/heads/{branch}")[0] != 0:
        raise Refused(f"git push {REMOTE} {sha[:12]}:refs/heads/{branch} failed")
    print(f"{branch} cut at {sha[:12]}: this is the staging stage; deploy it there. Only fixes and docs go in, by PR against it. "
          f"Once a person accepts it: make promote TO=main ACCEPTED_BY=\"<their name>\", from a checkout at it")
    return 0


def promote_release_finish(a, st):
    """Gitflow, to main: acceptance and notes, then the gate again at the release's head (fixes land on it), then the PR."""
    need_gh(a.dry_run)
    fetch(True)
    main = remote(st, "main")[0]
    opened, _merged = split_releases(st)
    m = VERSION.match((a.version or "").strip())
    if a.version and not m:
        raise Refused(f"{a.version!r} is not a version (x.y.z)")
    if not opened:
        raise Refused("no release is open: cut one with make promote TO=staging VERSION=x.y.z")
    if m and f"release/{m.group(1)}" not in opened:
        raise Refused(f"release/{m.group(1)} is not open (open: {', '.join(opened)})")
    if not m and len(opened) > 1:
        raise Refused(f"several releases are open ({', '.join(opened)}): say which with VERSION=x.y.z")
    branch = f"release/{m.group(1)}" if m else opened[0]
    version, src = branch[len("release/"):], f"{REMOTE}/{branch}"
    back = missing(main, src)
    if back:
        raise Refused(f"{st['main']} has {back} commit(s) {branch} lacks: make backmerge first, then test {branch} again")
    sha = git("rev-parse", src)[1]
    pr = find_pr(open_prs(), branch, st["main"])
    if pr:
        print(f"already open: {branch} → {st['main']}: {pr.get('url') or '#' + str(pr.get('number'))}")
        return 0
    who, notes = release_gate(a, src, main, branch, st["main"])
    cfg, st_at = flow_at(sha)
    found = changes_in(cfg, main, src)
    gate = suite_gate(st_at, found, src, branch, sha)
    lines = release_lines(branch, st["main"], sha, who, version, notes) + ["", gate_title(sha)] + gate
    return open_promotion(lines, "", found, src, main, branch, st["main"], f"release: {version}", a.dry_run)


def version_key(version):
    return tuple(int(n) for n in version.split("-")[0].split(".")[:3])


def last_tag(ref):
    rc, out = git("describe", "--tags", "--abbrev=0", "--match", "v[0-9]*", ref)
    return out if rc == 0 else ""


def cmd_tag(a):
    """The version tag on main, once a person has merged: from VERSION=, a merged release/<version>, the fragments or the
    VERSION file, in that order. Annotated, with the new fragments as its message."""
    _cfg, st = need_flow()
    given = VERSION.match((a.version or "").strip())
    if a.version and not given:
        raise Refused(f"{a.version!r} is not a version (x.y.z)")
    fetch(True)
    git("fetch", "--quiet", "--tags", REMOTE)
    main = remote(st, "main")[0]
    sha, last = git("rev-parse", main)[1], last_tag(main)
    if last and git("rev-list", "--count", f"{last}..{main}")[1] == "0":
        print(f"nothing to tag: {st['main']} is at {last}")
        return 0
    frags = fragments(last, main)
    notes = [git("show", f"{main}:{p}")[1] for p in frags]
    version = given.group(1) if given else None
    if version and exists(f"refs/tags/v{version}"):
        raise Refused(f"the tag v{version} exists: pick the next version")
    if not version:
        free = lambda vs: sorted((v for v in vs if not exists(f"refs/tags/v{v}")), key=version_key)
        merged = [r[len("release/"):] for r in split_releases(st)[1]] if st["model"] == "gitflow" else []
        named = [v for n in notes for v in FRAGMENT_VERSION.findall(n)]
        file_version = VERSION.match(git("show", f"{main}:VERSION")[1].strip())
        found = free(merged) or free(named) or free([file_version.group(1)] if file_version else [])
        if not found:
            raise Refused(f"no version to tag on {st['main']}: give it with make tag VERSION=x.y.z")
        version = found[-1]
    tag = f"v{version}"
    message = f"Release {version}\n\n" + ("\n".join(notes) if notes else "(no changelog.d/ fragment since the last tag)")
    if a.dry_run:
        print(f"--- dry run: would tag {sha[:12]} ({st['main']}) as {tag}\n{message}")
        return 0
    if git("tag", "-a", "--no-sign", tag, "-m", message, sha)[0] != 0:
        raise Refused(f"git tag {tag} failed")
    if git("push", "-q", REMOTE, f"refs/tags/{tag}")[0] != 0:
        git("tag", "-d", tag)
        raise Refused(f"git push {REMOTE} {tag} failed: the remote refused it, and no local tag was left behind")
    print(f"tagged {sha[:12]} ({st['main']}) as {tag}, on {REMOTE}")
    return 0


def merge_line(sha):
    """The merge that cannot take an untested head: GitHub refuses it if the head moved past the tested SHA."""
    return (f"Merge with: `gh pr merge <this PR> --merge --match-head-commit {sha}` — it refuses if the head moved since it was "
            "tested (a change merged into the source branch meanwhile); then close this PR and run `make promote` again.")


def cmd_hotfix(a):
    _cfg, st = need_flow()
    if not SLUG.match(a.slug or ""):
        raise Refused(f"{a.slug!r} is not a slug: lowercase letters, digits, «.», «_» and «-» (e.g. fix-vat)")
    branch = f"hotfix/{a.slug}"
    if exists(f"refs/heads/{branch}") or exists(f"{REMOTE}/{branch}"):
        raise Refused(f"{branch} exists: pick another slug")
    if git("status", "--porcelain", "--untracked-files=no")[1]:
        raise Refused("this checkout is not clean (tracked files modified): commit or stash them first")
    fetch(False)
    start = next((r for r in (f"{REMOTE}/{st['main']}", st["main"]) if exists(r)), None)
    if not start:
        raise Refused(f"neither {REMOTE}/{st['main']} nor {st['main']} exists", 2)
    rc = subprocess.run(["git", "switch", "-q", "--no-track", "-c", branch, start]).returncode
    if rc != 0:
        raise Refused(f"git switch -c {branch} {start} failed")
    print(f"on {branch}, from {start} ({git('rev-parse', '--short', start)[1]}), no upstream. Fix it with its test, open the PR "
          f"against {st['main']} (branch-flow.py base says so), and once a person merges it: make backmerge")
    return 0


def cmd_backmerge(a):
    _cfg, st = need_flow()
    need_gh(a.dry_run)
    fetch(True)
    dev, main = remote(st, "dev", "main")
    if st["model"] == "gitflow":  # the page: «into both main and develop (or the current release branch)»
        targets = [(st["dev"], dev)] + [(r, f"{REMOTE}/{r}") for r in split_releases(st)[0]]
    else:
        targets = [(st["staging"], remote(st, "staging")[0]), (st["dev"], dev)]
    sha = git("rev-parse", main)[1]
    prs, did, failed = None, False, []
    for name, ref in targets:
        n = missing(main, ref)
        if not n:
            continue
        did = True
        prs = open_prs() if prs is None else prs
        pr = next((p for p in prs if p.get("baseRefName") == name and (
            p.get("headRefName") == st["main"] or (p.get("headRefName") or "").startswith(f"backmerge/{name}-"))), None)
        if pr:
            print(f"already open: {st['main']} → {name}: {pr.get('url') or '#' + str(pr.get('number'))}")
            continue
        # its own branch, at main's SHA: a conflict is resolved on it, never on main (protected); deleting it on merge
        # closes nothing else (C-20 review)
        head = f"backmerge/{name}-{sha[:7]}"
        body = [f"## Back-merge: {st['main']} → {name}", "",
                f"`{head}` is {st['main']} at {sha[:12]}, which has {n} commit(s) {name} lacks (a hotfix, usually). This "
                f"brings them back so the next promotion does not undo them. A conflict is resolved on `{head}`. "
                f"{MERGE_NOTE}", "", "### Commits"] + [f"- {c}" for c in commits(ref, main)]
        try:
            if not a.dry_run and not exists(f"{REMOTE}/{head}"):
                if git("push", "-q", REMOTE, f"{sha}:refs/heads/{head}")[0] != 0:
                    raise Refused(f"git push {REMOTE} {sha[:12]}:refs/heads/{head} failed")
            create_pr(name, head, f"backmerge: {st['main']} → {name}", "\n".join(body) + "\n", a.dry_run)
        except Refused as e:  # one failure does not stop the other back-merge
            failed.append(f"{st['main']} → {name}: {e}")
    if failed:
        raise Refused("\n".join(failed))
    if not did:
        print(f"nothing to do: {' and '.join(t[0] for t in targets)} have every commit of {st['main']}")
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(prog="branch-flow.py", description="dev → staging → main from harness.json → branch_flow")
    sub = ap.add_subparsers(dest="cmd")
    p = sub.add_parser("base")
    p.add_argument("--branch", default="")
    p.add_argument("--ref", action="store_true")
    p.add_argument("--flow-only", action="store_true")
    sub.add_parser("status")
    p = sub.add_parser("promote")
    p.add_argument("--to", required=True, choices=("staging", "main"))
    p.add_argument("--accepted-by", default="")
    p.add_argument("--version", default="")
    p.add_argument("--dry-run", action="store_true")
    p = sub.add_parser("hotfix")
    p.add_argument("slug")
    p = sub.add_parser("backmerge")
    p.add_argument("--dry-run", action="store_true")
    p = sub.add_parser("tag")
    p.add_argument("--version", default="")
    p.add_argument("--dry-run", action="store_true")
    a = ap.parse_args(argv)
    if not a.cmd:
        ap.print_help()
        return 2
    try:
        return {"base": cmd_base, "status": cmd_status, "promote": cmd_promote, "hotfix": cmd_hotfix,
                "backmerge": cmd_backmerge, "tag": cmd_tag}[a.cmd](a)
    except Refused as e:
        print(f"✗ {e}", file=sys.stderr)
        return e.code


if __name__ == "__main__":
    sys.exit(main())
