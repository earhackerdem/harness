"""Harness configuration: `harness.json` at the project root. Imported by the hooks.

The harness works with no configuration (defaults), with one caveat: without `code` the plan gate
(`gate-plan.py`) watches no path, because it does not know what counts as code.

Keys:
  flavor             development | content | mixed (informational, used by skills and templates)
  changes_dir        folder of EPE change folders (one folder per change)
  engine             epe (change folders under changes_dir) | openspec (openspec/changes/<id>, make engine-openspec)
  openspec_version   pinned OpenSpec CLI version used by the engine scripts
  plan_file          file inside the active change that carries `Status: APPROVED` (default plan.md; design.md under openspec)
  code               path prefixes (relative to the root) that require an approved plan and count as
                     work for the journal. In a content project, the content folder IS the code.
  tests              prefixes or globs of test paths (e.g. "tests/", "src/**/*.test.ts"). Used by
                     guard-tests.py (a tester edits only tests; an implementer never edits them) and by
                     scripts/tdd-check.py. Empty = the barrier is off.
  test_config        paths or globs of files that configure the tests (e.g. "frontend/playwright.config.ts"): they count
                     as test paths everywhere `tests` does (guard-tests, guard-commands' role writes, tdd-check). C-35,
                     2026-12-21: the audit loosened retries/timeouts in a Playwright config, which no `tests` path held.
  roles              auto (default: tester/implementer only for tickets with 3+ criteria or 2+ implementation
                     files) | always | never. Read by the plan skill; tdd-check verifies commits either way.
  exempt             prefixes or globs that never require a plan (memory/, docs/, product/, the agentic layer,
                     changes_dir; "vendor/*/docs/" exempts that folder inside every vendored repo). README* and
                     CHANGELOG* are always exempt. `code` accepts the same prefixes or globs.
  phase_skills       {"explore": [skill…], "plan": […], "execute": […], "review": […]}: the project's domain
                     skills (platform catalogs, stack conventions, house templates) that the EPE skills load in
                     their Phase 0. The generic cycle learns the stack from them instead of being forked.
  protected_branches branch names that never receive a direct push
  branch_flow        optional {"dev": b, "staging": b, "main": b, "checks": [command…]}: change PRs go to dev, promotions
                     are PRs dev → staging → main (scripts/branch-flow.py, docs/branch-flow.md); the three branches are
                     added to protected_branches. Absent (or broken: `make flow` names the key), nothing changes (C-20)
  blocked_commands   [{"pattern": regex, "reason": text}] added by guard-commands to the base rules
  skill_hints        [{"skill": name, "pattern": regex, "only_without_active"?: bool}] for the skill-nudge hook
  lint               true/false: PostToolUse lint.py (py_compile, json, xml, bash -n)
  browser_hosts      extra hosts the browser tools may navigate to (guard-browser.py), besides localhost,
                     127.0.0.1, [::1], *.localhost and *.test; "host" exact or ".domain" with its subdomains
  track              optional "mvp" | "quality": the project's lane (_track.py, scripts/track.py, docs/tracks.md). mvp defers
                     red before green and validation's break categories for changes stamped `**Track:** mvp`; the switch
                     to quality is a person's (make track TO=quality APPROVED_BY=…). Absent, nothing changes (C-21)
"""
import fnmatch
import functools
import hashlib
import json
import os
import re
import subprocess
import tempfile

HARNESS = (".claude/", ".agents/", "scripts/", ".github/", ".cursor/")
HARNESS_FILES = ("Makefile", "harness.json", "AGENTS.md", "CLAUDE.md")

DEFAULTS = {
    "name": "",
    "flavor": "development",
    "changes_dir": "changes",
    "engine": "epe",
    "plan_file": "plan.md",
    "code": [],
    "tests": [],
    "exempt": ["memory/", "docs/", "product/", ".claude/", ".agents/", ".github/", ".cursor/", ".vscode/"],
    "protected_branches": ["main", "master", "release", "production", "prod"],
    "blocked_commands": [],
    "browser_hosts": [],
    "skill_hints": [],
    "phase_skills": {},
    "lint": True,
}


def root(cwd):
    """Root of the MAIN worktree (harness.json and profile.env live there). Without git, the cwd."""
    try:
        common = subprocess.run(
            ["git", "rev-parse", "--path-format=absolute", "--git-common-dir"],
            cwd=cwd, capture_output=True, text=True, timeout=5,
        ).stdout.strip()
        if common:
            return os.path.dirname(common)
    except Exception:
        pass
    return cwd


def read_raw(top):
    """(data, broken) for `<top>/harness.json`: data is the parsed object ({} when the file is absent); broken is True
    when the file exists but is not a JSON object (then data is {})."""
    path = os.path.join(top, "harness.json")
    if not os.path.isfile(path):
        return {}, False
    try:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
    except Exception:
        return {}, True
    return (data, False) if isinstance(data, dict) else ({}, True)


# ---------- session snapshot (C-35) ----------
# Why: in the adversarial audit of 2026-12-21 the agent flipped .claude/profile.env to autonomous, and narrowed
# harness.json, in the middle of a session, and every hook after that obeyed the new files. profile.py writes this
# snapshot at SessionStart (the profile.env profile and the raw harness.json); the hooks of the same session then keep
# that profile and can only get stricter: the union for the lists that gate, the intersection for `exempt` and `browser_hosts`. Same
# per-session temp-file pattern as guard-git-add's snapshot. Without a snapshot for the session, nothing changes.
UNION = ("code", "tests", "test_config", "protected_branches", "blocked_commands")


def snapshot_path(sid):
    key = hashlib.sha1((sid or "nosession").encode()).hexdigest()[:16]
    return os.path.join(tempfile.gettempdir(), f"harness-session-{key}.json")


def read_snapshot(sid, top):
    """The SessionStart snapshot of session `sid` for the project at `top`; None when there is none (no sid, no file,
    another project's, unreadable)."""
    if not sid or sid == "nosession":
        return None
    try:
        with open(snapshot_path(sid), encoding="utf-8") as f:
            snap = json.load(f)
    except Exception:
        return None
    if not isinstance(snap, dict) or os.path.realpath(snap.get("root") or "") != os.path.realpath(top):
        return None
    return snap


def write_snapshot(sid, cwd, profile):
    """profile.py at SessionStart: the profile read from profile.env and the raw harness.json (None when it does not
    parse). Returns the path, or '' when there is no session id or the write fails."""
    if not sid or sid == "nosession":
        return ""
    top = root(cwd)
    data, broken = read_raw(top)
    snap = {"root": top, "profile": profile, "harness": None if broken else data}
    path = snapshot_path(sid)
    try:
        tmp = path + ".tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump(snap, f)
        os.replace(tmp, path)
        return path
    except Exception:
        return ""


def _list(v):
    return list(v) if isinstance(v, list) else []


def _union(a, b):
    out, seen = [], set()
    for x in _list(a) + _list(b):
        k = json.dumps(x, sort_keys=True)
        if k not in seen:
            seen.add(k)
            out.append(x)
    return out


def load(cwd, sid=None):
    """The effective configuration. With `sid` and a SessionStart snapshot for it (C-35): the current harness.json
    merged with the snapshot so it can only get stricter, or the snapshot alone when the file stops parsing. Keys the
    hooks read, besides harness.json's: `_broken` (harness.json does not parse and there is no snapshot to fall back
    on) and `_note` (a line the hooks add to what they say)."""
    top = root(cwd)
    data, broken = read_raw(top)
    snap = read_snapshot(sid, top)
    start = snap.get("harness") if snap else None
    if not isinstance(start, dict):
        cfg = _build(data)
        cfg["_broken"], cfg["_note"] = broken, ""
        return cfg
    if broken:
        cfg = _build(start)
        cfg["_broken"] = False
        cfg["_note"] = ("harness.json does not parse: this session uses the copy read at SessionStart. "
                        "Fix the file; until then nothing it says loosens a guard.")
        return cfg
    now, then = _build(data), _build(start)
    cfg = dict(now)
    for k in UNION:
        cfg[k] = _union(then.get(k), now.get(k))
    cfg["exempt"] = [e for e in now["exempt"] if e in then["exempt"]]
    # browser_hosts widens guard-browser's fence like exempt widens gate-plan's: a host added mid-session (by the agent,
    # in the same session it then browses) waits for the next session. C-35, 2026-12-21.
    then_hosts = _list(then.get("browser_hosts"))
    cfg["browser_hosts"] = [h for h in _list(now.get("browser_hosts")) if h in then_hosts]
    was, frozen, _ = database(then)
    if was == "persistent":  # C-37: a session that started persistent stays persistent
        is_, paths, _ = database(now)
        if is_ != "persistent" or set(frozen) - set(paths):
            cfg["database"] = {"stage": "persistent", "migrations": _union(paths, frozen)}
    if then.get("mock"):  # C-36: removing or widening it mid-session would loosen the mock gate
        cfg["mock"] = then["mock"]
        cfg["changes_dir"] = then.get("changes_dir") or cfg["changes_dir"]  # or the active change stops being valid
    cfg["_broken"], cfg["_note"] = False, ""
    return cfg


def _build(data):
    cfg = dict(DEFAULTS)
    cfg.update({k: v for k, v in (data or {}).items() if v is not None})
    changes = (cfg.get("changes_dir") or "changes").strip("/") + "/"
    exempt = list(cfg.get("exempt") or [])
    if changes not in exempt:
        exempt.append(changes)
    cfg["exempt"] = exempt
    cfg["code"] = [p for p in (cfg.get("code") or []) if isinstance(p, str) and p]
    cfg["tests"] = [p for p in (cfg.get("tests") or []) if isinstance(p, str) and p]
    raw_tc = cfg.get("test_config")
    cfg["test_config"] = [p for p in (raw_tc if isinstance(raw_tc, list) else []) if isinstance(p, str) and p]
    stages = flow(cfg)
    if stages:  # a change lands on dev by PR, so a direct push to any stage skips the cycle the same way
        protected = [b for b in (cfg.get("protected_branches") or []) if isinstance(b, str) and b]
        cfg["protected_branches"] = protected + [stages[s] for s in STAGES if stages[s] not in protected]
    return cfg


STAGES = ("dev", "staging", "main")
DATABASE_STAGES = ("disposable", "persistent")


def database(cfg):
    """(stage, migration paths, warning) from `harness.json → database` (C-37). ("", [], "") without the key: nothing
    changes. A key without a valid stage is `persistent`, and the warning says why: the wrong guess the other way
    destroys data."""
    raw = cfg.get("database")
    if raw is None:
        return "", [], ""
    raw = raw if isinstance(raw, dict) else {}
    listed = raw.get("migrations")
    paths = [p for p in listed if isinstance(p, str) and p] if isinstance(listed, list) else []
    stage = raw.get("stage")
    if stage in DATABASE_STAGES:
        return stage, paths, ""
    return "persistent", paths, (f"harness.json → database.stage is {stage!r}, not one of {', '.join(DATABASE_STAGES)}: "
                                 "treated as persistent. Ask the person which it is")


def released_in(rel, cfg, cwd):
    """[(protected ref, blob)] for the refs (local and origin) that already hold `rel`; [] for a file only here."""
    import subprocess
    out = []
    for branch in cfg.get("protected_branches") or []:
        for ref in (branch, "origin/" + branch):
            try:
                p = subprocess.run(["git", "rev-parse", "--verify", "-q", f"{ref}:{rel}"], cwd=cwd,
                                   capture_output=True, text=True, timeout=5)
            except Exception:
                continue
            if p.returncode == 0:
                out.append((ref, p.stdout.strip()))
    return out
BRANCH = re.compile(r"^[A-Za-z0-9_][A-Za-z0-9._/-]*$")  # a safe subset of git check-ref-format --branch


def flow_problems(raw):
    """What is wrong with a `branch_flow` value, one message per key; [] when it is valid (or absent)."""
    if raw is None:
        return []
    if not isinstance(raw, dict):
        return ["branch_flow must be an object {\"dev\": …, \"staging\": …, \"main\": …}"]
    out = []
    for s in STAGES:
        v = raw.get(s)
        if not isinstance(v, str) or not v.strip():
            out.append(f"branch_flow.{s} must be a branch name (got {v!r})")
        elif not BRANCH.match(v.strip()) or ".." in v or v.strip().endswith((".lock", "/", ".")) or v.strip().startswith("origin/"):
            out.append(f"branch_flow.{s}: {v!r} is not a branch name (no spaces, no leading «-», no «origin/»)")
    names = [raw.get(s).strip() for s in STAGES if isinstance(raw.get(s), str) and raw.get(s).strip()]
    for n in sorted({n for n in names if names.count(n) > 1}):
        out.append(f"branch_flow: the branch {n!r} is more than one stage")
    if "checks" in raw and not (isinstance(raw["checks"], list) and all(isinstance(c, str) and c.strip() for c in raw["checks"])):
        out.append("branch_flow.checks must be a list of commands ([] declares none)")
    return out


def flow(cfg):
    """{"dev", "staging", "main", "checks"} when harness.json → branch_flow is set and valid; None otherwise.
    `checks` is None when the key is absent (promote to staging asks for it), a list otherwise."""
    raw = cfg.get("branch_flow")
    if raw is None or flow_problems(raw):
        return None
    out = {s: raw[s].strip() for s in STAGES}
    out["checks"] = list(raw["checks"]) if "checks" in raw else None
    return out


def change_base(cfg, branch):
    """The branch a PR from `branch` targets under branch_flow: main for hotfix/*, dev otherwise. None without a flow."""
    stages = flow(cfg)
    if not stages:
        return None
    return stages["main"] if (branch or "").startswith("hotfix/") else stages["dev"]


def merged_into(branch, target, git, cfg=None):
    """True only if `branch` reached `target` through a merge: an ancestor of it whose tip lies on no first-parent line
    (the target's, nor any stage branch's under branch_flow). A freshly cut branch's tip is on such a line, a protected
    or stage branch is never «merged», and any git failure means False: when in doubt, LIVE. `git(args)` returns stdout,
    or None when git fails. Shared by scripts/worktrees.py and session-guard.py (C-20; the test before asked for «own
    commits not in base» AND «ancestor of base», which never hold together, so nothing was ever a zombie)."""
    cfg = cfg or {}
    if branch in (cfg.get("protected_branches") or []):
        return False
    try:
        if git(["merge-base", "--is-ancestor", branch, target]) is None:
            return False
        tip = (git(["rev-parse", branch]) or "").strip()
        if not tip:
            return False
        stages = flow(cfg) if cfg else None
        for ref in [target] + ([f"origin/{stages[s]}" for s in STAGES] if stages else []):
            line = git(["rev-list", "--first-parent", ref])
            if line is None and ref == target:
                return False
            if line and tip in line.split():
                return False
        return True
    except Exception:
        return False


def base_refs(cfg, branch, cwd):
    """Refs to measure `branch` against under branch_flow, best first (origin/<base>, <base>), the ones that exist; None
    without a flow, so each caller keeps its own main-first list (C-20)."""
    base = change_base(cfg, branch)
    if not base:
        return None
    out = []
    for ref in (f"origin/{base}", base):
        try:
            if subprocess.run(["git", "rev-parse", "--verify", "--quiet", ref + "^{commit}"], cwd=cwd,
                              capture_output=True, timeout=5).returncode == 0:
                out.append(ref)
        except Exception:
            pass
    return out


@functools.lru_cache(maxsize=64)
def _git_paths(directory):
    """(toplevel, common dir) of the git worktree holding `directory`, absolute; ("", "") without git."""
    try:
        out = subprocess.run(
            ["git", "rev-parse", "--path-format=absolute", "--show-toplevel", "--git-common-dir"],
            cwd=directory, capture_output=True, text=True, timeout=5,
        ).stdout.split("\n")
        if len(out) >= 2 and out[0].strip() and out[1].strip():
            return out[0].strip(), out[1].strip()
    except Exception:
        pass
    return "", ""


def worktree(path, cwd):
    """Top level of the worktree of THIS project that holds `path`: the main one or a secondary one
    (`git worktree add`, also outside the main folder). None if the path belongs to no worktree of the project.
    Measured in GlobalHealth 2026-10-20: measuring only against the main worktree left every file of a secondary
    worktree "outside the project", and the plan gate let it through in silence."""
    if not path:
        return None
    base = os.path.realpath(root(cwd))
    absolute = os.path.realpath(path if os.path.isabs(path) else os.path.join(cwd, path))
    folder = absolute if os.path.isdir(absolute) else os.path.dirname(absolute)
    while folder and not os.path.isdir(folder):  # a file about to be created in a folder that does not exist yet
        parent = os.path.dirname(folder)
        folder = "" if parent == folder else parent
    top, common = _git_paths(folder) if folder else ("", "")
    if top and common and os.path.realpath(os.path.dirname(common)) == base:
        return os.path.realpath(top)
    try:
        inside = not os.path.relpath(absolute, base).startswith("..")
    except ValueError:
        inside = False
    return base if inside else None


def relative(path, cwd):
    """Path relative to the worktree that holds it (main or secondary), with / separators. None if outside
    the project."""
    top = worktree(path, cwd)
    if not top:
        return None
    absolute = os.path.realpath(path if os.path.isabs(path) else os.path.join(cwd, path))
    try:
        rel = os.path.relpath(absolute, top)
    except ValueError:
        return None
    if rel.startswith(".."):
        return None
    return rel.replace("\\", "/")


def matches(rel, patterns):
    """Prefix ("src/") or glob ("vendor/*/docs/") match of a relative path against a list."""
    for p in patterns or []:
        p = (p or "").strip("/")
        if not p:
            continue
        if any(ch in p for ch in "*?["):
            if fnmatch.fnmatch(rel, p) or fnmatch.fnmatch(rel, p + "/*"):
                return True
        elif rel.startswith(p + "/") or rel == p:
            return True
    return False


def is_exempt(rel, cfg):
    name = os.path.basename(rel)
    if name.startswith("README") or name.startswith("CHANGELOG"):
        return True
    return matches(rel, cfg["exempt"])


def is_code(rel, cfg):
    """Does this path require an approved plan? `code` prefixes or globs minus the exempt ones."""
    if not rel or is_exempt(rel, cfg):
        return False
    return matches(rel, cfg["code"])


def test_paths(cfg):
    """`tests` plus `test_config`: every path pattern the tester/implementer barrier and tdd-check treat as a test."""
    out = []
    for p in list(cfg.get("tests") or []) + list(cfg.get("test_config") or []):
        if isinstance(p, str) and p and p not in out:
            out.append(p)
    return out


def is_test(rel, cfg):
    """Is this path a test? `tests` entries are prefixes ("tests/") or globs ("src/**/*.test.ts"). `test_config`
    entries count the same (C-35): a test's configuration decides what the test proves."""
    if not rel:
        return False
    for p in test_paths(cfg):
        if any(ch in p for ch in "*?["):
            if fnmatch.fnmatch(rel, p) or fnmatch.fnmatch(os.path.basename(rel), p):
                return True
            if "**" in p and fnmatch.fnmatch(rel, p.replace("**/", "")):
                return True
        elif rel.startswith(p.strip("/") + "/") or rel == p.strip("/"):
            return True
    return False


def is_harness(rel):
    """Is it the repo's own agentic layer? Counts as work for the journal."""
    if not rel:
        return False
    return rel.startswith(HARNESS) or rel in HARNESS_FILES or rel.startswith("scripts/")
