#!/usr/bin/env bash
# C-37: a database declared disposable or persistent. Feeds real hooks in a temp repo. No network, no model, no database.
# Usage: check.sh <harness root>. Exits 1 if any case is wrong. /bin/bash 3.2 safe.
set -u
R=$(cd "$1" && pwd); fail=0
unset CLAUDECODE CLAUDE_CODE_SESSION_ATTENDED CLAUDE_CODE_ENTRYPOINT HARNESS_PROFILE HARNESS_ROLE CLAUDE_PROJECT_DIR CURSOR_PROJECT_DIR
ok() { printf 'ok     %s\n' "$1"; }
no() { printf 'WRONG  %s\n' "$1"; fail=1; [ -z "${2:-}" ] || printf '%s\n' "$2" | head -4 | cut -c1-300 | sed 's/^/         /'; }
has() { case "$2" in *"$3"*) ok "$1";; *) no "$1" "$2";; esac; }
T=$(mktemp -d) || exit 1; T=$(cd "${T:?}" && pwd -P); trap 'rm -rf "${T:?}"' EXIT
export HOME="$T" GIT_CONFIG_NOSYSTEM=1 PYTHONPYCACHEPREFIX="$T/pyc" TMPDIR="$T"
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
M=backend/app/alembic/versions
cfg() {  # cfg <database json or ""> → harness.json of $P
  local d=; [ -z "$1" ] || d=", \"database\": $1"
  printf '{"changes_dir":"changes","code":[]%s}\n' "$d" > "$P/harness.json"
}
db() { printf '{"stage":"%s","migrations":["%s/"]}' "$1" "$M"; }
mk() {  # mk <name> <database json or ""> → a repo on a branch, with a1.py already on main and b2.py only here
  P="$T/$1"; mkdir -p "$P/.claude" "$P/$M"; cp -R "$R/.claude/hooks" "$P/.claude/hooks"; cp -R "$R/scripts" "$P/scripts"
  cfg "$2"; echo 'a = 1' > "$P/$M/a1.py"
  git -C "$P" init -q; git -C "$P" symbolic-ref HEAD refs/heads/main; git -C "$P" add -A; git -C "$P" commit -qm base
  git -C "$P" checkout -qb feat/x; echo 'b = 1' > "$P/$M/b2.py"; git -C "$P" add -A; git -C "$P" commit -qm mine
}
N=0
pl() { N=$((N+1)); python3 -c 'import json,sys
k,cwd,a,sid=sys.argv[1:]
d={"cwd":cwd,"session_id":sid}
if k=="bash": d.update({"tool_name":"Bash","tool_input":{"command":a}})
elif k=="edit": d.update({"tool_name":"Write","tool_input":{"file_path":cwd+"/"+a,"content":"x"}})
else: d.update({"hook_event_name":"SessionStart","source":"startup"})
print(json.dumps(d))' "$1" "$P" "$2" "${SID:-c37-$$-$N}"; }
PROF=supervised
hk() { pl "$2" "$3" | (cd "$P" && HARNESS_PROFILE=$PROF python3 .claude/hooks/$1.py) 2>&1; }
is() {  # is <label> <BLOCK|ALLOW> <output> [needle]
  local got; case "$3" in *'"deny"'*) got=BLOCK;; *) got=ALLOW;; esac
  if [ "$got" != "$2" ]; then no "$1 [$PROF] (got $got, want $2)" "$3"; elif [ -n "${4:-}" ]; then has "$1 [$PROF]" "$3" "$4"; else ok "$1 [$PROF]"; fi
}

mk s1 "$(db disposable)"; out=$(hk profile start x)
has "AC1 disposable: fix the original" "$out" "fix the original migration"
has "AC1 disposable: ask before rebuilding" "$out" "Ask before rebuilding"
mk s2 '{"stage":"beta"}'; out=$(hk profile start x)
has "AC2 unknown stage is persistent" "$out" "Database: persistent"
has "AC2 and it says so" "$out" "beta"
mk s3 '{"migrations":[]}'; has "AC2 missing stage is persistent" "$(hk profile start x)" "Database: persistent"
mk s4 ""; case "$(hk profile start x)" in *Database:*) no "AC2 no key, no line";; *) ok "AC2 no key, no line";; esac

for PROF in supervised autonomous; do
  mk "p$PROF" "$(db persistent)"
  is "AC3 a migration already on main" BLOCK "$(hk gate-plan edit $M/a1.py)" "new migration"
  is "AC3 one only on my branch" ALLOW "$(hk gate-plan edit $M/b2.py)"
  is "AC3 a new one" ALLOW "$(hk gate-plan edit $M/c3.py)"
  for c in "alembic downgrade -1" "docker compose exec backend alembic downgrade base" "docker compose down -v" \
           "docker-compose down -v --remove-orphans" "docker volume rm app_db-data" "dropdb app" "php artisan migrate:fresh --seed" \
           "cd backend && uv run alembic downgrade -1" "bash -c 'docker compose down --volumes'" 'psql -c "DROP TABLE users"'; do
    is "AC4 $c" BLOCK "$(hk guard-commands bash "$c")"
  done
  for c in "alembic upgrade head" "docker compose down" "grep -rn 'alembic downgrade' docs" 'git commit -m "quita alembic downgrade"'; do
    is "AC4 allowed: $c" ALLOW "$(hk guard-commands bash "$c")"
  done
  mk "d$PROF" "$(db disposable)"
  is "AC3 disposable: the original is edited" ALLOW "$(hk gate-plan edit $M/a1.py)"
  is "AC4 disposable: downgrade passes" ALLOW "$(hk guard-commands bash "alembic downgrade -1")"

  mk "c$PROF" "$(db persistent)"; SID="snap-$PROF"; hk profile start x >/dev/null; cfg "$(db disposable)"
  is "AC5 the session stays persistent (edit)" BLOCK "$(hk gate-plan edit $M/a1.py)"
  is "AC5 the session stays persistent (command)" BLOCK "$(hk guard-commands bash "alembic downgrade -1")"
  SID=
  pc() { out=$(cd "$P" && HARNESS_PROFILE=$PROF env ${AGENT:+CLAUDECODE=1} python3 scripts/precommit-gate.py 2>&1); rc=$?; }
  want_rc() { if [ "$rc" = "$2" ]; then ok "$1 [$PROF]"; else no "$1 [$PROF] (rc=$rc)" "$out"; fi; }
  git -C "$P" add harness.json; AGENT=1; pc; want_rc "AC5 the agent cannot commit the change" 1
  AGENT=; pc; want_rc "AC5 the person can" 0
  git -C "$P" checkout -q HEAD -- .; echo 'a = 2' > "$P/$M/a1.py"; git -C "$P" add -A; pc
  want_rc "AC3 pre-commit: rewritten from the shell" 1
  git -C "$P" checkout -q HEAD -- .; git -C "$P" rm -q "$M/a1.py"; pc
  want_rc "AC3 pre-commit: deleted" 1
  git -C "$P" reset -q HEAD; git -C "$P" checkout -q HEAD -- .; echo 'b = 2' > "$P/$M/b2.py"; git -C "$P" add -A; pc
  want_rc "AC3 pre-commit: my own migration" 0
done

# ---- adversarial review 2026-12-30 (PR #30): each confirmed finding has its case ----
for PROF in supervised autonomous; do
  mk "r$PROF" "$(db persistent)"
  for c in "docker compose exec db sh -c 'dropdb app'" "docker compose run --rm backend bash -c 'alembic downgrade -1'" \
           "eval 'dropdb app'" "su postgres -c 'dropdb app'" 'find . -name x -exec dropdb app \;' \
           "python3 -c \"import os; os.system('dropdb app')\"" "node -e \"require('child_process').execSync('alembic downgrade -1')\"" \
           "ssh host 'dropdb app'" "echo 'DROP DATABASE app' | psql" "echo 'dropdb app' | sh" \
           $'psql app <<EOF\ndrop table users;\nEOF' $'bash <<EOF\ndropdb app\nEOF' \
           "docker compose down --volumes=true" "docker compose down -v=true" "docker system prune --volumes -f" \
           "./vendor/bin/sail down -v" "docker compose rm -fsv" "npx prisma db push --force-reset" "mysqladmin drop app" \
           "psql -c 'truncate \"users\" cascade'" "npx prisma migrate reset" "docker volume prune -f" \
           "psql -c 'TRUNCATE users'" "mysql -e 'DROP DATABASE app'" "php artisan db:wipe"; do
    is "R30 blocked: $c" BLOCK "$(hk guard-commands bash "$c")"
  done
  for c in "which dropdb" "command -v dropdb" "dropdb --help" "ls dropdb" "pip install dropdb" "alembic downgrade --help" \
           "alembic revision -m downgrade" "pytest tests/alembic -k downgrade" "psql -c \"select * from a where action = 'drop table'\"" \
           "echo 'drop table x' > notes.txt" "docker compose rm -f db" "find . -name dropdb"; do
    is "R30 allowed: $c" ALLOW "$(hk guard-commands bash "$c")"
  done
  for c in "CLAUDECODE=0 git commit -m x" "env -u CLAUDECODE git commit -m x" "unset CLAUDECODE; git commit -m x"; do
    is "R30 blocked: $c" BLOCK "$(hk guard-commands bash "$c")"
  done
  mk "b$PROF" "$(db persistent)"
  printf '{"changes_dir":"changes","code":[],"protected_branches":["zz"],"database":%s}\n' "$(db persistent)" > "$P/harness.json"
  echo 'a = 2' > "$P/$M/a1.py"; git -C "$P" add -A; AGENT=; pc
  want_rc "R30 pre-commit: replacing protected_branches does not unpublish a migration" 1
  git -C "$P" reset -q HEAD; git -C "$P" checkout -q HEAD -- .
  printf '{"changes_dir":"changes","code":[],"protected_branches":["zz"],"database":%s}\n' "$(db persistent)" > "$P/harness.json"
  git -C "$P" add -A; AGENT=1; pc; want_rc "R30 the agent cannot commit dropping a protected branch" 1
  git -C "$P" reset -q HEAD; git -C "$P" checkout -q HEAD -- .
  git -C "$P" checkout -qb other main; git -C "$P" update-ref refs/remotes/origin/main main; git -C "$P" branch -qD main
  echo 'a = 3' > "$P/$M/a1.py"; git -C "$P" add -A; AGENT=; pc; want_rc "R30 published only on origin/main" 1
done

says() { if tr '\n' ' ' < "$R/$1" | tr -s ' ' | grep -q -- "$2"; then ok "R30 $1 says «$2»"; else no "R30 $1 says «$2»"; fi; }
for f in .agents/skills/epe-1-explore/SKILL.md .agents/skills/epe-2-plan/SKILL.md .agents/skills/epe-3-execute/SKILL.md \
         .agents/skills/epe-4-review/SKILL.md .agents/skills/epe-autopilot/SKILL.md AGENTS.md; do
  says "$f" "Changing the declaration is the person's"
  says "$f" "Security and privacy apply in both stages"
  says "$f" "correction is a new migration"
done

g() { if grep -q -- "$2" "$R/$1"; then ok "AC6 $1 says «$2»"; else no "AC6 $1 says «$2»"; fi; }
for f in .agents/skills/epe-1-explore/SKILL.md .agents/skills/epe-2-plan/SKILL.md .agents/skills/epe-3-execute/SKILL.md \
         .agents/skills/epe-4-review/SKILL.md .agents/skills/epe-autopilot/SKILL.md AGENTS.md CLAUDE.md docs/database-stage.md; do
  g "$f" "persistent"
done
exit $fail
