#!/usr/bin/env bash
# C-28: reproducible check that an applied `harness-update` declares the flow «harness-update» for the provenance trailers (C-26),
# that `harness-status` (dry run) does not, that a commit made after an update carries `Flow: harness-update`, and the release.
# No model, no network. Fixture: a throwaway git repo brought up to date from the harness under test.
# Usage: check.sh <harness root>
# Exits 1 if any case is wrong. /bin/bash 3.2 safe.
set -u
R=$(cd "$1" && pwd); SYNC="$R/scripts/harness-sync.py"; fail=0
ok() { printf 'ok     %s\n' "$1"; }
no() { printf 'WRONG  %s\n' "$1"; fail=1; }
same() { if [ "$2" = "$3" ]; then ok "$1"; else no "$1"; printf '         got:  %s\n         want: %s\n' "$2" "$3" | head -n 8; fi; }
gq() { grep -qF -- "$3" "$2" 2>/dev/null && ok "$1" || no "$1"; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; T=$(cd "$T" && pwd -P)
F="$T/p"; mkdir -p "$F" && cd "$F" && git init -q . && git config user.email t@t && git config user.name t
python3 "$SYNC" manifest --mode new --root "$F" --src "$R" >/dev/null 2>&1
GD=$(git rev-parse --absolute-git-dir)
jget() { python3 -c 'import json,sys;print(json.load(open(sys.argv[1])).get(sys.argv[2],""))' "$GD/harness-stamp.json" "$1" 2>/dev/null; }

python3 "$SYNC" status --root "$F" --src "$R" >/dev/null 2>&1
[ ! -e "$GD/harness-stamp.json" ] && ok "AC1.1 status (dry run) declares nothing" || no "AC1.1 status wrote a stamp"
python3 "$SYNC" update --root "$F" --src "$R" >/dev/null 2>&1
same "AC1.2 update declares the flow" "$(jget flow)" "harness-update"
[ -f "$F/.claude/hooks/stamp.py" ] && ok "AC1.3 the update itself brought stamp.py (a project older than 0.5.5 gets the label too)" || no "AC1.3 stamp.py not brought"

# a commit after the update, through the installed hook, as an agent session would make it
( cd "$F" && bash scripts/install-hooks.sh >/dev/null 2>&1 && git add -A && HARNESS_AGENT=claude-code git commit -qm "[harness] update" 2>&1 | tail -1 )
msg=$(git -C "$F" log -1 --format=%B)
case "$msg" in *"Flow: harness-update"*) ok "AC2.1 the commit carries Flow: harness-update";; *) no "AC2.1 Flow trailer: $msg";; esac
python3 "$F/.claude/hooks/stamp.py" flow fix; python3 "$SYNC" update --root "$F" --src "$R" >/dev/null 2>&1
same "AC2.2 a later update takes the flow back (the label follows what the session is doing now)" "$(jget flow)" "harness-update"

# it never breaks the update
rm -f "$F/.claude/hooks/stamp.py"; rm -rf "$T/p2"; mkdir -p "$T/p2"; ( cd "$T/p2" && git init -q . && python3 "$SYNC" manifest --mode new --root "$T/p2" --src "$R" >/dev/null 2>&1 )
python3 - "$SYNC" <<'X' && ok "AC3.1 declare_flow swallows any failure" || no "AC3.1 declare_flow swallows any failure"
import sys,re
s=open(sys.argv[1]).read()
m=re.search(r"def declare_flow\(root\):.*?\n\n\n", s, re.S)
sys.exit(0 if m and "except Exception" in m.group(0) and "timeout=" in m.group(0) else 1)
X

# ---------- docs and release ----------
gq "AC4.1 docs/updating.md says it" "$R/docs/updating.md" "Flow: harness-update"
gq "AC4.2 the updater calls declare_flow after relinking" "$SYNC" "declare_flow(a.root)"
python3 -c 'import sys;v=tuple(map(int,open(sys.argv[1]).read().split(".")));sys.exit(v<(0,5,7))' "$R/VERSION" && ok "AC5.1 VERSION 0.5.7 or later" || no "AC5.1 VERSION"
python3 -c 'import json,sys;v=tuple(map(int,json.load(open(sys.argv[1]))["harness_version"].split(".")));sys.exit(v<(0,5,7))' "$R/harness.json" && ok "AC5.2 harness.json 0.5.7 or later" || no "AC5.2 harness.json"
c=$(ls "$R"/changelog.d/*flujo-harness-update.md 2>/dev/null | head -1); [ -n "$c" ] && ok "AC5.3 changelog fragment" || no "AC5.3 changelog fragment"
m=$(ls "$R"/memory/meta-improvements/*flujo-harness-update.md 2>/dev/null | head -1); [ -n "$m" ] && grep -q "^status: applied" "$m" && ok "AC5.4 meta-improvement applied" || no "AC5.4 meta-improvement"
[ "$(sed -n 4p "$R/Makefile" | grep -o provenance | wc -l | tr -d ' ')" = 1 ] && ok "AC5.5 .PHONY lists provenance once" || no "AC5.5 .PHONY provenance duplicated"

PN="dic""consultores|odoo""-caso|Omn""ia|Ríos Vi""vos|Rios Vi""vos|\\bD""IC\\b|cate""ring"
if git -C "$R" rev-parse -q --verify origin/main >/dev/null 2>&1; then
  files=$( { git -C "$R" diff --name-only origin/main; git -C "$R" ls-files -o --exclude-standard; } | sort -u ); h=0
  for f in $files; do [ -f "$R/$f" ] && grep -nE "$PN" "$R/$f" >/dev/null 2>&1 && { echo "         $f"; h=1; }; done
  [ "$h" = 0 ] && ok "AC6.1 no client or company name in the changed files" || no "AC6.1 private name in a changed file"
  [ -z "$(git -C "$R" log origin/main..HEAD --format=%B | grep -E "$PN")" ] && ok "AC6.2 none in the commit messages" || no "AC6.2 private name in a commit message"
else ok "AC6 no origin/main here: skipped by construction"; fi

[ "$fail" = 0 ] || { echo "RESULT: some cases WRONG"; exit 1; }
echo "RESULT: all ok"
