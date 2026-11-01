#!/usr/bin/env bash
# C-17: reproducible check for /epe-orchestrator and scripts/orchestrate.sh, without calling the real model: a fake `claude`
# in the PATH records how it was called and writes a sample stream-json. Runs the script with /bin/bash (3.2 on macOS).
# Usage: check.sh <harness root>. Exits 1 if any case is wrong.
set -u
R=$(cd "$1" && pwd); S="$R/scripts/orchestrate.sh"; K="$R/.agents/skills/epe-orchestrator"; fail=0
B=/bin/bash; [ -x "$B" ] || B=bash
ok() { printf 'ok     %s\n' "$1"; }
no() { printf 'WRONG  %s\n' "$1"; fail=1; }
t() { if eval "$2" >/dev/null 2>&1; then ok "$1"; else no "$1"; fi; }
has() { case "$2" in *"$3"*) ok "$1";; *) no "$1";; esac; }       # has <case> <text> <needle>
hasnt() { case "$2" in *"$3"*) no "$1";; *) ok "$1";; esac; }
line() { printf '%s\n' "$2" | grep -qxF -- "$3" && ok "$1" || no "$1"; }  # line <case> <text> <exact line>
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
T=$(cd "$T" && pwd -P)

# AC1 — the skill says when, where and how
t "AC1 SKILL.md exists"                        "[ -f '$K/SKILL.md' ]"
t "AC1 skills-check passes for it"             "python3 '$R/scripts/skills-check.py' epe-orchestrator"
t "AC1 symlink in .claude/skills"              "[ -L '$R/.claude/skills/epe-orchestrator' ] && [ -f '$R/.claude/skills/epe-orchestrator/SKILL.md' ]"
t "AC1 brief template next to it"              "[ -f '$K/brief.md' ] && grep -q 'BLOCKED' '$K/brief.md' && grep -qi 'shared files' '$K/brief.md'"
for w in "When not to use it" ".wt-" "brief.md" "Delivery contract" "run_in_background" "without polling" \
         "orchestrate.sh progress" "gh pr view" "One child per checkout" "shared files" "21.76" "/epe-autopilot" \
         "git status" "harness.json"; do
  t "AC1 the skill names: $w"                  "grep -qF -- '$w' '$K/SKILL.md'"
done

# a project: protected main+release, blocked_commands simple, not reducible, and with explicit deny globs
P="$T/proj"; mkdir -p "$P/.claude" "$P/datos"
cat > "$P/harness.json" <<'JSON'
{"protected_branches": ["main", "release"],
 "blocked_commands": [{"pattern": "\\bjust\\s+deploy-", "reason": "deploys"},
                      {"pattern": "(foo|bar) baz", "reason": "not a glob"},
                      {"pattern": "\\bmake\\s+drop", "reason": "drops", "deny": ["make drop*", "Bash(make -C * drop*)"]}]}
JSON
printf '.env\n.claude/profile.env\ndatos/\n.harness/\n' > "$P/.gitignore"
printf 'SECRET=1\n' > "$P/.env"; printf 'NAME=Prueba\nROLE=tester\nPROFILE=autonomous\n' > "$P/.claude/profile.env"
printf 'x\n' > "$P/datos/a.txt"
git -C "$P" init -q -b main && git -C "$P" config user.email t@t && git -C "$P" config user.name t
git -C "$P" add -A && git -C "$P" commit -qm base

# AC2 — the forbidden list comes from harness.json
out=$("$B" "$S" deny "$P" 2>"$T/deny.err"); rc=$?; err=$(cat "$T/deny.err")
[ "$rc" = 0 ] && ok "AC2 deny exits 0" || no "AC2 deny exits 0 (rc $rc)"
for p in "Bash(gh pr merge *)" "Bash(git merge *)" "Bash(git push --force*)" "Bash(git push -f *)" "Bash(git push * --force*)" \
         "Bash(git push * -f)" "Bash(git push * -f *)" "Bash(git push * +*)" "Bash(git reset --hard *)" "Bash(git branch -D *)" \
         "Bash(gh repo create *)" "Bash(gh repo delete *)" "Bash(git push * main)" "Bash(git push * *:main)" \
         "Bash(git push * release)" "Bash(git push * *:release *)" "Bash(git -C * reset --hard *)" "Bash(git -C * push * main)" \
         "Bash(just deploy-*)" "Bash(make drop*)" "Bash(make -C * drop*)"; do
  line "AC2 prints $p" "$out" "$p"
done
if printf '%s\n' "$out" | grep -qxF 'Bash(git merge*)'; then no "AC2 git merge-base stays allowed"; else ok "AC2 git merge-base stays allowed"; fi
has "AC2 names on stderr the regex it cannot convert" "$err" "(foo|bar) baz"
mkdir -p "$T/bare"; out=$("$B" "$S" deny "$T/bare" 2>/dev/null); rc=$?
[ "$rc" = 0 ] && line "AC2 no harness.json: base list, main protected" "$out" "Bash(git push * main)" || no "AC2 no harness.json (rc $rc)"
mkdir -p "$T/empty"; printf '{"protected_branches": [], "blocked_commands": []}\n' > "$T/empty/harness.json"
out=$("$B" "$S" deny "$T/empty" 2>&1); rc=$?
[ "$rc" = 0 ] && line "AC2 empty lists under set -u still print the base" "$out" "Bash(git reset --hard *)" || no "AC2 empty lists (rc $rc: $out)"

# fake claude: records cwd, args and the hooks profile; writes the sample stream; may switch branch
mkdir -p "$T/bin" "$T/fake"
cat > "$T/bin/claude" <<'SH'
#!/bin/sh
pwd -P > "$FAKE_OUT/pwd"
printf '%s\n' "${HARNESS_PROFILE:-}" > "$FAKE_OUT/profile"
for a in "$@"; do printf '%s\n' "$a"; done > "$FAKE_OUT/args"
echo "Ignoring 31 permissions.allow entries from .claude/settings.json: this workspace has not been trusted." >&2
if [ -n "${FAKE_SWITCH:-}" ]; then git switch -qc "$FAKE_SWITCH"; fi
case "${FAKE_MODE:-}" in
  hang) exec sleep 60;;                       # a hung child: writes nothing, never ends
  busy) i=0; while [ $i -lt 7 ]; do i=$((i + 1))
          printf '{"type":"assistant","session_id":"s2","message":{"id":"b%s","usage":{"output_tokens":1},"content":[{"type":"text","text":"paso %s"}]}}\n' $i $i
          sleep 1; done;;
esac
cat "$FAKE_STREAM"
exit 0
SH
chmod +x "$T/bin/claude"
cat > "$T/stream.jsonl" <<'JSONL'
{"type":"system","subtype":"init","session_id":"s1"}
{"type":"assistant","message":{"id":"m1","usage":{"input_tokens":10,"output_tokens":5,"cache_read_input_tokens":100,"cache_creation_input_tokens":20},"content":[{"type":"text","text":"Empiezo por la historia."}]}}
{"type":"assistant","message":{"id":"m1","usage":{"input_tokens":10,"output_tokens":5,"cache_read_input_tokens":100,"cache_creation_input_tokens":20},"content":[{"type":"tool_use","name":"Bash","input":{"command":"make test","description":"Run the suites"}}]}}
{"type":"user","message":{"content":[{"type":"tool_result","content":"SECRET-RAW-OUTPUT 42 passed"}]}}
{"type":"assistant","message":{"id":"m2","usage":{"input_tokens":3,"output_tokens":7,"cache_read_input_tokens":200,"cache_creation_input_tokens":0},"content":[{"type":"tool_use","name":"Edit","input":{"file_path":"/x/story.md"}}]}}
{"type":"assistant","message":{"id":"m3","usage":{"input_tokens":1,"output_tokens":2},"content":[{"type":"text","text":"PR abierto, reviso."}]}}
{"type":"result","subtype":"success","is_error":false,"num_turns":4,"duration_ms":126000,"total_cost_usd":1.2345,"result":"PR: https://github.com/o/r/pull/9 · MERGEABLE","permission_denials":[{"tool_name":"Bash","tool_input":{"command":"gh pr merge 9"}}]}
not json at all
JSONL
printf 'Haz la petición X y entrega el contrato.\n' > "$T/brief.md"
O="$T/orq"
run() { (cd "$T" && PATH="$T/bin:$PATH" ORCH_DIR="$O" ORCH_POLL_S=1 FAKE_OUT="$T/fake" FAKE_STREAM="$T/stream.jsonl" "$@"); }

# AC3 — launch, deterministic
outA=$(run env FAKE_SWITCH=feat/otra "$B" "$S" launch "$P" "$T/brief.md" A 2>"$T/launch.err"); rc=$?
[ "$rc" = 0 ] && ok "AC3 launch exits 0 once the child is done" || no "AC3 launch exits 0 (rc $rc: $(cat "$T/launch.err"))"
t "AC3 the child runs in <cwd>"                "[ \"\$(cat '$T/fake/pwd')\" = '$P' ]"
args=$(cat "$T/fake/args" 2>/dev/null)
t "AC3 -p carries the brief text"              "grep -A1 -xF -- '-p' '$T/fake/args' | grep -qxF 'Haz la petición X y entrega el contrato.'"
for a in "--permission-mode" "bypassPermissions" "--output-format" "stream-json" "--verbose" "--disallowedTools" \
         "Bash(gh pr merge *)" "Bash(git push * release)" "Bash(just deploy-*)"; do
  line "AC3 passes $a" "$args" "$a"
done
t "AC3 the child's hooks run supervised"       "grep -qx supervised '$T/fake/profile'"
t "AC3 stdout → A.jsonl"                       "grep -q '\"type\":\"result\"' '$O/A.jsonl'"
t "AC3 stderr → A.err"                         "grep -q 'not been trusted' '$O/A.err'"
meta=$(cat "$O/A.meta" 2>/dev/null)
for kv in "cwd=$P" "branch_start=main" "branch_end=feat/otra" "dirty=0" "rc=0"; do line "AC3 A.meta records $kv" "$meta" "$kv"; done
git -C "$P" switch -q main
run env ORCH_HOOKS_PROFILE=autonomous ORCH_BUDGET_USD=30 ORCH_MODEL=opus "$B" "$S" launch "$P" "$T/brief.md" A2 >/dev/null 2>&1
t "AC3 ORCH_HOOKS_PROFILE=autonomous opts out" "grep -qx autonomous '$T/fake/profile'"
t "AC3 ORCH_BUDGET_USD caps the child"         "grep -A1 -xF -- '--max-budget-usd' '$T/fake/args' | grep -qx 30"
t "AC3 ORCH_MODEL picks the model"             "grep -A1 -xF -- '--model' '$T/fake/args' | grep -qx opus"
after=$(sed -n '/^--disallowedTools$/,$p' "$T/fake/args" | tail -n +2)
case "$after" in Bash\(*) if printf '%s\n' "$after" | grep -q '^--'; then no "AC3 --disallowedTools goes last (variadic)"; else ok "AC3 --disallowedTools goes last (variadic)"; fi;; *) no "AC3 --disallowedTools goes last (variadic)";; esac
out=$(run "$B" "$S" launch "$P" "$T/brief.md" A 2>&1); rc=$?
[ "$rc" != 0 ] && has "AC3 an existing name is refused" "$out" "A.jsonl" || no "AC3 an existing name is refused (rc 0)"
printf 'x\n' > "$P/suelto.txt"
out=$(run "$B" "$S" launch "$P" "$T/brief.md" D 2>&1); rc=$?
[ "$rc" != 0 ] && has "AC3 a dirty <cwd> is refused" "$out" "dirty" || no "AC3 a dirty <cwd> is refused (rc 0)"
t "AC3 the refused child never started"        "[ ! -f '$O/D.jsonl' ]"
rm -f "$P/suelto.txt"
printf 'cwd=%s\npid=%s\nbranch_start=main\n' "$P" "$$" > "$O/L.meta"
out=$(run "$B" "$S" launch "$P" "$T/brief.md" E 2>&1); rc=$?
[ "$rc" != 0 ] && has "AC3 a second live child in the same <cwd> is refused" "$out" "child L" || no "AC3 second live child refused (rc 0)"
printf 'cwd=%s\npid=999999\nbranch_start=main\n' "$P" > "$O/L.meta"
run "$B" "$S" launch "$P" "$T/brief.md" F >/dev/null 2>&1; rc=$?
[ "$rc" = 0 ] && ok "AC3 a dead child's leftover meta does not block" || no "AC3 a dead child's meta does not block (rc $rc)"
rm -f "$O/L.meta"
prof=$(printf '{"cwd":"%s","hook_event_name":"SessionStart"}' "$P" | HARNESS_PROFILE=supervised python3 "$R/.claude/hooks/profile.py")
has "AC3 a forced supervised profile keeps the person (NAME)" "$prof" "Prueba (tester)"
has "AC3 … and is supervised" "$prof" "PROFILE=supervised"

# AC4 — progress without the raw transcript
out=$(run "$B" "$S" progress A 2>&1); rc=$?
[ "$rc" = 0 ] && ok "AC4 progress exits 0" || no "AC4 progress exits 0 (rc $rc)"
has "AC4 tokens once per message.id"           "$out" "in 14 · out 14 · cache_read 300 · cache_write 20"
has "AC4 tools by count"                       "$out" "Bash 1"
has "AC4 … Edit counted"                       "$out" "Edit 1"
has "AC4 last tool"                            "$out" "Edit /x/story.md"
has "AC4 last text"                            "$out" "PR abierto, reviso."
has "AC4 session id (for --resume)"            "$out" "session s1"
has "AC4 result line"                          "$out" "success · 4 turns · 2.1 min · 1.23 USD"
has "AC4 denials listed"                       "$out" "denied: Bash gh pr merge 9"
has "AC4 warns: ended on another branch"       "$out" "ended on feat/otra"
hasnt "AC4 no raw JSON line"                   "$out" '{"type"'
hasnt "AC4 no raw tool output"                 "$out" "SECRET-RAW-OUTPUT"
hasnt "AC4 without --final, no final message"  "$out" "pull/9"
out=$(run "$B" "$S" progress A --final 2>&1)
has "AC4 --final adds the final message"       "$out" "PR: https://github.com/o/r/pull/9"
head -n 4 "$T/stream.jsonl" > "$O/G.jsonl"; printf 'cwd=%s\npid=%s\nbranch_start=main\n' "$P" "$$" > "$O/G.meta"
out=$(run "$B" "$S" progress G 2>&1)
has "AC4 a running child says so"              "$out" "running"
has "AC4 … with its last text"                 "$out" "Empiezo por la historia."
rm -f "$O/G.meta" "$O/G.jsonl"  # G is alive only by borrowing this shell's pid: a later `wait` would count it
out=$(run "$B" "$S" progress NADA 2>&1); rc=$?
[ "$rc" = 1 ] && has "AC4 a missing child is a clear error, exit 1" "$out" "NADA" || no "AC4 missing child exit 1 (rc $rc)"

# AC8 — no wait without a heartbeat (the child runs detached; launch and wait exit within the cap with one line)
line "AC8 launch of a child that ends → FINISHED A" "$outA" "FINISHED A"
t0=$(date +%s)
out=$(run env FAKE_MODE=hang ORCH_STALL_S=2 "$B" "$S" launch "$P" "$T/brief.md" H 2>&1); rc=$?
has "AC8 a hung child → STALLED H" "$out" "STALLED H"
t "AC8 … launch returned while the child still runs" "kill -0 \"\$(sed -n 's/^pid=//p' '$O/H.meta' | tail -n 1)\""
[ $(( $(date +%s) - t0 )) -lt 30 ] && ok "AC8 … within the stall threshold, not the child's life" || no "AC8 STALLED took too long"
out=$(run "$B" "$S" stop H 2>&1)
t "AC8 stop kills the stalled child"           "! kill -0 \"\$(sed -n 's/^pid=//p' '$O/H.meta' | tail -n 1)\" 2>/dev/null"
t "AC8 stop records it in H.meta"              "grep -qx 'rc=stopped' '$O/H.meta'"
out=$(run env FAKE_MODE=busy ORCH_HEARTBEAT_S=3 ORCH_STALL_S=20 "$B" "$S" launch "$P" "$T/brief.md" Q 2>&1)
has "AC8 a child that keeps writing → HEARTBEAT" "$out" "HEARTBEAT"
has "AC8 … with a summary line per live child"  "$out" "child Q"
hasnt "AC8 … and no raw JSON"                   "$out" '{"type"'
out=$(run env ORCH_HEARTBEAT_S=60 ORCH_STALL_S=20 "$B" "$S" wait Q 2>&1)
line "AC8 wait on a running child → FINISHED Q" "$out" "FINISHED Q"
out=$(run env ORCH_HEARTBEAT_S=5000 "$B" "$S" wait 2>&1)
has "AC8 wait with no child running → IDLE"     "$out" "IDLE"
has "AC8 a heartbeat above 900 s is capped"     "$out" "900"
out=$(run "$B" "$S" resume A "$T/brief.md" 2>&1); rc=$?
[ "$rc" = 0 ] && line "AC8 resume → FINISHED A" "$out" "FINISHED A" || no "AC8 resume exits 0 (rc $rc: $out)"
t "AC8 resume passes --resume <session id>"    "grep -A1 -xF -- '--resume' '$T/fake/args' | grep -qx s1"
t "AC8 … with the same deny list"              "grep -qxF 'Bash(git push * release)' '$T/fake/args'"
t "AC8 … and the hooks supervised"             "grep -qx supervised '$T/fake/profile'"
t "AC8 … appended to the same jsonl"           "[ \"\$(grep -c '\"type\":\"result\"' '$O/A.jsonl')\" = 2 ]"
printf 'cwd=%s\npid=%s\nbranch_start=main\n' "$P" "$$" > "$O/R.meta"; : > "$O/R.jsonl"
out=$(run "$B" "$S" resume R "$T/brief.md" 2>&1); rc=$?
[ "$rc" != 0 ] && has "AC8 resume refuses a running child" "$out" "running" || no "AC8 resume refuses a running child (rc 0)"
rm -f "$O/R.meta" "$O/R.jsonl"
gc() {  # gc <profile> <json payload>: prints guard-commands' stdout
  printf '%s' "$2" | HARNESS_PROFILE="$1" python3 "$R/.claude/hooks/guard-commands.py" 2>/dev/null
}
bash_call() { printf '{"tool_name":"Bash","tool_input":{"command":%s%s},"cwd":"%s"}' "$1" "${2:-}" "$P"; }
for prof in autonomous supervised; do
  for c in '"make test > log 2>&1 &"' '"nohup make test > log"' '"make test & disown"'; do
    o=$(gc $prof "$(bash_call "$c")")
    case "$o" in *'"deny"'*run_in_background*) ok "AC8 $prof refuses $c";; *) no "AC8 $prof refuses $c ($o)";; esac
  done
done
o=$(gc autonomous "$(bash_call '"make test > log 2>&1 &"' ', "run_in_background": true')")
if [ -z "$o" ]; then ok "AC8 passes with run_in_background: true"; else no "AC8 passes with run_in_background: true ($o)"; fi
for c in '"python3 -m http.server 8000 &\nsleep 1; curl -s localhost:8000; kill $!"' '"make a && make b"' \
         '"echo \"run it with &\""' '"make test > log 2>&1 & wait"'; do
  o=$(gc autonomous "$(bash_call "$c")")
  if printf '%s' "$o" | grep -q '"deny"'; then no "AC8 passes: $c"; else ok "AC8 passes: $c"; fi
done
o=$(gc supervised "$(printf '{"command":"make test &","cwd":"%s"}' "$P")")
case "$o" in *'"deny"'*) no "AC8 a Cursor payload is not judged";; *) ok "AC8 a Cursor payload is not judged";; esac
for w in "nohup" "HEARTBEAT" "STALLED" "ORCH_STALL_S" "orchestrate.sh wait"; do
  t "AC8 the skill names: $w"                  "grep -qF -- '$w' '$K/SKILL.md'"
done
t "AC8 /epe-autopilot has the wait rule"       "grep -q 'run_in_background' '$R/.agents/skills/epe-autopilot/SKILL.md'"

# AC5 — worktree with what git does not carry
out=$(cd "$P" && "$B" "$S" worktree c1 improve/x --link datos 2>&1); rc=$?
W="$T/.wt-proj-c1"
[ "$rc" = 0 ] && ok "AC5 worktree exits 0" || no "AC5 worktree exits 0 (rc $rc: $out)"
has "AC5 prints the path"                      "$out" "$W"
t "AC5 on the new branch"                      "[ \"\$(git -C '$W' branch --show-current)\" = improve/x ]"
t "AC5 from the default branch"                "[ \"\$(git -C '$W' rev-parse HEAD)\" = \"\$(git -C '$P' rev-parse main)\" ]"
for l in .env .claude/profile.env datos; do t "AC5 links $l" "[ -L '$W/$l' ] && [ -e '$W/$l' ]"; done
t "AC5 git status clean there"                 "[ -z \"\$(git -C '$W' status --porcelain)\" ]"
t "AC5 the link went to info/exclude"          "grep -qxF /datos \"\$(git -C '$P' rev-parse --path-format=absolute --git-common-dir)/info/exclude\""
out=$(cd "$P" && "$B" "$S" worktree c1 improve/y 2>&1); rc=$?
[ "$rc" != 0 ] && has "AC5 an existing path is refused" "$out" ".wt-proj-c1" || no "AC5 an existing path is refused (rc 0)"

# AC6 — portable
t "AC6 bash -n"                                "bash -n '$S'"
t "AC6 no GNU-only or bash 4 constructs"       "! grep -nE 'mapfile|readarray|readlink -f|sed -i|date -I|declare -A|\\$\\{[a-zA-Z_]+,,\\}' '$S'"
t "AC6 the summarizer compiles"                "PYTHONPYCACHEPREFIX='$T/pyc' python3 -m py_compile '$R/scripts/orchestrate-progress.py'"

# AC7 — written where people look
t "AC7 AGENTS.md table"                        "grep -q '| .*\`epe-orchestrator\`' '$R/AGENTS.md'"
t "AC7 AGENTS.md map"                          "grep -q 'epe-autopilot · epe-orchestrator' '$R/AGENTS.md'"
t "AC7 skills README"                          "grep -q '\`epe-orchestrator\`' '$R/.agents/skills/README.md'"
t "AC7 epe-autopilot points to it"             "grep -q 'epe-orchestrator' '$R/.agents/skills/epe-autopilot/SKILL.md'"
t "AC7 docs/epe-cycle.md"                      "grep -q '/epe-orchestrator' '$R/docs/epe-cycle.md'"
t "AC7 Makefile recipe"                        "grep -q '^orchestrate:' '$R/Makefile'"
hint() {  # hint <prompt> <expected 1|0>
  python3 - "$R" "$1" "$2" <<'PY'
import json, re, sys
r, p, want = sys.argv[1], sys.argv[2].lower(), sys.argv[3]
rules = [h for h in json.load(open(f"{r}/harness.json")).get("skill_hints", []) if h["skill"] == "epe-orchestrator"]
got = "1" if rules and re.search(rules[0]["pattern"], p, re.I) else "0"
sys.exit(0 if got == want else 1)
PY
}
for p in "tú serías el orquestador de orquestadores" "configurar una skill de autonomía con modo headless" "delegate this to a headless session"; do
  if hint "$p" 1; then ok "AC7 hint fires: $p"; else no "AC7 hint fires: $p"; fi
done
for p in "revisa el PR 12" "fix a typo in the README"; do
  if hint "$p" 0; then ok "AC7 hint silent: $p"; else no "AC7 hint silent: $p"; fi
done
t "AC7 VERSION 0.4.6"                          "grep -qx 0.4.6 '$R/VERSION'"
t "AC7 harness.json 0.4.6"                     "grep -q '\"harness_version\": \"0.4.6\"' '$R/harness.json'"
t "AC7 changelog fragment"                     "ls '$R'/changelog.d/2026-11-01-*orchestrat*.md"
t "AC7 meta-improvement applied"               "grep -lx 'status: applied' '$R'/memory/meta-improvements/2026-11-01-*orchestrat*.md"
exit $fail
