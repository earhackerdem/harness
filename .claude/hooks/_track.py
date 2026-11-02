"""The project's lane (`harness.json → track: mvp | quality`, C-21): one source of what each lane changes, read by the SessionStart
profile line, `scripts/track.py`, `scripts/tdd-check.py` and `scripts/validation-check.py`. Stdlib only; docs/tracks.md has the why.

A gate relaxes only for a change whose story.md says `**Track:** mvp`, and only while the project is mvp or that change has an open
row in product/debt.md (written at the MVP gate). So every relaxation is in the diff of its own PR, never in one key alone.
"""
import json
import os
import re
import subprocess

LANES = ("mvp", "quality")
GATES = (  # (gate, in mvp, in quality): `make track` prints the lane's column, docs/tracks.md and the track skill copy it
    ("plan approved before code (gate-plan)", "on", "on"),
    ("red before green (make tdd-check)", "deferred → product/debt.md", "on"),
    ("validation's six break categories (make validation-check)",
     "deferred → product/debt.md (the happy case and the agent's result stay required)", "required"),
    ("tester/implementer barrier (guard-tests)", "unused: plans run single", "on: harness.json → tests"),
    ("branch flow dev → staging → main (branch_flow, C-20)", "off: one PR to the default branch", "expected"),
    ("NFR budget (product/technical-brief.md)", "recorded", "proven: each exploration cites it"),
    ("review and a human merge", "on", "on"),
)
STAMP = re.compile(r"^\s*\*\*Track:\*\*\s*([A-Za-z]+)", re.M)
DATE = re.compile(r"^\d{4}-\d{2}-\d{2}$")


def top(path):
    """The worktree that holds `path` (its own harness.json and product/, the ones its branch commits), not the main
    checkout's: a lane switch made on a branch lives on that branch until it merges. `path` itself without git."""
    folder = path if os.path.isdir(path) else os.path.dirname(path) or "."
    try:
        out = subprocess.run(["git", "rev-parse", "--show-toplevel"], cwd=folder, capture_output=True, text=True,
                             timeout=5).stdout.strip()
        if out:
            return out
    except Exception:
        pass
    return folder


def raw_config(root):
    """harness.json as a dict; {} when missing; raises ValueError when it is not a JSON object."""
    path = os.path.join(root, "harness.json")
    if not os.path.isfile(path):
        return {}
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    if not isinstance(data, dict):
        raise ValueError("harness.json is not a JSON object")
    return data


def problem(raw):
    """'' when `track` is absent or valid; otherwise what is wrong with it."""
    if "track" not in raw or raw["track"] is None:
        return ""
    v = raw["track"]
    if isinstance(v, str) and v.strip().lower() in LANES:
        return ""
    return "harness.json → track: «%s» is not a lane (mvp | quality); remove the key for no lane" % (v,)


def lane_of(raw):
    v = raw.get("track")
    return v.strip().lower() if isinstance(v, str) and v.strip().lower() in LANES else None


def lane(root):
    try:
        return lane_of(raw_config(root))
    except Exception:
        return None


def stamp(folder):
    """The `**Track:**` of a change's story.md, lower case, or None."""
    try:
        with open(os.path.join(folder, "story.md"), encoding="utf-8-sig") as f:
            m = STAMP.search(f.read())
    except OSError:
        return None
    return m.group(1).lower() if m else None


def cells(line):
    """The cells of a markdown table row, with `\\|` unescaped; [] for a line that is not a row."""
    s = line.strip()
    if not s.startswith("|"):
        return []
    parts = re.split(r"(?<!\\)\|", s)[1:]
    if s.endswith("|") and parts and not parts[-1].strip():
        parts = parts[:-1]
    return [p.strip().replace("\\|", "|") for p in parts]


def ledger(root):
    """Rows of product/track.md: [{date, from, to, by, at, note}], oldest first."""
    rows = []
    try:
        with open(os.path.join(root, "product", "track.md"), encoding="utf-8") as f:
            for line in f:
                c = cells(line)
                if len(c) >= 3 and DATE.match(c[0]):
                    c += [""] * (6 - len(c))
                    rows.append(dict(zip(("date", "from", "to", "by", "at", "note"), c[:6])))
    except OSError:
        pass
    return rows


def debt(root):
    """{change folder name: status} from product/debt.md (`open` or `paid by <change>`)."""
    out = {}
    try:
        with open(os.path.join(root, "product", "debt.md"), encoding="utf-8") as f:
            for line in f:
                c = cells(line)
                if len(c) >= 4 and c[0] and not set(c[0]) <= set("-: ") and c[0].lower() != "change":
                    out[os.path.basename(c[0].strip("`").rstrip("/"))] = c[-1].strip().lower()
    except OSError:
        pass
    return out


def relaxed(root, folder):
    """(True, why) when the test gates are deferred for this change; (False, hint or '') otherwise."""
    s = stamp(folder)
    current = lane(root)
    if s != "mvp":
        if current == "mvp" and s is None:
            return False, ("this project is in the mvp lane but %s/story.md has no **Track:** mvp line: the test gates apply in "
                           "full. To defer them on purpose, add «**Track:** mvp — …» under its Triage: line (make epe-new does)"
                           % os.path.basename(os.path.normpath(folder)))
        return False, ""
    if current == "mvp":
        return True, "track mvp: its story says **Track:** mvp"
    status = debt(root).get(os.path.basename(os.path.normpath(folder)), "")
    if status == "open":
        return True, "MVP debt: its row in product/debt.md is open"
    return False, ("its story says **Track:** mvp but the project is %s and product/debt.md has no open row for it: the test "
                   "gates apply in full" % (current or "in no lane"))


def banner(root):
    """The SessionStart line for the lane; '' with no lane."""
    try:
        raw = raw_config(root)
    except Exception:
        return "⚠️ harness.json is not valid JSON: the lane (track) cannot be read."
    bad = problem(raw)
    if bad:
        return "⚠️ " + bad
    current = lane_of(raw)
    rows = ledger(root)
    recorded = rows[-1]["to"] if rows else None
    out = []
    if current == "mvp":
        out.append("🛤️ Track mvp (harness.json → track): red before green and validation's break categories are deferred, on "
                   "purpose, for changes whose story says `**Track:** mvp`; the plan gate, the happy cases, the review and a "
                   "human merge stay. Passing to quality is the MVP gate: a person runs `make track TO=quality "
                   "APPROVED_BY=\"<name>\"`, never an agent on its own.")
    elif current == "quality":
        n = sum(1 for v in debt(root).values() if v == "open")
        out.append("🛤️ Track quality (harness.json → track): nothing relaxed — red before green, the six break categories, "
                   "branch_flow and the NFR budget." + (" %d MVP debt row(s) open in product/debt.md." % n if n else ""))
    if current and recorded and recorded != current:
        out.append("⚠️ harness.json → track is %s but product/track.md's last switch is %s: a lane switch goes through "
                   "`make track TO=…` (`make track-check`)." % (current, recorded))
    return "\n".join(out)
