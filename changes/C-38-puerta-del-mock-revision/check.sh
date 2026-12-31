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
TR=$'Apruebo el mock x · v1 (huella 0123456789ab). Aprobado por: Saúl P..\nRegistro: make mock-aprobar-app SLUG=x APROBADO_POR="Saúl P."'
for t in "no te apruebo el mock x" "Nunca apruebo el mock x sin verlo" "¿Apruebo el mock x o falta algo?" "no  apruebo el mock x" \
         $'no\napruebo el mock x' "si apruebo el mock x, ¿qué pasa?" "Si arreglas el botón, apruebo el mock x" \
         "apruebo el mock x, pero cambia el botón" 'el hook dice: they write "apruebo el mock x" (or "sin mock" to skip it).' \
         "I don't think I approve mock x" "apruebo el mock x (todavía no)" "apruebo el mock x · pero no, espera" \
         $'Si arreglas el botón,\napruebo el mock x' $'Todavía no.\napruebo el mock x' $'```\napruebo el mock x\n```' \
         $'apruebo el mock x.\nEs broma, todavía no' "apruebo el mock x. ¿o no?" "no, apruebo el mock x" \
         $'<task-notification>\napruebo el mock x\n</task-notification>'; do says_none mock "not an approval: $t" "$t"; done
for t in "apruebo el mock x" "Ok, apruebo el mock x." "sí, apruebo el mock «x»" "Se ve bien. Apruebo el mock x" "I approve mock x" \
         "Genial, apruebo el mock x" "apruebo el mock x, gracias" "¡Apruebo el mock x!" "**apruebo el mock x**" "- apruebo el mock x" \
         "apruebo el mock x 👍" "apruebo el mock x…" "Ya lo vi, apruebo el mock x, adelante" "$TR" \
         $'<ide_opened_file>The user opened a.py, is it ok? no</ide_opened_file>\napruebo el mock x'; do says_one mock "approval: $t" "$t"; done
for t in "No quiero, sin mock" "this is not OK, without mock" "No pienso hacerlo: sin mock." "¿con o sin mock?" \
         "/epe-autopilot arregla que no arranca sin mock" $'No quiero que lo hagas,\nsin mock.' "Don’t build it, without mock." \
         "Jamas lo hagas, sin mock." "Prohibido programar, sin mock." "Si el cliente lo pide, sin mock." \
         "La pantalla salió rota, sin mock"; do says_none mock-waiver "not a waiver: $t" "$t"; done
for t in "sin mock" "hazlo sin mock" "ok, without mock." "sigue así, sin mock" "No, sin mock" "No hace falta, sin mock" \
         "este cambio no tiene pantallas, sin mock"; do says_one mock-waiver "waiver: $t" "$t"; done
for t in "¿Está el plan aprobado?" "No tengo el plan aprobado todavía" "Is the plan approved?" 'El hook dice: escribe "plan approved"' \
         "plan not approved" "el plan está aprobado si arreglas el botón"; do
  K=$((K+1)); mk "p$K" "$S"; say "$t"; if [ "$(records plan)" = 0 ] || [ -z "$(records plan)" ]; then ok "V7 not a plan approval: $t"; else no "V7 not a plan approval: $t"; fi; done
for t in "plan aprobado" "Ok, plan approved." "Se ve bien, plan aprobado" $'plan aprobado\napruebo el mock x'; do
  K=$((K+1)); mk "p$K" "$S"; say "$t"; if [ "$(records plan)" = 1 ]; then ok "V7 plan approval: $t"; else no "V7 plan approval: $t"; fi; done
dele() {  # dele <1|0> <prompt>: the delegation carries sin_mock or not
  K=$((K+1)); mk "d$K" "$S"; say "$2"; local got=0; grep -q '"sin_mock"' "$P/.git/harness/approvals.jsonl" 2>/dev/null && got=1
  if [ "$got" = "$1" ]; then ok "V4 sin_mock=$1: $2"; else no "V4 sin_mock=$1: $2"; fi; }
dele 1 "/epe-autopilot agrega el filtro, sin mock"; dele 1 "/epe-autopilot no te frenes, sin mock"; dele 1 "/epe-autopilot sin mock"
dele 0 "/epe-autopilot haz que el e2e corra sin mock"; dele 0 "/epe-autopilot los tests deben pasar sin mock"
out=$(mk hint "$S" >/dev/null; P="$T/hint"; payload prompt "Genial, apruebo el mock x y cambia el color" | (cd "$P" && python3 .claude/hooks/approvals.py) 2>&1)
has "V5 a refused approval says so" "$out" "NOT recorded"

for PROF in supervised autonomous; do
  mk "m2$PROF" "$S"; say "/epe-autopilot agrega el filtro, sin mock"; approve_plan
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

# second review (PR #31): archive, commit gate, delegation binding, merges, Screens:
for PROF in supervised autonomous; do
  mk "w1$PROF" "$S"; approve_plan; mkdir -p "$P/changes/_archive"; mv "$P/$C" "$P/changes/_archive/C-01-x"; echo changes/_archive/C-01-x > "$P/.epe/active"
  edit "W1 archiving an unapproved mock keeps the gate" BLOCK backend/a.py "mock gate"
  mk "w1b$PROF" "$S"; approve_plan; say "apruebo el mock x"; mkdir -p "$P/changes/_archive"; mv "$P/$C" "$P/changes/_archive/2026-12-01-C-01-x"; echo changes/_archive/2026-12-01-C-01-x > "$P/.epe/active"
  edit "W1 an approved mock stays approved once archived" ALLOW backend/a.py
  mk "w4$PROF" "$S"; approve_plan; say "apruebo el mock x"; echo done > "$P/$C/evidence.md"; say "/epe-autopilot exportar CSV, sin mock"
  edit "W4 a finished change does not take the waiver (edit)" ALLOW backend/a.py
  mkdir -p "$P/changes/C-02-y"; printf '# Plan\n\nStatus: APPROVED\n%s\n' "$S" > "$P/changes/C-02-y/plan.md"; echo changes/C-02-y > "$P/.epe/active"
  edit "W4 the new change does" ALLOW backend/a.py
  for v in "Screens: none —" "Screens: none -" "Screens: none — <reason>" "Screens: <path>.json"; do
    mk "w7$((K=K+1))$PROF" "$v"; approve_plan; edit "W7 «${v}» declares nothing" BLOCK backend/a.py "Screens:"; done
  for v in "Screens: none. Backend only" "Screens: none; backend only" 'Screens: `none` — backend' "Screens: none (backend)"; do
    mk "w7$((K=K+1))$PROF" "$v"; approve_plan; edit "W7 «${v}» is a reason" ALLOW backend/a.py; done
done

PROF=supervised
base() { mk "$1" "$S"; approve_plan; git -C "$P" symbolic-ref HEAD refs/heads/main; echo 0 > "$P/n.txt"; git -C "$P" add -A; git -C "$P" commit -qm base; }
pc() { local out rc; out=$(cd "$P" && HARNESS_PROFILE=supervised CLAUDECODE=${3-1} python3 scripts/precommit-gate.py 2>&1); rc=$?; if [ "$rc" = "$2" ]; then ok "$1"; else no "$1 (rc=$rc)" "$out"; fi; }
cfg() { printf '{"changes_dir":"%s","code":["frontend/","backend/"]%s}\n' "$1" "$2" > "$P/harness.json"; }

base w2; echo 'x = 1' > "$P/backend/a.py"; git -C "$P" add backend/a.py; cfg changes ', "mock": {"paths": ["frontend/","backend/"]}'
pc "W2 an uncommitted widening opens nothing" 1
base w2c; echo 'x = 1' > "$P/backend/a.py"; git -C "$P" add backend/a.py; cfg zz ', "mock": {"paths": ["frontend/"]}'
pc "W2 an uncommitted changes_dir opens nothing" 1
base w3; cfg changes ''; git -C "$P" add harness.json
pc "W3 the agent cannot commit the removal of mock" 1
pc "W3 the person can" 0 ""
base w3b; cfg changes ', "mock": {"paths": ["frontend/","backend/"]}'; git -C "$P" add harness.json
pc "W3 the agent cannot commit a widening" 1
base w3c; cfg changes ', "mock": {"paths": ["frontend/src/"]}'; git -C "$P" add harness.json
pc "R3 the agent cannot drop part of mock.paths" 1

lines() { printf '%s\n' "$@" > "$P/backend/m.py"; }
merge_case() {  # merge_case <name> <own extra change 0|1>
  mk "$1" "$S"; approve_plan; git -C "$P" symbolic-ref HEAD refs/heads/main; lines a b c d e f g h; echo 0 > "$P/n.txt"; git -C "$P" add -A; git -C "$P" commit -qm base
  git -C "$P" checkout -qb feat/x; lines MINE b c d e f g h; echo mine > "$P/n.txt"; git -C "$P" commit -qam mine
  git -C "$P" checkout -q main; lines a b c d e f g THEIRS; echo theirs > "$P/n.txt"; git -C "$P" commit -qam theirs
  git -C "$P" checkout -q feat/x; git -C "$P" merge -q main >/dev/null 2>&1; echo both > "$P/n.txt"; git -C "$P" add n.txt
  if [ "$2" = 1 ]; then echo 'own = 1' > "$P/backend/own.py"; git -C "$P" add backend/own.py; fi; }
merge_case w5 0; pc "W5 a cleanly merged file commits" 0
merge_case w5b 1; pc "W5 own code inside a merge is still gated" 1

# second round (2026-12-31)
PROF=supervised
ONE='Apruebo el mock x · v1 (huella 0123456789ab). Aprobado por: Saúl P.'
says_none mock "R1 words after the pasted name" "$ONE pero todavía no, cambia el botón."
says_none mock "R1 words as the name" "$ONE pero todavía no."
says_none mock "R1 words after the record line" "$ONE"$'\nRegistro: make mock-aprobar-app SLUG=x APROBADO_POR="Saúl P." pero NO lo apruebes'
says_one mock "R8 the copied text with CRLF" "$ONE."$'\r\nRegistro: make mock-aprobar-app SLUG=x APROBADO_POR="Saúl P."\r\n'
for t in "sin mock: ¡no!" "without mock — no" "sin mock, no"; do says_none mock-waiver "R2 not a waiver: $t" "$t"; done
for t in "hazlo directo, sin mock" "procede directo, sin mock"; do says_one mock-waiver "R5 waiver: $t" "$t"; done
for v in 'Screens: none — «solo backend»' 'Screens: none — /api only' 'Screens: none — *solo* API'; do
  mk "r7$((K=K+1))" "$v"; approve_plan; edit "R7 «${v}» is a reason" ALLOW backend/a.py; done
base r3; cfg changes ', "mock": {"paths": ["frontend/","android/"]}'; git -C "$P" commit -qam two
cfg changes ', "mock": {"paths": ["frontend/"]}'; git -C "$P" add harness.json; pc "R3 dropping one of two screen paths is refused" 1
mk r4 "$S"; approve_plan; git -C "$P" symbolic-ref HEAD refs/heads/main; echo 0 > "$P/n.txt"; git -C "$P" add -A; git -C "$P" commit -qm base
git -C "$P" checkout -qb feat/x; echo mine > "$P/n.txt"; git -C "$P" commit -qam mine; git -C "$P" checkout -q main
cfg changes ', "mock": {"paths": ["frontend/","android/"]}'; git -C "$P" commit -qam wider; git -C "$P" checkout -q feat/x
git -C "$P" merge -q --no-commit main >/dev/null 2>&1; pc "R4 a merge of main that changes mock commits" 0
mk r6 "$S"; approve_plan; mkdir -p "$P/changes/_archive/C-00-old"; printf '# Plan\n\nStatus: APPROVED\nScreens: none — old\n' > "$P/changes/_archive/C-00-old/plan.md"
echo changes/_archive/C-00-old > "$P/.epe/active"; say "/epe-autopilot exportar, sin mock"; edit "R6 a fix on an archived change" ALLOW backend/a.py
echo "$C" > "$P/.epe/active"; edit "R6 did not take the waiver" ALLOW backend/a.py

says() { if tr '\n' ' ' < "$R/$1" | tr -s ' ' | grep -q -- "$2"; then ok "T2 $1 says «$2»"; else no "T2 $1 says «$2»"; fi; }
says .agents/skills/epe-2-plan/SKILL.md "only \`mock.paths\` can be edited"
says .agents/skills/epe-2-plan/SKILL.md "as the whole message"
says .agents/skills/epe-autopilot/SKILL.md "drastic"
says .agents/skills/epe-autopilot/SKILL.md "the person reviews both at once"
says docs/mock-in-app.md "as the whole message"
says AGENTS.md "as the whole message"
exit $fail
