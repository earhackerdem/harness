#!/usr/bin/env bash
# C-23: reproducible check for the effort level — `economy` also fixes it and `show` says what resolves (scripts/model-profile.py),
# browser-runner runs at low, the launcher takes ORCH_EFFORT and shows the 5-hour window, the docs and the skill say it, 0.5.2.
# No model is called and no network: a fake root and a fake HOME, a fake `claude` in the PATH, a synthetic transcript. Every
# ORCH_* variable of the session that runs this is unset (a headless child exports ORCH_MODEL/ORCH_ADVISOR and fails neighbours).
# Usage: check.sh <harness root>
# Exits 1 if any case is wrong. Runs the scripts with /bin/bash (3.2 on macOS).
set -u
R=$(cd "$1" && pwd); M="$R/scripts/model-profile.py"; S="$R/scripts/orchestrate.sh"; K="$R/.agents/skills/epe-orchestrator"
PG="$R/scripts/orchestrate-progress.py"; A="$R/.claude/agents/browser-runner.md"; D="$R/docs/models.md"
N="$R/memory/research/models-and-cost.md"; fail=0
B=/bin/bash; [ -x "$B" ] || B=bash
ok() { printf 'ok     %s\n' "$1"; }
no() { printf 'WRONG  %s\n' "$1"; fail=1; }
t() { if eval "$2" >/dev/null 2>&1; then ok "$1"; else no "$1"; fi; }
has() { case "$2" in *"$3"*) ok "$1";; *) no "$1"; printf '%s\n' "$2" | head -n 6 | sed 's/^/         /';; esac; }
hasnt() { case "$2" in *"$3"*) no "$1"; printf '%s\n' "$2" | head -n 6 | sed 's/^/         /';; *) ok "$1";; esac; }
gq() { grep -qF -- "$2" "$1" 2>/dev/null; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
T=$(cd "$T" && pwd -P)
for v in $(env | sed -n 's/^\(ORCH_[A-Z_]*\)=.*/\1/p'); do unset "$v"; done
unset ANTHROPIC_MODEL CLAUDE_CODE_EFFORT_LEVEL DISABLE_TELEMETRY CLAUDE_CODE_DISABLE_ADVISOR_TOOL CLAUDE_CODE_SUBAGENT_MODEL_FORCE

# ---------- AC1: economy fixes the effort; show says what resolves ----------
FR="$T/root"; H="$T/home"; mkdir -p "$FR/.claude" "$H/.claude"
L="$FR/.claude/settings.local.json"; U="$H/.claude/settings.json"
mp() { (cd "$T" && env HOME="$H" python3 "$M" --root "$FR" "$@" 2>&1); }
key() { python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); v=d
for k in sys.argv[2].split("."): v=v.get(k) if isinstance(v, dict) else None
print(json.dumps(v))' "$1" "$2" 2>/dev/null; }
printf '{"effortLevel": "high", "modelSettings": {"sonnet": {"effortLevel": "high"}}}\n' > "$U"; cp "$U" "$T/user.before"
out=$(mp economy); rc=$?
[ "$rc" = 0 ] && ok "AC1.1 economy exits 0" || no "AC1.1 economy exits 0 (rc $rc: $out)"
t "AC1.1 model: sonnet"          "[ \"\$(key '$L' model)\" = '\"sonnet\"' ]"
t "AC1.1 advisorModel: opus"     "[ \"\$(key '$L' advisorModel)\" = '\"opus\"' ]"
t "AC1.1 effortLevel: medium"    "[ \"\$(key '$L' effortLevel)\" = '\"medium\"' ]"
has "AC1.1 the written line names the effort" "$out" "effortLevel: medium"
t "AC1.1 the user's settings.json is untouched" "cmp -s '$U' '$T/user.before'"
out=$(mp economy)
has "AC1.1 again: nothing to change" "$out" "nothing to change"
out=$(mp default); rc=$?
t "AC1.4 default removes effortLevel it wrote" "[ \"\$(key '$L' effortLevel)\" = null ] && [ \"\$(key '$L' model)\" = null ]"
printf '{"effortLevel": "high", "permissions": {"allow": ["Bash(ls)"]}}\n' > "$L"; cp "$L" "$T/local.before"
out=$(mp economy); rc=$?
[ "$rc" = 2 ] && ok "AC1.2 a hand-set effortLevel: economy exits 2" || no "AC1.2 economy exits 2 (rc $rc)"
has "AC1.2 … names it" "$out" "effortLevel: high"
t "AC1.2 … and writes nothing" "cmp -s '$L' '$T/local.before'"
out=$(mp default)
t "AC1.5 default keeps a hand-set effortLevel: high" "[ \"\$(key '$L' effortLevel)\" = '\"high\"' ]"
has "AC1.5 … and names it" "$out" "effortLevel: high kept"
out=$(cd "$T" && env HOME="$H" FORCE=1 python3 "$M" --root "$FR" economy 2>&1); rc=$?
[ "$rc" = 0 ] && ok "AC1.3 FORCE=1 replaces it" || no "AC1.3 FORCE=1 (rc $rc: $out)"
has "AC1.3 … and says default will not restore it" "$out" "effortLevel: high replaced by medium (default will not restore it"
t "AC1.3 the permission kept" "[ \"\$(key '$L' permissions.allow)\" = '[\"Bash(ls)\"]' ]"
mp default >/dev/null
# show: the resolution
printf '{}\n' > "$L"; printf '{"effortLevel": "high"}\n' > "$U"
out=$(mp show)
has "AC1.6 show prints effortLevel: (unset)" "$out" "effortLevel: (unset)"
has "AC1.6 only the user file at high → high" "$out" "effort in effect: high"
has "AC1.6 … from the user's settings" "$out" "settings.json"
printf '{"effortLevel": "medium"}\n' > "$L"
out=$(mp show)
has "AC1.6 show prints effortLevel: medium" "$out" "effortLevel: medium"
has "AC1.6 local medium beats user high → medium" "$out" "effort in effect: medium"
has "AC1.6 … from the local file" "$out" "settings.local.json"
printf '{"model": "sonnet"}\n' > "$L"; printf '{"effortLevel": "low", "modelSettings": {"sonnet": {"effortLevel": "high"}}}\n' > "$U"
out=$(mp show)
has "AC1.7 user per-model beats user general → high" "$out" "effort in effect: high"
printf '{"model": "sonnet", "effortLevel": "medium"}\n' > "$L"
out=$(mp show)
has "AC1.7 local general beats user per-model (measured 2026-11-04) → medium" "$out" "effort in effect: medium"
printf '{"model": "opus"}\n' > "$L"; printf '{"effortLevel": "high"}\n' > "$U"
out=$(mp show)
has "AC1.8 Opus: the user's general level does not count → the model's default" "$out" "the model's default"
# found by the real pass (2026-11-04): the user's model is the alias `opus` and its modelSettings keys are full ids
printf '{}\n' > "$L"; printf '{"model": "opus", "effortLevel": "low", "modelSettings": {"claude-opus-5-5": {"effortLevel": "high"}}}\n' > "$U"
out=$(mp show)
has "AC1.12 alias opus + modelSettings.claude-opus-5-5 high → high (as /effort status said)" "$out" "effort in effect: high"
printf '{"model": "sonnet[1m]", "modelSettings": {"claude-sonnet-5-5": {"effortLevel": "low"}}}\n' > "$U"
out=$(mp show)
has "AC1.12 alias sonnet[1m] → claude-sonnet-5-5 → low" "$out" "effort in effect: low"
printf '{}\n' > "$L"; printf '{"effortLevel": "max"}\n' > "$U"
out=$(mp show)
has "AC1.8 max is not accepted in settings → the model's default" "$out" "the model's default"
out=$(cd "$T" && env HOME="$H" CLAUDE_CODE_EFFORT_LEVEL=low python3 "$M" --root "$FR" show 2>&1)
has "AC1.9 the variable at low wins → low" "$out" "effort in effect: low"
has "AC1.9 … from CLAUDE_CODE_EFFORT_LEVEL" "$out" "CLAUDE_CODE_EFFORT_LEVEL"
printf '{}\n' > "$L"; : > "$U"; rm -f "$U"
out=$(mp show)
has "AC1.9 nothing set → the model's default" "$out" "effort in effect: the model's default"
has "AC1.9 show says /effort status is the authority" "$out" "/effort status"
has "AC1.9 show says it cannot see --effort" "$out" "--effort"
for mode in economy default; do
  out=$(cd "$T" && env HOME="$H" CLAUDE_CODE_EFFORT_LEVEL=high python3 "$M" --root "$FR" $mode 2>&1)
  has "AC1.10 $mode warns about CLAUDE_CODE_EFFORT_LEVEL" "$out" "warning: CLAUDE_CODE_EFFORT_LEVEL is set"
done
has "AC1.10 the warning says it overrides the agents' effort:" "$out" "effort:"
rm -f "$L"; out=$(cd "$T" && env HOME="$H" CLAUDE_CODE_EFFORT_LEVEL=0 python3 "$M" --root "$FR" economy 2>&1)
has "AC1.10 any non-empty value counts (0 too)" "$out" "CLAUDE_CODE_EFFORT_LEVEL is set"
t "AC1.11 WARN names the variable in the script" "gq '$M' 'CLAUDE_CODE_EFFORT_LEVEL'"
t "AC1.11 no network or claude call in the script" "! grep -nE 'urllib|requests|socket|http\\.client|subprocess.*claude' '$M'"

# ---------- AC2: browser-runner at low ----------
fm() { awk 'NR==1 && $0!="---" {exit 1} NR>1 && $0=="---" {exit 0} NR>1 {print}' "$1"; }
t "AC2.1 browser-runner frontmatter has effort: low" "fm '$A' | grep -qx 'effort: low'"
t "AC2.1 … next to model: haiku" "fm '$A' | grep -qx 'model: haiku'"
for f in cold-reader dod-checker tester implementer; do
  t "AC2.2 $f frontmatter unchanged (no effort:)" "! fm '$R/.claude/agents/$f.md' | grep -q '^effort:'"
done
t "AC2.3 nothing in the hooks or scripts validates an agent's frontmatter keys" "! grep -lE 'maxTurns|effort' '$R/.claude/hooks/lint.py' '$R/.claude/hooks/guard-tests.py' '$R/scripts/skills-check.py' '$R/scripts/doctor.sh'"

# ---------- AC3: ORCH_EFFORT and the 5-hour window ----------
mkdir -p "$T/bin" "$T/fake"
cat > "$T/bin/claude" <<'SH'
#!/bin/sh
for a in "$@"; do printf '%s\n' "$a"; done > "$FAKE_OUT/args"
printf '{"type":"system","subtype":"init","session_id":"sess-1"}\n'
rl() { printf '{"type":"rate_limit_event","rate_limit_info":{"status":"allowed","unifiedWindows":{"five_hour":{"utilization":%s,"resetsAt":1},"seven_day":{"utilization":0.5,"resetsAt":2}}},"session_id":"sess-1"}\n' "$1"; }
if [ "${FAKE_RL:-}" = 1 ]; then rl 0.13; rl 0.17; rl 0.21; fi
if [ "${FAKE_RL:-}" = 2 ]; then rl 0.30; rl 0.35; fi
printf '{"type":"result","subtype":"success","num_turns":1,"duration_ms":1000,"total_cost_usd":0.1,"result":"ok","session_id":"sess-1"}\n'
SH
chmod +x "$T/bin/claude"
P="$T/proj"; mkdir -p "$P"; printf '{"name": "p"}\n' > "$P/harness.json"
git -C "$P" init -q -b main && git -C "$P" config user.email t@t && git -C "$P" config user.name t
git -C "$P" add -A && git -C "$P" commit -qm base
printf 'brief\n' > "$T/brief.md"; O="$T/orq"
run() { (cd "$T" && PATH="$T/bin:$PATH" ORCH_DIR="$O" ORCH_POLL_S=1 FAKE_OUT="$T/fake" "$@"); }
args() { cat "$T/fake/args"; }
for lv in low medium high xhigh max; do
  run env ORCH_EFFORT=$lv "$B" "$S" launch "$P" "$T/brief.md" "e-$lv" >/dev/null 2>&1; rc=$?
  t "AC3.1 ORCH_EFFORT=$lv accepted, → --effort $lv" "[ $rc = 0 ] && grep -A1 -xF -- '--effort' '$T/fake/args' | grep -qx $lv"
  t "AC3.1 … and effort=$lv in the meta" "grep -qx 'effort=$lv' '$O/e-$lv.meta'"
done
run "$B" "$S" launch "$P" "$T/brief.md" e-unset >/dev/null 2>&1
t "AC3.2 unset → no --effort" "[ -s '$T/fake/args' ] && ! grep -qxF -- '--effort' '$T/fake/args'"
run env ORCH_EFFORT= "$B" "$S" launch "$P" "$T/brief.md" e-empty >/dev/null 2>&1
t "AC3.2 empty → no --effort" "! grep -qxF -- '--effort' '$T/fake/args'"
for bad in extreme HIGH 3 "high low"; do
  rm -f "$T/fake/args"; n="bad-$(printf '%s' "$bad" | tr -c 'A-Za-z0-9\n' '_')"
  out=$(run env ORCH_EFFORT="$bad" "$B" "$S" launch "$P" "$T/brief.md" "$n" 2>&1); rc=$?
  t "AC3.3 ORCH_EFFORT='$bad' exits 2" "[ $rc = 2 ]"
  has "AC3.3 … and says what is accepted" "$out" "low|medium|high|xhigh|max"
  t "AC3.3 … before any meta, jsonl or child" "[ ! -e '$O/$n.meta' ] && [ ! -e '$O/$n.jsonl' ] && [ ! -e '$T/fake/args' ]"
done
run env ORCH_EFFORT=high "$B" "$S" launch "$P" "$T/brief.md" rs >/dev/null 2>&1
rm -f "$T/fake/args"
run "$B" "$S" resume rs "$T/brief.md" >/dev/null 2>&1
t "AC3.4 resume of an effort=high child runs --effort high again" "grep -A1 -xF -- '--effort' '$T/fake/args' | grep -qx high"
t "AC3.4 … with --resume" "grep -qxF -- '--resume' '$T/fake/args'"
t "AC3.4 the meta still says effort=high" "grep -qx 'effort=high' '$O/rs.meta'"
out=$(run "$B" "$S" 2>&1); rc=$?
has "AC3.5 the header lists ORCH_EFFORT" "$out" "ORCH_EFFORT"
t "AC3.5 the script comments name it" "gq '$S' 'ORCH_EFFORT'"
# the 5-hour window
out=$(run env FAKE_RL=1 "$B" "$S" launch "$P" "$T/brief.md" w1 2>&1)
has "AC3.6 launch's FINISHED summary carries the window" "$out" "5h window: 13% → 21%"
out=$(run "$B" "$S" progress w1 2>&1)
has "AC3.6 progress prints first → last" "$out" "5h window: 13% → 21%"
run env FAKE_RL=0 "$B" "$S" launch "$P" "$T/brief.md" w0 >/dev/null 2>&1
out=$(run "$B" "$S" progress w0 2>&1); rc=$?
hasnt "AC3.7 no rate_limit_event → no window line" "$out" "5h window"
t "AC3.7 … and no error" "[ $rc = 0 ]"
rm -f "$T/fake/args"
run env FAKE_RL=2 "$B" "$S" resume w1 "$T/brief.md" >/dev/null 2>&1
out=$(run "$B" "$S" progress w1 2>&1)
has "AC3.8 after a resume only this run's events: 30% → 35%" "$out" "5h window: 30% → 35%"
hasnt "AC3.8 … not the previous run's 13%" "$out" "13%"
printf '{"type":"rate_limit_event","rate_limit_info":{"unifiedWindows":{"five_hour":{"utilization":0.07}}}}\n' > "$T/one.jsonl"
out=$(python3 "$PG" "$T/one.jsonl" 2>&1)
has "AC3.9 a single event → 7% → 7% (a straight read, no crash)" "$out" "5h window: 7% → 7%"
printf '{"type":"rate_limit_event","rate_limit_info":{"unifiedWindows":{"seven_day":{"utilization":0.5}}}}\nnot json\n{"type":"rate_limit_event","rate_limit_info":null}\n' > "$T/odd.jsonl"
out=$(python3 "$PG" "$T/odd.jsonl" 2>&1); rc=$?
t "AC3.9 events without a five_hour window or malformed lines do not crash" "[ $rc = 0 ]"
hasnt "AC3.9 … and print no window" "$out" "5h window"
# found by the review (finder, 2026-11-04): a non-finite or out-of-range utilization
printf '{"type":"rate_limit_event","rate_limit_info":{"unifiedWindows":{"five_hour":{"utilization":NaN}}}}\n{"type":"result","subtype":"success","num_turns":1,"duration_ms":60000,"total_cost_usd":0.5,"result":"ok"}\n' > "$T/nan.jsonl"
out=$(python3 "$PG" "$T/nan.jsonl" 2>&1); rc=$?
t "AC3.11 a NaN utilization does not crash progress" "[ $rc = 0 ]"
has "AC3.11 … the RESULT line still prints" "$out" "RESULT: success"
hasnt "AC3.11 … and no window line from NaN" "$out" "5h window"
printf '{"type":"rate_limit_event","rate_limit_info":{"unifiedWindows":{"five_hour":{"utilization":13}}}}\n' > "$T/pct.jsonl"
out=$(python3 "$PG" "$T/pct.jsonl" 2>&1)
hasnt "AC3.11 a value outside 0..1 is not printed as 1300%" "$out" "1300%"
t "AC3.10 the script runs on bash 3.2 (no bash 4 constructs added)" "! grep -nE '\\$\\{[a-zA-Z_]+(,,|\\^\\^)|declare -A|mapfile|readarray|\\|&' '$S'"

# ---------- AC4: docs/models.md and the research record ----------
for w in "CLAUDE_CODE_EFFORT_LEVEL" "/effort" "--effort" "n = 2" "[VERIFIED]" "[OPINION]" "xhigh" "four questions" \
         "https://code.claude.com/docs/en/model-config" "https://claude.dev/blog/spending-your-effort" "2026-09-25" "2026-11-04" \
         "Thariq Shihipar" "50 %" "24 %" "epe-4-review" "effort in effect" "five_hour" "effort: low"; do
  t "AC4.1 docs/models.md has «${w}»" "gq '$D' '$w'"
done
t "AC4.2 the section is headed Effort" "grep -qiE '^## .*effort' '$D'"
t "AC4.3 a line ties browser-runner to low" "grep -i 'browser-runner' '$D' | grep -qi 'low'"
t "AC4.4 the research record carries the effort facts" "gq '$N' '2026-11-04' && grep -qi 'effort' '$N' && gq '$N' 'T2'"
t "AC4.5 the research record cites the official doc" "gq '$N' 'https://code.claude.com/docs/en/model-config'"

# ---------- AC5: the orchestrator skill and brief ----------
t "AC5.1 SKILL.md lists ORCH_EFFORT" "gq '$K/SKILL.md' 'ORCH_EFFORT'"
t "AC5.1 … default medium" "grep 'ORCH_EFFORT' '$K/SKILL.md' | grep -q 'medium'"
t "AC5.1 … high when an error costs" "grep -i 'high' '$K/SKILL.md' | grep -qi 'security'"
t "AC5.2 brief.md has a model and effort line" "grep -i 'effort' '$K/brief.md' | grep -qi 'model'"
t "AC5.3 docs/models.md's headless line mentions ORCH_EFFORT" "grep 'Headless children' '$D' | grep -q 'ORCH_EFFORT'"

# ---------- AC6: 0.5.2 and its record ----------
# later releases move the version on (C-24 → 0.5.3): this asserts "0.5.2 or later", not "exactly 0.5.2"
vge() { python3 -c 'import sys; a=[int(x) for x in sys.argv[1].split(".")]; sys.exit(0 if a >= [0,5,2] else 1)' "$1"; }
t "AC6.1 VERSION is 0.5.2 or later" "vge \"\$(tr -d ' \\n' < '$R/VERSION')\""
t "AC6.1 harness.json harness_version is 0.5.2 or later" "vge \"\$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))[\"harness_version\"])' '$R/harness.json')\""
t "AC6.2 a changelog.d fragment says 0.5.2" "grep -l '0\\.5\\.2' '$R'/changelog.d/*.md"
t "AC6.2 a meta-improvement entry with status: applied" "grep -l 'C-23' '$R'/memory/meta-improvements/*.md | xargs grep -l '^status: applied'"
t "AC6.2 the journal has C-23" "grep -l 'C-23' '$R'/memory/journal/*.md"
t "AC6.3 AGENTS.md or CLAUDE.md name the effort where they describe the profile" "grep -il 'effort' '$R/AGENTS.md' '$R/CLAUDE.md'"
# found by the review: three places still described the profile as model + advisor only
t "AC6.4 the Makefile help line names the effort" "grep -n '^model-profile:' '$R/Makefile' | grep -qi 'effort'"
t "AC6.4 the script's usage error names the effort" "grep -n 'unknown value' '$M' | grep -qi 'effort'"
t "AC6.4 docs/epe-cycle.md's model-profile line names the effort" "grep 'make model-profile MODELS=economy' '$R/docs/epe-cycle.md' | grep -qi 'effort'"
t "AC4.6 the docs do not say «measured above» for the 11-01 arms" "! gq '$D' 'every arm measured above'"
# a user general level with no model resolved: the Opus caveat is named, not silently skipped
printf '{}\n' > "$L"; printf '{"effortLevel": "high"}\n' > "$U"
out=$(mp show)
has "AC1.13 no model resolved: the estimate says the Opus caveat" "$out" "Opus"
# AC7.2, stronger than a grep: every mode leaves a fake HOME's settings byte-identical
printf '{"model": "opus", "effortLevel": "high"}\n' > "$U"; cp "$U" "$T/user.before"; rm -f "$L"
for mode in economy show default; do mp $mode >/dev/null; done
t "AC7.3 economy, show and default leave the user's settings byte-identical" "cmp -s '$U' '$T/user.before'"

# ---------- AC7: what does not enter ----------
if git -C "$R" rev-parse -q --verify origin/main >/dev/null 2>&1; then
  t "AC7.1 epe-4-review untouched against origin/main" "[ -z \"\$(git -C '$R' diff --name-only origin/main...HEAD -- .agents/skills/epe-4-review)\" ]"
else
  ok "AC7.1 no origin/main here: skipped by construction"
fi
t "AC7.2 the script writes under HOME nowhere (read only)" "! grep -nE \"open\\(.*(HOME|expanduser).*['\\\"]w\" '$M'"

[ "$fail" = 0 ] || { echo "RESULT: some cases WRONG"; exit 1; }
echo "RESULT: all ok"
