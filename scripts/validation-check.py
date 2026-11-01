#!/usr/bin/env python3
"""The agent runs validation.md before the human gets it: a gate that only reads files (and git, when there is one).

Reads <change>/validation.md (default: the folder in .epe/active) and checks:
- `## Setup`: the commands that start the system (a fenced block, or `Commands: none — <reason>`), `Ready when:` and `Run:`;
- every criterion of story.md (`**AC<n>` or `# AC<n>`) has its `### AC<n>` section with a cases table
  `Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence`, ids `AC<n>.<m>`, one `happy` case,
  and each of the six categories (boundary, invalid, zero-many, interruption, permission, dependency) either a case or a
  `Not applicable: <category> — <reason>` (`all — <reason>` excuses the six);
- with --stage ready (default), also: each case `PASS` | `FIXED <ref>` | `ESCALATED <ref>`, `PASS`/`FIXED` with evidence whose
  paths exist, and an `Expected` equal to the one first committed for that case unless it says `(revised: <reason>)`.
What it cannot check: that the agent really ran the case. It proves a result and its artifact exist, and that the expectation
predates the result. docs/validation.md has the method.
Exit 0 ready · 1 problems · 2 no change folder or no validation.md. Usage:
  python3 scripts/validation-check.py [--stage cases|ready] [CHANGE_DIR]
"""
import argparse
import os
import re
import subprocess
import sys

CATEGORIES = ("boundary", "invalid", "zero-many", "interruption", "permission", "dependency")
ALIASES = {"concurrency": "interruption"}
COLUMNS = ("case", "technique", "attempt", "expected", "agent", "evidence")
SEP = r"(?:—|–|--|-|:)"
NA = re.compile(r"^\s*[-*]?\s*\**not applicable:?\**\s*(.*)$", re.I)
NA_ITEM = re.compile(r"^\s*([a-z][a-z-]*)\s*(?:" + SEP + r"\s*(.*))?$")
REVISED = re.compile(r"\(revised:\s*([^)]*)\)", re.I)
STORY_AC = re.compile(r"^\s*(?:\*\*|#{1,6}\s+)AC(\d+)\b", re.M)
HEADING = re.compile(r"^(#{1,6})\s+(.*)$")


def clean(cell):
    return cell.strip().strip("*").strip()


def placeholder(cell):
    return bool(re.match(r"^<[^>]*>$", cell.strip()))


def key(text):
    m = re.match(r"[a-z][a-z-]*", text.strip().strip("`*").strip().lower())
    k = m.group(0).rstrip("-") if m else ""
    return ALIASES.get(k, k)


def split_row(line):
    cells = re.split(r"(?<!\\)\|", line.strip())
    return [c.strip() for c in cells[1:-1]] if line.strip().endswith("|") else [c.strip() for c in cells[1:]]


def sections(lines):
    """[(level, title, start, end)] for every heading; end is the next heading of the same or a higher level."""
    heads = [(i, len(m.group(1)), m.group(2).strip()) for i, m in ((i, HEADING.match(l)) for i, l in enumerate(lines)) if m]
    out = []
    for n, (i, level, title) in enumerate(heads):
        end = next((j for j, lv, _ in heads[n + 1:] if lv <= level), len(lines))
        out.append((level, title, i + 1, end))
    return out


def unfenced(lines):
    """The same lines with the inside of ``` fences blanked, so a command never reads as a `Run:` line or a heading."""
    out, inside = [], False
    for l in lines:
        if l.strip().startswith("```"):
            inside = not inside
            out.append("")
        else:
            out.append("" if inside else l)
    return out


def parse(text):
    """{'setup': (lines) or None, 'acs': {n: {'cases': [...], 'na': {...}, 'bad_na': [...], 'tables': bool, 'header': bool}}}"""
    raw = text.splitlines()
    lines = unfenced(raw)
    doc = {"setup": None, "acs": {}, "order": []}
    for level, title, start, end in sections(lines):
        if level == 2 and re.match(r"setup\b", title, re.I):
            doc["setup"] = (raw[start:end], lines[start:end])
        m = re.match(r"AC(\d+)\b", title)
        if not m or level < 2:
            continue
        n = int(m.group(1))
        ac = doc["acs"].setdefault(n, {"cases": [], "na": {}, "bad_na": [], "header_problem": None})
        doc["order"].append(n)
        body = lines[start:end]
        i = 0
        while i < len(body):
            line = body[i]
            if line.strip().startswith("|") and i + 1 < len(body) and re.match(r"^\s*\|[\s:|-]+\|?\s*$", body[i + 1]):
                header = [c.lower() for c in split_row(line)]
                cols = {}
                for want in COLUMNS:
                    hit = [x for x, h in enumerate(header) if h.startswith(want)]
                    if hit:
                        cols[want] = hit[0]
                i += 2
                rows = []
                while i < len(body) and body[i].strip().startswith("|"):
                    rows.append(split_row(body[i]))
                    i += 1
                if "case" not in cols:
                    continue  # some other table
                missing = [c for c in COLUMNS if c not in cols]
                if missing:
                    ac["header_problem"] = missing
                    continue
                for r in rows:
                    get = lambda c: r[cols[c]] if cols[c] < len(r) else ""
                    ac["cases"].append({k: get(k) for k in COLUMNS})
                continue
            m = NA.match(line)
            if m:
                text_na = m.group(1)
                j = i + 1
                while j < len(body) and body[j].strip() and not re.match(r"^\s*(\||#|[-*]\s|\d+\.\s)", body[j]) \
                        and not NA.match(body[j]):
                    text_na += " " + body[j].strip()
                    j += 1
                items = []  # a «;» starts a new item only before «<word> —» (or a lone word); otherwise the reason goes on
                for seg in [x for x in text_na.replace("`", "").replace("*", "").split(";") if x.strip()]:
                    im = NA_ITEM.match(seg)
                    if im or not items:
                        items.append([im.group(1).lower() if im else seg.strip(), (im.group(2) or "") if im else ""])
                    else:
                        items[-1][1] += ";" + seg
                for cat, reason in items:
                    cat = ALIASES.get(cat, cat)
                    reason = reason.strip().rstrip(".")
                    if cat != "all" and cat not in CATEGORIES:
                        ac["bad_na"].append("unknown category «%s» in «Not applicable» (use %s, or all)" % (cat, ", ".join(CATEGORIES)))
                    elif not reason:
                        ac["bad_na"].append("%s — «Not applicable» without a reason: say why it does not apply" % cat)
                    else:
                        ac["na"][cat] = reason
                i = j
                continue
            i += 1
    return doc


def result_of(cell):
    c = clean(cell).replace("`", "").strip()
    if not c or c in ("-", "—") or c.lower().startswith("pending"):
        return "pending", ""
    word, _, rest = c.partition(" ")
    return word.upper(), rest.strip()


def evidence_paths(cell):
    links = re.findall(r"\]\(([^)\s]+)\)", cell)
    rest = re.sub(r"!?\[[^\]]*\]\([^)]*\)", " ", cell)
    tokens = [t.strip("`*()<>") for t in re.split(r"[\s,;·]+", rest)]
    paths = links + [t for t in tokens if t and not re.match(r"^[a-z]+://", t)
                     and ("/" in t or re.search(r"\.[A-Za-z][A-Za-z0-9]{0,4}(#.*)?$", t))]
    return [p.split("#", 1)[0] for p in paths if not re.match(r"^[a-z]+://", p) and p.split("#", 1)[0]]


def git(cwd, *args):
    try:
        r = subprocess.run(["git", "-c", "core.quotepath=off", *args], cwd=cwd, capture_output=True, text=True)
    except OSError:
        return 127, ""
    return r.returncode, r.stdout


def first_committed(path):
    """{case id: (expected, result)} as each case first appeared in git, or a string saying why it cannot be known."""
    folder = os.path.dirname(os.path.abspath(path))
    code, top = git(folder, "rev-parse", "--show-toplevel")
    if code != 0:
        return "not in a git repository: the check that Expected did not change after it was committed is skipped"
    top = top.strip()
    rel = os.path.relpath(os.path.realpath(path), os.path.realpath(top))
    if git(top, "ls-files", "--error-unmatch", "--", rel)[0] != 0:
        return "validation.md is not tracked by git yet: the check that Expected did not change after it was committed is skipped"
    code, out = git(top, "log", "--follow", "--format=%x00%H", "--name-only", "--", rel)
    commits = []
    for chunk in out.split("\x00")[1:]:
        parts = [p for p in chunk.splitlines() if p.strip()]
        if len(parts) >= 2:
            commits.append((parts[0].strip(), parts[1].strip()))
    seen = {}
    for sha, name in reversed(commits):
        code, text = git(top, "show", "%s:%s" % (sha, name))
        if code != 0:
            continue
        for ac in parse(text)["acs"].values():
            for c in ac["cases"]:
                cid = clean(c["case"])
                if cid and cid not in seen:
                    seen[cid] = (c["expected"], result_of(c["agent"])[0])
    return seen


def norm(text):
    return re.sub(r"\s+", " ", REVISED.sub("", text)).strip()


def check(folder, stage):
    problems, notes, warnings = [], [], []
    path = os.path.join(folder, "validation.md")
    with open(path, encoding="utf-8-sig") as f:
        doc = parse(f.read())

    if doc["setup"] is None:
        problems.append("## Setup: missing. Write the commands that start the system, a «Ready when:» line and a «Run:» line")
    else:
        raw, plain = doc["setup"]
        fenced, inside = [], False
        for l in raw:
            if l.strip().startswith("```"):
                inside = not inside
            elif inside and l.strip() and not l.strip().startswith("#"):
                fenced.append(l.strip())
        none = [re.match(r"^\s*[-*]?\s*\**commands:?\**\s*none\s*" + SEP + r"?\s*(.*)$", l, re.I) for l in plain]
        none = [m for m in none if m]
        if not fenced and not any(m.group(1).strip() for m in none):
            problems.append("## Setup: no commands. Put them in a ``` block, or write «Commands: none — <reason>»")
        for label, rx in (("Ready when:", r"ready when:"), ("Run:", r"run:")):
            vals = [m.group(1).strip() for m in (re.match(r"^\s*[-*]?\s*\**" + rx + r"\**\s*(.*)$", l, re.I) for l in plain) if m]
            if not vals or not vals[0] or placeholder(vals[0]):
                what = "the URL or output that says the system is up" if label == "Ready when:" else "the command that runs the agent's cases"
                problems.append("## Setup: no «%s» line (%s)" % (label, what))
        if any(placeholder(c) for c in fenced):
            problems.append("## Setup: a command is still a <placeholder>")

    story = os.path.join(folder, "story.md")
    if os.path.isfile(story):
        with open(story, encoding="utf-8-sig") as f:
            wanted = sorted({int(n) for n in STORY_AC.findall(f.read())})
        for n in wanted:
            if n not in doc["acs"]:
                problems.append("AC%d: no section in validation.md (### AC%d — …) with its cases" % (n, n))
    else:
        notes.append("no story.md: the criteria are taken from validation.md itself (OpenSpec keeps them in specs/)")
    if not doc["acs"]:
        problems.append("no criterion sections (### AC<n> — …) in validation.md")

    seen_ids, cases, nothing_else = {}, 0, []
    for n in sorted(doc["acs"]):
        ac = doc["acs"][n]
        if ac["header_problem"]:
            problems.append("AC%d: the cases table lacks the column(s) %s (Case | Technique | Attempt | Expected (from the "
                            "criterion) | Agent result | Evidence)" % (n, ", ".join(ac["header_problem"])))
        if not ac["cases"] and not ac["header_problem"]:
            problems.append("AC%d: no cases table (Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence)" % n)
        for p in ac["bad_na"]:
            problems.append("AC%d: %s" % (n, p))
        covered = set()
        for c in ac["cases"]:
            cid = clean(c["case"])
            cases += 1
            if not re.match(r"^AC\d+\.\d+$", cid):
                problems.append("AC%d: case id «%s» is not AC%d.<m>" % (n, cid, n))
            elif not cid.startswith("AC%d." % n):
                problems.append("%s is in the AC%d section: number it AC%d.<m>, or move it to its criterion" % (cid, n, n))
            if cid in seen_ids:
                problems.append("%s: the same case id twice" % cid)
            seen_ids[cid] = c
            covered.add(key(c["technique"]))
            if not clean(c["technique"]):
                problems.append("%s: no technique (happy, %s, or another named one)" % (cid, ", ".join(CATEGORIES)))
            for col, label in (("attempt", "Attempt"), ("expected", "Expected")):
                if not clean(c[col]):
                    problems.append("%s: no %s%s" % (cid, label, " (write it from the criterion, before running it)" if col == "expected" else ""))
                elif placeholder(c[col]):
                    problems.append("%s: %s is still a <placeholder>" % (cid, label))
        if ac["cases"] and "happy" not in covered:
            problems.append("AC%d: no happy case (Technique «happy»: the criterion's own data, as the human will try it)" % n)
        excused = set(CATEGORIES) if "all" in ac["na"] else set(ac["na"])
        if "all" in ac["na"]:
            nothing_else.append("AC%d" % n)
        for cat in CATEGORIES:
            if cat not in covered and cat not in excused:
                problems.append("AC%d: %s — no case and no «Not applicable: %s — <reason>»" % (n, cat, cat))

    if stage == "ready":
        for cid, c in seen_ids.items():
            res, ref = result_of(c["agent"])
            if res == "pending":
                problems.append("%s: no agent result (pending): run it, then PASS, FIXED <commit> or ESCALATED <where>" % cid)
                continue
            if res == "FAIL":
                problems.append("%s: FAIL: fix it red → green and write FIXED <commit>, or escalate it (ESCALATED <where>)" % cid)
                continue
            if res not in ("PASS", "FIXED", "ESCALATED"):
                problems.append("%s: unknown result «%s» (PASS, FIXED <commit>, ESCALATED <where>, FAIL, pending)" % (cid, res))
                continue
            if res in ("FIXED", "ESCALATED") and not ref:
                problems.append("%s: %s without a reference (%s)" % (cid, res, "the fix's commit" if res == "FIXED" else "where it was escalated"))
            if res in ("PASS", "FIXED"):
                if not clean(c["evidence"]):
                    problems.append("%s: %s with no evidence: the screenshot, output or script the agent left" % (cid, res))
                for p in evidence_paths(c["evidence"]):
                    if not any(os.path.exists(os.path.join(base, p)) for base in (folder, os.getcwd())) and not os.path.isabs(p):
                        problems.append("%s: its evidence %s does not exist (next to the change or from here)" % (cid, p))
                    elif os.path.isabs(p) and not os.path.exists(p):
                        problems.append("%s: its evidence %s does not exist" % (cid, p))
            for m in REVISED.finditer(c["expected"]):
                if not m.group(1).strip():
                    problems.append("%s: «(revised: )» without a reason" % cid)
        first = first_committed(path)
        if isinstance(first, str):
            notes.append(first)
        else:
            late = []
            for cid, c in seen_ids.items():
                if cid not in first:
                    continue
                was, res0 = first[cid]
                if norm(was) != norm(c["expected"]) and not REVISED.search(c["expected"]):
                    problems.append("%s: Expected changed after it was committed («%s» → «%s»): the expectation comes from the "
                                    "criterion, not from what was observed; restore it, or say «(revised: <reason>)»"
                                    % (cid, norm(was), norm(c["expected"])))
                if res0 != "pending":
                    late.append(cid)
            if late:
                warnings.append("first committed with its result already (the expectation is not anchored before the run): "
                                + ", ".join(sorted(late)))
    return problems, notes, warnings, cases, len(doc["acs"]), nothing_else


def main():
    ap = argparse.ArgumentParser(description="Is validation.md ready for the human? (the agent ran it first)")
    ap.add_argument("change", nargs="?", help="change folder (default: .epe/active)")
    ap.add_argument("--stage", choices=("cases", "ready"), default="ready",
                    help="cases: written from the story, before the code · ready (default): every case run")
    a = ap.parse_args()
    folder = a.change
    if not folder:
        if not os.path.isfile(".epe/active"):
            print("no change given and no .epe/active: make validation-check CHANGE=<change folder>")
            return 2
        folder = open(".epe/active", encoding="utf-8").read().strip()
    if not os.path.isdir(folder):
        print("no change folder: %s" % folder)
        return 2
    if not os.path.isfile(os.path.join(folder, "validation.md")):
        print("no validation.md in %s (template: .agents/skills/epe-0-new/templates/development/validation.md)" % folder)
        return 2
    problems, notes, warnings, cases, acs, nothing_else = check(folder, a.stage)
    for p in problems:
        print("✗ " + p)
    for w in warnings:
        print("⚠ " + w)
    for n in notes:
        print("· " + n)
    if problems:
        print("validation.md: NOT ready — %d problem(s)%s" % (len(problems), "" if a.stage == "ready" else " in the cases"))
        return 1
    tail = " (%s: nothing to execute beyond the happy case)" % ", ".join(nothing_else) if nothing_else else ""
    if a.stage == "cases":
        print("validation.md: cases written — %d cases over %d criteria%s; run them before the hand-over" % (cases, acs, tail))
    else:
        print("validation.md: ready for the human — %d cases over %d criteria, every one run by the agent%s" % (cases, acs, tail))
    return 0


if __name__ == "__main__":
    sys.exit(main())
