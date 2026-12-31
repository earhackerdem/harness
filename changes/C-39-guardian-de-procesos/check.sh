#!/usr/bin/env bash
# C-39: no blind process kills, and the database guard without its false positives. Feeds the real hook. No network,
# no model, no process is signalled. Usage: check.sh <harness root>. Exits 1 if any case is wrong. /bin/bash 3.2 safe.
set -u
R=$(cd "$1" && pwd); fail=0; n_ok=0; n_no=0
unset CLAUDECODE CLAUDE_CODE_SESSION_ATTENDED CLAUDE_CODE_ENTRYPOINT HARNESS_PROFILE HARNESS_ROLE CLAUDE_PROJECT_DIR CURSOR_PROJECT_DIR
ok() { n_ok=$((n_ok+1)); printf 'ok     %s\n' "$1"; }
no() { n_no=$((n_no+1)); fail=1; printf 'WRONG  %s\n' "$1"; }
T=$(mktemp -d) || exit 1; T=$(cd "${T:?}" && pwd -P); trap 'rm -rf "${T:?}"' EXIT
export HOME="$T" GIT_CONFIG_NOSYSTEM=1 PYTHONPYCACHEPREFIX="$T/pyc" TMPDIR="$T"
mk() {  # mk <name> <database json or ""> → a repo with the hooks under test
  P="$T/$1"; mkdir -p "$P/.claude"; cp -R "$R/.claude/hooks" "$P/.claude/hooks"
  local d=; [ -z "$2" ] || d=", \"database\": $2"
  printf '{"changes_dir":"changes","code":[]%s}\n' "$d" > "$P/harness.json"
  git -C "$P" init -q
}
N=0
hk() {  # hk <command> → the hook's answer
  N=$((N+1))
  python3 -c 'import json,sys
cwd,c,sid=sys.argv[1:]
print(json.dumps({"cwd":cwd,"session_id":sid,"tool_name":"Bash","tool_input":{"command":c}}))' "$P" "$1" "c39-$$-$N" \
    | (cd "$P" && HARNESS_PROFILE=$PROF python3 .claude/hooks/guard-commands.py) 2>&1
}
is() {  # is <AC> <BLOCK|ALLOW> <command>
  local out got; out=$(hk "$3"); case "$out" in *'"deny"'*) got=BLOCK;; *) got=ALLOW;; esac
  if [ "$got" = "$2" ]; then ok "$1 $2: $3 [$PROF]"; else no "$1 want $2: $3 [$PROF]"; fi
}

for PROF in supervised autonomous; do
  mk "k$PROF" ""
  for c in 'pkill -f node_modules/.bin/vite -n' 'killall node' 'sudo pkill vite' "bash -c 'pkill vite'" \
           'kill $(pgrep -f vite)' 'kill -9 `lsof -t -i:5173`' 'kill "$(pidof node)"' 'PIDS=$(pgrep vite); kill $PIDS' \
           'pgrep vite | while read p; do kill "$p"; done' 'pgrep -f vite | xargs kill' 'lsof -ti:8000 | xargs -r kill -9' \
           'kill -9 -1' 'kill -- -1' 'kill -1' 'kill 0' 'kill -TERM 0' 'fuser -k 8000/tcp' \
           'python3 -c "import os; os.system(\"pkill vite\")"'; do
    is AC1 BLOCK "$c"
  done
  is AC1 BLOCK 'find . -name x -exec pkill vite \;'
  out=$(hk 'killall node'); case "$out" in *'pgrep -fl'*) ok "AC1 the message says how [$PROF]";; *) no "AC1 the message says how [$PROF]";; esac
  for c in 'kill 4321' 'kill -9 4321 4322' 'kill -s TERM 4321' 'kill -1 4321' 'kill %1' 'kill -0 4321' 'kill -l' \
           'sleep 1 & p=$!; kill $p; wait' 'kill "$SERVER_PID"' 'kill $(cat server.pid)' 'pgrep -fl vite' 'lsof -i:5173' \
           'ps aux | grep vite' 'grep -rn pkill docs' "git commit -m 'guard: block pkill and kill -1'" 'which killall' \
           'python3 -c "print(\"pkill vite is blocked\")"' 'docker kill web'; do
    is AC2 ALLOW "$c"
  done
  mk "b$PROF" '{"stage":"persistent","migrations":["m/"]}'
  for c in "grep -rn 'DROP TABLE' backend | grep psql" "rg -n 'drop table|psql' docs" \
           "git commit -m 'docs: drop table notes | psql'" "git commit -m 'docs: explain CLAUDECODE= in the gate'" \
           "gh pr create --body 'we block dropdb and CLAUDECODE= before git commit'" "echo 'dropdb app' | grep sh" \
           'python3 -c "print(\"dropdb is blocked\")"' "node -e \"console.log('docker compose down -v')\"" \
           "$(printf "cat <<'EOF' > notes.md\nnever run: DROP TABLE x | psql\nEOF")" 'CLAUDECODE= make test'; do
    is AC3 ALLOW "$c"
  done
  for c in "echo 'DROP TABLE u' | psql" "echo 'DROP TABLE u' | docker compose exec -T db psql -U u" \
           "echo 'drop database app' | sudo -u postgres psql" "printf 'DROP TABLE x' | PGPASSWORD=x psql" \
           "psql <<< 'drop table users'" "$(printf "docker compose exec -T db psql <<'EOF'\nDROP SCHEMA public CASCADE;\nEOF")" \
           "$(printf "cat <<'EOF' | psql\nDROP TABLE x;\nEOF")" "$(printf "bash <<'EOF'\ndropdb app\nEOF")" \
           "echo 'dropdb app' | sh" "{ echo 'DROP TABLE u'; } | psql" 'x="$(echo '"'"'DROP TABLE u'"'"' | psql)"' \
           'python3 -c "import os; os.system(\"dropdb app\")"' "node -e \"require('child_process').execSync('dropdb app')\"" \
           'CLAUDECODE=0 git commit -m x' 'env -u CLAUDECODE git commit -m x' 'unset CLAUDECODE; git commit -m x' \
           'env -i git commit -m x' "bash -c 'unset CLAUDECODE; git commit -m x'"; do
    is AC3 BLOCK "$c"
  done
  for c in "$(printf "echo 'DROP TABLE u' |\n psql")" "echo 'DROP TABLE u' | (cd x && psql)" \
           "echo 'DROP TABLE u' | docker compose exec -T db sh -c 'psql -U u'" "echo 'DROP TABLE u' | uv run psql"; do
    is AC3 BLOCK "$c"
  done
  for c in 'env -iu X git commit -m x' 'export -n CLAUDECODE && git commit -m x' 'env - git commit -m x' 'export CLAUDECODE=; git commit -m x'; do
    is AC4 BLOCK "$c"
  done
done
for w in 'DELETE FROM' 'DROP COLUMN' 'drop_all' 'docker rm -v'; do
  if grep -q -- "$w" "$R/docs/database-stage.md"; then ok "AC5 the docs name «${w}»"; else no "AC5 the docs name «${w}»"; fi
done
printf '%s ok · %s WRONG\n' "$n_ok" "$n_no"
exit $fail
