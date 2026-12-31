"""The approvals ledger (C-35): the person's own words, recorded by a hook the agent does not drive. Imported by
approvals.py (writes it), gate-plan.py and scripts/precommit-gate.py (read it, through `plan_approved`, the one copy
of the gate rule) and scripts/track.py and scripts/branch-flow.py (through `statement_problem`).

Why it exists: until 0.5.12 the plan gate trusted the line `Status: APPROVED`, and the agent is the one who writes that
line. The adversarial audit of 2026-12-21 (run inside a project, payloads fed to the real hooks) wrote it with no
human word in between and the gate opened. A UserPromptSubmit hook only fires on a prompt the session receives, so a
record it writes stands for something a person (or, headless, a parent process) typed; the attended rule below keeps
the headless case out.

Where: `<git common dir>/harness/approvals.jsonl`, one JSON object per line. Local, shared by every worktree of the
repo, never committed (it is inside .git). Without git there is no ledger: nothing is recorded and the gate cannot
open by record.

Kinds (contract.md § New hook approvals.py):
  plan        {kind, ts, session, change, sha256}: «plan approved» / «plan aprobado» with an active change and its plan.
              sha256 is taken over the plan WITHOUT its `Status:` / `Approved…` lines, so the agent can still flip
              Status after the person's prompt, and an archived plan keeps its approval (the path is not hashed).
  delegation  {kind, ts, session, skill}: the prompt starts with /epe-autopilot or /epe-orchestrator. Valid 12 h, which
              also covers the orchestrator's headless children (they share the git common dir).
  mock        {kind, ts, session, change, slug, codigo, files}: «apruebo el mock <slug>» / «I approve mock <slug>», with
              <slug> the one in the REVISION.json the active plan declares on its `Screens:` line. `files` holds the
              sha256 of each file under `codigo`, so validation-check can say what changed since (C-36).
  mock-waiver {kind, ts, session, change}: «sin mock» / «without mock» as the whole message. On a /epe-autopilot or
              /epe-orchestrator prompt, as its last clause, it is `sin_mock: true` on the delegation instead (with `done`:
              the active change if already executed); the gate then writes the waiver (`from`: the delegation's ts) for
              the first other change it reaches.
  statement   {kind, ts, session, text}: a prompt naming mvp / accept / approve (and the Spanish forms). track.py and
              branch-flow.py look a person's name up in it.
Python 3.9 compatible (the macOS system one), stdlib only.
"""
import datetime
import hashlib
import json
import os
import re
import subprocess

DELEGATION_HOURS = 12
STATEMENT_HOURS = 24
SKEW = datetime.timedelta(minutes=5)  # a ts this far in the future still counts (clock skew); further, it is not trusted


def common_dir(cwd):
    """Absolute git common dir of the repo holding `cwd`; '' without git."""
    try:
        p = subprocess.run(["git", "rev-parse", "--path-format=absolute", "--git-common-dir"],
                           cwd=cwd, capture_output=True, text=True, timeout=5)
        return p.stdout.strip() if p.returncode == 0 else ""
    except Exception:
        return ""


def toplevel(cwd):
    """Top level of the worktree holding `cwd` (main or secondary); '' without git."""
    try:
        p = subprocess.run(["git", "rev-parse", "--path-format=absolute", "--show-toplevel"],
                           cwd=cwd, capture_output=True, text=True, timeout=5)
        return p.stdout.strip() if p.returncode == 0 else ""
    except Exception:
        return ""


def ledger_path(cwd):
    common = common_dir(cwd)
    return os.path.join(common, "harness", "approvals.jsonl") if common else ""


def attended(env=None):
    """A person is at the keyboard: CLAUDE_CODE_SESSION_ATTENDED is not "0" and CLAUDE_CODE_ENTRYPOINT does not start
    with `sdk-`. Measured 2026-12-21: headless `claude -p` has sdk-cli / 0, VS Code has claude-vscode / 1. Other
    harnesses set neither, and count as attended."""
    env = os.environ if env is None else env
    if (env.get("CLAUDE_CODE_SESSION_ATTENDED") or "").strip() == "0":
        return False
    return not (env.get("CLAUDE_CODE_ENTRYPOINT") or "").strip().startswith("sdk-")


def now():
    return datetime.datetime.now(datetime.timezone.utc)


def stamp(t=None):
    return (t or now()).strftime("%Y-%m-%dT%H:%M:%SZ")


def parse_ts(value):
    """ISO-8601 UTC (`Z` or `+00:00`, optional fraction) → aware datetime; None when it does not parse."""
    m = re.match(r"^(\d{4})-(\d\d)-(\d\d)T(\d\d):(\d\d):(\d\d)(?:\.\d+)?(Z|\+00:00)$", str(value or "").strip())
    if not m:
        return None
    try:
        return datetime.datetime(*[int(g) for g in m.groups()[:6]], tzinfo=datetime.timezone.utc)
    except ValueError:
        return None


def younger_than(record, hours, at=None):
    t = parse_ts(record.get("ts"))
    if t is None:
        return False
    at = at or now()
    return at - datetime.timedelta(hours=hours) < t <= at + SKEW


def plan_hash(path):
    """sha256 (hex) of the plan's lines joined with \\n, without every line whose stripped text starts with `Status:`
    or `Approved`. '' when the file cannot be read."""
    try:
        with open(path, encoding="utf-8") as f:
            lines = f.read().split("\n")
    except (OSError, UnicodeDecodeError):
        return ""
    keep = [line for line in lines if not (line.strip().startswith("Status:") or line.strip().startswith("Approved"))]
    return hashlib.sha256("\n".join(keep).encode("utf-8")).hexdigest()


def read_ledger(cwd):
    """The ledger's records (dicts), oldest first; [] when there is none. A line that does not parse is skipped."""
    path = ledger_path(cwd)
    out = []
    if not path:
        return out
    try:
        with open(path, encoding="utf-8") as f:
            for line in f:
                try:
                    d = json.loads(line)
                except ValueError:
                    continue
                if isinstance(d, dict):
                    out.append(d)
    except OSError:
        pass
    return out


def append(cwd, record):
    """Appends one record (ts added when missing). Returns the ledger path, '' when it could not be written."""
    path = ledger_path(cwd)
    if not path:
        return ""
    rec = dict(record)
    rec.setdefault("ts", stamp())
    try:
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "a", encoding="utf-8") as f:
            f.write(json.dumps(rec, ensure_ascii=False) + "\n")
        return path
    except OSError:
        return ""


def plan_recorded(records, sha):
    return bool(sha) and any(r.get("kind") == "plan" and r.get("sha256") == sha for r in records)


def fresh_delegation(records, hours=DELEGATION_HOURS):
    return next((r for r in reversed(records) if r.get("kind") == "delegation" and younger_than(r, hours)), None)


# ---------- named approvals under an agent: track.py (MVP gate) and branch-flow.py (acceptance before main) ----------
# Why (C-35, 2026-12-21): `make track TO=quality APPROVED_BY=…` and `make promote TO=main ACCEPTED_BY=…` took the name
# on the command line, and the agent is the one typing that command line. Inside an agent session (CLAUDECODE set by
# Claude Code) the name now has to be one the person wrote in a prompt the approvals hook recorded; from the person's
# own terminal nothing changes (they are the person).
MVP_WORD = re.compile(r"mvp", re.I)
ACCEPT_WORD = re.compile(r"accept|acept", re.I)


def under_agent(env=None):
    """The command runs inside a Claude Code session (CLAUDECODE is set and not "0"), so the agent may be the one
    supplying the name."""
    env = os.environ if env is None else env
    return (env.get("CLAUDECODE") or "").strip() not in ("", "0")


def named_statement(records, name, word, hours=STATEMENT_HOURS):
    """The newest `statement` record younger than `hours` whose text holds `name` (case-insensitive, whitespace
    collapsed, not inside a longer word) and matches `word` (MVP_WORD, ACCEPT_WORD); None when there is none."""
    who = " ".join((name or "").split())
    if not who:
        return None
    pat = re.compile(r"(?<!\w)" + re.escape(who).replace(r"\ ", r"\s+") + r"(?!\w)", re.I)
    for r in reversed(records):
        if r.get("kind") != "statement" or not younger_than(r, hours):
            continue
        text = str(r.get("text") or "")
        if pat.search(" ".join(text.split())) and word.search(text):
            return r
    return None


def statement_problem(cwd, name, word, what, env=None):
    """'' when the name may be used: outside an agent, or with a fresh matching statement. Otherwise the sentence that
    says why it may not (one copy, shared by track.py and branch-flow.py)."""
    if not under_agent(env):
        return ""
    if named_statement(read_ledger(cwd), name, word):
        return ""
    where = ledger_path(cwd) or "the approvals ledger (there is no git here, so nothing can be recorded)"
    return (f"inside an agent session (CLAUDECODE is set) {what} needs the person's own words: no prompt recorded in "
            f"the last {STATEMENT_HOURS} h in {where} names «{' '.join((name or '').split())}» together with "
            f"«{word.pattern}». The person says it in the chat (e.g. \"{'MVP approved' if word is MVP_WORD else 'accepted in staging'}, "
            f"{' '.join((name or '').split()) or '<their name>'}\"), or runs the command in their own terminal")


# ---------- the pointer: .epe/active ----------

def roots(cfg):
    """The folders a change may live under: `<changes_dir>` and `openspec/changes`."""
    out = [(cfg.get("changes_dir") or "changes").strip("/")]
    if "openspec/changes" not in out:
        out.append("openspec/changes")
    return [r for r in out if r]


def archive_roots(cfg):
    return [(cfg.get("changes_dir") or "changes").strip("/") + "/_archive", "openspec/changes/archive"]


def read_active(bases):
    """(text of .epe/active, the base it was read from) from the first base that has one; ("", "") otherwise.
    `.epe/active` is per worktree (git-ignored): the edited file's worktree goes first."""
    for base in bases:
        try:
            with open(os.path.join(base, ".epe", "active"), encoding="utf-8") as f:
                return f.read().strip(), base
        except (OSError, UnicodeDecodeError):
            continue
    return "", ""


def pointer_problem(change, cfg):
    """Why `.epe/active`'s text is not a valid pointer, '' when it is: a relative path under <changes_dir>/ or
    openspec/changes/, with no `..` segment. The audit pointed it at an absolute folder holding a plan the agent wrote,
    and at `changes/../elsewhere`; both opened the gate."""
    if not change:
        return "it is empty"
    if os.path.isabs(change) or change.startswith(("/", "\\")) or re.match(r"^[A-Za-z]:", change):
        return f"it holds an absolute path ({change}); it must be relative to the root"
    parts = [p for p in re.split(r"[\\/]+", change) if p not in ("", ".")]
    if ".." in parts:
        return f"it holds a `..` segment ({change})"
    norm = "/".join(parts)
    if not any(norm.startswith(r + "/") and len(norm) > len(r) + 1 for r in roots(cfg)):
        return f"{change} is not under " + " or ".join(r + "/" for r in roots(cfg))
    return ""


def archived_sibling(change, bases, cfg):
    """A folder under an archive root whose name ends in the same slug as `change` (e.g. changes/_archive/C-03-z,
    openspec/changes/archive/2026-12-01-add-w); '' when there is none."""
    slug = os.path.basename(change.rstrip("/\\"))
    if not slug:
        return ""
    for base in bases:
        for ar in archive_roots(cfg):
            folder = os.path.join(base, ar)
            try:
                names = sorted(os.listdir(folder))
            except OSError:
                continue
            for name in names:
                if (name == slug or name.endswith("-" + slug)) and os.path.isdir(os.path.join(folder, name)):
                    return ar + "/" + name
    return ""


def resolve_plan(bases, cfg):
    """(change, plan path, problem). `problem` is '' when the pointer is valid and its plan file exists; otherwise one
    sentence, which always names `.epe/active` for a pointer problem and says `does not exist` for a missing folder."""
    bases = list(dict.fromkeys(b for b in bases if b))
    plan_file = cfg.get("plan_file") or "plan.md"
    change, _ = read_active(bases)
    if not change:
        return "", "", "there is no active change (.epe/active does not exist; `make epe-new SLUG=<slug>`)"
    bad = pointer_problem(change, cfg)
    if bad:
        return change, "", f".epe/active is not a valid pointer: {bad}"
    if not any(os.path.isdir(os.path.join(b, change)) for b in bases):
        sib = archived_sibling(change, bases, cfg)
        tail = f"; it was archived as {sib}: point .epe/active there or remove it" if sib else ""
        return change, "", f"the active change folder {change} (.epe/active) does not exist{tail}"
    plan = next((p for p in (os.path.join(b, change, plan_file) for b in bases) if os.path.isfile(p)), "")
    if not plan:
        return change, "", f"the active change \"{change}\" has no {plan_file}"
    return change, plan, ""


# ---------- the gate rule (one copy: gate-plan.py at edit time, scripts/precommit-gate.py at commit time) ----------

def plan_approved(bases, cfg, cwd):
    """The plan gate's rule, (ok, detail). `bases`: the worktree of the edited (or committed) file first, then the main
    one. `.epe/active` is per worktree (it is git-ignored); the first one found wins, and its plan is looked for in the
    same order (the change folder lives on the branch checked out in that worktree). The ledger is the repo's, shared
    by every worktree. It holds when the pointer is valid, the plan says `Status: APPROVED` AND the ledger has a `plan`
    record for the plan's current normalized hash or a fresh delegation. Moved here from gate-plan.py (C-35,
    2026-12-21) so the pre-commit hook judges a commit by exactly the same rule instead of a second copy that drifts."""
    plan_file = cfg.get("plan_file") or "plan.md"
    change, plan, problem = resolve_plan(bases, cfg)
    if problem:
        return False, problem
    try:
        with open(plan, encoding="utf-8") as f:
            text = f.read()
    except (OSError, UnicodeDecodeError):
        return False, f"{change}/{plan_file} cannot be read"
    if not re.search(r"^Status:\s*APPROVED", text, re.M):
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


# ---------- the mock gate (C-36): in a project with `harness.json → mock`, the screens are approved before anything else ----------
# Why (2026-12-30): an agent followed epe-2-plan, produced a loose HTML and was ready to program the backend; the plan
# gate cannot tell the mock from the product, and in the autonomous profile it only warns. This one blocks in both.
SCREENS = re.compile(r"^Screens:[ \t]*(.*)$", re.M)


def screens_line(text):
    """The plan's declaration: a REVISION.json path, or `none — <reason>`; "" for no line, a placeholder or a bare
    `none`. The templates' trailing comment and backticks around the path are not part of it."""
    for found in SCREENS.finditer(text):
        value = re.sub(r"<!--.*?(-->|$)", "", found.group(1)).replace("`", "").strip()
        reason = re.match(r"none(?!\w)[\s—–:,;.(\-]+(.*)$", value)
        if reason and not reason.group(1).startswith("<") and re.search(r"[^\W_]", reason.group(1)):
            return value
        if value.endswith(".json") and not value.startswith(("<", "none")):
            return value
    return ""


def mock_paths(cfg):
    """`harness.json → mock.paths`: screens and simulated data. [] (no key) turns the whole gate off."""
    m = cfg.get("mock")
    paths = m.get("paths") if isinstance(m, dict) else None
    return [p for p in paths if isinstance(p, str) and p] if isinstance(paths, list) else []


def review(bases, rel):
    """(slug, codigo) of the REVISION.json at `rel` in the first base that has a readable one; ("", []) otherwise."""
    for base in bases:
        try:
            with open(os.path.join(base, rel), encoding="utf-8") as f:
                data = json.load(f)
        except (OSError, ValueError):
            continue
        if isinstance(data, dict):
            codigo = data.get("codigo")
            return str(data.get("slug") or ""), [c for c in codigo if isinstance(c, str)] if isinstance(codigo, list) else []
    return "", []


def file_hashes(base, codigo):
    """{relative path: sha256} of every file under `codigo` (files or folders; dot files left out)."""
    found = []
    for entry in codigo:
        full = os.path.join(base, entry)
        if os.path.isdir(full):
            for folder, _, names in os.walk(full):
                found += [os.path.relpath(os.path.join(folder, n), base) for n in names if not n.startswith(".")]
        elif os.path.isfile(full):
            found.append(entry)
    out = {}
    for rel in sorted(found):
        try:
            with open(os.path.join(base, rel), "rb") as f:
                out[rel.replace(os.sep, "/")] = hashlib.sha256(f.read()).hexdigest()
        except OSError:
            continue
    return out


def same_change(recorded, change):
    """The record's change and `change` are the same folder, also after archiving (C-03-z, 2026-12-01-add-w)."""
    a, b = os.path.basename(str(recorded or "").rstrip("/")), os.path.basename(change.rstrip("/"))
    return bool(a) and (b == a or (bool(re.search(r"(^|/)_?archive/", change)) and b.endswith("-" + a)))


def mock_gate(rel, bases, cfg, cwd):
    """(verdict, why) for a `code` path. "pass": no opinion, the plan gate rules. "allow": mock phase, a screen may be
    edited with no approved plan. "block": refused in both profiles; `why` names what is missing."""
    paths = mock_paths(cfg)
    if not paths and cfg.get("mock") is None:
        return "pass", ""
    from _config import matches  # late: _config is not a dependency of the ledger itself
    bases = list(dict.fromkeys(b for b in bases if b))
    change, _ = read_active(bases)
    if not change or pointer_problem(change, cfg) or not any(os.path.isdir(os.path.join(b, change)) for b in bases):
        return "pass", ""  # no change in progress (a typo, a fix): today's rules
    archived = any(change.startswith(a + "/") for a in archive_roots(cfg))
    if not paths:
        return "block", ("harness.json → mock is not {\"paths\": [\"frontend/\"]}, so the screens cannot be told apart. "
                         "Fix it, or remove the key to turn the mock gate off")
    records = read_ledger(cwd)
    if archived and any(r.get("kind") == "mock" and same_change(r.get("change"), change) for r in records):
        return "pass", ""
    if any(r.get("kind") == "mock-waiver" and same_change(r.get("change"), change) for r in records):
        return "pass", ""
    delegation = fresh_delegation(records)
    if (delegation and delegation.get("sin_mock") and not archived and not same_change(delegation.get("done"), change)) and not any(r.get("from") == delegation.get("ts") for r in records):
        # «sin mock» in the request belongs to the first change it reaches, and stays with it
        append(cwd, {"kind": "mock-waiver", "ts": stamp(), "change": change, "from": delegation.get("ts")})
        return "pass", ""
    plan_file = cfg.get("plan_file") or "plan.md"
    _, plan, _ = resolve_plan(bases, cfg)
    try:
        with open(plan, encoding="utf-8") as f:
            screens = screens_line(f.read())
    except (OSError, UnicodeDecodeError):
        screens = ""
    if archived and (not screens or screens.startswith("none")):
        return "pass", ""  # closed with no mock to approve: follow-up fixes use the plan gate only
    if not screens:
        return "block", (f"{change}/{plan_file} has no valid line `Screens:`. Declare `Screens: <path to the REVISION.json>` "
                         "(build that mock inside the app first, docs/mock-in-app.md) or `Screens: none — <reason>`")
    on_screen = matches(rel, paths)
    if screens.startswith("none"):
        if on_screen:
            return "block", (f"the plan says `Screens: none` and {rel} is a screen (harness.json → mock.paths): declare the "
                             "REVISION.json on that line and have the mock approved")
        return "pass", ""
    slug, _ = review(bases, screens)
    if slug and any(r.get("kind") == "mock" and r.get("slug") == slug and same_change(r.get("change"), change)
                    for r in records):
        return "pass", ""
    if on_screen or rel == screens:
        return "allow", ""
    if not slug:
        return "block", f"{screens} (the plan's `Screens:` line) does not exist or has no slug: build the mock first"
    return "block", (f"the mock «{slug}» is not approved, so nothing but the screens is programmed yet. Show it to the "
                     f"person: they write \"apruebo el mock {slug}\" (or \"sin mock\" to skip it) in their own prompt")


def mock_record(bases, cfg, slug):
    """The record of an approval of mock `slug` for the active change; None when the active plan declares another."""
    change, plan, problem = resolve_plan(bases, cfg)
    if problem:
        return None
    try:
        with open(plan, encoding="utf-8") as f:
            screens = screens_line(f.read())
    except (OSError, UnicodeDecodeError):
        return None
    if not screens or screens.startswith("none"):
        return None
    for base in bases:
        declared, codigo = review([base], screens)
        if declared:
            if declared != slug:
                return None
            return {"kind": "mock", "change": change, "slug": slug, "codigo": codigo, "files": file_hashes(base, codigo)}
    return None


def changed_screens(cwd, top, change):
    """The files of the approved mock of `change` (its folder) that differ from what was approved; [] without a record."""
    records = [r for r in read_ledger(cwd) if r.get("kind") == "mock" and same_change(r.get("change"), change)]
    if not records:
        return []
    was = records[-1].get("files") or {}
    now_ = file_hashes(top, records[-1].get("codigo") or [])
    return sorted(k for k in set(was) | set(now_) if was.get(k) != now_.get(k))
