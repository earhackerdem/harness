#!/usr/bin/env bash
# C-19: reproducible check for the optional model profile (scripts/model-profile.py), the browser-runner agent and the
# orchestrator's turn rule, report and cost per run. No model is called: a throwaway git repo with a worktree, a fake `claude`
# and child transcripts rebuilt in the shape of odoo-harness's F, H and A0 runs (2026-11-01). Usage: check.sh <harness root>.
# Exits 1 if any case is wrong. Runs on bash 3.2.
set -u
R=$(cd "$1" && pwd); M="$R/scripts/model-profile.py"; S="$R/scripts/orchestrate.sh"; K="$R/.agents/skills/epe-orchestrator"
A="$R/.claude/agents/browser-runner.md"; D="$R/docs/models.md"; N="$R/memory/research/models-and-cost.md"; fail=0
B=/bin/bash; [ -x "$B" ] || B=bash
ok() { printf 'ok     %s\n' "$1"; }
no() { printf 'WRONG  %s\n' "$1"; fail=1; }
t() { if eval "$2" >/dev/null 2>&1; then ok "$1"; else no "$1"; fi; }
has() { case "$2" in *"$3"*) ok "$1";; *) no "$1";; esac; }       # has <case> <text> <needle>
hasnt() { case "$2" in *"$3"*) no "$1";; *) ok "$1";; esac; }
gq() { grep -qF -- "$2" "$1" 2>/dev/null; }                        # gq <file> <fixed string>
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
T=$(cd "$T" && pwd -P)
unset ANTHROPIC_MODEL DISABLE_TELEMETRY CLAUDE_CODE_DISABLE_ADVISOR_TOOL CLAUDE_CODE_SUBAGENT_MODEL_FORCE

# a project: committed settings.json and harness.json, a local file with one permission
P="$T/proj"; mkdir -p "$P/.claude"
printf '{"hooks": {}}\n' > "$P/.claude/settings.json"; printf '{"name": "p"}\n' > "$P/harness.json"
printf '.claude/settings.local.json\n' > "$P/.gitignore"
git -C "$P" init -q -b main && git -C "$P" config user.email t@t && git -C "$P" config user.name t
git -C "$P" add -A && git -C "$P" commit -qm base
L="$P/.claude/settings.local.json"
printf '{"permissions": {"allow": ["Bash(ls)"]}}\n' > "$L"
cp "$P/.claude/settings.json" "$T/settings.before"; cp "$P/harness.json" "$T/harness.before"
mp() { (cd "${MP_CWD:-$P}" && python3 "$M" "$@" 2>&1); }
key() { python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); v=d
for k in sys.argv[2].split("."): v=v.get(k) if isinstance(v, dict) else None
print(json.dumps(v))' "$1" "$2" 2>/dev/null; }

# AC1 — an optional model profile, per machine
out=$(mp economy); rc=$?
[ "$rc" = 0 ] && ok "AC1.1 economy exits 0" || no "AC1.1 economy exits 0 (rc $rc: $out)"
t "AC1.1 model: sonnet"                         "[ \"\$(key '$L' model)\" = '\"sonnet\"' ]"
t "AC1.1 advisorModel: opus"                    "[ \"\$(key '$L' advisorModel)\" = '\"opus\"' ]"
t "AC1.1 the permission kept"                   "[ \"\$(key '$L' permissions.allow)\" = '[\"Bash(ls)\"]' ]"
out=$(mp show)
has "AC1.9 show prints model: sonnet"           "$out" "model: sonnet"
has "AC1.9 show prints advisorModel: opus"      "$out" "advisorModel: opus"
out=$(grep -E '^model-profile:' "$R/Makefile")
has "AC1.9 the recipe exists with its help"     "$out" "## "
out=$(make -s -C "$R" model-profile 2>&1); rc=$?   # bare: show, read-only (this checkout's own local file)
t "AC1.9 bare make model-profile shows"         "[ '$rc' = 0 ] && printf '%s' \"\$out\" | grep -q '^model: ' && printf '%s' \"\$out\" | grep -q '^advisorModel: '"
cp "$L" "$T/local.eco"; mp economy >/dev/null
t "AC1.4 economy twice: byte-identical"         "cmp -s '$L' '$T/local.eco'"
out=$(mp default); rc=$?
[ "$rc" = 0 ] && ok "AC1.2 default exits 0" || no "AC1.2 default exits 0 (rc $rc: $out)"
t "AC1.2 model gone"                            "[ \"\$(key '$L' model)\" = null ]"
t "AC1.2 advisorModel gone"                     "[ \"\$(key '$L' advisorModel)\" = null ]"
t "AC1.2 the permission kept"                   "[ \"\$(key '$L' permissions.allow)\" = '[\"Bash(ls)\"]' ]"
out=$(mp show)
has "AC1.2 show says unset"                     "$out" "(unset)"
printf '{"model": "opus", "advisorModel": "opus"}\n' > "$L"
out=$(mp default)
t "AC1.3 a hand-set model is kept"              "[ \"\$(key '$L' model)\" = '\"opus\"' ]"
has "AC1.3 … and named"                         "$out" "kept"
t "AC1.3 advisorModel (economy's value) removed" "[ \"\$(key '$L' advisorModel)\" = null ]"
out=$(mp economy)
has "AC1.3 economy names the value it replaces" "$out" "opus"
rm -f "$L"; out=$(mp default); rc=$?
t "AC1.4 default with no file writes nothing"   "[ '$rc' = 0 ] && [ ! -e '$L' ]"
rm -rf "$T/bare"; mkdir -p "$T/bare"; git -C "$T/bare" init -q -b main
out=$(MP_CWD="$T/bare" mp economy); rc=$?
t "AC1.4 no .claude/ folder: created with the two keys" "[ '$rc' = 0 ] && [ \"\$(key '$T/bare/.claude/settings.local.json' model)\" = '\"sonnet\"' ]"
printf '{"permissions": {"allow": ["Bash(ls)"]}}\n' > "$L"; cp "$L" "$T/local.ok"
out=$(mp cheap); rc=$?
t "AC1.5 an unknown value exits 2"              "[ '$rc' = 2 ] && cmp -s '$L' '$T/local.ok'"
has "AC1.5 … naming the valid ones"             "$out" "economy"
printf '{"model": ' > "$L"; cp "$L" "$T/local.bad"
out=$(mp economy); rc=$?
t "AC1.5 broken JSON exits 2, file untouched"   "[ '$rc' = 2 ] && cmp -s '$L' '$T/local.bad'"
hasnt "AC1.5 … with no traceback"               "$out" "Traceback"
printf '[]\n' > "$L"; out=$(mp economy); rc=$?
t "AC1.5 a JSON that is not an object exits 2"  "[ '$rc' = 2 ] && [ \"\$(cat '$L')\" = '[]' ]"
printf '{"permissions": {"allow": ["Bash(ls)"]}}\n' > "$L"; cp "$L" "$T/local.ok"
chmod 500 "$P/.claude"; out=$(mp economy); rc=$?; chmod 700 "$P/.claude"
t "AC1.10 an unwritable .claude/: exit 2, file untouched" "[ '$rc' = 2 ] && cmp -s '$L' '$T/local.ok'"
hasnt "AC1.10 … with no traceback"              "$out" "Traceback"
mv "$L" "$T/local.held"; chmod 500 "$P/.claude"; out=$(mp economy); rc=$?; chmod 700 "$P/.claude"; mv "$T/local.held" "$L"
t "AC1.10 … also with no file yet: exit 2"      "[ '$rc' = 2 ]"
hasnt "AC1.10 … and no traceback"               "$out" "Traceback"
git -C "$P" worktree add -q -b improve/x "$T/.wt-proj-x" main
out=$(MP_CWD="$T/.wt-proj-x" mp economy); rc=$?
t "AC1.6 from a worktree: the main checkout's file" "[ '$rc' = 0 ] && [ \"\$(key '$L' model)\" = '\"sonnet\"' ]"
t "AC1.6 … and none in the worktree"            "[ ! -e '$T/.wt-proj-x/.claude/settings.local.json' ]"
MP_CWD="$T/.wt-proj-x" mp default >/dev/null
t "AC1.7 settings.json byte-identical"          "cmp -s '$P/.claude/settings.json' '$T/settings.before'"
t "AC1.7 harness.json byte-identical"           "cmp -s '$P/harness.json' '$T/harness.before'"
t "AC1.7 git status clean"                      "[ -z \"\$(git -C '$P' status --porcelain)\" ]"
out=$(cd "$P" && ANTHROPIC_MODEL=opus DISABLE_TELEMETRY=1 CLAUDE_CODE_DISABLE_ADVISOR_TOOL=1 CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1 \
      python3 "$M" economy 2>&1)
for v in ANTHROPIC_MODEL DISABLE_TELEMETRY CLAUDE_CODE_DISABLE_ADVISOR_TOOL CLAUDE_CODE_SUBAGENT_MODEL_FORCE; do
  printf '%s\n' "$out" | grep -q "^warning:.*$v" && ok "AC1.8 warns about $v" || no "AC1.8 warns about $v"
done
out=$(mp economy 2>&1)
hasnt "AC1.8 no warning when none is set"       "$out" "warning:"
mp default >/dev/null
# review round (2026-11-02): what the three finders reproduced
for v in DISABLE_GROWTHBOOK DO_NOT_TRACK CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC CLAUDE_CODE_USE_BEDROCK CLAUDE_CODE_USE_VERTEX \
         CLAUDE_CODE_USE_FOUNDRY; do
  out=$(cd "$P" && env "$v=1" python3 "$M" economy 2>&1); mp default >/dev/null
  printf '%s\n' "$out" | grep -q "^warning:.*$v" && ok "AC1.16 warns about $v" || no "AC1.16 warns about $v"
done
out=$(cd "$P" && DO_NOT_TRACK=0 DISABLE_GROWTHBOOK=false python3 "$M" economy 2>&1); mp default >/dev/null
hasnt "AC1.16 DO_NOT_TRACK=0 / DISABLE_GROWTHBOOK=false leave fetching on: no warning" "$out" "warning:"
printf '{"model": "opus[1m]", "advisorModel": "fable"}\n' > "$L"; cp "$L" "$T/local.hand"
out=$(mp economy); rc=$?
t "AC1.11 economy over hand-set values refuses (exit 2), file untouched" "[ '$rc' = 2 ] && cmp -s '$L' '$T/local.hand'"
has "AC1.11 … naming the value"                 "$out" "opus[1m]"
has "AC1.11 … and how to force it"              "$out" "FORCE=1"
mp default >/dev/null
t "AC1.11 economy → default round trip keeps the hand-set values" "cmp -s '$L' '$T/local.hand'"
out=$(cd "$P" && FORCE=1 python3 "$M" economy 2>&1); rc=$?
t "AC1.11 FORCE=1 replaces them"                "[ '$rc' = 0 ] && [ \"\$(key '$L' model)\" = '\"sonnet\"' ]"
has "AC1.11 … and says default will not restore them" "$out" "not restore"
mp default >/dev/null
out=$(grep -A2 '^model-profile:' "$R/Makefile")
has "AC1.11 the recipe passes FORCE"            "$out" "FORCE"
out=$(make -n -s -C "$R" model-profile MODELS=economy 2>&1)
has "AC1.15 make model-profile MODELS=economy runs economy" "$out" "model-profile.py economy"
out=$(make -n -s -C "$R" model-profile 2>&1)
has "AC1.15 bare make model-profile runs show"  "$out" "model-profile.py show"
mkdir -p "$T/dot"; printf '{"permissions": {"allow": ["Bash(ls)"]}}\n' > "$T/dot/local.json"; chmod 644 "$T/dot/local.json"
rm -f "$L"; ln -s "$T/dot/local.json" "$L"
mp economy >/dev/null
t "AC1.12 a symlinked local file stays a symlink" "[ -L '$L' ]"
t "AC1.12 … its target gets the keys"           "[ \"\$(key '$T/dot/local.json' model)\" = '\"sonnet\"' ]"
t "AC1.12 … and keeps its mode (644)"           "ls -l '$T/dot/local.json' | grep -q '^-rw-r--r--'"
mp default >/dev/null; rm -f "$L"; printf '{"permissions": {"allow": ["Bash(ls)"]}}\n' > "$L"
SG="$T/sep"; git init -q -b main --separate-git-dir "$T/sep.git" "$SG"
out=$(MP_CWD="$SG" mp economy); rc=$?
t "AC1.13 --separate-git-dir: the work tree's file" "[ '$rc' = 0 ] && [ -f '$SG/.claude/settings.local.json' ] && [ ! -e '$T/.claude/settings.local.json' ]"
SUP="$T/super"; git init -q -b main "$SUP" && git -C "$SUP" config user.email t@t && git -C "$SUP" config user.name t
git -C "$SUP" -c protocol.file.allow=always submodule -q add "$P" sub >/dev/null 2>&1
out=$(MP_CWD="$SUP/sub" mp economy); rc=$?
t "AC1.13 a submodule: its own work tree's file" "[ '$rc' = 0 ] && [ -f '$SUP/sub/.claude/settings.local.json' ] && [ ! -e '$SUP/.git/modules/.claude/settings.local.json' ]"
mkdir -p "$P/sub/deep"; out=$(MP_CWD="$P/sub/deep" mp economy); rc=$?
t "AC1.14 from a subdirectory: the root's file" "[ '$rc' = 0 ] && [ ! -e '$P/sub/deep/.claude' ] && [ \"\$(key '$L' model)\" = '\"sonnet\"' ]"
rmdir "$P/sub/deep" "$P/sub"; mp default >/dev/null
printf '{"permissions": {"allow": ["Bash(echo ñandú 🙂)"]}}\n' > "$L"; mp economy >/dev/null
t "AC1.14 non-ASCII in another key is kept verbatim" "grep -qF 'ñandú 🙂' '$L'"
mp default >/dev/null; printf '\377\376' > "$L"; cp "$L" "$T/local.bin"; out=$(mp economy); rc=$?
t "AC1.14 a non-UTF-8 file: exit 2, untouched"  "[ '$rc' = 2 ] && cmp -s '$L' '$T/local.bin'"
printf '{"permissions": {"allow": ["Bash(ls)"]}}\n' > "$L"
out=$(mp economy default); rc=$?; t "AC1.14 two modes at once: exit 2" "[ '$rc' = 2 ]"
out=$(mp --root); rc=$?; t "AC1.14 --root with no directory: exit 2" "[ '$rc' = 2 ]"
mkdir -p "$T/nogit"; out=$(MP_CWD="$T/nogit" mp economy); rc=$?
t "AC1.14 outside git: the folder's own file"   "[ '$rc' = 0 ] && [ -f '$T/nogit/.claude/settings.local.json' ]"

# AC2 — documented with the numbers and with what nobody knows yet
for f in "$D" "$N"; do
  for w in "19.54" "6.32" "9.04" "−68 %" "n = 1" "51.6 M" "51.8 M" "/usage"; do
    t "AC2.1 $(basename "$f") says $w"           "gq '$f' '$w'"
  done
done
t "AC2.2 docs: the targeted variant is not measured" "grep -i 'browser-runner' '$D' | grep -qi 'not measured'"
t "AC2.2 docs: the Pro limit is not known"     "grep -i 'pro' '$D' | grep -qi 'not known'"
for u in "code.claude.com/docs/en/advisor" "code.claude.com/docs/en/sub-agents" "code.claude.com/docs/en/settings-reference" \
         "code.claude.com/docs/en/model-config"; do
  t "AC2.3 research cites $u"                   "gq '$N' '$u'"
done
t "AC2.3 research is dated 2026-11-02"         "gq '$N' '2026-11-02'"
t "AC2.4 docs: the Sonnet 5.5 pairing"         "gq '$D' 'Opus 5 or later'"
t "AC2.4 docs: Haiku 4.5 vs 5.5 nuance"        "gq '$D' 'Haiku 4.5'"
t "AC2.4 docs: subagents inherit the advisor"  "grep -qi 'inherit the advisor\|inherits the advisor\|inherit the configured advisor' '$D'"
t "AC2.4 docs: DISABLE_TELEMETRY"              "gq '$D' 'DISABLE_TELEMETRY'"
t "AC2.4 docs: _FORCE overrides model:"        "gq '$D' 'CLAUDE_CODE_SUBAGENT_MODEL_FORCE'"
for f in "$D" "$N"; do
  for w in DISABLE_GROWTHBOOK DO_NOT_TRACK CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC; do
    t "AC2.5 $(basename "$f") lists $w"          "gq '$f' '$w'"
  done
  t "AC2.5 $(basename "$f"): no Haiku-can't-advise line without the 4.5 nuance" \
    "! grep -iE \"haiku[^.]*(can.t|cannot)[^.]*advis\" '$f' | grep -v '4\\.5' | grep -q ."
  t "AC2.5 $(basename "$f"): no «same clicks» (C1 applied 12 steps, A1 18)" "! grep -qi 'same clicks' '$f'"
done
t "AC2.5 docs: /advisor and /model write user settings, which the local file outranks" \
  "grep -i '/advisor' '$D' | grep -qi 'user settings'"
t "AC2.5 no absolute home path in the change or the docs" \
  "! grep -rqF '/Users/' '$R/changes/C-19-perfil-de-modelos' '$D' '$N' --exclude=check.sh"

# AC3 — a Haiku agent for clicks, and only for clicks
fm=$(sed -n '2,/^---$/p' "$A" 2>/dev/null)
has "AC3.1 name: browser-runner"               "$fm" "name: browser-runner"
has "AC3.1 model: haiku"                       "$fm" "model: haiku"
tools=$(printf '%s\n' "$fm" | sed -n 's/^tools: //p')
has "AC3.1 tools: Bash"                        "$tools" "Bash"
has "AC3.1 tools: the browser tool"            "$tools" "mcp__claude-in-chrome__*"
case ", $tools," in *", Edit,"*) no "AC3.2 no Edit";; *) ok "AC3.2 no Edit";; esac
case ", $tools," in *", Agent,"*) no "AC3.2 no Agent";; *) ok "AC3.2 no Agent";; esac
for x in MultiEdit NotebookEdit; do case ", $tools," in *", $x,"*) no "AC3.2 no $x";; *) ok "AC3.2 no $x";; esac; done
t "AC3.3 the body asks a screenshot per step"  "grep -qi 'screenshot per step' '$A'"
t "AC3.4 docs/validation.md: the hand-off is Claude Code's" "grep 'browser-runner' '$R/docs/validation.md' | grep -q 'Claude Code'"
# AC3.7 — a gate, not only prose: guard-tests lets browser-runner write only under <change>/validation/
G="$T/gt"; mkdir -p "$G/.claude" "$G/changes/C-1/validation" "$G/src"
printf '{"changes_dir": "changes", "code": ["src/"], "tests": []}\n' > "$G/harness.json"
printf 'NAME=t\nROLE=t\nPROFILE=supervised\n' > "$G/.claude/profile.env"
git -C "$G" init -q -b main
gt() {  # gt <role> <file>: the guard-tests hook's answer for a Write by <role>
  printf '{"hook_event_name":"PreToolUse","cwd":"%s","tool_name":"Write","tool_input":{"file_path":"%s","content":"x"}}' "$G" "$2" |
    (cd "$G" && HARNESS_ROLE="$1" HARNESS_PROFILE=supervised python3 "$R/.claude/hooks/guard-tests.py" 2>&1)
}
for f in "src/app.py" "changes/C-1/validation.md" "changes/C-1/story.md" ".claude/settings.json" "memory/journal/x.md"; do
  case "$(gt browser-runner "$G/$f")" in *'"deny"'*|*block*|*BLOCK*) ok "AC3.7 browser-runner cannot write $f";; *) no "AC3.7 browser-runner cannot write $f";; esac
done
for f in "changes/C-1/validation/AC1.1.png" "changes/C-1/validation/AC1.spec.ts"; do
  case "$(gt browser-runner "$G/$f")" in *'"deny"'*|*block*|*BLOCK*) no "AC3.7 browser-runner may write $f";; *) ok "AC3.7 browser-runner may write $f";; esac
done
case "$(gt browser-runner "$T/outside/report.md")" in *'"deny"'*|*block*|*BLOCK*) no "AC3.7 … and outside the project (scratchpad)";; *) ok "AC3.7 … and outside the project (scratchpad)";; esac
case "$(gt '' "$G/src/app.py")" in *'"deny"'*|*block*|*BLOCK*) no "AC3.7 no role: silent";; *) ok "AC3.7 no role: silent";; esac
for w in "verdict" "fix" "product"; do t "AC3.3 the body says $w is not its job" "grep -qi '$w' '$A'"; done
for f in ".agents/skills/epe-3-execute/SKILL.md" ".agents/skills/epe-5-apply/SKILL.md" "docs/validation.md"; do
  t "AC3.4 $f names browser-runner"             "gq '$R/$f' 'browser-runner'"
done
t "AC3.4 epe-3-execute: the main session writes Agent result" "grep 'browser-runner' '$R/.agents/skills/epe-3-execute/SKILL.md' | grep -q 'Agent result'"
t "AC3.5 cold-reader keeps model: sonnet"      "grep -qx 'model: sonnet' '$R/.claude/agents/cold-reader.md'"
t "AC3.5 dod-checker keeps model: sonnet"      "grep -qx 'model: sonnet' '$R/.claude/agents/dod-checker.md'"
t "AC3.5 tester inherits (no model:)"          "! grep -q '^model:' '$R/.claude/agents/tester.md'"
t "AC3.5 implementer inherits (no model:)"     "! grep -q '^model:' '$R/.claude/agents/implementer.md'"
t "AC3.5 settings.json forces no subagent model" "! gq '$R/.claude/settings.json' 'CLAUDE_CODE_SUBAGENT_MODEL'"
for s in epe-1-explore epe-2-plan epe-4-review; do
  t "AC3.6 $s does not route to browser-runner" "! gq '$R/.agents/skills/$s/SKILL.md' 'browser-runner'"
done

# AC4 — a headless child never ends its turn waiting
for f in "$K/brief.md" "$K/SKILL.md"; do
  for w in "never end a turn waiting" "carry on yourself" "BLOCKED"; do
    t "AC4.1 $(basename "$f") says «${w}»"      "grep -qiF -- '$w' '$f'"
  done
done
for w in "1 of 5" "38 min" "11.50"; do t "AC4.2 SKILL.md cites A0: $w" "gq '$K/SKILL.md' '$w'"; done
t "AC4.3 brief: no watcher of your own"        "grep -qiF 'no watcher of your own' '$K/brief.md'"
t "AC4.3 brief: stop it before the report"     "grep -qiF 'stop it before' '$K/brief.md'"
mkdir -p "$T/bin" "$T/fake"
cat > "$T/bin/claude" <<'SH'
#!/bin/sh
for a in "$@"; do printf '%s\n' "$a"; done > "$FAKE_OUT/args"
printf '{"type":"result","subtype":"success","num_turns":1,"duration_ms":1000,"total_cost_usd":0.1,"result":"ok"}\n'
SH
chmod +x "$T/bin/claude"
printf 'brief\n' > "$T/brief.md"; O="$T/orq"
run() { (cd "$T" && PATH="$T/bin:$PATH" ORCH_DIR="$O" ORCH_POLL_S=1 FAKE_OUT="$T/fake" "$@"); }
run env ORCH_ADVISOR=opus "$B" "$S" launch "$P" "$T/brief.md" adv >/dev/null 2>&1
t "AC4.4 ORCH_ADVISOR=opus → --advisor opus"   "grep -A1 -xF -- '--advisor' '$T/fake/args' | grep -qx opus"
run "$B" "$S" launch "$P" "$T/brief.md" noadv >/dev/null 2>&1
t "AC4.4 without it, no --advisor"             "[ -s '$T/fake/args' ] && ! grep -qxF -- '--advisor' '$T/fake/args'"
t "AC4.4 the skill lists ORCH_ADVISOR"         "gq '$K/SKILL.md' 'ORCH_ADVISOR'"

# AC5/AC6 — progress: the report and the cost per run, on rebuilt transcripts
J="$T/jl"; mkdir -p "$J"
gen() {  # gen <file> <spec>…: spec = res:<turns>:<ms>:<cost>:<lines>:<tag>[:denial] · init · text:<t> · mark (offset here)
  python3 - "$@" <<'PY'
import json, sys
path, out, n = sys.argv[1], [], 0
for spec in sys.argv[2:]:
    kind, _, rest = spec.partition(":")
    if kind == "init":
        out.append({"type": "system", "subtype": "init", "session_id": "sx"})
    elif kind == "text":
        n += 1
        out.append({"type": "assistant", "session_id": "sx", "message": {"id": "m%d" % n, "usage": {"output_tokens": 1},
                    "content": [{"type": "text", "text": rest}]}})
    elif kind == "mark":
        out.append("MARK")
    else:
        p = rest.split(":")
        turns, ms, cost, lines, tag = int(p[0]), int(p[1]), float(p[2]), int(p[3]), p[4]
        body = "\n".join(["%s line %d" % (tag, i + 1) for i in range(lines)]) if lines else ""
        ev = {"type": "result", "subtype": "success", "is_error": False, "session_id": "sx", "num_turns": turns,
              "duration_ms": ms, "total_cost_usd": cost, "result": body}
        if len(p) > 5:
            ev["permission_denials"] = [{"tool_name": "Bash", "tool_input": {"command": p[5]}}]
        out.append(ev)
off = 0
with open(path, "wb") as f:
    for ev in out:
        if ev == "MARK":
            off = f.tell()
            continue
        f.write((json.dumps(ev) + "\n").encode())
print(off)
PY
}
prog() { python3 "$R/scripts/orchestrate-progress.py" "$J/$1.jsonl" ${2:+"$2"} 2>&1; }
off=$(gen "$J/F.jsonl" init "text:trabajo" "res:114:720000:6.7637:32:LAUNCH-REPORT" mark init "text:sigo" \
      "res:27:552000:8.1910:25:RESUME-REPORT" init "res:1:0:8.2605:1:WATCHER-REPLY" init "res:1:6000:8.3244:3:CORRECTION")
printf 'cwd=/x\nstarted=s\nbranch_start=main\nresumed=r\noffset=%s\nended=e\nbranch_end=main\ndirty=0\nrc=0\n' "$off" > "$J/F.meta"
out=$(prog F --final)
has "AC5.1 --final prints the resumed run's report"      "$out" "RESUME-REPORT line 25"
has "AC5.1 … then the later replies, marked"             "$out" "later reply"
has "AC5.1 … the 1-line reply"                           "$out" "WATCHER-REPLY line 1"
has "AC5.1 … the 3-line reply"                           "$out" "CORRECTION line 3"
case "$out" in *"RESUME-REPORT line 25"*"later reply"*"WATCHER-REPLY"*) ok "AC5.1 the report comes first";; *) no "AC5.1 the report comes first";; esac
hasnt "AC5.2 the launch's report is not printed"         "$out" "LAUNCH-REPORT"
has "AC6.2 the run's own cost"                           "$out" "1.56 USD this run"
has "AC6.2 the session's total"                          "$out" "8.32 USD the session in total"
has "AC6.2 turns and minutes of the run, summed"         "$out" "29 turns · 9.3 min"
gen "$J/A0.jsonl" init "res:55:2292000:11.5035:1:Espero la respuesta del subagente" "res:3:12000:11.5035:1:C-04 aplicado" \
    "res:4:42000:11.5035:1:Confirmado" "res:1:0:11.5035:1:Sigo esperando el lote 2 del subagente." >/dev/null
printf 'cwd=/x\nstarted=s\nbranch_start=main\nrc=0\nbranch_end=main\ndirty=0\n' > "$J/A0.meta"
out=$(prog A0 --final)
has "AC5.3 all short: prints the last one"               "$out" "Sigo esperando el lote 2 del subagente. line 1"
has "AC5.3 … and warns it may have ended waiting"        "$out" "may have ended its turn waiting"
gen "$J/H.jsonl" init "res:181:2982000:25.3507:1:buscadores" "res:1:6000:25.3507:1:F-Security" "res:1:0:25.3507:1:F-Criteria:git push -f" \
    "res:61:1272000:25.3507:36:H-REPORT:gh pr merge 41" >/dev/null
printf 'cwd=/x\nstarted=s\nbranch_start=main\nrc=0\nbranch_end=main\ndirty=0\n' > "$J/H.meta"
out=$(prog H)
has "AC6.1 one run: turns, minutes and cost"             "$out" "244 turns · 71.0 min · 25.35 USD"
hasnt "AC6.1 … never the sum (101.40)"                   "$out" "101.4"
hasnt "AC6.1 … no «this run» suffix without a resume"    "$out" "this run"
n=$(printf '%s\n' "$out" | grep -c '^denied:')
[ "$n" = 2 ] && ok "AC6.5 denials of two results of one run: two lines" || no "AC6.5 two denied: lines (got $n)"
out=$(prog H --final)
has "AC5.1 one run: the report is the 36-line one"       "$out" "H-REPORT line 36"
gen "$J/C17.jsonl" init "res:4:126000:1.2345:1:PR-9" >/dev/null
printf 'cwd=/x\nstarted=s\nbranch_start=main\nrc=0\nbranch_end=main\ndirty=0\n' > "$J/C17.meta"
out=$(prog C17)
has "AC6.3 one result: C-17's line unchanged"            "$out" "success · 4 turns · 2.1 min · 1.23 USD"
hasnt "AC6.3 … no suffix"                                "$out" "this run"
off=$(gen "$J/Z.jsonl" init "res:10:60000:6.00:10:FIRST" mark init "res:5:60000:2.00:10:SECOND")
printf 'cwd=/x\nresumed=r\noffset=%s\nrc=0\nbranch_end=main\nbranch_start=main\ndirty=0\n' "$off" > "$J/Z.meta"
out=$(prog Z)
has "AC6.4 a counter that resets: the run's own total"   "$out" "2.00 USD this run"
hasnt "AC6.4 … never negative"                           "$out" "-4.00"
off=$(gen "$J/R.jsonl" init "res:10:60000:6.00:10:OLD-REPORT" mark init "text:en marcha")
printf 'cwd=/x\nresumed=r\noffset=%s\npid=%s\n' "$off" "$$" > "$J/R.meta"
out=$(prog R --final); rc=$?
t "AC5.4 a resumed run still running: exit 0"            "[ '$rc' = 0 ]"
hasnt "AC5.4 … no old report"                            "$out" "OLD-REPORT"
has "AC5.4 … says it is running"                         "$out" "running"
gen "$J/E.jsonl" init "res:3:1000:0.5:0:EMPTY" >/dev/null
printf 'cwd=/x\nrc=0\nbranch_end=main\nbranch_start=main\ndirty=0\n' > "$J/E.meta"
out=$(prog E --final); rc=$?
t "AC5.4 an empty result: exit 0, no traceback"          "[ '$rc' = 0 ] && ! printf '%s' \"\$out\" | grep -q Traceback"
off=$(gen "$J/X.jsonl" init "res:10:60000:6.00:10:OLD-REPORT" mark)
printf 'cwd=/x\nresumed=r\noffset=%s\nrc=1\nbranch_end=main\nbranch_start=main\ndirty=0\n' "$off" > "$J/X.meta"
out=$(prog X --final)
hasnt "AC5.5 a failed resume: no old report"             "$out" "OLD-REPORT"
has "AC5.5 … ended without a result"                     "$out" "ended without a result"
off=$(gen "$J/W.jsonl" init "res:10:60000:1.00:5:OLD" mark init "res:27:552000:2.00:25:REAL-REPORT" init "res:2:6000:2.10:4:WATCHER-LONG")
printf 'cwd=/x\nresumed=r\noffset=%s\nrc=0\nbranch_end=main\nbranch_start=main\ndirty=0\n' "$off" > "$J/W.meta"
out=$(prog W --final)
has "AC5.6 a later reply longer than 3 lines does not hide the report" "$out" "REAL-REPORT line 25"
has "AC5.6 … and is printed after it, marked"   "$out" "later reply"
case "$out" in *"REAL-REPORT line 25"*"later reply"*"WATCHER-LONG line 4"*) ok "AC5.6 the report first";; *) no "AC5.6 the report first";; esac
off=$(gen "$J/V1.jsonl" init "res:55:60000:1.00:1:Sigo esperando" mark init "res:1:30000:1.50:30:CONTRACT")
printf 'cwd=/x\nresumed=r\noffset=%s\nrc=0\nbranch_end=main\nbranch_start=main\ndirty=0\n' "$off" > "$J/V1.meta"
out=$(prog V1 --final)
has "AC5.7 a 30-line report in 1 turn is a report" "$out" "CONTRACT line 30"
hasnt "AC5.7 … no «ended its turn waiting» warning" "$out" "may have ended its turn waiting"
gen "$J/BL.jsonl" init "res:80:600000:3.00:0:x" >/dev/null
python3 - "$J/BL.jsonl" <<'PY'
import json, sys
p = sys.argv[1]; ev = [json.loads(l) for l in open(p)]
ev[-1]["result"] = "BLOCKED: the deploy needs Saúl's credentials\nDone: story, plan, red"
open(p, "w").write("".join(json.dumps(e) + "\n" for e in ev))
PY
printf 'cwd=/x\nrc=0\nbranch_end=main\nbranch_start=main\ndirty=0\n' > "$J/BL.meta"
out=$(prog BL --final)
has "AC5.8 a two-line BLOCKED is printed"       "$out" "BLOCKED: the deploy"
hasnt "AC5.8 … and not told to resume"          "$out" "may have ended its turn waiting"
t "AC5 the summarizer compiles under 3.8 grammar"        "python3 -c 'import ast,sys; ast.parse(open(sys.argv[1]).read(), feature_version=(3, 8))' '$R/scripts/orchestrate-progress.py'"
t "AC1 the profile compiles under 3.8 grammar"           "python3 -c 'import ast,sys; ast.parse(open(sys.argv[1]).read(), feature_version=(3, 8))' '$M'"

# AC7 — written where people look
t "AC7.1 AGENTS.md map: model-profile"                   "gq '$R/AGENTS.md' 'model-profile'"
t "AC7.1 AGENTS.md map: browser-runner"                  "gq '$R/AGENTS.md' 'browser-runner'"
t "AC7.1 AGENTS.md map: docs models"                     "grep -E '^docs/' '$R/AGENTS.md' | grep -q 'models'"
t "AC7.1 CLAUDE.md § Agents: browser-runner"             "gq '$R/CLAUDE.md' 'browser-runner'"
t "AC7.1 docs/epe-cycle.md: docs/models.md"              "gq '$R/docs/epe-cycle.md' 'docs/models.md'"
t "AC7.1 make help lists model-profile"                  "make -s -C '$R' help 2>/dev/null | grep -q model-profile"
# ≥ 0.4.8, not equal: C-20 and C-21 bump it after this one
t "AC7.2 VERSION ≥ 0.4.8"                                "python3 -c 'import sys;v=tuple(map(int,open(sys.argv[1]).read().split(\".\")));sys.exit(v<(0,4,8))' '$R/VERSION'"
t "AC7.2 harness.json ≥ 0.4.8"                           "python3 -c 'import json,sys;v=tuple(map(int,json.load(open(sys.argv[1]))[\"harness_version\"].split(\".\")));sys.exit(v<(0,4,8))' '$R/harness.json'"
t "AC7.3 changelog fragment"                             "[ -f '$R/changelog.d/2026-11-02-model-profile.md' ]"
t "AC7.3 meta-improvement applied"                       "grep -lx 'status: applied' '$R'/memory/meta-improvements/2026-11-02-*.md | grep -q ."
t "AC7.4 skills-check passes"                            "python3 '$R/scripts/skills-check.py'"
t "AC7.4 this script is bash 3.2 syntax"                 "/bin/bash -n '$0'"

[ "$fail" = 0 ] && echo "C-19: all ok" || echo "C-19: something is WRONG"
exit "$fail"
