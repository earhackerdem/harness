#!/usr/bin/env bash
# make doctor — checks that the harness is consistent: tools, harness.json, skill symlinks, hooks, memory, profile.
# Changes nothing. Exits 1 on ❌.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; cd "$ROOT"
G='\033[0;32m'; Y='\033[1;33m'; R='\033[0;31m'; N='\033[0m'; fails=0
ok(){ echo -e "  ${G}✅${N} $1"; }; warn(){ echo -e "  ${Y}⚠️ ${N} $1"; }; bad(){ echo -e "  ${R}❌${N} $1"; fails=$((fails+1)); }

echo "== Tools"
for t in git python3 make; do command -v "$t" >/dev/null && ok "$t" || bad "$t is not in PATH"; done
command -v gh >/dev/null && ok "gh (PRs, check-prs)" || warn "no gh: check-prs and PR comments are skipped"
pv=$(python3 -c 'import sys; print("%d.%d" % sys.version_info[:2])'); ok "python $pv (hooks need ≥ 3.8)"

echo "== harness.json"
if [ -f harness.json ]; then
  python3 - <<'PY' || fails=$((fails+1))
import json, sys
d = json.load(open("harness.json"))
flavor = d.get("flavor"); code = d.get("code") or []
print(f"  ✅ name={d.get('name')!r} flavor={flavor!r} owner={d.get('owner')!r}")
if flavor not in ("development", "content", "mixed"):
    print("  ❌ flavor must be development | content | mixed"); sys.exit(1)
if not code:
    print("  ⚠️  code=[]: the plan gate watches no path (edit harness.json → code)")
else:
    print(f"  ✅ code={code} requires an approved plan")
ver = d.get("harness_version") or "?"
import os
man = os.path.isfile(".agents/harness-manifest.json")
tpl = open("VERSION").read().strip() if os.path.isfile("VERSION") else ""
if tpl:
    print(f"  ✅ harness template VERSION {tpl}" + ("" if ver in (tpl, "?") else f"  ⚠️ harness.json says {ver}"))
else:
    print(f"  ✅ harness_version={ver} · manifest {'present' if man else 'MISSING (make harness-update cannot run; see docs/updating.md)'}")
engine = d.get("engine") or "epe"
if engine == "openspec":
    okc = os.path.isfile("openspec/config.yaml") and "harness-epe" in open("openspec/config.yaml").read()
    print(f"  {'✅' if okc else '❌'} engine=openspec · schema harness-epe {'present' if okc else 'MISSING (make engine-openspec)'} · plan_file={d.get('plan_file')}")
    if not okc: sys.exit(1)
else:
    print(f"  ✅ engine={engine} (changes in {d.get('changes_dir') or 'changes'}/)")
tests = d.get("tests") or []
print(f"  ✅ tests={tests}: tester/implementer barrier on" if tests else "  ·  tests=[]: tester/implementer barrier off (development projects fill it)")
# blocked_commands: a string is a regex, an object has "pattern" (C-35). The guard skips an entry that does not
# compile, so a typo would switch the project's rule off in silence: doctor fails naming it.
import re
badrx = 0
for entry in d.get("blocked_commands") or []:
    rx = entry if isinstance(entry, str) else (entry.get("pattern") if isinstance(entry, dict) else None)
    if not isinstance(rx, str):
        print(f"  ❌ blocked_commands entry is neither a regex string nor {{pattern, reason}}: {entry!r}"); badrx += 1
        continue
    try:
        re.compile(rx)
    except re.error as e:
        print(f"  ❌ blocked_commands entry does not compile, so the guard ignores it: {rx!r} ({e})"); badrx += 1
if badrx:
    sys.exit(1)
PY
else bad "harness.json is missing"; fi

echo "== Skills"
n=0; broken=0
for d in .agents/skills/*/; do [ -f "$d/SKILL.md" ] || continue; s=$(basename "$d"); n=$((n+1))
  [ -L ".claude/skills/$s" ] && [ -f ".claude/skills/$s/SKILL.md" ] || broken=$((broken+1))
done
[ "$broken" = 0 ] && ok "$n skills in .agents/skills/, all linked in .claude/skills/" || bad "$broken skill(s) without symlink in .claude/skills/ (make skills-link)"

echo "== Hooks"
for h in .claude/hooks/*.py; do python3 -m py_compile "$h" 2>/dev/null || bad "$h does not compile"; done
reg=$(grep -o 'hooks/[a-z_-]*\.py' .claude/settings.json | sort -u | wc -l | tr -d ' '); ok "$reg hooks registered in .claude/settings.json"
for h in .claude/hooks/[a-z]*.py; do b=$(basename "$h"); [ "$b" = antigravity.py ] && continue; grep -q "$b" .claude/settings.json || warn "$b exists but is not registered in settings.json"; done

[ -f "$(git rev-parse --git-path hooks/commit-msg 2>/dev/null)" ] && ok "commit-msg hook installed (provenance trailers)" || warn "no commit-msg hook: commits carry no provenance trailers (make install-hooks)"
# pre-commit (C-35, 2026-12-21): the plan gate at commit time is what catches code the shell wrote (gate-plan only sees
# Edit/Write, and Cursor has no pre-edit hook at all). install-hooks never overwrites a foreign pre-commit, so say so.
pc="$(git rev-parse --git-path hooks/pre-commit 2>/dev/null)"
if [ -z "$pc" ]; then :
elif [ -f "$pc" ] && grep -qF "Installed by 'make install-hooks'" "$pc"; then
  [ -x "$pc" ] && ok "pre-commit hook installed (plan gate at commit time)" || warn "the pre-commit hook is not executable, so git skips it: the plan gate at commit time is off (make install-hooks)"
elif [ -f "$pc" ] && grep -qF "precommit-gate.py" "$pc"; then
  ok "a pre-commit hook not installed by make install-hooks calls scripts/precommit-gate.py (plan gate at commit time)"
elif [ -f "$pc" ]; then
  warn "a pre-commit hook not installed by make install-hooks ($pc): the plan gate at commit time is off unless it calls 'python3 scripts/precommit-gate.py' (exit 1 refuses the commit)"
else
  warn "no pre-commit hook: the plan gate at commit time is off, so code written through the shell is caught only in CI (make install-hooks)"
fi

# IDE guards (C-35, AC24): which hooks each configured IDE really runs. The files differ (Cursor has no pre-edit event,
# VS Code reads its own list), so an agent cannot assume Claude Code's set holds everywhere.
echo "== IDE guards"
python3 - <<'PY'
import json, os, re
FILES = ((".claude/settings.json", "Claude Code"), (".github/hooks/guardrails.json", "VS Code / Copilot"),
         (".cursor/hooks.json", "Cursor"), (".agents/hooks.json", "Antigravity"))

def commands(node):
    if isinstance(node, dict):
        if isinstance(node.get("command"), str):
            yield node["command"]
        for v in node.values():
            yield from commands(v)
    elif isinstance(node, list):
        for v in node:
            yield from commands(v)

def names(cmds):
    out = []
    for c in cmds:
        for n in re.findall(r"hooks/([A-Za-z0-9_-]+)\.py", c):
            if n not in out:
                out.append(n)
    return out

claude_pre = []
found = 0
for path, label in FILES:
    if not os.path.isfile(path):
        continue
    found += 1
    try:
        d = json.load(open(path, encoding="utf-8"))
    except Exception as e:
        print(f"  ⚠️  {label} ({path}) does not parse ({e.__class__.__name__}): its guards are unknown"); continue
    events = d.get("hooks") if isinstance(d.get("hooks"), dict) else d.get("harness") if isinstance(d.get("harness"), dict) else d
    per = [(ev, names(commands(v))) for ev, v in events.items()] if isinstance(events, dict) else []
    per = [(ev, n) for ev, n in per if n]
    if path == ".agents/hooks.json":
        evs = ", ".join(ev for ev, n in per if "antigravity" in n)
        print(f"  ✅ {label} ({path}): the antigravity adapter on {evs or 'no event'}; it runs what .claude/settings.json registers")
        continue
    pre = [n for ev, ns in per if ev in ("PreToolUse", "beforeShellExecution", "beforeReadFile", "beforeMCPExecution") for n in ns]
    if path == ".claude/settings.json":
        claude_pre = pre
    line = " · ".join(f"{ev}: {', '.join(ns)}" for ev, ns in per) or "no hooks"
    gap = [n for n in claude_pre if n not in pre and n != "stamp"] if path != ".claude/settings.json" else []
    note = ""
    if path == ".cursor/hooks.json":
        note = " · no pre-edit gate (gate-plan and guard-tests never run; the pre-commit hook and CI are the net)"
    elif gap:
        note = f" · not run here: {', '.join(gap)}"
    print(f"  ✅ {label} ({path}): {line}{note}")
if not found:
    print("  ·  no IDE hook configuration found")
PY

# Branch protection on the server (C-35, AC14). The local guards can be talked around; a ruleset that requires a PR and
# blocks force pushes and deletion cannot, so without one doctor nags and PRINTS the command (never runs it: GitHub
# settings are the person's call). The gh binary is $HARNESS_GH (default gh); no network call without a GitHub origin.
echo "== Branch protection (server)"
GHB="${HARNESS_GH:-gh}"
url="$(git remote get-url origin 2>/dev/null || true)"
host=""; repo=""
re_remote='^(https?://|ssh://)?([^@/]+@)?([^/:]+)(:[0-9]+)?[:/]+([^/]+)/([^/]+)$'
if [[ "$url" =~ $re_remote ]]; then
  host="${BASH_REMATCH[3]}"; repo="${BASH_REMATCH[5]}/${BASH_REMATCH[6]%.git}"
fi
def="$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||' || true)"
if [ -z "$repo" ]; then
  warn "could not check branch protection: origin is not a GitHub remote${url:+ ($url)}"
elif ! command -v "$GHB" >/dev/null 2>&1; then
  warn "could not check branch protection on $repo: $GHB is not installed (protection is the server's net behind the local guards)"
else
  hostarg=(); [ "$host" != github.com ] && hostarg=(--hostname "$host")
  [ -n "$def" ] || def="$("$GHB" repo view "$repo" --json defaultBranchRef -q .defaultBranchRef.name 2>/dev/null || true)"
  [[ "$def" =~ ^[A-Za-z0-9._/-]+$ ]] || def=main
  pout="$("$GHB" api ${hostarg[@]+"${hostarg[@]}"} "repos/$repo/branches/$def/protection" 2>&1)"; prc=$?
  if [ "$prc" = 0 ]; then
    ok "$repo: $def has branch protection"
  elif printf '%s' "$pout" | grep -qiE '404|not found|not protected'; then
    rout="$("$GHB" api ${hostarg[@]+"${hostarg[@]}"} "repos/$repo/rulesets" 2>&1)"; rrc=$?
    if [ "$rrc" = 0 ] && [ "$(printf '%s' "$rout" | tr -d ' \n\t\r')" = "[]" ]; then
      warn "$repo: $def has no branch protection and the repo has no ruleset, so a push or merge to it is stopped only by local hooks. To add a ruleset (PR required, no force push, no deletion), run yourself:"
      rs='{"name":"protect-default-branch","target":"branch","enforcement":"active","conditions":{"ref_name":{"include":["~DEFAULT_BRANCH"],"exclude":[]}},"rules":[{"type":"pull_request","parameters":{"required_approving_review_count":0,"dismiss_stale_reviews_on_push":false,"require_code_owner_review":false,"require_last_push_approval":false,"required_review_thread_resolution":false}},{"type":"non_fast_forward"},{"type":"deletion"}]}'
      echo "      echo '$rs' | gh api ${hostarg[@]+"${hostarg[@]} "}-X POST repos/$repo/rulesets --input -"
    elif [ "$rrc" = 0 ]; then
      ok "$repo: $def has no classic protection, but the repo has ruleset(s) (Settings → Rules lists them)"
    else
      warn "could not check rulesets on $repo: $(printf '%s' "$rout" | head -n1 | cut -c1-160)"
    fi
  else
    warn "could not check branch protection on $repo ($def): $(printf '%s' "$pout" | head -n1 | cut -c1-160)"
  fi
fi

echo "== Memory"
[ -f memory/README.md ] && ok "memory/README.md" || bad "missing memory/README.md"
for k in decisions inbox closed research meta-improvements journal; do
  if [ -f "memory/$k.md" ]; then warn "memory/$k.md is one file for every entry, so parallel branches conflict on it: make memory-migrate"
  elif [ -d "memory/$k" ]; then ok "memory/$k/ ($(find "memory/$k" -maxdepth 1 -name '*.md' ! -name README.md | wc -l | tr -d ' ') entries)"
  else bad "missing memory/$k/"; fi
done
[ -f CHANGELOG.md ] && [ ! -d changelog.d ] && warn "CHANGELOG.md without changelog.d/: make memory-migrate (fragments + make changelog)"
python3 -c 'import sys; sys.path.insert(0, ".claude/hooks"); import _memory
for w, m in _memory.problems("."):
    "old single file" in m or print(f"  \033[1;33m⚠️ \033[0m {w}: {m}")' 2>/dev/null || true

echo "== Profile"; bash scripts/profile.sh check | sed 's/^/  /'

echo "== Active EPE change"
# A pointer to a folder that is gone (archived, renamed) makes gate-plan refuse every code edit: warn, no exit change (C-35).
if [ -f .epe/active ]; then d=$(cat .epe/active); echo "  active: $d"
  if [ -n "$d" ] && [ ! -d "$d" ]; then warn "$d does not exist (archived or renamed?): gate-plan refuses code edits until .epe/active points at a live change folder or is removed"
  else [ -f "$d/plan.md" ] && grep -m1 -E '^Status:' "$d/plan.md" | sed 's/^/  plan: /' || echo "  (no plan.md)"; fi
else echo "  none (make epe-new SLUG=<slug>)"; fi

echo; [ "$fails" = 0 ] && echo -e "${G}doctor: everything checks out${N}" || { echo -e "${R}doctor: $fails problem(s)${N}"; exit 1; }
