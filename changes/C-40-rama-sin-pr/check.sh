#!/usr/bin/env bash
# C-40: the close warns about a branch whose commits are only local, or that has no PR. Real Stop hook, local bare
# remote, fake gh. No network. Usage: check.sh <harness root>. Exits 1 if any case is wrong. /bin/bash 3.2 safe.
set -u
R=$(cd "$1" && pwd); fail=0; n_ok=0; n_no=0
unset CLAUDE_PROJECT_DIR
ok() { n_ok=$((n_ok+1)); printf 'ok     %s\n' "$1"; }
no() { n_no=$((n_no+1)); fail=1; printf 'WRONG  %s\n' "$1"; }
T=$(mktemp -d) || exit 1; T=$(cd "${T:?}" && pwd -P); trap 'rm -rf "${T:?}"' EXIT
export HOME="$T" GIT_CONFIG_NOSYSTEM=1 PYTHONPYCACHEPREFIX="$T/pyc" TMPDIR="$T"
mkdir "$T/bin"
cat > "$T/bin/gh" <<'GH'
#!/bin/sh
echo x >> "$HOME/gh.calls"
[ -f "$HOME/gh.fail" ] && exit 1
cat "$HOME/gh.json"
GH
chmod +x "$T/bin/gh"; export PATH="$T/bin:$PATH"
P="$T/p"; git init -q --bare "$T/r.git"; git init -q -b main "$P"
git -C "$P" config user.email t@t; git -C "$P" config user.name t
printf '{"changes_dir":"changes","code":[]}\n' > "$P/harness.json"
commit() { echo "$1" >> "$P/f"; git -C "$P" add -A; git -C "$P" commit -qm "$1"; }
commit base
N=0
stop() {  # stop [session id] → the hook's stdout; a new session unless one is given
  N=$((N+1))
  printf '{"session_id":"%s","cwd":"%s","transcript_path":""}' "${1:-c40-$$-$N}" "$P" \
    | python3 "$R/.claude/hooks/check-journal.py" 2>/dev/null
}
blocks() {  # blocks <case> <output> <text>...
  local name=$1 out=$2; shift 2
  case "$out" in *'"block"'*) ;; *) no "$name: did not block ($out)"; return;; esac
  for want in "$@"; do case "$out" in *"$want"*) ;; *) no "$name: lacks «${want}» ($out)"; return;; esac; done
  ok "$name"
}
passes() { if [ -z "$2" ]; then ok "$1"; else no "$1 ($2)"; fi; }
pr() { printf '[{"state":"%s","headRefOid":"%s"}]' "$1" "$2" > "$T/gh.json"; }
echo '[]' > "$T/gh.json"

git -C "$P" switch -qc feat/x; commit uno
passes "AC4 no remote" "$(stop)"
git -C "$P" remote add origin "$T/r.git"; git -C "$P" push -q origin main
git -C "$P" switch -q main; commit solo-local
passes "AC4 protected branch" "$(stop)"
git -C "$P" switch -qc feat/vacia
passes "AC4 no commits of its own" "$(stop)"

git -C "$P" switch -q feat/x; commit dos
blocks "AC1 unpushed commits" "$(stop s1)" feat/x "2 commit" draft
passes "AC1 once per session" "$(stop s1)"
git -C "$P" push -q origin feat/x
blocks "AC2 pushed, no PR" "$(stop)" feat/x "no open PR"
pr OPEN "$(git -C "$P" rev-parse HEAD)"
passes "AC3 open PR, up to date" "$(stop s3)"
: > "$T/gh.calls"; stop s3 >/dev/null
[ -s "$T/gh.calls" ] && no "AC3 the same commit is not asked twice" || ok "AC3 the same commit is not asked twice"
commit tres
blocks "AC1 open PR but a commit not pushed (same session)" "$(stop s3)" "1 commit"
git -C "$P" push -q origin feat/x
pr MERGED "$(git -C "$P" rev-parse HEAD)"
git -C "$P" push -q origin --delete feat/x
passes "AC3 merged PR at this commit, remote branch deleted" "$(stop)"
pr MERGED 0000000000000000000000000000000000000000
git -C "$P" push -q origin feat/x
blocks "AC2 new commits after a merged PR" "$(stop)" "no open PR"
touch "$T/gh.fail"
passes "AC5 gh fails, branch pushed" "$(stop)"
commit cuatro
blocks "AC5 gh fails, unpushed" "$(stop)" "1 commit"

printf '\nC-40: %d ok, %d WRONG\n' "$n_ok" "$n_no"; exit $fail
