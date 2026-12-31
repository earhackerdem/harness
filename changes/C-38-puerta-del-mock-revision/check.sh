#!/usr/bin/env bash
# C-38: the confirmed findings of the adversarial review of the mock gate (PR #29). Feeds real hooks in a temp repo. No network, no model.
# Usage: check.sh <harness root>. Exits 1 if any case is wrong. /bin/bash 3.2 safe.
set -u
R=$(cd "$1" && pwd); fail=0
unset CLAUDECODE CLAUDE_CODE_SESSION_ATTENDED CLAUDE_CODE_ENTRYPOINT HARNESS_PROFILE HARNESS_ROLE CLAUDE_PROJECT_DIR CURSOR_PROJECT_DIR
ok() { printf 'ok     %s\n' "$1"; }
no() { printf 'WRONG  %s\n' "$1"; fail=1; [ -z "${2:-}" ] || printf '%s\n' "$2" | head -6 | cut -c1-300 | sed 's/^/         /'; }
has() { case "$2" in *"$3"*) ok "$1";; *) no "$1" "$2";; esac; }
T=$(mktemp -d); trap 'rm -rf "${T:?}"' EXIT; T=$(cd "$T" && pwd -P)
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


records() { grep -c "\"kind\": *\"$1\"" "$P/.git/harness/approvals.jsonl" 2>/dev/null || true; }
K=0
says_none() {  # says_none <kind> <label> <prompt>
  K=$((K+1)); mk "n$K" "$S"; approve_plan; say "$3"; if [ "$(records "$1")" = 0 ] || [ -z "$(records "$1")" ]; then ok "M1 $2"; else no "M1 $2"; fi; }
says_one() { K=$((K+1)); mk "y$K" "$S"; approve_plan; say "$3"; if [ "$(records "$1")" = 1 ]; then ok "$2"; else no "$2"; fi; }

PROF=supervised
for t in "no te apruebo el mock x" "Nunca apruebo el mock x sin verlo" "¿Apruebo el mock x o falta algo?" "no  apruebo el mock x" \
         $'no\napruebo el mock x' "si apruebo el mock x, ¿qué pasa?" "Si arreglas el botón, apruebo el mock x" \
         "apruebo el mock x, pero cambia el botón" 'el hook dice: they write "apruebo el mock x" (or "sin mock" to skip it).' \
         "I don't think I approve mock x"; do says_none mock "not an approval: $t" "$t"; done
for t in "apruebo el mock x" "Ok, apruebo el mock x." "sí, apruebo el mock «x»" "Se ve bien. Apruebo el mock x" "I approve mock x" \
         "Apruebo el mock x · v1 (huella abc). Aprobado por: Saúl."; do says_one mock "approval: $t" "$t"; done
for t in "No quiero, sin mock" "this is not OK, without mock" "No pienso hacerlo: sin mock." "¿con o sin mock?" \
         "/epe-autopilot arregla que no arranca sin mock"; do says_none mock-waiver "not a waiver: $t" "$t"; done
for t in "sin mock" "hazlo sin mock" "ok, without mock." "sigue así, sin mock"; do says_one mock-waiver "M2 waiver: $t" "$t"; done

for PROF in supervised autonomous; do
  mk "m2$PROF" "$S"; say "/epe-autopilot agrega el filtro sin mock"; approve_plan
  edit "M2 autopilot request ending in «sin mock»" ALLOW backend/a.py
  mkdir -p "$P/changes/C-02-y"; printf '# Plan\n\nStatus: APPROVED\n%s\n' "$S" > "$P/changes/C-02-y/plan.md"; echo changes/C-02-y > "$P/.epe/active"
  edit "M3 the waiver does not reach another change" BLOCK backend/a.py "mock gate"
  echo "$C" > "$P/.epe/active"; say "/epe-autopilot sigue"
  edit "M3 and it stays with its change" ALLOW backend/a.py

  mk "m4$PROF" "$S   <!-- the mock gate (harness.json → mock) -->"; approve_plan; say "apruebo el mock x"
  edit "M4 the template line with its comment" ALLOW backend/a.py
  mk "m4b$PROF" 'Screens: `frontend/mock/revision-x.json`'; approve_plan; say "apruebo el mock x"
  edit "M4 a backticked path" ALLOW backend/a.py
  mk "m4c$PROF" "Screens: none"; approve_plan
  edit "M4 none needs a reason" BLOCK backend/a.py "Screens:"

  mk "m5$PROF" "Screens: none — backend"; approve_plan
  mkdir -p "$P/changes/_archive"; mv "$P/$C" "$P/changes/_archive/C-01-x"; echo changes/_archive/C-01-x > "$P/.epe/active"
  edit "M5 after archiving, a screen follows the old rules" ALLOW frontend/src/a.tsx

  mk "m6$PROF" "$S"; approve_plan
  printf '{"changes_dir":"changes","code":["frontend/","backend/"],"mock":["frontend/"]}\n' > "$P/harness.json"
  edit "M6 a malformed mock key is not «off»" BLOCK backend/a.py "harness.json → mock"

  mk "m9$PROF" "$S"; printf '{"slug":"revisión-citas","version":1,"codigo":[]}\n' > "$P/frontend/mock/revision-x.json"
  approve_plan; say "apruebo el mock revisión-citas"
  edit "M9 a slug with accents" ALLOW backend/a.py

  mk "m11$PROF" "$S"; approve_plan; say "sin mock"
  mkdir -p "$P/changes/C-09-archive-C-01-x"; printf '# Plan\n\nStatus: APPROVED\n%s\n' "$S" > "$P/changes/C-09-archive-C-01-x/plan.md"
  echo changes/C-09-archive-C-01-x > "$P/.epe/active"
  edit "M11 «archive» in a name inherits nothing" BLOCK backend/a.py

  # test gaps the review found (mutations that stayed green)
  mk "g1$PROF" "$S"; approve_plan; say "apruebo el mock x"
  mkdir -p "$P/changes/C-02-y"; printf '# Plan\n\nStatus: APPROVED\n%s\n' "$S" > "$P/changes/C-02-y/plan.md"; echo changes/C-02-y > "$P/.epe/active"
  edit "G the approval belongs to its change" BLOCK backend/a.py
  mk "g2$PROF" "$S"; approve_plan; say "apruebo el mock x"; echo two > "$P/frontend/src/a.tsx"
  edit "G the approval survives screen edits" ALLOW backend/a.py
  mk "g3$PROF" "Screens: none — backend"
  if [ $PROF = supervised ]; then edit "G none skips no plan gate" BLOCK backend/a.py "plan"; else edit "G none skips no plan gate" WARN backend/a.py; fi
done

PROF=supervised; mk s "$S"; approve_plan
N=$((N+1)); python3 -c 'import json,sys; print(json.dumps({"cwd":sys.argv[1],"session_id":"snap38","source":"startup"}))' "$P" \
  | (cd "$P" && python3 .claude/hooks/profile.py) >/dev/null 2>&1
printf '{"changes_dir":"zz","code":["frontend/","backend/"]}\n' > "$P/harness.json"
out=$(python3 -c 'import json,sys; print(json.dumps({"cwd":sys.argv[1],"session_id":"snap38","tool_name":"Write","tool_input":{"file_path":sys.argv[1]+"/backend/a.py","content":"x"}}))' "$P" \
  | (cd "$P" && HARNESS_PROFILE=autonomous python3 .claude/hooks/gate-plan.py) 2>&1)
has "M7 mid-session changes_dir and mock removal keep the gate" "$out" "mock gate"

mk m7 "$S"; approve_plan; git -C "$P" add -A; git -C "$P" commit -qm base
printf '{"changes_dir":"changes","code":["frontend/","backend/"]}\n' > "$P/harness.json"
printf 'x = 1\n' > "$P/backend/a.py"; git -C "$P" add backend/a.py
out=$(cd "$P" && CLAUDECODE=1 python3 scripts/precommit-gate.py 2>&1); rc=$?
if [ "$rc" = 1 ]; then ok "M7 pre-commit: the agent cannot drop the mock key to commit"; else no "M7 pre-commit drops the gate (rc=$rc)" "$out"; fi

mk m8 "$S"; approve_plan; git -C "$P" symbolic-ref HEAD refs/heads/main; echo 0 > "$P/n.txt"; git -C "$P" add -A; git -C "$P" commit -qm base
git -C "$P" checkout -qb feat/x; echo mine > "$P/n.txt"; git -C "$P" commit -qam mine
git -C "$P" checkout -q main; mkdir -p "$P/backend"; echo 'm = 1' > "$P/backend/m.py"; echo theirs > "$P/n.txt"; git -C "$P" add -A; git -C "$P" commit -qm theirs
git -C "$P" checkout -q feat/x; git -C "$P" merge -q main >/dev/null 2>&1; echo both > "$P/n.txt"; git -C "$P" add n.txt
out=$(cd "$P" && HARNESS_PROFILE=autonomous python3 scripts/precommit-gate.py 2>&1); rc=$?
if [ "$rc" = 0 ]; then ok "M8 a merge of main commits during the mock phase"; else no "M8 merge refused (rc=$rc)" "$out"; fi

says() { if tr '\n' ' ' < "$R/$1" | tr -s ' ' | grep -q -- "$2"; then ok "T2 $1 says «$2»"; else no "T2 $1 says «$2»"; fi; }
says .agents/skills/epe-2-plan/SKILL.md "only \`mock.paths\` can be edited"
says .agents/skills/epe-2-plan/SKILL.md "as its own sentence"
says .agents/skills/epe-autopilot/SKILL.md "drastic"
says .agents/skills/epe-autopilot/SKILL.md "the person reviews both at once"
says docs/mock-in-app.md "as its own sentence"
says AGENTS.md "as its own sentence"
exit $fail
