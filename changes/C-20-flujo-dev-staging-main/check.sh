#!/usr/bin/env bash
# C-20: reproducible check of the dev → staging → main flow: harness.json → branch_flow, the PR base, the three branches protected,
# promotion PRs with their gate (suites + validation to staging; acceptance + changelog to main), the hotfix back down, check-prs
# by stage, and the helpers that compute «the base branch». Temporary repos with a local bare origin and a fake gh: no network.
# Usage: check.sh <harness root>. Exits 1 if any case is wrong. Runs on bash 3.2.
set -u
R=$(cd "$1" && pwd); BF="$R/scripts/branch-flow.py"; fail=0
ok() { printf 'ok     %s\n' "$1"; }
no() { printf 'WRONG  %s\n' "$1"; fail=1; }
t() { if eval "$2" >/dev/null 2>&1; then ok "$1"; else no "$1"; fi; }
has() { printf '%s' "$1" | grep -q -- "$2"; }  # has <text> <regex>
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export HOME="$T/home" GIT_CONFIG_NOSYSTEM=1 GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
mkdir -p "$HOME" "$T/bin" "$T/gh"
git config --global init.defaultBranch main; git config --global advice.detachedHead false; git config --global commit.gpgsign false
# fake gh: logs every call; `pr list` prints $FAKE_PRS (a file) or []; `pr create` keeps the body and prints a URL
cat > "$T/bin/gh" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >> "$FAKE_GH_DIR/log"
case "$1 $2" in
  "pr list") if [ -n "${FAKE_PRS:-}" ] && [ -f "$FAKE_PRS" ]; then cat "$FAKE_PRS"; else echo '[]'; fi ;;
  "repo view") if [ -n "${FAKE_DELETE:-}" ]; then echo '{"deleteBranchOnMerge": true}'; else echo '{"deleteBranchOnMerge": false}'; fi ;;
  "pr create")
    n=$(grep -c '^pr create' "$FAKE_GH_DIR/log")
    while [ $# -gt 0 ]; do [ "$1" = "--body-file" ] && cp "$2" "$FAKE_GH_DIR/body.$n.md"; shift; done
    echo "https://github.com/acme/shop/pull/$((100 + n))" ;;
esac
exit 0
EOF
chmod +x "$T/bin/gh"
export FAKE_GH_DIR="$T/gh" PATH="$T/bin:$PATH"
ghreset() { : > "$T/gh/log"; rm -f "$T/gh"/body.*.md; unset FAKE_PRS; }
creates() { grep -c '^pr create' "$T/gh/log" 2>/dev/null || true; }      # how many PRs the fake was asked to open
lastbody() { ls -t "$T/gh"/body.*.md 2>/dev/null | head -n 1 | xargs cat 2>/dev/null; }
bf() { local out rc; out=$(cd "$W" && python3 "$BF" "$@" 2>&1); rc=$?; printf '%s|%s' "$rc" "$out"; }  # bf <args>: "rc|output" in $W
rc() { printf '%s' "${1%%|*}"; }
expect() {  # expect <name> <rc> <args…> -- <regex>…: runs bf, checks rc and each regex
  local name=$1 want=$2 out; shift 2; local args=()
  while [ $# -gt 0 ] && [ "$1" != "--" ]; do args+=("$1"); shift; done; [ $# -gt 0 ] && shift
  out=$(bf "${args[@]}")
  [ "$(rc "$out")" = "$want" ] || { no "$name (rc $(rc "$out"), expected $want)"; printf '%s\n' "${out#*|}" | sed 's/^/         /'; return; }
  for re in "$@"; do has "$out" "$re" || { no "$name: output lacks /$re/"; printf '%s\n' "${out#*|}" | sed 's/^/         /'; return; }; done
  ok "$name"
}
FLOW='"branch_flow": {"dev": "20.0", "staging": "stage", "main": "main", "checks": ["test ! -f .fail-check"]}'
change() {  # change <repo> <slug> <result>: a change folder whose validation.md passes the C-18 gate when <result> is PASS
  local d="$1/changes/$2"; mkdir -p "$d/validation"
  printf '## %s\n**AC1 — A thing**\nGiven a, When b, Then c.\n' "$2" > "$d/story.md"
  : > "$d/validation/out.txt"
  cat > "$d/validation.md" <<EOF
# Validation — $2

## Setup
Commands: none — nothing to start
- Ready when: \`true\` exits 0
- Run: \`true\`
- Fixture: none — invented data only
- Masking: none — invented data only

### AC1 — A thing
1. Look.
- [ ] You see «c».

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC1.1 | happy | run \`true\` | exit «0» | $3 | validation/out.txt |
Not applicable: all — a fixture with nothing to break.

## What it does NOT do yet
- Nothing.
EOF
}
mkrepo() {  # mkrepo <name> [harness.json body]: $T/<name>.git (bare origin) + $T/<name> (clone) with main, stage, 20.0
  local W0="$T/$1" cfg=${2:-"{\"changes_dir\": \"changes\", \"protected_branches\": [\"main\"], $FLOW}"}
  git init -q --bare "$T/$1.git"; git clone -q "$T/$1.git" "$W0" 2>/dev/null
  printf '%s\n' "$cfg" > "$W0/harness.json"; mkdir -p "$W0/changelog.d"; printf '# fragments\n' > "$W0/changelog.d/README.md"
  printf '.fail-check\n' > "$W0/.gitignore"
  git -C "$W0" add -A; git -C "$W0" commit -qm init; git -C "$W0" push -q origin main 2>/dev/null
  git -C "$W0" branch stage; git -C "$W0" branch 20.0; git -C "$W0" push -q origin stage 20.0 2>/dev/null
}
merge_on_origin() {  # merge_on_origin <repo> <into> <from> [squash]: what the person's «Merge» button does, then pushed
  local W0="$T/$1"
  git -C "$W0" fetch -q origin; git -C "$W0" checkout -q -B "$2" "origin/$2"
  if [ "${4:-}" = squash ]; then git -C "$W0" merge -q --squash "origin/$3" >/dev/null; git -C "$W0" commit -qm "squash $3"
  else git -C "$W0" merge -q --no-ff -m "Merge $3 into $2" "origin/$3"; fi
  git -C "$W0" push -q origin "$2" 2>/dev/null
}

# ---------------------------------------------------------------- AC1 — configuration, off by default
W="$T/plain"; mkrepo plain '{"changes_dir": "changes"}'; git -C "$W" checkout -q -b feat/x
expect "AC1 no branch_flow: base prints main" 0 base -- '^0|main$'
for c in "promote --to staging" "hotfix fix-a" backmerge status; do
  # shellcheck disable=SC2086
  expect "AC1 no branch_flow: $c exits 2 saying so" 2 $c -- 'no branch_flow'
done
out=$(cd "$W" && python3 "$BF" base --flow-only 2>&1); r=$?
[ "$r" = 1 ] && [ -z "$out" ] && ok "AC1 base --flow-only without branch_flow: nothing, exit 1" || no "AC1 base --flow-only without branch_flow: nothing, exit 1 (rc $r, $out)"
out=$(cd "$R" && make -s flow 2>&1); r=$?
[ "$r" != 0 ] && has "$out" 'no branch_flow' && ok "AC1 make flow on the mother (no branch_flow) says so" || no "AC1 make flow on the mother says so (rc $r: $out)"

W="$T/shop"; mkrepo shop; git -C "$W" checkout -q -b feat/x
expect "AC1 the fixture: base on feat/x prints 20.0" 0 base -- '^0|20\.0$'
expect "AC1 the fixture: base --branch hotfix/y prints main" 0 base --branch hotfix/y -- '^0|main$'
expect "AC1 base --ref prints the remote ref" 0 base --ref -- 'origin/20\.0'
expect "AC1 status with a valid flow exits 0" 0 status -- '20\.0' 'stage' 'main'
git -C "$W" checkout -q main
broken() {  # broken <name> <branch_flow json> <regex>
  printf '{"changes_dir": "changes", "protected_branches": ["main"], "branch_flow": %s}\n' "$2" > "$W/harness.json"
  expect "AC1 broken flow ($1) → status exit 2 naming it" 2 status -- "$3"
}
broken "staging missing" '{"dev": "20.0", "main": "main"}' 'branch_flow\.staging must'
broken "a duplicate branch" '{"dev": "x", "staging": "x", "main": "main"}' "'x' is more than one stage"
broken "a non-string" '{"dev": "20.0", "staging": "stage", "main": 3}' 'branch_flow\.main must'
broken "checks a string" '{"dev": "20.0", "staging": "stage", "main": "main", "checks": "make test"}' 'branch_flow\.checks must'
broken "not an object" '["20.0", "stage", "main"]' 'must be an object'
# found by the review: names compared before stripping, and names that are no branch
broken "a duplicate with a trailing space" '{"dev": "x", "staging": "x ", "main": "main"}' "'x' is more than one stage"
broken "a name that is no branch" '{"dev": "my dev", "staging": "-x", "main": "origin/main"}' 'not a branch name'
printf '{"changes_dir": "changes", "protected_branches": ["main"], "branch_flow": {"dev": "20.0", "staging": "stage", "main": "main"}}\n' > "$W/harness.json"
expect "AC1 checks absent is still a valid config" 0 status -- 'stage'
gc() {  # gc <profile> <command> <cwd>: guard-commands' stdout for a Claude Code Bash payload
  printf '{"tool_name":"Bash","tool_input":{"command":"%s"},"cwd":"%s"}' "$2" "$3" | HARNESS_PROFILE="$1" python3 "$R/.claude/hooks/guard-commands.py" 2>&1
}
printf '{"protected_branches": ["main"], "branch_flow": {"dev": "x", "staging": "x"}}\n' > "$W/harness.json"
o=$(gc supervised "git push origin main" "$W")
has "$o" 'BLOCKED' && ! has "$o" 'Traceback' && ok "AC1 a broken branch_flow: guard-commands still blocks a push to main" || no "AC1 a broken branch_flow: guard-commands still blocks a push to main ($o)"
git -C "$W" checkout -q -- harness.json

# ---------------------------------------------------------------- AC2 — the three branches take no direct push
for c in "git push origin 20.0" "git push origin HEAD:stage" "git push origin main" "git push origin refs/heads/stage"; do
  o=$(gc supervised "$c" "$W"); has "$o" 'BLOCKED' && ok "AC2 supervised blocks «${c}»" || no "AC2 supervised blocks «${c}» ($o)"
done
for c in "git push -u origin feat/x" "git push -u origin hotfix/y" "git push origin feat/stage" "git push origin 2000"; do
  o=$(gc supervised "$c" "$W"); has "$o" 'BLOCKED' && no "AC2 «${c}» passes ($o)" || ok "AC2 «${c}» passes"
done
for c in "git push origin 20.0" "git push origin HEAD:stage"; do
  o=$(gc autonomous "$c" "$W"); has "$o" 'Warning (autonomous profile)' && ! has "$o" 'BLOCKED' && ok "AC2 autonomous warns on «${c}»" || no "AC2 autonomous warns on «${c}» ($o)"
done
d=$(bash "$R/scripts/orchestrate.sh" deny "$W" 2>/dev/null)
has "$d" 'git push \* 20\.0' && has "$d" 'git push \* \*:stage' && ok "AC2 orchestrate.sh deny lists 20.0 and stage" || no "AC2 orchestrate.sh deny lists 20.0 and stage"
t "AC2 _config.load adds the stages to protected_branches" "cd '$W' && python3 -c 'import sys; sys.path.insert(0, \"$R/.claude/hooks\"); import _config; p = _config.load(\".\")[\"protected_branches\"]; sys.exit(0 if all(b in p for b in (\"20.0\", \"stage\", \"main\")) else 1)'"

# ---------------------------------------------------------------- AC3 — promotion to staging
git -C "$W" checkout -q 20.0
change "$W" C-1-a PASS; printf -- '- 2026-11-02 · C-1-a · PR #1 · invoices show the VAT line\n' > "$W/changelog.d/2026-11-02-c-1-a.md"
git -C "$W" add -A; git -C "$W" commit -qm "feat: C-1-a"
change "$W" C-2-b pending; git -C "$W" add -A; git -C "$W" commit -qm "feat: C-2-b"
git -C "$W" push -q origin 20.0 2>/dev/null
ghreset
expect "AC3 a change whose validation is not ready → exit 1 naming it" 1 promote --to staging -- 'C-2-b'
[ "$(creates)" = 0 ] && ok "AC3 … and no PR opened" || no "AC3 … and no PR opened"
sed 's/| pending |/| PASS |/' "$W/changes/C-2-b/validation.md" > "$T/v.md" && cp "$T/v.md" "$W/changes/C-2-b/validation.md"
git -C "$W" commit -qam "docs: C-2-b validation run"; git -C "$W" push -q origin 20.0 2>/dev/null
SHA=$(git -C "$W" rev-parse origin/20.0)
ghreset
expect "AC3 both ready, checks green → exit 0" 0 promote --to staging -- 'pull/101'
has "$(cat "$T/gh/log")" 'pr create.*--base stage' && has "$(cat "$T/gh/log")" '--head 20\.0' && ok "AC3 gh pr create --base stage --head 20.0" || no "AC3 gh pr create --base stage --head 20.0 ($(cat "$T/gh/log"))"
B=$(lastbody)
has "$B" "Tested SHA: $SHA" && has "$B" 'C-1-a' && has "$B" 'C-2-b' && has "$B" 'test ! -f .fail-check.*exit 0' \
  && ok "AC3 body: Tested SHA, both changes, the check with its exit code" || { no "AC3 body: Tested SHA, both changes, the check with its exit code"; printf '%s\n' "$B" | sed 's/^/         /'; }
printf '\n--- AC3 body (as the fake gh received it) ---\n%s\n---\n' "$B"
ghreset; : > "$W/.fail-check"
expect "AC3 a failing check → exit 1 naming it" 1 promote --to staging -- 'test ! -f .fail-check'
[ "$(creates)" = 0 ] && ok "AC3 … and no PR opened" || no "AC3 … and no PR opened"
rm -f "$W/.fail-check"
git -C "$W" checkout -q HEAD~1
expect "AC3 a checkout not at origin/20.0 → exit 1 with the fix" 1 promote --to staging -- "$SHA" 'git switch'
git -C "$W" checkout -q 20.0; printf 'x\n' >> "$W/changes/C-1-a/story.md"
expect "AC3 a modified tracked file → exit 1, not clean" 1 promote --to staging -- 'clean'
git -C "$W" checkout -q -- changes/C-1-a/story.md
ghreset; FAKE_PRS="$T/prs-open.json"; export FAKE_PRS
printf '[{"number": 7, "url": "https://github.com/acme/shop/pull/7", "baseRefName": "stage", "headRefName": "20.0"}]\n' > "$FAKE_PRS"
expect "AC3 an open 20.0 → stage PR → says so" 0 promote --to staging -- 'pull/7'
[ "$(creates)" = 0 ] && ok "AC3 … and opens no second one" || no "AC3 … and opens no second one"
ghreset
expect "AC3 --dry-run prints the body" 0 promote --to staging --dry-run -- "Tested SHA: $SHA"
[ "$(creates)" = 0 ] && ok "AC3 … and opens nothing" || no "AC3 … and opens nothing"
setcfg() {  # setcfg <harness.json body>: committed and pushed on 20.0
  printf '%s\n' "$1" > "$W/harness.json"; git -C "$W" commit -qam "chore: harness.json"; git -C "$W" push -q origin 20.0 2>/dev/null
}
setcfg '{"changes_dir": "changes", "protected_branches": ["main"], "branch_flow": {"dev": "20.0", "staging": "stage", "main": "main"}}'
ghreset
expect "AC3 checks absent → exit 1 asking for it" 1 promote --to staging -- 'checks'
setcfg '{"changes_dir": "changes", "protected_branches": ["main"], "branch_flow": {"dev": "20.0", "staging": "stage", "main": "main", "checks": []}}'
ghreset
expect "AC3 checks: [] → exit 0" 0 promote --to staging -- 'pull/'
has "$(lastbody)" 'no suite configured' && ok "AC3 … and the body says no suite is configured" || no "AC3 … and the body says no suite is configured"
setcfg "{\"changes_dir\": \"changes\", \"protected_branches\": [\"main\"], $FLOW}"
merge_on_origin shop stage 20.0; git -C "$W" checkout -q 20.0
ghreset
expect "AC3 nothing to promote (stage has all of 20.0) → exit 0, says so" 0 promote --to staging -- 'nothing to promote'
[ "$(creates)" = 0 ] && ok "AC3 … and opens nothing" || no "AC3 … and opens nothing"

# ---------------------------------------------------------------- AC4 — promotion to production
SSHA=$(git -C "$W" rev-parse origin/stage)
ghreset
expect "AC4 without ACCEPTED_BY → exit 1" 1 promote --to main -- 'only a person'
expect "AC4 ACCEPTED_BY blank → exit 1" 1 promote --to main --accepted-by " " -- 'only a person'
[ "$(creates)" = 0 ] && ok "AC4 … and no PR opened" || no "AC4 … and no PR opened"
expect "AC4 accepted + a fragment → exit 0" 0 promote --to main --accepted-by "Ana Gómez" --version 1.4.0 -- 'pull/'
has "$(cat "$T/gh/log")" 'pr create.*--base main' && has "$(cat "$T/gh/log")" '--head stage' && ok "AC4 gh pr create --base main --head stage" || no "AC4 gh pr create --base main --head stage ($(cat "$T/gh/log"))"
B=$(lastbody)
has "$B" 'invoices show the VAT line' && has "$B" 'Accepted in staging by Ana Gómez' && has "$B" "Tested SHA: $SSHA" && has "$B" '1\.4\.0' && has "$B" 'merge commit' \
  && ok "AC4 body: notes, acceptance, Tested SHA, version, merge commit" || { no "AC4 body: notes, acceptance, Tested SHA, version, merge commit"; printf '%s\n' "$B" | sed 's/^/         /'; }
printf '\n--- AC4 body (as the fake gh received it) ---\n%s\n---\n' "$B"
ghreset
expect "AC4 a hostile name is written literally" 0 promote --to main --accepted-by 'x `$(id)`' --dry-run -- '`\$(id)`'
has "$(bf promote --to main --accepted-by 'x `$(id)`' --dry-run)" 'uid=' && no "AC4 … and nothing executed" || ok "AC4 … and nothing executed"
# found by the review: the make recipe interpolated the value into the shell line, so backticks ran and a quote broke out
(cd "$R" && make -s promote TO=main ACCEPTED_BY="x \`touch $T/pwned-bt\` \"; touch $T/pwned-q; echo \"" VERSION="\`touch $T/pwned-v\`" DRY_RUN=1 >/dev/null 2>&1)
[ ! -e "$T/pwned-bt" ] && [ ! -e "$T/pwned-q" ] && [ ! -e "$T/pwned-v" ] && ok "AC4 make promote passes ACCEPTED_BY and VERSION as data, never as shell" || no "AC4 make promote passes ACCEPTED_BY and VERSION as data, never as shell"
merge_on_origin shop main stage
git -C "$W" checkout -q 20.0; git -C "$W" pull -q --ff-only 2>/dev/null
printf '# fragments (one per change)\n' > "$W/changelog.d/README.md"; git -C "$W" commit -qam "docs: changelog README"; git -C "$W" push -q origin 20.0 2>/dev/null
merge_on_origin shop stage 20.0; git -C "$W" checkout -q 20.0
ghreset
expect "AC4 no new fragment in main..stage → exit 1 naming changelog.d/" 1 promote --to main --accepted-by "Ana Gómez" -- 'changelog\.d/'

# ---------------------------------------------------------------- AC5 — hotfix
merge_on_origin shop main stage; git -C "$W" checkout -q main; git -C "$W" pull -q --ff-only 2>/dev/null
MSHA=$(git -C "$W" rev-parse origin/main)
expect "AC5 hotfix fix-iva → exit 0" 0 hotfix fix-iva -- 'hotfix/fix-iva'
t "AC5 hotfix/fix-iva at origin/main's SHA" "[ \"\$(git -C '$W' rev-parse hotfix/fix-iva)\" = '$MSHA' ]"
t "AC5 … with no upstream" "! git -C '$W' rev-parse --abbrev-ref 'hotfix/fix-iva@{u}'"
t "AC5 … and it is the current branch" "[ \"\$(git -C '$W' symbolic-ref --short HEAD)\" = hotfix/fix-iva ]"
expect "AC5 base on hotfix/fix-iva prints main" 0 base -- '^0|main$'
expect "AC5 hotfix with an existing name → exit 1" 1 hotfix fix-iva -- 'exists'
expect "AC5 hotfix with a slug that is not one → exit 1" 1 hotfix "Fix IVA" -- 'slug'
printf 'y\n' >> "$W/changelog.d/README.md"
expect "AC5 hotfix with a dirty tree → exit 1" 1 hotfix fix-two -- 'clean'
git -C "$W" checkout -q -- changelog.d/README.md
t "AC5 … and no branch was created" "! git -C '$W' rev-parse -q --verify refs/heads/hotfix/fix-two"
printf 'vat = 0.16\n' > "$W/vat.txt"; git -C "$W" add vat.txt; git -C "$W" commit -qm "fix: VAT rate"; git -C "$W" push -q origin hotfix/fix-iva 2>/dev/null
merge_on_origin shop main hotfix/fix-iva; git -C "$W" checkout -q 20.0
ghreset
expect "AC4 main has a hotfix stage lacks → promote to main refuses, backmerge first" 1 promote --to main --accepted-by "Ana Gómez" -- 'backmerge'
expect "AC5 status after the hotfix → exit 1, 1 commit missing from stage and from 20.0" 1 status -- 'main.*1.*stage' 'main.*1.*20\.0' 'make backmerge'
ghreset; FAKE_PRS="$T/prs-back.json"; export FAKE_PRS
printf '[{"number": 9, "url": "https://github.com/acme/shop/pull/9", "baseRefName": "stage", "headRefName": "main"}]\n' > "$FAKE_PRS"
expect "AC5 backmerge with main → stage already open → names it" 0 backmerge -- 'pull/9'
[ "$(creates)" = 1 ] && has "$(cat "$T/gh/log")" 'pr create.*--base 20\.0.*--head backmerge/' && ok "AC5 … and opens only main → 20.0" || no "AC5 … and opens only main → 20.0 ($(cat "$T/gh/log"))"
git --git-dir="$T/shop.git" for-each-ref --format='%(refname)' 'refs/heads/backmerge/*' | xargs -n 1 git --git-dir="$T/shop.git" update-ref -d 2>/dev/null
ghreset
expect "AC5 backmerge → exit 0" 0 backmerge -- 'pull/'
L=$(cat "$T/gh/log")
[ "$(creates)" = 2 ] && has "$L" 'pr create.*--base stage.*--head backmerge/stage-' && has "$L" 'pr create.*--base 20\.0.*--head backmerge/20\.0-' && ok "AC5 backmerge opens main → stage and main → 20.0" || no "AC5 backmerge opens main → stage and main → 20.0 ($L)"
# found by the review: a PR whose head is `main` cannot take a conflict fix (main is protected); the head is its own branch
t "R  the back-merge heads are branches of their own, at origin/main, on origin" "[ \"\$(git --git-dir='$T/shop.git' rev-parse \"\$(git --git-dir='$T/shop.git' for-each-ref --format='%(refname)' 'refs/heads/backmerge/stage-*' | head -n 1)\")\" = \"\$(git --git-dir='$T/shop.git' rev-parse main)\" ]"
merge_on_origin shop stage main; git -C "$W" checkout -q 20.0
# found by the review: half back-merged, the advice was «a promotion merged by squash»; the fix is the pending back-merge
expect "R  half back-merged → status points at make backmerge, not at a squash" 1 status -- 'stage.*20\.0.*make backmerge'
merge_on_origin shop 20.0 main; git -C "$W" checkout -q 20.0
expect "AC5 both merged → status exit 0" 0 status -- 'nothing missing'
ghreset
expect "AC5 backmerge again → nothing to do" 0 backmerge -- 'nothing to do'
[ "$(creates)" = 0 ] && ok "AC5 … and opens nothing" || no "AC5 … and opens nothing"
git -C "$W" checkout -q 20.0; printf 'z\n' > "$W/z.txt"; git -C "$W" add z.txt; git -C "$W" commit -qm "feat: z"; git -C "$W" push -q origin 20.0 2>/dev/null
merge_on_origin shop stage 20.0 squash; git -C "$W" checkout -q 20.0
expect "AC5 a promotion merged by squash → status exit 1 naming stage → 20.0" 1 status -- 'stage.*20\.0'
ghreset
expect "AC3 drift between the pair → promote to staging refuses" 1 promote --to staging -- 'squash'

# ---------------------------------------------------------------- AC6 — check-prs by stage
W="$T/prs"; mkrepo prs
git -C "$W" checkout -q 20.0; printf 'a\n' > "$W/a.txt"; git -C "$W" add a.txt; git -C "$W" commit -qm a
git -C "$W" checkout -q -b feat/a; printf 'fa\n' > "$W/fa.txt"; git -C "$W" add fa.txt; git -C "$W" commit -qm fa
git -C "$W" checkout -q 20.0; printf 'b\n' > "$W/b.txt"; git -C "$W" add b.txt; git -C "$W" commit -qm b
git -C "$W" push -q origin 20.0 feat/a 2>/dev/null
D20=$(git -C "$W" rev-parse 20.0); OLD=$(git -C "$W" rev-parse main)
git -C "$W" checkout -q stage; printf 's\n' > "$W/s.txt"; git -C "$W" add s.txt; git -C "$W" commit -qm s; git -C "$W" push -q origin stage 2>/dev/null
DST=$(git -C "$W" rev-parse stage)
cat > "$T/prs.json" <<EOF
[{"number": 1, "title": "a", "baseRefName": "20.0", "headRefName": "feat/a", "headRefOid": "x", "body": "", "files": []},
 {"number": 2, "title": "b", "baseRefName": "main", "headRefName": "feat/b", "headRefOid": "x", "body": "", "files": []},
 {"number": 3, "title": "c", "baseRefName": "20.0", "headRefName": "hotfix/c", "headRefOid": "x", "body": "", "files": []},
 {"number": 4, "title": "p1", "baseRefName": "stage", "headRefName": "20.0", "headRefOid": "$D20", "body": "Tested SHA: $D20", "files": []},
 {"number": 5, "title": "p2", "baseRefName": "main", "headRefName": "stage", "headRefOid": "$DST", "body": "Tested SHA: $OLD", "files": []}]
EOF
cp=$(cd "$W" && FAKE_PRS="$T/prs.json" python3 "$R/scripts/check-prs.py" 2>&1)
has "$cp" '✗ #2 ' && has "$cp" 'gh pr edit 2 --base 20\.0' && ok "AC6 a change PR on main → ✗ with gh pr edit --base 20.0" || no "AC6 a change PR on main → ✗ with gh pr edit --base 20.0"
has "$cp" '✗ #3 ' && has "$cp" 'gh pr edit 3 --base main' && ok "AC6 a hotfix on 20.0 → ✗ with gh pr edit --base main" || no "AC6 a hotfix on 20.0 → ✗ with gh pr edit --base main"
has "$cp" '#4.*promotion' && has "$cp" '#5.*promotion' && ok "AC6 both promotions named as promotions" || no "AC6 both promotions named as promotions"
has "$cp" '#5.*moved past the tested SHA' && ! has "$cp" '#4.*moved past' && ok "AC6 only #5 warned: head moved past the tested SHA" || no "AC6 only #5 warned: head moved past the tested SHA"
has "$cp" '#1 is 1 commit(s) behind 20\.0' && ok "AC6 behind measured against the PR's base (20.0)" || no "AC6 behind measured against the PR's base (20.0)"
has "$cp" '✗ #1 ' && no "AC6 the change PR on 20.0 is not flagged" || ok "AC6 the change PR on 20.0 is not flagged"
printf '\n--- AC6 check-prs (fixture) ---\n%s\n---\n' "$cp"
printf '[{"number": 6, "title": "p", "baseRefName": "stage", "headRefName": "20.0", "headRefOid": "%s", "body": "promote", "files": []}]\n' "$D20" > "$T/prs6.json"
cp=$(cd "$W" && FAKE_PRS="$T/prs6.json" python3 "$R/scripts/check-prs.py" 2>&1)
has "$cp" '#6.*no Tested SHA' && ok "AC6 a promotion PR without Tested SHA → ⚠" || no "AC6 a promotion PR without Tested SHA → ⚠ ($cp)"
W="$T/plainprs"; mkrepo plainprs '{"changes_dir": "changes"}'
git -C "$W" checkout -q -b feat/a; printf 'fa\n' > "$W/fa.txt"; git -C "$W" add fa.txt; git -C "$W" commit -qm fa; git -C "$W" push -q origin feat/a 2>/dev/null
git -C "$W" checkout -q main; printf 'm\n' > "$W/m.txt"; git -C "$W" add m.txt; git -C "$W" commit -qm m; git -C "$W" push -q origin main 2>/dev/null
printf '[{"number": 1, "title": "a", "baseRefName": "main", "headRefName": "feat/a", "files": []}]\n' > "$T/prs-plain.json"
cp=$(cd "$W" && FAKE_PRS="$T/prs-plain.json" python3 "$R/scripts/check-prs.py" 2>&1)
has "$cp" '#1 is 1 commit(s) behind main' && ! has "$cp" 'promotion\|stage' && ok "AC6 no branch_flow → today's output (behind main, no stage words)" || no "AC6 no branch_flow → today's output ($cp)"
cp=$(cd "$W" && PATH=/usr/bin:/bin python3 "$R/scripts/check-prs.py" 2>&1); r=$?
[ "$r" = 0 ] && has "$cp" 'Skipped (does not block)' && ok "AC6 gh missing → exit 0, skipped" || no "AC6 gh missing → exit 0, skipped (rc $r: $cp)"

# ---------------------------------------------------------------- AC7 — helpers and skills open against the development branch
W="$T/help"; mkrepo help
git -C "$W" checkout -q 20.0; mkdir -p "$W/memory/inbox"
printf -- '---\nname: other\ndescription: another change\nmetadata:\n  type: inbox\nstatus: open\n---\nx\n' > "$W/memory/inbox/2026-11-02-other.md"
git -C "$W" add -A; git -C "$W" commit -qm "test: an old red on 20.0"; git -C "$W" push -q origin 20.0 2>/dev/null
D20=$(git -C "$W" rev-parse 20.0)
out=$(cd "$W" && bash "$R/scripts/orchestrate.sh" worktree c1 feat/w 2>&1)
t "AC7 orchestrate.sh worktree cuts feat/w from 20.0" "[ \"\$(git -C '$W' rev-parse feat/w)\" = '$D20' ]"
git -C "$W" worktree remove --force "$T/.wt-help-c1" 2>/dev/null
git -C "$W" checkout -q -b feat/j 20.0
cp "$W/memory/inbox/2026-11-02-other.md" "$W/memory/inbox/2026-11-02-mine.md"; git -C "$W" add -A; git -C "$W" commit -qm "docs: mine"
pyimp() {  # pyimp <file> <expr>: imports a hyphenated script as module m and prints expr
  (cd "$W" && python3 -c "import importlib.util, sys; sys.path.insert(0, '$R/.claude/hooks'); s = importlib.util.spec_from_file_location('m', '$1'); m = importlib.util.module_from_spec(s); s.loader.exec_module(m); print($2)" 2>&1 </dev/null)
}
since=$(pyimp "$R/scripts/tdd-check.py" "m.default_since('.')")
[ "$since" = "$D20" ] && ok "AC7 tdd-check's default --since is the merge-base with 20.0" || no "AC7 tdd-check's default --since is the merge-base with 20.0 ($since vs $D20)"
te=$(pyimp "$R/.claude/hooks/check-journal.py" "m.touched_entries('.')[1]")
has "$te" 'mine' && ! has "$te" 'other' && ok "AC7 check-journal's touched entries: only this branch's" || no "AC7 check-journal's touched entries: only this branch's ($te)"
git -C "$W" checkout -q 20.0; git -C "$W" worktree add -q -b feat/m "$T/wt-m" 20.0
printf 'm\n' > "$T/wt-m/m.txt"; git -C "$T/wt-m" add m.txt; git -C "$T/wt-m" commit -qm m
git -C "$W" merge -q --no-ff -m "Merge feat/m" feat/m; git -C "$W" push -q origin 20.0 2>/dev/null
wo=$(cd "$W" && python3 "$R/scripts/worktrees.py" 2>&1)
printf '%s' "$wo" | sed -n '/ZOMBIE/,$p' | grep -q 'feat/m' && ok "AC7 worktrees: a branch merged into 20.0 only is a ZOMBIE" || no "AC7 worktrees: a branch merged into 20.0 only is a ZOMBIE ($wo)"
sg=$(cd "$W" && python3 -c "import importlib.util, sys; sys.path.insert(0, '$R/.claude/hooks'); s = importlib.util.spec_from_file_location('m', '$R/.claude/hooks/session-guard.py'); m = importlib.util.module_from_spec(s); s.loader.exec_module(m); print(m.classify_others([('$T/wt-m', 'feat/m')], '.')[1])" 2>&1 </dev/null)
has "$sg" 'feat/m' && ok "AC7 session-guard: the same branch is a zombie" || no "AC7 session-guard: the same branch is a zombie ($sg)"
W="$T/plainprs"; git -C "$W" checkout -q main
git -C "$W" worktree add -q -b feat/old "$T/wt-old" main; printf 'o\n' > "$T/wt-old/o.txt"; git -C "$T/wt-old" add o.txt; git -C "$T/wt-old" commit -qm o
git -C "$W" merge -q --no-ff -m "Merge feat/old" feat/old; git -C "$W" push -q origin main 2>/dev/null; git -C "$W" worktree add -q -b feat/new "$T/wt-new" main
wo=$(cd "$W" && python3 "$R/scripts/worktrees.py" 2>&1); zs=$(printf '%s' "$wo" | sed -n '/ZOMBIE/,$p')
printf '%s' "$zs" | grep -q 'feat/old' && ! printf '%s' "$zs" | grep -q 'feat/new' && ok "AC7 no branch_flow: a branch merged into main is a ZOMBIE, a fresh one is not (the old test never fired)" || no "AC7 no branch_flow: merged → ZOMBIE, fresh → LIVE ($wo)"
W="$T/plain"; git -C "$W" checkout -q main; printf 'p\n' > "$W/p.txt"; git -C "$W" add p.txt; git -C "$W" commit -qm "test: p"; git -C "$W" checkout -q -b feat/p
printf 'q\n' > "$W/q.txt"; git -C "$W" add q.txt; git -C "$W" commit -qm q
since=$(pyimp "$R/scripts/tdd-check.py" "m.default_since('.')")
[ "$since" = "$(git -C "$W" rev-parse main)" ] && ok "AC7 no branch_flow: tdd-check's --since is the merge-base with main, as today" || no "AC7 no branch_flow: tdd-check as today ($since)"
K="$R/.agents/skills"
for f in epe-3-execute/SKILL.md epe-autopilot/SKILL.md epe-orchestrator/SKILL.md epe-orchestrator/brief.md; do
  t "AC7 $f names branch-flow.py base" "grep -q 'branch-flow.py base' '$K/$f'"
done
t "AC7 install-hooks.sh asks branch-flow.py for the base" "grep -q 'branch-flow.py base' '$R/scripts/install-hooks.sh'"
t "AC7 the promote skill exists, linked, with its gates" "[ -f '$K/promote/SKILL.md' ] && [ -L '$R/.claude/skills/promote' ] && grep -q 'make promote' '$K/promote/SKILL.md' && grep -q 'make hotfix' '$K/promote/SKILL.md' && grep -q 'make backmerge' '$K/promote/SKILL.md'"
t "AC7 promote: acceptance never delegated, merge commit" "grep -qi 'never delegated' '$K/promote/SKILL.md' && grep -q 'merge commit' '$K/promote/SKILL.md'"
t "AC7 epe-autopilot's never column names the acceptance in staging" "grep -q '| .*accept.*staging' '$K/epe-autopilot/SKILL.md'"

# ---------------------------------------------------------------- R — what the review found (one round, three finders)
sync() { git -C "$W" fetch -q origin; git -C "$W" merge -q --ff-only "origin/$(git -C "$W" symbolic-ref --short HEAD)"; }  # the stage branches have no upstream
W="$T/rev"; mkrepo rev; git -C "$W" checkout -q 20.0
change "$W" C-01-old pending; git -C "$W" add -A; git -C "$W" commit -qm "feat: C-01-old (validation older than C-18)"; git -C "$W" push -q origin 20.0 2>/dev/null
merge_on_origin rev stage 20.0; merge_on_origin rev main stage; git -C "$W" checkout -q 20.0; sync
printf 'typo\n' >> "$W/changes/C-01-old/story.md"; git -C "$W" commit -qam "docs: typo in an old story"; git -C "$W" push -q origin 20.0 2>/dev/null
ghreset
expect "R  a typo in an old change folder does not block the promotion; it is listed as touched" 0 promote --to staging --dry-run -- 'C-01-old.*touched'
mkdir -p "$W/changes/C-3-c"; printf '## C-3-c\n' > "$W/changes/C-3-c/story.md"; git -C "$W" add -A; git -C "$W" commit -qm "docs: C-3-c"; git -C "$W" push -q origin 20.0 2>/dev/null
expect "R  a new change folder without validation.md blocks the promotion" 1 promote --to staging --dry-run -- 'C-3-c.*no validation.md'
printf 'Validation: none — a docs-only change\n' >> "$W/changes/C-3-c/story.md"; git -C "$W" commit -qam "docs: C-3-c has no validation"; git -C "$W" push -q origin 20.0 2>/dev/null
expect "R  … unless its story says «Validation: none — <reason>»" 0 promote --to staging --dry-run -- 'C-3-c.*none'
change "$W" C-4-d pending; git -C "$W" add -A; git -C "$W" commit -qm "feat: C-4-d"; git -C "$W" push -q origin 20.0 2>/dev/null
mkdir -p "$W/docs"
out=$(cd "$W/docs" && python3 "$BF" promote --to staging --dry-run 2>&1); r=$?
[ "$r" = 1 ] && has "$out" 'C-4-d' && ok "R  run from a subfolder, the gate still sees the change folders" || no "R  run from a subfolder, the gate still sees the change folders (rc $r: $out)"
setcfg "{\"changes_dir\": \"./changes/\", \"protected_branches\": [\"main\"], $FLOW}"
expect "R  changes_dir spelled ./changes/ → the same gate" 1 promote --to staging --dry-run -- 'C-4-d'
setcfg "{\"changes_dir\": \"changes\", \"protected_branches\": [\"main\"], $FLOW}"
git -C "$W" worktree add -q --detach "$T/rev-wt" origin/20.0
printf '{"changes_dir": "changes", "branch_flow": {"dev": "20.0", "staging": "stage", "main": "main", "checks": []}}\n' > "$W/harness.json"
sed 's/| pending |/| PASS |/' "$T/rev-wt/changes/C-4-d/validation.md" > "$T/v4.md"
(cd "$T/rev-wt" && cp "$T/v4.md" changes/C-4-d/validation.md && git commit -qam "docs: C-4-d run" && git push -q origin HEAD:20.0 2>/dev/null && : > .fail-check)
out=$(cd "$T/rev-wt" && python3 "$BF" promote --to staging --dry-run 2>&1); r=$?
[ "$r" = 1 ] && has "$out" 'check failed' && ok "R  the suites come from harness.json at the tested SHA, not from the main checkout's working tree" || no "R  the suites come from harness.json at the tested SHA (rc $r: $out)"
git -C "$W" checkout -q -- harness.json; git -C "$W" worktree remove --force "$T/rev-wt"; sync
ghreset
out=$(cd "$W" && PATH=/usr/bin:/bin python3 "$BF" promote --to staging 2>&1); r=$?
[ "$r" = 1 ] && has "$out" 'gh' && ! has "$out" 'running:' && ok "R  without gh, promote says so before running any suite" || no "R  without gh, promote says so before running any suite (rc $r: $out)"
SHA=$(git -C "$W" rev-parse origin/20.0)
expect "R  the body names the one merge command that cannot merge an untested head" 0 promote --to staging --dry-run -- "--match-head-commit $SHA"
out=$(cd "$W" && FAKE_DELETE=1 python3 "$BF" promote --to staging --dry-run 2>&1)
has "$out" 'delete' && ok "R  «delete branch on merge» on the remote → promote warns (it would delete the stage branch)" || no "R  «delete branch on merge» → promote warns ($out)"
ln -s "$R/scripts" "$W/scripts"; mkdir -p "$W/.claude"; ln -s "$R/.claude/hooks" "$W/.claude/hooks"; printf '/scripts\n/.claude/\n' >> "$W/.git/info/exclude"
mk() { (cd "$W" && make -s -f "$R/Makefile" "$@" 2>&1); }
has "$(mk promote TO=staging DRY_RUN=1)" 'Promotion: 20\.0 → stage' && ok "R  make promote TO=staging DRY_RUN=1 reaches the script" || no "R  make promote TO=staging DRY_RUN=1 reaches the script"
printf -- '- 2026-11-02 · C-4-d · rev\n' > "$W/changelog.d/2026-11-02-c-4-d.md"; git -C "$W" add changelog.d; git -C "$W" commit -qm "docs: fragment"; git -C "$W" push -q origin 20.0 2>/dev/null
merge_on_origin rev stage 20.0; git -C "$W" checkout -q 20.0
out=$(cd "$W" && ACCEPTED_BY="Env Person" make -s -f "$R/Makefile" promote TO=main DRY_RUN=1 2>&1)
has "$out" 'only a person' && ok "R  an ACCEPTED_BY exported in the shell is not an acceptance" || no "R  an ACCEPTED_BY exported in the shell is not an acceptance ($out)"
out=$(cd "$W" && VERSION=9.9.9 make -s -f "$R/Makefile" promote TO=main ACCEPTED_BY=Ana DRY_RUN=1 2>&1)
has "$out" 'Accepted in staging by Ana' && ! has "$out" '9\.9\.9' && ok "R  a VERSION exported in the shell is not the release version" || no "R  a VERSION exported in the shell is not the release version ($out)"
mk hotfix SLUG=fix-mk >/dev/null; t "R  make hotfix SLUG=… creates the branch" "git -C '$W' rev-parse -q --verify refs/heads/hotfix/fix-mk"
git -C "$W" checkout -q 20.0
has "$(mk backmerge DRY_RUN=1)" 'nothing to do' && ok "R  make backmerge DRY_RUN=1 reaches the script" || no "R  make backmerge DRY_RUN=1 reaches the script"
has "$(mk flow)" '20\.0 → stage → main' && ok "R  make flow reaches the script" || no "R  make flow reaches the script"
o=$(gc supervised "git push origin +stage" "$W"); has "$o" 'BLOCKED' && ok "R  a force push by +refspec to a stage is blocked" || no "R  a force push by +refspec to a stage is blocked ($o)"
W="$T/os"; mkrepo os "{\"changes_dir\": \"openspec/changes\", \"engine\": \"openspec\", \"protected_branches\": [\"main\"], $FLOW}"
git -C "$W" checkout -q 20.0; change "$W/openspec" archive/2026-11-02-x pending
git -C "$W" add -A; git -C "$W" commit -qm "feat: x, archived"; git -C "$W" push -q origin 20.0 2>/dev/null
expect "R  openspec: an archived change is gated as its own folder, not as archive/" 1 promote --to staging --dry-run -- '2026-11-02-x'
W="$T/shop"; git -C "$W" fetch -q origin; git -C "$W" checkout -q 20.0; git -C "$W" branch -f main origin/main
git -C "$W" worktree add -q "$T/shop-main" main; git -C "$W" worktree add -q -b fix/fresh "$T/shop-fresh" origin/main
zs=$(cd "$W" && python3 "$R/scripts/worktrees.py" 2>&1 | sed -n '/ZOMBIE/,$p')
! printf '%s' "$zs" | grep -q 'main\|fix/fresh' && ok "R  after a back-merge, a worktree on main and a branch fresh from main stay LIVE" || no "R  after a back-merge, main and a fresh branch stay LIVE ($zs)"
sg=$(cd "$W" && python3 -c "import importlib.util, sys; sys.path.insert(0, '$R/.claude/hooks'); s = importlib.util.spec_from_file_location('m', '$R/.claude/hooks/session-guard.py'); m = importlib.util.module_from_spec(s); s.loader.exec_module(m); print(m.classify_others([('$T/shop-main', 'main'), ('$T/shop-fresh', 'fix/fresh')], '.')[1])" 2>&1 </dev/null)
[ "$sg" = "[]" ] && ok "R  … and session-guard agrees" || no "R  … and session-guard agrees ($sg)"
W="$T/plainprs"
fp=$(pyimp "$R/scripts/worktrees.py" "(m.merged('feat/old', 'origin/main'), [setattr(m, 'git', (lambda g: lambda a, cwd=None: None if '--first-parent' in a else g(a, cwd))(m.git)), m.merged('feat/old', 'origin/main')][1])")
[ "$fp" = "(True, False)" ] && ok "R  a first-parent walk that fails means LIVE, not ZOMBIE" || no "R  a first-parent walk that fails means LIVE ($fp)"
git init -q -b master "$T/m"; printf 'x\n' > "$T/m/x"; git -C "$T/m" add x; git -C "$T/m" commit -qm x
out=$(cd "$T/m" && python3 "$BF" base 2>&1)
[ "$out" = master ] && ok "R  no branch_flow and no main: base is the branch that exists (master), not a made-up main" || no "R  no branch_flow and no main: base is master ($out)"
W="$T/prs"
cat > "$T/prs7.json" <<EOF
[{"number": 7, "title": "skip", "baseRefName": "main", "headRefName": "20.0", "headRefOid": "x", "body": "", "files": [{"path": "a.txt"}]},
 {"number": 8, "title": "drift fix", "baseRefName": "20.0", "headRefName": "stage", "headRefOid": "x", "body": "", "files": []},
 {"number": 9, "title": "bm", "baseRefName": "20.0", "headRefName": "main", "headRefOid": "x", "body": "", "files": []},
 {"number": 1, "title": "a", "baseRefName": "20.0", "headRefName": "feat/a", "headRefOid": "x", "body": "", "files": [{"path": "a.txt"}]}]
EOF
cp=$(cd "$W" && FAKE_PRS="$T/prs7.json" python3 "$R/scripts/check-prs.py" 2>&1)
has "$cp" '✗ #7 ' && has "$cp" 'gh pr edit 7 --base stage' && ok "R  check-prs: dev → main skips staging → ✗ with --base stage" || no "R  check-prs: dev → main → --base stage ($cp)"
! has "$cp" '#8 is a change PR' && has "$cp" '#8 ' && ok "R  check-prs: stage → dev is the drift fix, not a change PR" || no "R  check-prs: stage → dev is the drift fix ($cp)"
! has "$cp" '#9 is .* behind' && ok "R  check-prs: a back-merge is not «behind» because dev is ahead of main" || no "R  check-prs: a back-merge is not «behind» ($cp)"
! has "$cp" 'a\.txt → ' && ok "R  check-prs: a promotion carrying a file is not a «collision» with the change that brought it" || no "R  check-prs: no collision with a promotion ($cp)"

# ---------------------------------------------------------------- G — AC9, AC10: model gitflow (develop, main, release/* as the staging stage)
GF='{"changes_dir": "changes", "protected_branches": ["main"], "branch_flow": {"model": "gitflow", "dev": "develop", "main": "main", "checks": ["test ! -f .fail-check"]}}'
mkgf() {  # mkgf <name>: $T/<name>.git (bare origin) + $T/<name> (clone) with main and develop
  local W0="$T/$1"
  git init -q --bare "$T/$1.git"; git clone -q "$T/$1.git" "$W0" 2>/dev/null
  printf '%s\n' "$GF" > "$W0/harness.json"; mkdir -p "$W0/changelog.d"; printf '# fragments\n' > "$W0/changelog.d/README.md"
  printf '.fail-check\n' > "$W0/.gitignore"
  git -C "$W0" add -A; git -C "$W0" commit -qm init; git -C "$W0" push -q origin main 2>/dev/null
  git -C "$W0" branch develop; git -C "$W0" push -q origin develop 2>/dev/null
}
rels() { git --git-dir="$T/$1.git" for-each-ref --format='%(refname:short)' 'refs/heads/release/*'; }  # release branches on origin
oref() { git --git-dir="$T/$1.git" rev-parse "$2"; }                                                    # a ref on origin
W="$T/gf"; mkgf gf; git -C "$W" checkout -q develop
expect "AC9 gitflow: status exits 0 naming develop → release/* → main" 0 status -- 'develop → release/\* → main'
git -C "$W" checkout -q -b feature/x
expect "AC9 gitflow: base on feature/x prints develop" 0 base -- '^0|develop$'
expect "AC9 gitflow: base --branch hotfix/y prints main" 0 base --branch hotfix/y -- '^0|main$'
expect "AC9 gitflow: base --branch release/1.4.0 prints main" 0 base --branch release/1.4.0 -- '^0|main$'
git -C "$W" checkout -q develop; git -C "$W" branch -q -D feature/x
broken "an unknown model" '{"model": "trunk", "dev": "d", "staging": "s", "main": "m"}' 'branch_flow\.model must'
broken "staging under gitflow" '{"model": "gitflow", "dev": "d", "staging": "s", "main": "m"}' 'branch_flow\.staging does not apply'
broken "no staging under environments" '{"model": "environments", "dev": "d", "main": "m"}' 'branch_flow\.staging must'
git -C "$W" checkout -q -- harness.json
t "AC9 no model key is environments" "python3 -c 'import sys; sys.path.insert(0, \"$R/.claude/hooks\"); import _config; sys.exit(0 if _config.flow({\"branch_flow\": {\"dev\": \"d\", \"staging\": \"s\", \"main\": \"m\"}})[\"model\"] == \"environments\" else 1)'"
for c in "git push origin develop" "git push origin main" "git push origin release/1.4.0"; do
  o=$(gc supervised "$c" "$W"); has "$o" 'BLOCKED' && ok "AC9 gitflow: supervised blocks «${c}»" || no "AC9 gitflow: supervised blocks «${c}» ($o)"
done
o=$(gc supervised "git push -u origin feature/x" "$W"); has "$o" 'BLOCKED' && no "AC9 gitflow: a push of feature/x passes ($o)" || ok "AC9 gitflow: a push of feature/x passes"
d=$(bash "$R/scripts/orchestrate.sh" deny "$W" 2>/dev/null)
has "$d" 'git push \* develop' && has "$d" 'git push \* release/\*' && ok "AC9 orchestrate.sh deny lists develop and release/*" || no "AC9 orchestrate.sh deny lists develop and release/* ($d)"
change "$W" C-1-a PASS; printf -- '- 2026-11-02 · C-1-a · PR #1 · invoices show the VAT line\n' > "$W/changelog.d/2026-11-02-c-1-a.md"
git -C "$W" add -A; git -C "$W" commit -qm "feat: C-1-a"
change "$W" C-2-b pending; git -C "$W" add -A; git -C "$W" commit -qm "feat: C-2-b"; git -C "$W" push -q origin develop 2>/dev/null
ghreset
expect "AC10 a pending validation → exit 1 naming it" 1 promote --to staging --version 1.4.0 -- 'C-2-b'
sed 's/| pending |/| PASS |/' "$W/changes/C-2-b/validation.md" > "$T/v.md" && cp "$T/v.md" "$W/changes/C-2-b/validation.md"
git -C "$W" commit -qam "docs: C-2-b run"; git -C "$W" push -q origin develop 2>/dev/null
: > "$W/.fail-check"
expect "AC10 a failing check → exit 1 naming it" 1 promote --to staging --version 1.4.0 -- 'test ! -f .fail-check'
rm -f "$W/.fail-check"
expect "AC10 no VERSION → exit 1" 1 promote --to staging -- 'VERSION'
expect "AC10 a VERSION that is no version → exit 1" 1 promote --to staging --version 1.4 -- '1\.4'
[ -z "$(rels gf)" ] && ok "AC10 … and no release branch was created" || no "AC10 … and no release branch was created ($(rels gf))"
expect "AC10 --dry-run cuts nothing" 0 promote --to staging --version 1.4.0 --dry-run -- 'release/1\.4\.0'
[ -z "$(rels gf)" ] && ok "AC10 … and no release branch (dry run)" || no "AC10 … and no release branch (dry run) ($(rels gf))"
ghreset
expect "AC10 gate green → exit 0" 0 promote --to staging --version 1.4.0 -- 'release/1\.4\.0' 'running: test ! -f .fail-check'
[ "$(oref gf refs/heads/release/1.4.0)" = "$(oref gf refs/heads/develop)" ] && ok "AC10 release/1.4.0 on origin at develop's SHA" || no "AC10 release/1.4.0 on origin at develop's SHA"
[ "$(creates)" = 0 ] && ok "AC10 … and no PR opened: nothing merges at this step" || no "AC10 … and no PR opened"
expect "AC10 a release already open → exit 1" 1 promote --to staging --version 1.5.0 -- 'is open'
expect "AC9 gitflow: status names the open release" 0 status -- 'release/1\.4\.0' 'make promote TO=main'
git -C "$W" fetch -q origin; git -C "$W" checkout -q -b release/1.4.0 origin/release/1.4.0
printf 'fix\n' > "$W/fix.txt"; git -C "$W" add fix.txt; git -C "$W" commit -qm "fix: last-minute"; git -C "$W" push -q origin release/1.4.0 2>/dev/null
RSHA=$(git -C "$W" rev-parse HEAD)
ghreset
expect "AC10 to main without ACCEPTED_BY → exit 1" 1 promote --to main -- 'only a person'
: > "$W/.fail-check"
expect "AC10 to main re-runs the gate at the release's head: a failing check → exit 1" 1 promote --to main --accepted-by "Ana Gómez" -- 'check failed'
rm -f "$W/.fail-check"; git -C "$W" checkout -q develop
expect "AC10 to main from a checkout not at the release's head → exit 1" 1 promote --to main --accepted-by "Ana Gómez" -- 'git switch' "$RSHA"
git -C "$W" checkout -q release/1.4.0
[ "$(creates)" = 0 ] && ok "AC10 … and no PR opened yet" || no "AC10 … and no PR opened yet"
expect "AC10 accepted, gate green → exit 0" 0 promote --to main --accepted-by "Ana Gómez" -- 'pull/'
has "$(cat "$T/gh/log")" 'pr create.*--base main.*--head release/1\.4\.0' && ok "AC10 gh pr create --base main --head release/1.4.0" || no "AC10 gh pr create --base main --head release/1.4.0 ($(cat "$T/gh/log"))"
B=$(lastbody)
has "$B" 'invoices show the VAT line' && has "$B" 'Accepted in staging by Ana Gómez' && has "$B" "Tested SHA: $RSHA" && has "$B" 'Version: 1\.4\.0' && has "$B" 'test ! -f .fail-check.*exit 0' && has "$B" 'match-head-commit' \
  && ok "AC10 body: notes, acceptance, Tested SHA, version, gate, merge command" || { no "AC10 body: notes, acceptance, Tested SHA, version, gate, merge command"; printf '%s\n' "$B" | sed 's/^/         /'; }
printf '\n--- G body (as the fake gh received it) ---\n%s\n---\n' "$B"
merge_on_origin gf main release/1.4.0; git -C "$W" checkout -q develop
expect "AC10 merged, the fix not on develop → status exit 1, make backmerge" 1 status -- 'main.*1.*develop' 'make backmerge'
expect "AC10 a merged release branch still alive is named, not treated as open" 1 status -- 'release/1\.4\.0.*merged'
ghreset
expect "AC10 no release open → promote to main says how to start one" 1 promote --to main --accepted-by "Ana Gómez" -- 'make promote TO=staging'
ghreset
expect "AC10 backmerge → exit 0" 0 backmerge -- 'pull/'
[ "$(creates)" = 1 ] && has "$(cat "$T/gh/log")" 'pr create.*--base develop.*--head backmerge/develop-' && ok "AC10 backmerge opens backmerge/develop-<sha7> → develop" || no "AC10 backmerge opens backmerge/develop-<sha7> → develop ($(cat "$T/gh/log"))"
# ---------------------------------------------------------------- T — AC11: make tag (first pass, on the gitflow release just merged)
ghreset
expect "AC11 tag --dry-run prints it" 0 tag --dry-run -- 'v1\.4\.0'
git --git-dir="$T/gf.git" rev-parse -q --verify refs/tags/v1.4.0 >/dev/null && no "AC11 … and creates nothing" || ok "AC11 … and creates nothing"
expect "AC11 tag after a merged release: the version comes from release/1.4.0" 0 tag -- 'v1\.4\.0'
[ "$(git --git-dir="$T/gf.git" cat-file -t refs/tags/v1.4.0 2>/dev/null)" = tag ] && ok "AC11 v1.4.0 is annotated, on origin" || no "AC11 v1.4.0 is annotated, on origin"
[ "$(oref gf 'v1.4.0^{commit}')" = "$(oref gf refs/heads/main)" ] && ok "AC11 … at origin/main's SHA" || no "AC11 … at origin/main's SHA"
has "$(git --git-dir="$T/gf.git" for-each-ref --format='%(contents)' refs/tags/v1.4.0)" 'invoices show the VAT line' && ok "AC11 … with the new fragments as its message" || no "AC11 … with the new fragments as its message"
expect "AC11 tag again → nothing to tag" 0 tag -- 'nothing to tag'
expect "AC11 --version nope → exit 1" 1 tag --version nope -- 'nope'
merge_on_origin gf develop main; git -C "$W" checkout -q develop; git -C "$W" merge -q --ff-only origin/develop
expect "AC10 back-merged → status exit 0" 0 status -- 'nothing missing'
ghreset
expect "AC10 backmerge again → nothing to do" 0 backmerge -- 'nothing to do'
# a hotfix while a release is open: the back-merge also goes to the release (the page: «(or the current release branch)»)
change "$W" C-3-c PASS; printf -- '- 2026-11-02 · C-3-c · PR #3 · next\n' > "$W/changelog.d/2026-11-02-c-3-c.md"; git -C "$W" add -A; git -C "$W" commit -qm "feat: C-3-c"; git -C "$W" push -q origin develop 2>/dev/null
expect "AC10 a second release" 0 promote --to staging --version 2.0.0 -- 'release/2\.0\.0'
expect "AC5 gitflow: hotfix from main" 0 hotfix fix-b -- 'hotfix/fix-b'
printf 'hot\n' > "$W/hot.txt"; git -C "$W" add hot.txt; git -C "$W" commit -qm "fix: hot"; git -C "$W" push -q origin hotfix/fix-b 2>/dev/null
merge_on_origin gf main hotfix/fix-b; git -C "$W" checkout -q develop
ghreset
expect "AC10 hotfix with a release open → backmerge exit 0" 0 backmerge -- 'pull/'
L=$(cat "$T/gh/log")
[ "$(creates)" = 2 ] && has "$L" 'pr create.*--base develop' && has "$L" 'pr create.*--base release/2\.0\.0.*--head backmerge/release/2\.0\.0-' && ok "AC10 … to develop and to release/2.0.0" || no "AC10 … to develop and to release/2.0.0 ($L)"
expect "AC11 tag --version of an existing tag → exit 1" 1 tag --version 1.4.0 -- 'exists'
expect "AC11 no version anywhere (a hotfix, no fragment) → exit 1 asking for it" 1 tag -- 'VERSION='
merge_on_origin gf develop main; merge_on_origin gf release/2.0.0 main; git -C "$W" checkout -q develop; git -C "$W" merge -q --ff-only origin/develop
expect "AC11 status notes the commits on main since the tag, exit 0" 0 status -- 'since v1\.4\.0.*make tag'
RSHA=$(oref gf refs/heads/release/2.0.0); DSHA=$(oref gf refs/heads/develop)
cat > "$T/prsg.json" <<EOF
[{"number": 1, "title": "rel", "baseRefName": "main", "headRefName": "release/2.0.0", "headRefOid": "$RSHA", "body": "Tested SHA: $RSHA", "files": [{"path": "a.txt"}]},
 {"number": 2, "title": "skip", "baseRefName": "main", "headRefName": "develop", "headRefOid": "$DSHA", "body": "", "files": []},
 {"number": 3, "title": "feat", "baseRefName": "release/2.0.0", "headRefName": "feature/x", "headRefOid": "x", "body": "", "files": []},
 {"number": 4, "title": "fix", "baseRefName": "release/2.0.0", "headRefName": "fix/y", "headRefOid": "x", "body": "", "files": [{"path": "a.txt"}]},
 {"number": 5, "title": "chg", "baseRefName": "develop", "headRefName": "feature/z", "headRefOid": "x", "body": "", "files": []}]
EOF
cp=$(cd "$W" && FAKE_PRS="$T/prsg.json" python3 "$R/scripts/check-prs.py" 2>&1)
has "$cp" '#1 promotion release/2\.0\.0 → main' && ok "AC10 check-prs: release/2.0.0 → main is a promotion" || no "AC10 check-prs: release/2.0.0 → main is a promotion ($cp)"
has "$cp" '✗ #2 ' && has "$cp" 'make promote TO=staging' && ok "AC10 check-prs: develop → main skips the release → ✗" || no "AC10 check-prs: develop → main skips the release → ✗ ($cp)"
has "$cp" '✗ #3 ' && ok "AC10 check-prs: a feature on a release branch → ✗ (only fixes and docs)" || no "AC10 check-prs: a feature on a release branch → ✗ ($cp)"
! has "$cp" '✗ #4 ' && ! has "$cp" '✗ #5 ' && ok "AC10 check-prs: a fix on the release and a feature on develop pass" || no "AC10 check-prs: a fix on the release and a feature on develop pass ($cp)"
! has "$cp" 'a\.txt → ' && ok "AC10 check-prs: a release PR is not a «collision» with a fix on it" || no "AC10 check-prs: a release PR is not a «collision» ($cp)"
W="$T/gf2"; mkgf gf2; git -C "$W" checkout -q main; printf 'h\n' > "$W/h.txt"; git -C "$W" add h.txt; git -C "$W" commit -qm "fix: on main"; git -C "$W" push -q origin main 2>/dev/null
git -C "$W" checkout -q develop; printf 'd\n' > "$W/d.txt"; git -C "$W" add d.txt; git -C "$W" commit -qm "feat: d"; git -C "$W" push -q origin develop 2>/dev/null
expect "AC10 main has a commit develop lacks → no release until back-merged" 1 promote --to staging --version 2.0.0 -- 'backmerge'
[ -z "$(rels gf2)" ] && ok "AC10 … and no release branch" || no "AC10 … and no release branch"
expect "AC10 nothing new on develop, gf2 aside: to main with no release says how to start one" 1 promote --to main --accepted-by X -- 'make promote TO=staging'
merge_on_origin gf2 develop main; git -C "$W" checkout -q develop; git -C "$W" merge -q --ff-only origin/develop
expect "AC10 back-merged: the release is cut" 0 promote --to staging --version 2.0.0 -- 'release/2\.0\.0'
git --git-dir="$T/gf2.git" update-ref refs/heads/release/2.1.0 "$(oref gf2 refs/heads/develop)"
git -C "$W" fetch -q origin; git -C "$W" checkout -q -b release/2.0.0 origin/release/2.0.0
expect "AC10 two releases open and no VERSION → exit 1 naming both" 1 promote --to main --accepted-by X -- 'release/2\.0\.0' 'release/2\.1\.0'
expect "AC10 VERSION picks one; no new fragment → exit 1" 1 promote --to main --accepted-by X --version 2.0.0 -- 'changelog\.d/'
# ---------------------------------------------------------------- T — AC11: where the version comes from, environments model
W="$T/te"; mkrepo te; git -C "$W" checkout -q 20.0
ship() {  # ship <file> <line>: a commit through 20.0 → stage → main, merged as a person would
  printf '%s\n' "$2" > "$W/$1"; git -C "$W" add "$1"; git -C "$W" commit -qm "ship $1"; git -C "$W" push -q origin 20.0 2>/dev/null
  merge_on_origin te stage 20.0; merge_on_origin te main stage; git -C "$W" checkout -q 20.0
}
ship changelog.d/2026-11-02-a.md '- 2026-11-02 · 2.1.0 · **a** · the first'
expect "AC11 environments: the version comes from the fragment" 0 tag -- 'v2\.1\.0'
ship VERSION 2.2.0
expect "AC11 environments: no fragment names one → the VERSION file" 0 tag -- 'v2\.2\.0'
ship changelog.d/2026-11-02-b.md '- 2026-11-02 · 3.0.0 · **b**'; ship changelog.d/2026-11-02-c.md '- 2026-11-02 · 3.1.0 · **c**'
expect "AC11 environments: two versions in the fragments → the highest, over the file" 0 tag -- 'v3\.1\.0'
ship changelog.d/2026-11-02-d.md '- 2026-11-02 · 9.9.9 · **d**'
printf '#!/bin/sh\nexit 1\n' > "$T/te.git/hooks/pre-receive"; chmod +x "$T/te.git/hooks/pre-receive"
expect "AC11 the remote rejects the tag → exit 1" 1 tag -- 'v9\.9\.9'
git -C "$W" rev-parse -q --verify refs/tags/v9.9.9 >/dev/null && no "AC11 … and no local tag left behind" || ok "AC11 … and no local tag left behind"
rm -f "$T/te.git/hooks/pre-receive"
W="$T/plain"; expect "AC11 no branch_flow: tag exits 2 saying so" 2 tag -- 'no branch_flow'
W="$T/rev"; has "$(mk tag VERSION=7.7.7 DRY_RUN=1)" 'v7\.7\.7' && ok "AC11 make tag VERSION=… DRY_RUN=1 reaches the script" || no "AC11 make tag VERSION=… DRY_RUN=1 reaches the script"
# ---------------------------------------------------------------- AC12 — written, with the choice explained
DOC="$R/docs/branch-flow.md"
t "AC12 the doc: both models, when to use each, the warning, what was left out" "( for k in '\"model\"' gitflow environments legacy 'make tag' 'support/' 'release/' 'feature/'; do grep -q -- \"\$k\" '$DOC' || exit 1; done )"
t "AC12 the skill names both models and make tag" "grep -q gitflow '$K/promote/SKILL.md' && grep -q 'make tag' '$K/promote/SKILL.md'"
t "AC12 research: the page, dated, and the plugin" "grep -q 'gitflow-workflow' '$R/memory/research/branch-flows.md' && grep -q 'git flow init' '$R/memory/research/branch-flows.md' && grep -q 'historical purposes' '$R/memory/research/branch-flows.md'"
t "AC12 AGENTS.md and epe-3-execute name feature/" "grep -q 'feature/' '$R/AGENTS.md' && grep -q 'feature/' '$K/epe-3-execute/SKILL.md'"

# ---------------------------------------------------------------- AC8 — written, portable, versioned
DOC="$R/docs/branch-flow.md"; RES="$R/memory/research/branch-flows.md"
t "AC8 docs/branch-flow.md: config, PR kinds, merge commit, hotfix, backmerge, adoption" "( for k in branch_flow 'make promote' 'merge commit' 'make hotfix' 'make backmerge' 'default branch' 'protection' 'existing project' checks; do grep -qi \"\$k\" '$DOC' || exit 1; done )"
t "AC8 research: each source with its URL and date" "( for k in atlassian.com/git/tutorials marketplace.atlassian.com docs.github.com trunkbaseddevelopment.com nvie.com gitlab odoo.com martinfowler.com 2026-11-02 '\[VERIFIED\]' '\[OPINION\]'; do grep -q \"\$k\" '$RES' || exit 1; done )"
t "AC8 branch-flow.py: stdlib only, python 3.8 grammar" "python3 -c 'import ast, sys; src = open(\"$BF\").read(); tree = ast.parse(src, feature_version=(3, 8)); mods = {(n.module if isinstance(n, ast.ImportFrom) else a.name).split(\".\")[0] for n in ast.walk(tree) if isinstance(n, (ast.Import, ast.ImportFrom)) for a in (n.names if isinstance(n, ast.Import) else [n])}; std = set(sys.builtin_module_names) | {\"argparse\", \"json\", \"os\", \"re\", \"subprocess\", \"sys\", \"tempfile\", \"datetime\", \"shlex\", \"shutil\", \"importlib\", \"_config\"}; sys.exit(0 if mods <= std else (print(mods - std) or 1))'"
t "AC8 the check runs on /bin/bash (3.2 on macOS)" "[ -x /bin/bash ]"
t "AC8 AGENTS.md: git flow and skill table name the flow (the map lines are shared: closed/)" "grep -q 'branch_flow' '$R/AGENTS.md' && grep -q 'promote' '$R/AGENTS.md' && grep -q '| .*\`promote\`' '$R/AGENTS.md'"
t "AC8 skills README lists promote" "grep -q '| \`promote\`' '$R/.agents/skills/README.md'"
t "AC8 docs/epe-cycle.md names the flow" "grep -q 'branch-flow.md' '$R/docs/epe-cycle.md'"
t "AC8 _config.py documents branch_flow" "grep -q 'branch_flow' '$R/.claude/hooks/_config.py'"
t "AC8 version ≥ 0.4.9 in VERSION and harness.json" "python3 -c 'import json, sys; v = open(\"$R/VERSION\").read().strip(); h = json.load(open(\"$R/harness.json\"))[\"harness_version\"]; t = lambda s: tuple(int(x) for x in s.split(\".\")); sys.exit(0 if v == h and t(v) >= (0, 4, 9) else 1)'"
t "AC8 a changelog fragment for the flow" "grep -lq 'branch_flow\|dev → staging' '$R'/changelog.d/2026-11-02-*.md"
t "AC8 the meta-improvement, applied" "f=\$(grep -l 'branch_flow\|dev → staging' '$R'/memory/meta-improvements/2026-11-02-*.md) && [ -n \"\$f\" ] && grep -q 'applied' \$f"
t "AC8 the Makefile has flow, promote, hotfix, backmerge, tag" "( for k in flow promote hotfix backmerge tag; do grep -q \"^\$k:\" '$R/Makefile' || exit 1; done )"

echo
if [ "$fail" = 0 ]; then echo "C-20: every case passes (0 WRONG)"; else echo "C-20: some case is WRONG"; fi
exit "$fail"
