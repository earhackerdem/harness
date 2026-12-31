#!/usr/bin/env bash
# C-36: the mock is approved before anything else is programmed. Feeds real hooks in a temp repo. No network, no model.
# Usage: check.sh <harness root>. Exits 1 if any case is wrong. /bin/bash 3.2 safe.
set -u
R=$(cd "$1" && pwd); fail=0
unset CLAUDECODE CLAUDE_CODE_SESSION_ATTENDED CLAUDE_CODE_ENTRYPOINT HARNESS_PROFILE HARNESS_ROLE CLAUDE_PROJECT_DIR CURSOR_PROJECT_DIR
ok() { printf 'ok     %s\n' "$1"; }
no() { printf 'WRONG  %s\n' "$1"; fail=1; [ -z "${2:-}" ] || printf '%s\n' "$2" | head -6 | cut -c1-300 | sed 's/^/         /'; }
has() { case "$2" in *"$3"*) ok "$1";; *) no "$1" "$2";; esac; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; T=$(cd "$T" && pwd -P)
export HOME="$T" GIT_CONFIG_NOSYSTEM=1 PYTHONPYCACHEPREFIX="$T/pyc" TMPDIR="$T"
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
C=changes/C-01-x

mk() {  # mk <name> <Screens line or ""> [nomock] → a fresh repo in $P with an active change and its plan
  P="$T/$1"; mkdir -p "$P/.claude" "$P/$C" "$P/.epe" "$P/frontend/src" "$P/frontend/mock" "$P/backend"
  cp -R "$R/.claude/hooks" "$P/.claude/hooks"; cp -R "$R/scripts" "$P/scripts"
  local m=', "mock": {"paths": ["frontend/"]}'; [ "${3:-}" = nomock ] && m=
  printf '{"changes_dir":"changes","code":["frontend/","backend/"]%s}\n' "$m" > "$P/harness.json"
  echo "$C" > "$P/.epe/active"
  printf '# Plan\n\nStatus: DRAFT\n%s\n' "$2" > "$P/$C/plan.md"
  printf '{"slug":"x","version":1,"codigo":["frontend/src/a.tsx"]}\n' > "$P/frontend/mock/revision-x.json"
  echo one > "$P/frontend/src/a.tsx"
  git -C "$P" init -q
}
S='Screens: frontend/mock/revision-x.json'
N=0
payload() { N=$((N+1)); python3 -c 'import json,sys
k,cwd,a,sid=sys.argv[1:]
d={"cwd":cwd,"session_id":sid}
d.update({"prompt":a,"hook_event_name":"UserPromptSubmit"} if k=="prompt" else {"tool_name":"Write","tool_input":{"file_path":cwd+"/"+a,"content":"x"}})
print(json.dumps(d))' "$1" "$P" "$2" "c36-$$-$N"; }
say() { payload prompt "$1" | (cd "$P" && python3 .claude/hooks/approvals.py) >/dev/null 2>&1; }
edit() {  # edit <label> <BLOCK|WARN|ALLOW> <relpath> [needle]
  local out got
  out=$(payload edit "$3" | (cd "$P" && HARNESS_PROFILE=$PROF python3 .claude/hooks/gate-plan.py) 2>&1)
  case "$out" in "") got=ALLOW;; *'"deny"'*) got=BLOCK;; *additionalContext*) got=WARN;; *) got=OTHER;; esac
  if [ "$got" != "$2" ]; then no "$1 [$PROF] (got $got, want $2)" "$out"; return; fi
  if [ -n "${4:-}" ]; then has "$1 [$PROF]" "$out" "$4"; else ok "$1 [$PROF]"; fi
}
approve_plan() { python3 - "$P/$C/plan.md" <<'PY'
import sys,re; p=sys.argv[1]; t=open(p).read(); open(p,"w").write(t.replace("Status: DRAFT","Status: APPROVED"))
PY
say "plan approved"; }

for PROF in supervised autonomous; do
  mk "a1$PROF" "$S"
  edit "AC1 screen editable in mock phase" ALLOW frontend/src/a.tsx
  edit "AC1 backend blocked" BLOCK backend/a.py "mock gate"
  approve_plan
  edit "AC2 plan approved is not enough" BLOCK backend/a.py "apruebo el mock x"
  say "no apruebo el mock x"
  edit "AC3 a negation approves nothing" BLOCK backend/a.py
  say "Apruebo el mock otro"
  edit "AC3 another slug approves nothing" BLOCK backend/a.py
  printf -- '---\nmock: x\n---\n' > "$P/frontend/mock/x.aprobado.md"
  edit "AC3 an approval file alone opens nothing" BLOCK backend/a.py
  say $'Apruebo el mock x · v1 (huella 0123456789ab). Aprobado por: Saúl.\nRegistro: make mock-aprobar-app SLUG=x APROBADO_POR="Saúl"'
  edit "AC3 the person's words open it" ALLOW backend/a.py

  mk "a4$PROF" ""
  edit "AC4 no Screens line" BLOCK backend/a.py "Screens:"
  mk "a4b$PROF" "Screens: <path to REVISION.json | none — reason>"
  edit "AC4 the template placeholder is not a declaration" BLOCK backend/a.py "Screens:"
  mk "a4c$PROF" "Screens: none — only backend"; approve_plan
  edit "AC4 none: the plan gate rules" ALLOW backend/a.py
  edit "AC4 none: touching a screen contradicts the plan" BLOCK frontend/src/a.tsx "Screens: none"

  mk "a9$PROF" "$S"; approve_plan
  say "sigue así, sin mock"
  edit "AC9 sin mock" ALLOW backend/a.py
  mk "a9b$PROF" "$S"; say "/epe-autopilot agrega el filtro, sin mock"; approve_plan
  edit "AC9 sin mock in the autopilot request" ALLOW backend/a.py
  mk "a9c$PROF" "$S"; approve_plan; say "no quiero quedarme sin mock de datos"
  edit "AC9 the words inside a sentence skip nothing" BLOCK backend/a.py
  mk "a9d$PROF" "$S"; say "/epe-autopilot agrega el filtro"
  edit "AC9 a delegation does not approve the mock" BLOCK backend/a.py "mock gate"
done

PROF=supervised; mk a5 "" nomock; approve_plan
edit "AC5 without the key, as before" ALLOW backend/a.py

PROF=supervised; mk arch "$S"; approve_plan; say "apruebo el mock x"
mkdir -p "$P/changes/_archive"; mv "$P/$C" "$P/changes/_archive/C-01-x"; echo changes/_archive/C-01-x > "$P/.epe/active"
edit "an archived change keeps its mock approval" ALLOW backend/a.py

for PROF in supervised autonomous; do
  mk "a6$PROF" "$S"; approve_plan
  printf 'x = 1\n' > "$P/backend/a.py"; git -C "$P" add backend/a.py
  out=$(cd "$P" && HARNESS_PROFILE=$PROF python3 scripts/precommit-gate.py 2>&1); rc=$?
  if [ "$rc" = 1 ]; then has "AC6 pre-commit blocks [$PROF]" "$out" "mock gate"; else no "AC6 pre-commit blocks [$PROF] (rc=$rc)" "$out"; fi
done

PROF=supervised; mk a8 "$S"; say "apruebo el mock x"
printf '# v\n' > "$P/$C/validation.md"
out=$(cd "$P" && python3 scripts/validation-check.py $C 2>&1)
case "$out" in *"screens changed"*) no "AC8 silent when nothing changed" "$out";; *) ok "AC8 silent when nothing changed";; esac
echo two > "$P/frontend/src/a.tsx"
out=$(cd "$P" && python3 scripts/validation-check.py $C 2>&1)
line=$(printf '%s\n' "$out" | grep 'screens changed')
has "AC8 warns with the file" "$line" "frontend/src/a.tsx"
has "AC8 it is a warning, not a problem" "$line" "⚠"

g() { if grep -q -- "$2" "$R/$1"; then ok "AC7 $1 says «$2»"; else no "AC7 $1 says «$2»"; fi; }
for f in .agents/skills/epe-2-plan/SKILL.md .agents/skills/epe-0-new/templates/openspec/design.md \
         .agents/skills/epe-0-new/templates/development/plan.md .agents/skills/epe-autopilot/SKILL.md AGENTS.md CLAUDE.md docs/mock-in-app.md; do
  g "$f" "Screens:"
done
g .agents/skills/epe-autopilot/SKILL.md "drastic"
g .agents/skills/epe-2-plan/SKILL.md "mock-in-app"
exit $fail
