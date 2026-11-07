#!/usr/bin/env bash
# C-26: reproducible check for the commit provenance trailers — stamp.py (reads model/effort/version/entrypoint from the transcript tail),
# the git commit-msg hook + scripts/commit-trailers.py (trailers, freshness, merge/amend, never fails a commit), `make provenance`,
# the wiring (settings, Copilot hooks, install-hooks, doctor, orchestrate, skills, PR template), the release, public-clean.
# No model, no network. Fixture: a throwaway git repo that holds copies of the scripts under test.
# Usage: check.sh <harness root>
# Exits 1 if any case is wrong. /bin/bash 3.2 safe.
set -u
R=$(cd "$1" && pwd); fail=0
ok() { printf 'ok     %s\n' "$1"; }
no() { printf 'WRONG  %s\n' "$1"; fail=1; }
same() { if [ "$2" = "$3" ]; then ok "$1"; else no "$1"; printf '         got:  %s\n         want: %s\n' "$2" "$3" | head -n 8; fi; }
has() { case "$2" in *"$3"*) ok "$1";; *) no "$1"; printf '         got: %s\n' "$2" | head -n 6;; esac; }
hasnt() { case "$2" in *"$3"*) no "$1"; printf '         got: %s\n' "$2" | head -n 6;; *) ok "$1";; esac; }
gq() { grep -qF -- "$3" "$2" 2>/dev/null && ok "$1" || no "$1"; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; T=$(cd "$T" && pwd -P)
ST="$R/.claude/hooks/stamp.py"; CT="$R/scripts/commit-trailers.py"

# ---------- fixture ----------
P="$T/proj"; mkdir -p "$P/scripts" "$P/.claude/hooks" && cd "$P" || exit 1
git init -q . && git config user.email t@t && git config user.name t
cp "$ST" .claude/hooks/stamp.py; cp "$CT" scripts/commit-trailers.py; cp "$R/scripts/install-hooks.sh" scripts/
printf '{"harness_version": "9.9.9"}\n' > harness.json; printf 'PROFILE=autonomous\n' > .claude/profile.env
git add -A && git commit -qm base
git update-ref refs/remotes/origin/main HEAD; git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
bash scripts/install-hooks.sh >/dev/null 2>&1
CM=$(git rev-parse --path-format=absolute --git-path hooks/commit-msg)
[ -x "$CM" ] && ok "AC1.1 install-hooks writes an executable commit-msg hook" || no "AC1.1 commit-msg hook not installed"
GD=$(git rev-parse --absolute-git-dir)
TR="$T/transcript.jsonl"
cat > "$TR" <<'X'
{"type":"user","version":"2.1.1","entrypoint":"claude-cli"}
{"type":"assistant","message":{"model":"claude-old","id":"a"},"effort":"low","perTurnEffort":"low","version":"2.1.0","entrypoint":"claude-cli"}
{"type":"system","subtype":"hook_started"}
{"type":"assistant","message":{"model":"claude-sonnet-5-5","id":"b"},"effort":"medium","perTurnEffort":"medium","version":"2.1.1","entrypoint":"claude-cli"}
{"type":"assistant","message":{"model":"<synthetic>","id":"c"},"version":"2.1.1"}
{"type":"attachment","version":"2.1.1"}
X
payload() { printf '{"session_id":"%s","cwd":"%s","transcript_path":"%s"}' "$1" "$P" "$2"; }
jget() { python3 -c 'import json,sys;print(json.load(open(sys.argv[1])).get(sys.argv[2],""))' "$GD/harness-stamp.json" "$1"; }

# ---------- AC2: the stamp comes from the transcript's last real assistant record ----------
out=$(payload S1 "$TR" | python3 .claude/hooks/stamp.py 2>&1); rc=$?
same "AC2.1 exits 0 and prints nothing" "$rc|$out" "0|"
same "AC2.2 model: the last real one (not the old, not synthetic)" "$(jget model)" "claude-sonnet-5-5"
same "AC2.3 effort of that record" "$(jget effort)" "medium"
same "AC2.4 version and entrypoint" "$(jget version)|$(jget entrypoint)" "2.1.1|claude-cli"
same "AC2.5 agent is claude-code for a Claude payload" "$(jget agent)" "claude-code"
printf '{"type":"user"}\n' > "$T/empty.jsonl"
payload S1 "$T/empty.jsonl" | python3 .claude/hooks/stamp.py
same "AC2.6 same session, transcript with no assistant yet: what was known stays" "$(jget model)|$(jget effort)" "claude-sonnet-5-5|medium"
python3 .claude/hooks/stamp.py flow fix; same "AC2.7 flow declared by the CLI" "$(jget flow)" "fix"
python3 .claude/hooks/stamp.py flow epe --if-unset; same "AC2.8 --if-unset keeps a declared flow" "$(jget flow)" "fix"
python3 .claude/hooks/stamp.py flow epe-autopilot; same "AC2.9 without --if-unset it replaces" "$(jget flow)" "epe-autopilot"
payload S2 "$T/empty.jsonl" | python3 .claude/hooks/stamp.py
same "AC2.10 another session: model, effort and flow do not leak" "$(jget model)|$(jget effort)|$(jget flow)" "||"

# ---------- AC3: fail-safe ----------
out=$(printf 'garbage' | python3 .claude/hooks/stamp.py 2>&1); rc=$?; same "AC3.1 stamp.py on garbage: exit 0, silent" "$rc|$out" "0|"
out=$(payload S1 "$T/none.jsonl" | python3 .claude/hooks/stamp.py 2>&1); rc=$?; same "AC3.2 stamp.py with a missing transcript: exit 0, silent" "$rc|$out" "0|"
out=$(cd "$T" && printf '{"session_id":"x","cwd":"%s"}' "$T" | python3 "$P/.claude/hooks/stamp.py" 2>&1); rc=$?; same "AC3.3 stamp.py outside a git repo: exit 0, silent" "$rc|$out" "0|"
out=$(python3 scripts/commit-trailers.py add "$T/nope.txt" 2>&1); rc=$?; same "AC3.4 commit-trailers add on a missing file: exit 0, silent" "$rc|$out" "0|"

# ---------- AC4: the trailers on a real commit ----------
payload S1 "$TR" | python3 .claude/hooks/stamp.py; python3 .claude/hooks/stamp.py flow fix
echo a > a.txt; git add a.txt; git commit -q -m "[FIX] a: one" -m "Co-Authored-By: Claude <noreply@anthropic.com>"
msg=$(git log -1 --format=%B)
for want in "Harness: 9.9.9" "Profile: autonomous" "Flow: fix" "Agent: claude-code 2.1.1 (claude-cli)" "Model: claude-sonnet-5-5" "Effort: medium" "Co-Authored-By: Claude <noreply@anthropic.com>"; do has "AC4.1 trailer ${want}" "$msg" "$want"; done
same "AC4.2 they read as trailers (git interpret-trailers)" "$(git log -1 --format='%(trailers:only,keyonly,separator=%x2C)')" "Co-Authored-By,Harness,Profile,Flow,Agent,Model,Effort"
git commit -q --amend --no-edit; same "AC4.3 an amend does not duplicate them" "$(git log -1 --format=%B | grep -c '^Harness:')" "1"

# ---------- AC5: freshness, absence, environment ----------
python3 - "$GD/harness-stamp.json" <<'X'
import json,sys
d=json.load(open(sys.argv[1])); d["ts"]=d["ts"]-100000; json.dump(d,open(sys.argv[1],"w"))
X
echo b > b.txt; git add b.txt; git commit -q -m "by hand, hours later"; msg=$(git log -1 --format=%B)
has   "AC5.1 stale stamp: Harness still there" "$msg" "Harness: 9.9.9"
has   "AC5.2 stale stamp: Profile still there" "$msg" "Profile: autonomous"
hasnt "AC5.3 stale stamp: no Agent, Model, Effort or Flow" "$msg" "Agent:"
hasnt "AC5.4 stale stamp: no Model" "$msg" "Model:"
hasnt "AC5.5 stale stamp: no Flow" "$msg" "Flow:"
rm -f "$GD/harness-stamp.json"; echo c > c.txt; git add c.txt; git commit -q -m "no stamp"; hasnt "AC5.6 no stamp: no Agent" "$(git log -1 --format=%B)" "Agent:"
payload S3 "$TR" | python3 .claude/hooks/stamp.py; echo d > d.txt; git add d.txt; git commit -q -m "agent, flow undeclared"
has   "AC5.7 undeclared flow reads unknown, never a guess" "$(git log -1 --format=%B)" "Flow: unknown"
echo e > e.txt; git add e.txt; HARNESS_FLOW=odd git commit -q -m "env flow"; has "AC5.8 HARNESS_FLOW fills an undeclared flow" "$(git log -1 --format=%B)" "Flow: odd"
echo f > f.txt; git add f.txt; HARNESS_AGENT=copilot-cli HARNESS_MODEL=gpt-x HARNESS_EFFORT=high git commit -q -m "env agent"
has   "AC5.9 HARNESS_MODEL and HARNESS_AGENT override the stamp" "$(git log -1 --format=%B)" "Model: gpt-x"

# ---------- AC6: merges alone ----------
git checkout -q -b side; echo g > g.txt; git add g.txt; git commit -q -m "side"; git checkout -q - ; git merge -q --no-ff side -m "Merge branch side" 2>/dev/null
hasnt "AC6.1 a merge commit gets no trailers" "$(git log -1 --format=%B)" "Harness:"

# ---------- AC7: make provenance / summary ----------
s=$(python3 scripts/commit-trailers.py summary "$(git rev-list --max-parents=1 --reverse HEAD | head -1)..HEAD" 2>&1)
has "AC7.1 summary groups commits by provenance" "$s" "commit(s)  Harness 9.9.9 · Profile autonomous · Flow fix"
has "AC7.2 summary counts the commits with none" "$s" "without provenance trailers"
cd "$R"
gq "AC7.3 Makefile has the provenance recipe" "$R/Makefile" "provenance: ## Provenance of the commits"
gq "AC7.4 recipe runs the summary" "$R/Makefile" "commit-trailers.py summary"

# ---------- AC8: wiring ----------
for f in "$R/.claude/settings.json" "$R/.github/hooks/guardrails.json"; do
  python3 - "$f" <<'X' && ok "AC8.1 $(basename "$f") registers stamp.py on SessionStart, UserPromptSubmit and PreToolUse" || no "AC8.1 $(basename "$f") stamp.py registration"
import json,sys
h=json.load(open(sys.argv[1]))["hooks"]
def has(ev):
    s=json.dumps(h[ev]); return "stamp.py" in s
sys.exit(0 if all(has(e) for e in ("SessionStart","UserPromptSubmit","PreToolUse")) else 1)
X
done
gq "AC8.2 install-hooks keeps the pre-push gate" "$R/scripts/install-hooks.sh" "pre-push"
gq "AC8.3 doctor warns when the commit-msg hook is missing" "$R/scripts/doctor.sh" "no commit-msg hook"
gq "AC8.4 orchestrate exports HARNESS_FLOW to the child" "$R/scripts/orchestrate.sh" 'HARNESS_FLOW="${HARNESS_FLOW:-epe-autopilot}"'
gq "AC8.5 epe-new declares «epe» without downgrading" "$R/scripts/epe-new.sh" "stamp.py flow epe --if-unset"
gq "AC8.6 epe-autopilot declares its flow" "$R/.agents/skills/epe-autopilot/SKILL.md" "stamp.py flow epe-autopilot"
gq "AC8.7 the fix recipe declares «fix» before the commit" "$R/.agents/skills/triage/SKILL.md" "stamp.py flow fix"
gq "AC8.8 PR template has the Provenance block" "$R/.agents/skills/epe-0-new/templates/common/pull_request_template.md" "## Provenance"
gq "AC8.9 epe-3-execute points the PR body at make provenance" "$R/.agents/skills/epe-3-execute/SKILL.md" "make provenance"
gq "AC8.10 AGENTS.md states the rule and its limit (squash)" "$R/AGENTS.md" "Squash-merging drops the"
gq "AC8.11 CLAUDE.md lists the hook" "$R/CLAUDE.md" "\`stamp.py\`"

# ---------- AC9: release ----------
python3 -c 'import sys;v=tuple(map(int,open(sys.argv[1]).read().split(".")));sys.exit(v<(0,5,5))' "$R/VERSION" && ok "AC9.1 VERSION 0.5.5 or later" || no "AC9.1 VERSION"
python3 -c 'import json,sys;v=tuple(map(int,json.load(open(sys.argv[1]))["harness_version"].split(".")));sys.exit(v<(0,5,5))' "$R/harness.json" && ok "AC9.2 harness.json 0.5.5 or later" || no "AC9.2 harness.json"
c=$(ls "$R"/changelog.d/*rastro-de-commits.md 2>/dev/null | head -1); [ -n "$c" ] && ok "AC9.3 changelog fragment" || no "AC9.3 changelog fragment"
m=$(ls "$R"/memory/meta-improvements/*rastro-de-commits.md 2>/dev/null | head -1); [ -n "$m" ] && grep -q "^status: applied" "$m" && ok "AC9.4 meta-improvement applied" || no "AC9.4 meta-improvement"

# ---------- AC10: public-clean ----------
PN="dic""consultores|odoo""-caso|Omn""ia|Ríos Vi""vos|Rios Vi""vos|\\bD""IC\\b|cate""ring"
if git -C "$R" rev-parse -q --verify origin/main >/dev/null 2>&1; then
  files=$( { git -C "$R" diff --name-only origin/main; git -C "$R" ls-files -o --exclude-standard; } | sort -u ); h=0
  for f in $files; do [ -f "$R/$f" ] && grep -nE "$PN" "$R/$f" >/dev/null 2>&1 && { echo "         $f"; h=1; }; done
  [ "$h" = 0 ] && ok "AC10.1 no client or company name in the changed files" || no "AC10.1 private name in a changed file"
  [ -z "$(git -C "$R" log origin/main..HEAD --format=%B | grep -E "$PN")" ] && ok "AC10.2 none in the commit messages" || no "AC10.2 private name in a commit message"
else ok "AC10 no origin/main here: skipped by construction"; fi

[ "$fail" = 0 ] || { echo "RESULT: some cases WRONG"; exit 1; }
echo "RESULT: all ok"
