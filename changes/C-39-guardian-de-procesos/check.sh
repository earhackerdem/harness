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
           'for p in $(pgrep x); do kill $p; done' 'pgrep vite | while read p; do kill "$p"; done' \
           'while read p; do kill $p; done < <(pgrep vite)' 'pgrep -f vite | xargs kill' 'lsof -ti:8000 | xargs -r kill -9' \
           'cat pids.txt | xargs kill' 'xargs kill < pids.txt' 'kill -9 -1' 'kill -- -1' 'kill -1' 'kill 0' 'kill -TERM 0' \
           'fuser -k 8000/tcp' 'fuser --kill 8000/tcp' 'python3 -c "import os; os.system(\"pkill vite\")"' \
           "python3 -c \"import subprocess; subprocess.run(['pkill', 'vite'])\"" \
           'find . -name x -exec pkill vite \;' 'pkill -l -f vite' 'pkill -l vite' \
           "lsof -ti:5173 | xargs -I % sh -c 'kill -9 %'" 'out="$(pkill -f vite 2>&1)"; echo "$out"' \
           'echo "$(kill $(lsof -ti:1))"' 'setsid pkill vite' 'sudo -iu me pkill vite' 'sudo --user me pkill vite' \
           'sudo -uroot pkill vite' 'sudo -iuroot pkill vite' 'sudo -uubuntu pkill vite' 'sudo -Eu root pkill vite' \
           'pids=($(pgrep x)); kill "${pids[@]}"' 'pids+=($(pgrep x)); kill ${pids[@]}' \
           'mapfile -t p < <(pgrep x); kill "${p[@]}"' 'readarray -t p < <(lsof -ti:1); kill ${p[@]}' \
           'mapfile < <(pgrep x); kill ${MAPFILE[@]}' 'xargs -J % kill -9 % < p.txt' 'xargs -R 2 -I % kill % < p' \
           'xargs -S 999 -I % kill % < p' 'xargs --max-args 1 kill < p' 'kill $(/bin/ps -o pid=)' \
           'kill $(/opt/homebrew/bin/pgrep x)'; do
    is AC1 BLOCK "$c"
  done
  out=$(hk 'killall node')
  case "$out" in *'pgrep -fl'*'kill <PID>'*) ok "AC1 the message says list, then kill by PID [$PROF]";;
    *) no "AC1 the message says list, then kill by PID [$PROF]";; esac
  for c in 'kill 4321' 'kill -9 4321 4322' 'kill -s TERM 4321' 'kill -1 4321' 'kill %1' 'kill $!' 'kill $!; ps aux' \
           'kill -0 4321' 'kill -0 $(pgrep vite)' 'kill -0 0' 'kill -l' 'killall -l' 'pkill --help' \
           'sleep 1 & p=$!; lsof -i:8000; kill $p; wait' 'kill "$SERVER_PID"; lsof -i:8000' 'ps -p $PID && kill $PID' \
           'kill $(cat server.pid); sleep 1; lsof -i:8000' 'pgrep -fl vite' 'lsof -i:5173' 'ps aux | grep vite' \
           'grep -rn pkill docs' "git commit -m 'guard: block pkill and kill -1'" 'git commit -m "block $(echo x) pkill"' \
           "git commit -m 'never write \"\$(pkill x)\"'" 'ls # "$(pkill x)"' 'which killall' 'command -v pkill' \
           'if command -v killall >/dev/null; then echo y; fi' 'python3 -c "print(\"pkill vite is blocked\")"' \
           'python3 -c "print(\"pkill would hit the whole system\")"' \
           'kill $(cat dev.pid); sleep 1; kill -0 $(lsof -ti:1)' 'kill $(cat dev.pid) && kill -s 0 $(pgrep x)' \
           'kill $(cat .run/ps.pid)' 'kill $(cat ps.pid)' 'kill "$(cat tmp/lsof)"' \
           "python3 -c \"import subprocess; subprocess.run(['grep', '-rn', 'pkill', 'docs'])\"" 'docker kill web'; do
    is AC2 ALLOW "$c"
  done
  # AC3: the database guard keeps what main blocked (the review's regressions), and the two holes are closed
  mk "b$PROF" '{"stage":"persistent","migrations":["m/"]}'
  for c in "echo 'DROP TABLE u' | sudo -iu postgres psql" "echo 'DROP TABLE u' | pipenv run psql" \
           "echo 'DROP TABLE u' | ddev exec psql" 'out="$(CLAUDECODE= git commit -m x 2>&1)"' \
           "echo 'unset CLAUDECODE; git commit -m x' | bash" "bash <<< 'unset CLAUDECODE; git commit -m x'" \
           "$(printf "bash <<'EOF'\nunset CLAUDECODE\ngit commit -m x\nEOF")" \
           "python3 -c \"import pexpect; pexpect.run('dropdb app')\"" 'env -uCLAUDECODE git commit -m x' \
           'env --unset=CLAUDECODE git commit -m x' 'env --ignore-environment git commit -m x' 'setsid dropdb app' \
           "echo 'DROP TABLE u' | sudo -uroot psql" 'sudo -uroot dropdb app' 'sudo -iuroot dropdb app' \
           'sudo -uubuntu dropdb app'; do
    is AC3 BLOCK "$c"
  done
  for c in 'export -n CLAUDECODE && git commit -m x' 'env - git commit -m x'; do
    is AC4 BLOCK "$c"
  done
done
for w in 'DELETE FROM' 'DROP COLUMN' 'drop_all' 'docker rm -v'; do
  if grep -q -- "$w" "$R/docs/database-stage.md"; then ok "AC5 the docs name «${w}»"; else no "AC5 the docs name «${w}»"; fi
done
printf '%s ok · %s WRONG\n' "$n_ok" "$n_no"
exit $fail
