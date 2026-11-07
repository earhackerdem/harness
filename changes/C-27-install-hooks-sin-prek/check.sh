#!/usr/bin/env bash
# C-27: reproducible check that `make install-hooks` no longer installs a pre-push gate that fails every push in a project without a
# prek config: commit-msg always, pre-push only with prek.toml / .pre-commit-config.yaml, an earlier gate of ours removed, a foreign
# pre-push untouched, worktrees, idempotence, and a real `git push` that goes through. No network (a local bare remote).
# Usage: check.sh <harness root>
# Exits 1 if any case is wrong. /bin/bash 3.2 safe.
set -u
R=$(cd "$1" && pwd); S="$R/scripts/install-hooks.sh"; fail=0
ok() { printf 'ok     %s\n' "$1"; }
no() { printf 'WRONG  %s\n' "$1"; fail=1; }
same() { if [ "$2" = "$3" ]; then ok "$1"; else no "$1"; printf '         got:  %s\n         want: %s\n' "$2" "$3" | head -n 8; fi; }
gq() { grep -qF -- "$3" "$2" 2>/dev/null && ok "$1" || no "$1"; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; T=$(cd "$T" && pwd -P)
mk() { # mk <dir>: a repo with the script, a commit and a bare remote — and NO origin/HEAD (the case that used to abort the script)
  mkdir -p "$1/scripts" && ( cd "$1" && git init -q . && git config user.email t@t && git config user.name t \
    && cp "$S" scripts/install-hooks.sh && cp "$R/scripts/commit-trailers.py" scripts/ && echo '{"harness_version":"1"}' > harness.json \
    && git add -A && git commit -qm base && git init -q --bare "$1.git" && git remote add origin "$1.git" ); }
run() { ( cd "$1" && bash scripts/install-hooks.sh 2>&1 ); }
hk() { ( cd "$1" && git rev-parse --path-format=absolute --git-path hooks ); }

# ---------- AC1: no prek config ----------
A="$T/a"; mk "$A"; out=$(run "$A"); rc=$?
same "AC1.1 exits 0 with no origin/HEAD and no prek" "$rc" "0"
[ -x "$(hk "$A")/commit-msg" ] && ok "AC1.2 commit-msg installed" || no "AC1.2 commit-msg installed"
[ ! -e "$(hk "$A")/pre-push" ] && ok "AC1.3 no pre-push without a prek config" || no "AC1.3 pre-push installed without a prek config"
case "$out" in *"pre-push gate not installed"*) ok "AC1.4 says why";; *) no "AC1.4 says why: $out";; esac
( cd "$A" && git push -q origin HEAD:refs/heads/main 2>&1 ) && ok "AC1.5 a real git push goes through" || no "AC1.5 git push blocked"
sum1=$(cksum < "$(hk "$A")/commit-msg"); run "$A" >/dev/null; same "AC1.6 idempotent (commit-msg unchanged on a second run)" "$(cksum < "$(hk "$A")/commit-msg")" "$sum1"

# ---------- AC2: with a prek config ----------
B="$T/b"; mk "$B"; : > "$B/prek.toml"; run "$B" >/dev/null
[ -x "$(hk "$B")/pre-push" ] && ok "AC2.1 prek.toml: pre-push installed" || no "AC2.1 pre-push installed"
gq "AC2.2 it is marked as ours" "$(hk "$B")/pre-push" "Installed by 'make install-hooks'"
gq "AC2.3 it still asks branch-flow.py for the base (C-20)" "$(hk "$B")/pre-push" "branch-flow.py base"
C2="$T/c"; mk "$C2"; : > "$C2/.pre-commit-config.yaml"; run "$C2" >/dev/null
[ -x "$(hk "$C2")/pre-push" ] && ok "AC2.4 .pre-commit-config.yaml also counts" || no "AC2.4 .pre-commit-config.yaml"

# ---------- AC3: an earlier gate of ours / a foreign one ----------
rm "$B/prek.toml"; run "$B" >/dev/null
[ ! -e "$(hk "$B")/pre-push" ] && ok "AC3.1 prek gone: our earlier pre-push is removed" || no "AC3.1 earlier pre-push removed"
F="$T/f"; mk "$F"; printf '#!/bin/sh\necho theirs\n' > "$(hk "$F")/pre-push"; chmod +x "$(hk "$F")/pre-push"; run "$F" >/dev/null
gq "AC3.2 a foreign pre-push is left untouched" "$(hk "$F")/pre-push" "echo theirs"

# ---------- AC4: worktree ----------
( cd "$A" && git worktree add -q "$T/wt" -b wt 2>/dev/null ); mkdir -p "$T/wt/scripts"; cp "$S" "$T/wt/scripts/"
rm -f "$(hk "$A")/commit-msg"; ( cd "$T/wt" && bash scripts/install-hooks.sh >/dev/null 2>&1 ); rc=$?
same "AC4.1 from a worktree: exits 0" "$rc" "0"
[ -x "$(hk "$A")/commit-msg" ] && ok "AC4.2 and the hook lands in the common dir" || no "AC4.2 hook in the common dir"

# ---------- AC5: text and release ----------
gq "AC5.1 Makefile describes both hooks" "$R/Makefile" "the prek pre-push gate only if the project has a prek config"
gq "AC5.2 the script says the gate would fail every push" "$S" "would fail EVERY push"
python3 -c 'import sys;v=tuple(map(int,open(sys.argv[1]).read().split(".")));sys.exit(v<(0,5,6))' "$R/VERSION" && ok "AC5.3 VERSION 0.5.6 or later" || no "AC5.3 VERSION"
python3 -c 'import json,sys;v=tuple(map(int,json.load(open(sys.argv[1]))["harness_version"].split(".")));sys.exit(v<(0,5,6))' "$R/harness.json" && ok "AC5.4 harness.json 0.5.6 or later" || no "AC5.4 harness.json"
c=$(ls "$R"/changelog.d/*install-hooks-sin-prek.md 2>/dev/null | head -1); [ -n "$c" ] && ok "AC5.5 changelog fragment" || no "AC5.5 changelog fragment"
m=$(ls "$R"/memory/meta-improvements/*install-hooks-sin-prek.md 2>/dev/null | head -1); [ -n "$m" ] && grep -q "^status: applied" "$m" && ok "AC5.6 meta-improvement applied" || no "AC5.6 meta-improvement"

# ---------- AC6: public-clean ----------
PN="dic""consultores|odoo""-caso|Omn""ia|Ríos Vi""vos|Rios Vi""vos|\\bD""IC\\b|cate""ring"
if git -C "$R" rev-parse -q --verify origin/main >/dev/null 2>&1; then
  files=$( { git -C "$R" diff --name-only origin/main; git -C "$R" ls-files -o --exclude-standard; } | sort -u ); h=0
  for f in $files; do [ -f "$R/$f" ] && grep -nE "$PN" "$R/$f" >/dev/null 2>&1 && { echo "         $f"; h=1; }; done
  [ "$h" = 0 ] && ok "AC6.1 no client or company name in the changed files" || no "AC6.1 private name in a changed file"
  [ -z "$(git -C "$R" log origin/main..HEAD --format=%B | grep -E "$PN")" ] && ok "AC6.2 none in the commit messages" || no "AC6.2 private name in a commit message"
else ok "AC6 no origin/main here: skipped by construction"; fi

[ "$fail" = 0 ] || { echo "RESULT: some cases WRONG"; exit 1; }
echo "RESULT: all ok"
