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
                      {"pattern": "\\bjust\\s+db-drop\\s+(?!test_)\\S+", "reason": "not a glob"},
                      {"pattern": "\\bmake\\s+drop", "reason": "drops", "deny": ["make drop*", "Bash(make -C * drop*)"]}]}
JSON
printf '.env\n.claude/profile.env\ndatos/\n' > "$P/.gitignore"  # like adopt.sh: no .harness/
printf 'SECRET=1\n' > "$P/.env"; printf 'NAME=Prueba\nROLE=tester\nPROFILE=autonomous\n' > "$P/.claude/profile.env"
printf 'x\n' > "$P/datos/a.txt"
git -C "$P" init -q -b main && git -C "$P" config user.email t@t && git -C "$P" config user.name t
git -C "$P" add -A && git -C "$P" commit -qm base

# AC2 — the forbidden list comes from harness.json
out=$("$B" "$S" deny "$P" 2>"$T/deny.err"); rc=$?; err=$(cat "$T/deny.err")
[ "$rc" = 0 ] && ok "AC2 deny exits 0" || no "AC2 deny exits 0 (rc $rc)"
# no deny rule for git merge since C-22: the guard-commands hook stops a merge onto a protected branch, a glob cannot see the branch
for p in "Bash(gh pr merge *)" "Bash(git push --force*)" "Bash(git push -f *)" "Bash(git push * --force*)" \
         "Bash(git push * -f)" "Bash(git push * -f *)" "Bash(git push * +*)" "Bash(git reset --hard *)" "Bash(git branch -D *)" \
         "Bash(gh repo create *)" "Bash(gh repo delete *)" "Bash(git push * main)" "Bash(git push * *:main)" \
         "Bash(git push * release)" "Bash(git push * *:release *)" "Bash(git -C * reset --hard *)" "Bash(git -C * push * main)" \
         "Bash(*just deploy-*)" "Bash(make drop*)" "Bash(make -C * drop*)"; do
  line "AC2 prints $p" "$out" "$p"
done
if printf '%s\n' "$out" | grep -qxF 'Bash(git merge*)'; then no "AC2 git merge-base stays allowed"; else ok "AC2 git merge-base stays allowed"; fi
has "AC2 names on stderr the regex it cannot convert" "$err" "(?!test_)"
mkdir -p "$T/bare"; out=$("$B" "$S" deny "$T/bare" 2>/dev/null); rc=$?
[ "$rc" = 0 ] && line "AC2 no harness.json: base list, main protected" "$out" "Bash(git push * main)" || no "AC2 no harness.json (rc $rc)"
mkdir -p "$T/empty"; printf '{"protected_branches": [], "blocked_commands": []}\n' > "$T/empty/harness.json"
out=$("$B" "$S" deny "$T/empty" 2>&1); rc=$?
[ "$rc" = 0 ] && line "AC2 empty lists under set -u still print the base" "$out" "Bash(git reset --hard *)" || no "AC2 empty lists (rc $rc: $out)"

# fake claude: records cwd, args and the hooks profile; writes the sample stream; may switch branch
mkdir -p "$T/bin" "$T/fake"
cat > "$T/bin/claude" <<'SH'
#!/bin/sh
echo $$ > "$FAKE_OUT/claude.pid"
pwd -P > "$FAKE_OUT/pwd"
printf '%s\n' "${HARNESS_PROFILE:-}" > "$FAKE_OUT/profile"
for a in "$@"; do printf '%s\n' "$a"; done > "$FAKE_OUT/args"
echo "Ignoring 31 permissions.allow entries from .claude/settings.json: this workspace has not been trusted." >&2
if [ -n "${FAKE_SWITCH:-}" ]; then git switch -qc "$FAKE_SWITCH"; fi
if [ -n "${FAKE_DIRTY:-}" ]; then : > left-behind.txt; fi
case "${FAKE_MODE:-}" in
  fail) echo "Error: session not found" >&2; exit 1;;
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
         "Bash(gh pr merge *)" "Bash(git push * release)" "Bash(*just deploy-*)"; do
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
# since C-22 a clean checkout left on another branch is put back, and the summary says so instead of warning
has "AC4 says: left on another branch, put back" "$out" "left it clean on feat/otra"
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
# ≥ 0.4.6, not equal: the next change that bumps the version must not break this check (C-18 merged after it at 0.4.7)
t "AC7 VERSION ≥ 0.4.6"                        "python3 -c 'import sys;v=tuple(map(int,open(sys.argv[1]).read().split(\".\")));sys.exit(v<(0,4,6))' '$R/VERSION'"
t "AC7 harness.json ≥ 0.4.6"                   "python3 -c 'import json,sys;v=tuple(map(int,json.load(open(sys.argv[1]))[\"harness_version\"].split(\".\")));sys.exit(v<(0,4,6))' '$R/harness.json'"
t "AC7 changelog fragment"                     "ls '$R'/changelog.d/2026-11-01-*orchestrat*.md"
t "AC7 meta-improvement applied"               "grep -lx 'status: applied' '$R'/memory/meta-improvements/2026-11-01-*orchestrat*.md"
# review (one round, three finders): each case reproduced a finding before its fix
gcs() { gc supervised "$(bash_call "$1")"; }
for c in '"grep -nE \"foo|nohup\" x"' '"git commit -m \"docs: explain why nohup is refused\""' \
         '"gh pr create --body \"never run make test & in front\""' '"rg -n setsid scripts"' '"sed -n 1,5p f # run in bg with &"'; do
  o=$(gc autonomous "$(bash_call "$c")")
  if printf '%s' "$o" | grep -q '"deny"'; then no "R1 a quoted or commented word is not a wait: $c"; else ok "R1 a quoted or commented word is not a wait: $c"; fi
done
for c in '"( make test > log 2>&1 & )"' '"make serve & sleep 2 && curl -s localhost:8000"' '"make serve & sleep 2; kill -0 $! && echo up"' \
         '"/usr/bin/nohup make test > log"' '"sleep 300 & ls | grep -c wait"'; do
  o=$(gc autonomous "$(bash_call "$c")")
  case "$o" in *'"deny"'*) ok "R1 refused: $c";; *) no "R1 refused: $c";; esac
done
out=$("$B" "$S" deny "$P" 2>/dev/null)
for p in "Bash(git push * refs/heads/main)" "Bash(git push * *:refs/heads/main)" "Bash(git push *--mirror*)" \
         "Bash(gh * pr merge *)" "Bash(gh api *pulls/*/merge*)" "Bash(gh api */merges*)"; do
  line "R2/R3 deny prints $p" "$out" "$p"
done
for c in "git push origin HEAD:refs/heads/main" "git push --mirror origin" "git -c core.x=y push origin main" "git push -fu origin feat/x" \
         "gh -R o/r pr merge 12" "gh api -X PUT repos/o/r/pulls/12/merge" "gh api repos/o/r/merges -f base=main -f head=x"; do
  case "$(gcs "\"$c\"")" in *'"deny"'*) ok "R2/R3 the hook blocks (supervised): $c";; *) no "R2/R3 the hook blocks (supervised): $c";; esac
done
case "$(gcs '"gh pr view 12 --json mergeable"')" in *'"deny"'*) no "R3 reading mergeable stays allowed";; *) ok "R3 reading mergeable stays allowed";; esac
mkdir -p "$T/rx"; cat > "$T/rx/harness.json" <<'JSON'
{"blocked_commands": [{"pattern": "\\bjust\\s+(compile-apply|staging-\\w+)\\b"},
  {"pattern": "\\bjust\\s+emergency-reset\\b|docker\\s+system\\s+prune"}, {"pattern": "--datos-reales\\b"},
  {"pattern": "\\b(?:cloudflared\\s+(?:tunnel|access)|ngrok\\s+http)\\b"}, {"pattern": "^make\\s+drop$"}]}
JSON
out=$("$B" "$S" deny "$T/rx" 2>&1)
for p in "Bash(*just compile-apply*)" "Bash(*just staging-*)" "Bash(*just emergency-reset*)" "Bash(*docker system prune*)" \
         "Bash(*--datos-reales*)" "Bash(*cloudflared tunnel*)" "Bash(*cloudflared access*)" "Bash(*ngrok http*)" "Bash(make drop)"; do
  line "R7 to_glob, unanchored and with alternatives: $p" "$out" "$p"
done
G2="$T/origin.git"; git init -q --bare -b main "$G2" && git -C "$P" push -q "$G2" main 2>/dev/null
git clone -q "$G2" "$T/clon" 2>/dev/null
(cd "$T/clon" && "$B" "$S" worktree c4 improve/z >/dev/null 2>&1)
t "R4 the worktree branch does not track origin/main" "! git -C '$T/.wt-clon-c4' rev-parse --abbrev-ref '@{u}'"
run env FAKE_MODE=fail "$B" "$S" resume A "$T/brief.md" > "$T/r5.out" 2>&1
out=$(cat "$T/r5.out")
hasnt "R5 a failed resume does not show the old result" "$out" "RESULT: success"
has "R5 … it says it ended without a result" "$out" "ended without a result"
out=$(run "$B" "$S" progress A --final 2>&1)
hasnt "R5 … nor the old delivery contract" "$out" "pull/9"
out=$(run env FAKE_MODE=busy ORCH_HEARTBEAT_S=2 ORCH_STALL_S=20 "$B" "$S" launch "$P" "$T/brief.md" V 2>&1)
has "R6 (setup) heartbeat first" "$out" "HEARTBEAT"
i=0; while ! grep -q '^rc=' "$O/V.meta" 2>/dev/null && [ $i -lt 20 ]; do sleep 1; i=$((i + 1)); done
out=$(run env ORCH_HEARTBEAT_S=5 "$B" "$S" wait 2>&1)
line "R6 a child that ended between waits → FINISHED, not IDLE" "$out" "FINISHED V"
out=$(run env ORCH_HEARTBEAT_S=5 "$B" "$S" wait 2>&1)
has "R6 … reported once: the next wait is IDLE" "$out" "IDLE"
out=$(cd "$T" && ORCH_DIR=nowhere "$B" "$S" wait V 2>&1); rc=$?
[ "$rc" = 2 ] && ok "R6 wait <name> with no ORCH_DIR is an error" || no "R6 wait <name> with no ORCH_DIR is an error (rc $rc: $out)"
mkdir -p "$P/my dir" && printf 'x\n' > "$P/my dir/a" && printf 'my dir/\n' >> "$P/.gitignore" && git -C "$P" commit -qam "ignore my dir"
out=$(cd "$P" && "$B" "$S" worktree c5 improve/sp --link "my dir" --link datos/ 2>&1); rc=$?
t "R8 --link with a space and a trailing slash" "[ '$rc' = 0 ] && [ -L '$T/.wt-proj-c5/my dir' ] && [ -L '$T/.wt-proj-c5/datos' ]"
out=$(cd "$P" && "$B" "$S" worktree c6 improve/nope --link nope 2>&1); rc=$?
t "R8 a bad --link fails before creating anything" "[ '$rc' = 2 ] && [ ! -e '$T/.wt-proj-c6' ] && ! git -C '$P' rev-parse -q --verify refs/heads/improve/nope"
out=$(run "$B" "$S" stop F 2>&1)
has "R9 stop on a finished child says so" "$out" "already finished"
t "R9 … and keeps its rc" "[ \"\$(sed -n 's/^rc=//p' '$O/F.meta' | tail -n 1)\" = 0 ]"
run env FAKE_MODE=hang ORCH_STALL_S=2 "$B" "$S" launch "$P" "$T/brief.md" H2 >/dev/null 2>&1
cp=$(cat "$T/fake/claude.pid"); run "$B" "$S" stop H2 >/dev/null 2>&1
t "R10 stop kills the child itself (its process group), not only the launcher" "! kill -0 $cp"
out=$(run env ORCH_HEARTBEAT_S=5000 "$B" "$S" wait V 2>&1)
has "R11 the cap is the value used" "$out" "heartbeat 900 s"
run env FAKE_DIRTY=1 "$B" "$S" launch "$P" "$T/brief.md" W >/dev/null 2>&1; rm -f "$P/left-behind.txt"
out=$(run "$B" "$S" progress W 2>&1)
has "R12 a dirty tree at the end is warned" "$out" "dirty files"
run env ORCH_DIR="$P/.harness/orchestrate" "$B" "$S" launch "$P" "$T/brief.md" X1 >/dev/null 2>&1
t "R13 ORCH_DIR inside the checkout leaves git status clean" "[ -z \"\$(git -C '$P' status --porcelain)\" ]"
out=$(run env ORCH_DIR="$P/.harness/orchestrate" "$B" "$S" launch "$P" "$T/brief.md" X2 2>&1)
has "R13 … and the next launch there is not refused as dirty" "$out" "FINISHED X2"
t "R14 the child's stderr is not masked by the deny notes" "head -n 1 '$O/A2.err' | grep -q 'not been trusted'"
out=$("$B" "$S" 2>&1)
hasnt "R15 the help shows no code" "$out" "set -euo"
prof=$(printf '{"cwd":"%s","hook_event_name":"SessionStart"}' "$P" | HARNESS_PROFILE=supervised python3 "$R/.claude/hooks/profile.py")
has "R16 a forced profile says where it came from" "$prof" "HARNESS_PROFILE"
t "R17 the skill: a stalled child is stopped, then resumed" "grep -qF 'stop <n>\`, then \`resume' '$K/SKILL.md'"
t "R18 CLAUDE.md names setsid"                 "grep -q 'setsid' '$R/CLAUDE.md'"
t "R18 docs/epe-cycle.md guardrails name the wait rule" "sed -n '/^## Guardrails/,\$p' '$R/docs/epe-cycle.md' | grep -q run_in_background"
exit $fail
