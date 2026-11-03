#!/usr/bin/env bash
# C-22: reproducible check of the orchestrator fixes measured in real runs (2026-11-02): merging into your own branch passes and
# onto a protected or stage branch does not (guard-commands, deny list); a resumed child's silence counted from its resume; the
# main checkout put back on its branch; `make checks`; the brief for a public repo; the AGENTS.md map; 0.5.1. No real model: a
# fake `claude` in the PATH. Runs the scripts with /bin/bash (3.2 on macOS).
# Usage: check.sh <harness root>. Exits 1 if any case is wrong.
set -u
R=$(cd "$1" && pwd); S="$R/scripts/orchestrate.sh"; K="$R/.agents/skills/epe-orchestrator"; G="$R/.claude/hooks/guard-commands.py"
fail=0; B=/bin/bash; [ -x "$B" ] || B=bash
ok() { printf 'ok     %s\n' "$1"; }
no() { printf 'WRONG  %s\n' "$1"; fail=1; }
t() { if eval "$2" >/dev/null 2>&1; then ok "$1"; else no "$1"; fi; }
has() { case "$2" in *"$3"*) ok "$1";; *) no "$1"; printf '%s\n' "$2" | head -n 8 | sed 's/^/         /';; esac; }
hasnt() { case "$2" in *"$3"*) no "$1"; printf '%s\n' "$2" | head -n 8 | sed 's/^/         /';; *) ok "$1";; esac; }
line() { printf '%s\n' "$2" | grep -qxF -- "$3" && ok "$1" || no "$1"; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
T=$(cd "$T" && pwd -P)
gitq() { git -c user.email=t@t -c user.name=t "$@"; }

# ---------- AC1: the fixture repo, with a worktree on each branch the hook must judge ----------
FX="$T/fx"; mkdir -p "$FX"
cat > "$FX/harness.json" <<'JSON'
{"protected_branches": ["main", "release"],
 "branch_flow": {"dev": "dev", "staging": "staging", "main": "main", "checks": []}}
JSON
printf 'all:\n\techo "git merge"\n' > "$FX/Makefile"
git -C "$FX" init -q -b main && gitq -C "$FX" add -A && gitq -C "$FX" commit -qm base
for b in dev staging release/1.2 improve/x feature/main; do git -C "$FX" branch -q "$b"; done
git -C "$FX" remote add origin "$T/fx.git"  # `origin/main` is a remote's copy only when origin is a remote
git -C "$FX" switch -q improve/x
git -C "$FX" worktree add -q "$T/wt-main" main
git -C "$FX" worktree add -q "$T/wt-staging" staging
git -C "$FX" worktree add -q "$T/wt-release" release/1.2

hk() {  # hk <profile> <cwd> <command>: the hook's stdout for a Bash call
  python3 -c 'import json, sys; print(json.dumps({"tool_name": "Bash", "tool_input": {"command": sys.argv[2]}, "cwd": sys.argv[1]}))' \
    "$2" "$3" | HARNESS_PROFILE="$1" python3 "$G" 2>/dev/null
}
pass_() { local o; o=$(hk supervised "$2" "$3"); case "$o" in *'"deny"'*) no "$1: $3 ($o)";; *) ok "$1: $3";; esac; }
deny_() { local o; o=$(hk supervised "$2" "$3"); case "$o" in *'"deny"'*"${4:-}"*) ok "$1: $3";; *) no "$1: $3 (${o:-allowed})";; esac; }

for c in "git merge main" "git merge --no-edit origin/main" "git pull --no-rebase origin main"; do
  pass_ "AC1.1 on improve/x, integrating main passes" "$FX" "$c"
done
for c in "git merge improve/x" "git pull --no-rebase origin improve/x" "git pull --rebase origin improve/x"; do
  deny_ "AC1.2 on main, merging another branch is blocked" "$T/wt-main" "$c" "onto main"
done
for c in "git pull --ff-only" "git pull" "git pull origin main" "git merge --ff-only origin/main" "git merge --abort" \
         "git merge-base main HEAD" 'grep -n "git merge" Makefile'; do
  pass_ "AC1.3 on main, syncing or reading passes" "$T/wt-main" "$c"
done
deny_ "AC1.2 on main, a local branch whose name ends in /main is not main's remote copy" "$T/wt-main" "git merge feature/main" "onto main"
deny_ "AC1.4 from improve/x, checkout main then merge" "$FX" "git checkout main && git merge improve/x" "onto main"
deny_ "AC1.4 from improve/x, switch main; merge" "$FX" "git switch main; git merge --no-edit improve/x" "onto main"
deny_ "AC1.4 git -C a checkout on main" "$FX" "git -C $T/wt-main merge improve/x" "onto main"
deny_ "AC1.4 cd to a checkout on main" "$FX" "cd $T/wt-main && git merge improve/x" "onto main"
deny_ "AC1.4 a directory it cannot resolve" "$FX" 'git -C "$WT" merge improve/x' "cannot tell"
# found by the agent's pass beyond the table (validation.md AC1.9, AC1.10)
deny_ "AC1.9 git switch - goes back to main (FX came from main), then merge" "$FX" "git switch - && git merge improve/x" "onto main"
mkdir -p "$T/sp ace"; git -C "$FX" worktree add -q -b release/2.0 "$T/sp ace/wr" main
deny_ "AC1.10 git -C with a quoted path that holds a space" "$FX" "git -C \"$T/sp ace/wr\" merge improve/x" "onto release/2.0"
deny_ "AC1.10 cd to a quoted path that holds a space" "$FX" "cd \"$T/sp ace/wr\" && git merge improve/x" "onto release/2.0"
pass_ "AC1.4 checkout main, then back to your branch, then merge" "$FX" "git checkout main && git checkout improve/x && git merge main"
deny_ "AC1.5 on staging (a stage branch)" "$T/wt-staging" "git merge dev" "onto staging"
deny_ "AC1.5 on release/1.2 (under a protected name)" "$T/wt-release" "git merge dev" "onto release/1.2"
o=$(hk autonomous "$T/wt-main" "git merge improve/x")
case "$o" in *'"deny"'*) no "AC1.7 autonomous warns, does not block ($o)";; *autonomous*) ok "AC1.7 autonomous warns, does not block";; *) no "AC1.7 autonomous warns ($o)";; esac
out=$("$B" "$S" deny "$FX" 2>/dev/null)
hasnt "AC1.6 deny no longer prints Bash(git merge *)" "$out" "Bash(git merge *)"
hasnt "AC1.6 … nor Bash(git -C * merge *)" "$out" "Bash(git -C * merge *)"
for p in "Bash(gh pr merge *)" "Bash(git push * main)" "Bash(git push * staging)" "Bash(gh api *pulls/*/merge*)"; do
  line "AC1.6 deny still prints $p" "$out" "$p"
done

# ---------- review (one round, 2026-11-03): merges the first parser let through ----------
WM="$T/wt-main"; mkdir -p "$FX/sub"
deny_ "R1 a -m heredoc message (the house style)" "$WM" "git merge --no-ff -m \"\$(cat <<'EOF'
Merge improve/x

Co-Authored-By: x
EOF
)\" improve/x" "onto main"
for c in 'git merge --no-ff -m "sync; release prep" improve/x' 'git merge -m "a | b" improve/x' 'git merge -m "a && b" improve/x' \
         'git merge -m "Merge main; resolve conflicts" improve/x' "git merge -m 'two
lines' improve/x"; do
  deny_ "R1 a separator inside a quoted message" "$WM" "$c" "onto main"
done
for c in "timeout 120 git merge improve/x" "nice git merge improve/x" "sudo git merge improve/x" "! git merge improve/x" \
         "if git merge improve/x; then echo ok; fi" "git fetch origin && if ! git merge --no-edit improve/x; then git merge --abort; fi" \
         'for b in improve/x; do git merge "$b"; done' "xargs -n1 git merge improve/x"; do
  deny_ "R2 a wrapper or shell keyword before git" "$WM" "$c" "onto main"
done
for c in "cd $WM 2>/dev/null && git merge improve/x" "cd $WM >/dev/null && git merge improve/x" "cd -- $WM && git merge improve/x" \
         "pushd $WM && git merge improve/x" "sh -c 'cd $WM && git merge improve/x'" "git checkout main && cd sub && git merge improve/x" \
         "git switch main && git -C sub merge improve/x" "git checkout @{-1} && git merge improve/x"; do
  deny_ "R3 a directory or branch change the first parser missed" "$FX" "$c" "onto main"
done
pass_ "R3 a subshell's cd does not leak" "$FX" "(cd $WM && git status); git merge main"
for c in "git checkout --track origin/staging && git merge dev" "git checkout -t origin/release/2.0 && git merge improve/x" \
         "git switch --track origin/release/2.0 && git merge improve/x" "git checkout -q Main && git merge improve/x"; do
  deny_ "R4 --track, -t and a branch name in other case" "$FX" "$c" "onto"
done
GD=$(git -C "$WM" rev-parse --absolute-git-dir)
deny_ "R5 GIT_DIR= prefix pointing at a checkout on main" "$FX" "GIT_DIR=$GD git merge improve/x" "onto main"
pass_ "R8 a new worktree on a new branch, then merge main there" "$FX" "git worktree add -b nueva $T/w2 main && cd $T/w2 && git merge main"
deny_ "R8 a new worktree on release/1.2, then merge there" "$FX" "git worktree add $T/w3 release/1.2 && git -C $T/w3 merge dev" "onto release/1.2"
FX2="$T/fx2"; mkdir -p "$FX2"
printf '{"protected_branches": ["main"], "branch_flow": {"dev": "dev", "staging": "staging", "main": "main", "checks": "make test"}}\n' > "$FX2/harness.json"
git -C "$FX2" init -q -b main && gitq -C "$FX2" add -A && gitq -C "$FX2" commit -qm base && git -C "$FX2" branch -q staging && git -C "$FX2" switch -qc feat
deny_ "R6 a branch_flow with a broken key still protects its stages" "$FX2" "git checkout -q staging && git merge feat" "onto staging"

# ---------- orchestrate fixtures: a fake claude that records its branch ----------
mkdir -p "$T/bin" "$T/fake"
cat > "$T/bin/claude" <<'SH'
#!/bin/sh
git branch --show-current > "$FAKE_OUT/branch"
for a in "$@"; do printf '%s\n' "$a"; done > "$FAKE_OUT/args"
if [ -n "${FAKE_SWITCH:-}" ]; then git switch -qc "$FAKE_SWITCH"; fi
if [ -n "${FAKE_DIRTY:-}" ]; then : > left-behind.txt; fi
case "${FAKE_MODE:-}" in hang) exec sleep 60;; esac
printf '%s\n' '{"type":"system","subtype":"init","session_id":"s1"}'
printf '%s\n' '{"type":"result","subtype":"success","is_error":false,"num_turns":1,"duration_ms":1000,"total_cost_usd":0.01,"result":"PR: x\nline 2\nline 3\nline 4"}'
SH
chmod +x "$T/bin/claude"
printf 'Haz X.\n' > "$T/brief.md"
P="$T/proj"; mkdir -p "$P"; printf 'x\n' > "$P/a.txt"
git -C "$P" init -q -b main && gitq -C "$P" add -A && gitq -C "$P" commit -qm base
O="$T/orq"
run() { (cd "$T" && PATH="$T/bin:$PATH" ORCH_DIR="$O" ORCH_POLL_S=1 FAKE_OUT="$T/fake" "$@"); }
cur() { git -C "$P" branch --show-current; }
pid_of() { sed -n 's/^pid=//p' "$O/$1.meta" | tail -n 1; }

# ---------- AC2: silence counted from the resume ----------
run "$B" "$S" launch "$P" "$T/brief.md" A >/dev/null 2>&1
python3 -c 'import os, sys, time; t = time.time() - 36000; os.utime(sys.argv[1], (t, t))' "$O/A.jsonl"
out=$(run env FAKE_MODE=hang ORCH_STALL_S=6 ORCH_HEARTBEAT_S=3 "$B" "$S" resume A "$T/brief.md" 2>&1)
has "AC2.1 resume of a child whose jsonl is 10 h old → HEARTBEAT" "$out" "HEARTBEAT"
hasnt "AC2.1 … not STALLED at once" "$out" "STALLED"
t "AC2.1 … the meta records the run's start" "grep -qE '^run=[0-9]+$' '$O/A.meta'"
out=$(run env ORCH_STALL_S=6 ORCH_HEARTBEAT_S=30 "$B" "$S" wait A 2>&1)
n=$(printf '%s\n' "$out" | sed -n 's/^STALLED A (\([0-9]*\) s.*/\1/p')
if [ -n "$n" ] && [ "$n" -ge 6 ] && [ "$n" -lt 60 ]; then ok "AC2.2 later wait → STALLED A ($n s), counted from the resume"
else no "AC2.2 later wait → STALLED A (<60 s) (got: $(printf '%s' "$out" | head -n 1))"; fi
run "$B" "$S" stop A >/dev/null 2>&1
printf 'cwd=%s\npid=%s\nbranch_start=main\n' "$P" "$$" > "$O/OLD.meta"; : > "$O/OLD.jsonl"
out=$(run env ORCH_STALL_S=20 ORCH_HEARTBEAT_S=2 "$B" "$S" wait OLD 2>&1); rc=$?
[ "$rc" = 0 ] && has "AC2.3 a 0.5.0 meta (no run=) still waits from the mtime" "$out" "HEARTBEAT" || no "AC2.3 a 0.5.0 meta (rc $rc: $out)"
rm -f "$O/OLD.meta" "$O/OLD.jsonl"
t0=$(date +%s)
out=$(run env FAKE_MODE=hang ORCH_STALL_S=2 "$B" "$S" launch "$P" "$T/brief.md" H 2>&1)
has "AC2.4 a fresh hung launch → STALLED H" "$out" "STALLED H"
[ $(( $(date +%s) - t0 )) -lt 30 ] && ok "AC2.4 … within 30 s" || no "AC2.4 … within 30 s"
run "$B" "$S" stop H >/dev/null 2>&1

# ---------- AC3: the checkout goes back to its branch ----------
[ "$(cur)" = main ] || git -C "$P" switch -q main
out=$(run env FAKE_SWITCH=feat/otra "$B" "$S" launch "$P" "$T/brief.md" C 2>&1)
[ "$(cur)" = main ] && ok "AC3.1 clean child on feat/otra → checkout back on main" || no "AC3.1 checkout back on main (on $(cur))"
meta=$(cat "$O/C.meta")
line "AC3.1 meta branch_end=feat/otra" "$meta" "branch_end=feat/otra"
line "AC3.1 meta branch_restored=main" "$meta" "branch_restored=main"
has "AC3.1 the wait says it put the checkout back" "$out" "put back on main"
pr=$(run "$B" "$S" progress C 2>&1)
has "AC3.1 progress says «put back on main»" "$pr" "put back on main"
hasnt "AC3.1 … and no «put it back» warning" "$pr" "put it back"
out=$(run "$B" "$S" resume C "$T/brief.md" 2>&1)
[ "$(cat "$T/fake/branch")" = feat/otra ] && ok "AC3.3 resume runs the child on feat/otra again" || no "AC3.3 resume runs on feat/otra (ran on $(cat "$T/fake/branch"))"
has "AC3.3 resume says where it put the checkout" "$out" "back on feat/otra, where the child left it"
[ "$(cur)" = main ] && ok "AC3.3 … and back on main when it ends" || no "AC3.3 back on main after the resume (on $(cur))"
run "$B" "$S" launch "$P" "$T/brief.md" N >/dev/null 2>&1
t "AC3.4 a child that stays on main: no branch_restored" "! grep -q '^branch_restored=' '$O/N.meta'"
pr=$(run "$B" "$S" progress N 2>&1); hasnt "AC3.4 … and no checkout line" "$pr" "checkout:"
run env FAKE_SWITCH=feat/parada FAKE_MODE=hang ORCH_STALL_S=2 "$B" "$S" launch "$P" "$T/brief.md" X >/dev/null 2>&1
run "$B" "$S" stop X >/dev/null 2>&1
[ "$(cur)" = main ] && ok "AC3.5 stop of a clean child on feat/parada → back on main" || no "AC3.5 stop puts it back (on $(cur))"
t "AC3.5 … recorded" "grep -qx 'branch_restored=main' '$O/X.meta'"
out=$(run env FAKE_SWITCH=feat/sucia FAKE_DIRTY=1 "$B" "$S" launch "$P" "$T/brief.md" D 2>&1)
[ "$(cur)" = feat/sucia ] && ok "AC3.2 dirty child → checkout stays on feat/sucia" || no "AC3.2 dirty stays (on $(cur))"
pr=$(run "$B" "$S" progress D 2>&1)
has "AC3.2 progress warns «put it back»" "$pr" "put it back"
has "AC3.2 … and dirty" "$pr" "dirty"
t "AC3.2 … no branch_restored" "! grep -q '^branch_restored=' '$O/D.meta'"
rm -f "$P/left-behind.txt"; git -C "$P" switch -q main
P9="$T/gone"; git clone -q "$P" "$P9"
run env FAKE_MODE=hang ORCH_STALL_S=2 "$B" "$S" launch "$P9" "$T/brief.md" G9 >/dev/null 2>&1
rm -rf "$P9"; out=$(run "$B" "$S" stop G9 2>&1); rc=$?
[ "$rc" = 0 ] && has "R9 stop when the checkout is gone still records the end" "$out" "stopped child G9" || no "R9 stop with the checkout gone (rc $rc: $out)"
t "R9 … rc=stopped in the meta" "grep -qx 'rc=stopped' '$O/G9.meta'"

# ---------- AC4: make checks ----------
C="$T/cr"; mkdir -p "$C/changes/A-root" "$C/changes/B-hooks" "$C/changes/_archive/Z-old" "$C/changes/E-es" "$C/.claude/hooks"
printf '{"changes_dir": "changes"}\n' > "$C/harness.json"
printf '#!/usr/bin/env bash\n# A. Usage: check.sh <harness root>. Exits 1 if wrong.\n[ -f "$1/harness.json" ] && echo "ok     a1" && echo "ok     a2" && echo "A: 0 WRONG"\n' > "$C/changes/A-root/check.sh"
printf '#!/usr/bin/env bash\n# B. Usage: check.sh <hooks-dir>\ncase "$1" in */.claude/hooks) echo "ok     b1";; *) echo "WRONG  got $1"; exit 1;; esac\n' > "$C/changes/B-hooks/check.sh"
printf '#!/usr/bin/env bash\n# Z. Usage: check.sh [<harness-root>] (default: this repo)\n[ -f "$1/harness.json" ] && echo "ok     z1"\n' > "$C/changes/_archive/Z-old/check.sh"
printf '#!/usr/bin/env bash\n# E. Uso: check.sh <raíz>\n[ -f "$1/harness.json" ] && echo "ok     e1"\n' > "$C/changes/E-es/check.sh"
out=$(python3 "$R/scripts/checks.py" --root "$C" 2>&1); rc=$?
[ "$rc" = 0 ] && ok "AC4.1 all pass → exit 0" || no "AC4.1 all pass → exit 0 (rc $rc: $out)"
has "AC4.1 total line" "$out" "4 checks · 5 ok · 0 WRONG · 0 failed"
printf '%s\n' "$out" | grep -qE '^PASS +A-root +2 ok · 0 WRONG · rc 0 · [0-9]+ s$' && ok "AC4.1 per-check line with counts and rc" || no "AC4.1 per-check line with counts and rc ($out)"
has "AC4.4 «0 WRONG» in a summary line is not a WRONG" "$out" "0 WRONG · 0 failed"
has "AC4.4 the _archive check ran" "$out" "Z-old"
mkdir -p "$C/changes/F-fails"
printf '#!/usr/bin/env bash\n# Usage: check.sh <harness root>\necho "ok     f1"; echo "WRONG  f2"; exit 1\n' > "$C/changes/F-fails/check.sh"
out=$(python3 "$R/scripts/checks.py" --root "$C" 2>&1); rc=$?
[ "$rc" = 1 ] && ok "AC4.2 a failing check → exit 1" || no "AC4.2 a failing check → exit 1 (rc $rc)"
printf '%s\n' "$out" | grep -E 'F-fails' | grep -qi 'fail' && ok "AC4.2 … names it as failed" || no "AC4.2 … names it as failed ($out)"
has "AC4.2 total counts its WRONG" "$out" "1 WRONG · 1 failed"
rm -rf "$C/changes/F-fails"; mkdir -p "$C/changes/G-noarg"
printf '#!/usr/bin/env bash\ntouch "%s/G-ran"; echo "ok     g"\n' "$T" > "$C/changes/G-noarg/check.sh"
out=$(python3 "$R/scripts/checks.py" --root "$C" 2>&1); rc=$?
[ "$rc" = 1 ] && has "AC4.3 no Usage line → «declares no argument», exit 1" "$out" "declares no argument" || no "AC4.3 no Usage → exit 1 (rc $rc)"
t "AC4.3 … and it is not run" "[ ! -e '$T/G-ran' ]"
rm -rf "$C/changes/G-noarg"; mkdir -p "$C/changes/H-cannot"
printf '#!/usr/bin/env bash\n# Usage: check.sh <harness root>\necho "node missing" >&2; exit 2\n' > "$C/changes/H-cannot/check.sh"
out=$(python3 "$R/scripts/checks.py" --root "$C" 2>&1); rc=$?
[ "$rc" = 1 ] && has "AC4.6 a check that exits 2 → failed with rc 2" "$out" "rc 2" || no "AC4.6 exit 2 → failed (rc $rc)"
hasnt "AC4.6 … never «skipped»" "$out" "skipped"
mkdir -p "$T/none"; printf '{}\n' > "$T/none/harness.json"
out=$(python3 "$R/scripts/checks.py" --root "$T/none" 2>&1); rc=$?
[ "$rc" = 0 ] && has "AC4.3 a repo with no checks → 0 checks, exit 0" "$out" "0 checks" || no "AC4.3 no checks (rc $rc: $out)"
OS="$T/os"; mkdir -p "$OS/openspec/changes/y" "$OS/openspec/changes/archive/2026-01-01-x"
printf '{"engine": "openspec"}\n' > "$OS/harness.json"
for d in y archive/2026-01-01-x; do printf '#!/usr/bin/env bash\n# Usage: check.sh <harness root>\necho "ok     o"\n' > "$OS/openspec/changes/$d/check.sh"; done
out=$(python3 "$R/scripts/checks.py" --root "$OS" 2>&1)
has "R11 engine openspec: its archive/ checks run too" "$out" "2 checks · 2 ok"
out=$(cd "$R" && make -s checks LIST=1 2>&1); rc=$?
[ "$rc" = 0 ] || no "AC4.5 make checks LIST=1 exits 0 (rc $rc)"
for c in C-10-worktree-gate C-12-lint-project-python C-13-lint-mjs-review-calibrated; do
  printf '%s\n' "$out" | grep -qE "^$c +\.claude/hooks\$" && ok "AC4.5 $c → .claude/hooks" || no "AC4.5 $c → .claude/hooks"
done
for c in C-11-memory-per-entry C-14-epe-autopilot C-17-orquestador-headless C-21-carriles-mvp-y-calidad C-22-orquestador-medido; do
  printf '%s\n' "$out" | grep -qE "^$c +\.\$" && ok "AC4.5 $c → the root (.)" || no "AC4.5 $c → the root (.)"
done
hasnt "AC4.5 LIST runs nothing" "$out" " ok · "
t "AC4 the recipe is in make's list" "cd '$R' && make -s help | grep -q 'checks  '"

# ---------- AC5: the brief for a public repo ----------
BR=$(cat "$K/brief.md"); SK=$(cat "$K/SKILL.md")
for w in "PUBLIC" "client name" "git diff <base>...HEAD" "git log <base>..HEAD --format=%B" "only in this brief" "inbox" "journal" \
         "gh repo view --json visibility"; do
  has "AC5.1 brief.md says: $w" "$BR" "$w"
done
has "AC5.1 SKILL.md step 2 names the public-repo constraint" "$SK" "client name"
has "AC5.1 brief.md: the whole list, in one sentence" "$BR" "not in files, commit messages, the PR, the inbox or the journal"
has "R12 brief.md: the PR body and the review comments are grepped before they go out" "$BR" "the PR body and every comment"
has "R12 SKILL.md: the default ORCH_DIR sits in the main checkout" "$SK" "the default \`.harness/orchestrate\` sits inside"
t "R12 epe-autopilot's «never» column: merging onto a protected or stage branch, not every merge" \
  "grep -q 'merge a PR or onto a protected or stage branch' '$R/.agents/skills/epe-autopilot/SKILL.md'"
t "R12 docs/branch-flow.md: guard-commands also stops a merge onto a stage branch" \
  "grep -q 'a merge onto any of them' '$R/docs/branch-flow.md'"

# ---------- AC6: the AGENTS.md map ----------
mk=$(grep -E '^Makefile +recipes:' "$R/AGENTS.md"); hj=$(grep -E '^harness.json +configuration:' "$R/AGENTS.md")
sk=$(grep -E '^\.agents/skills/ +ALL the skills' "$R/AGENTS.md")
for w in flow promote hotfix backmerge tag track track-check design-prompt checks orchestrate; do
  has "AC6.1 Makefile line names $w" "$mk" " $w "
done
has "AC6.1 harness.json line names branch_flow" "$hj" "branch_flow"
for w in promote track; do has "AC6.1 skills line names $w" "$sk" " $w "; done

# ---------- AC7: 0.5.1 and its record ----------
t "AC7.1 VERSION ≥ 0.5.1" "python3 -c 'import sys;v=tuple(map(int,open(sys.argv[1]).read().split(\".\")));sys.exit(v<(0,5,1))' '$R/VERSION'"
t "AC7.1 harness.json ≥ 0.5.1" "python3 -c 'import json,sys;v=tuple(map(int,json.load(open(sys.argv[1]))[\"harness_version\"].split(\".\")));sys.exit(v<(0,5,1))' '$R/harness.json'"
t "AC7.1 changelog.d names C-22" "grep -lq 'C-22' '$R'/changelog.d/*.md"
t "AC7.1 meta-improvement applied for C-22" "grep -l 'C-22' '$R'/memory/meta-improvements/*.md | xargs grep -l '^status: applied' | grep -q ."
t "AC7.1 CLAUDE.md guard-commands row names merging onto a protected branch" "grep 'guard-commands.py' '$R/CLAUDE.md' | grep -q 'merge onto'"
hasnt "AC7.1 the skill no longer says the deny list holds merge" "$SK" "That list holds merge"
has "AC7.1 the skill says the hook stops merging onto a protected branch" "$SK" "merge onto a protected"
has "AC7.1 the skill says the checkout is put back" "$SK" "puts it back"
hasnt "AC7.1 C-17's check no longer expects Bash(git merge *)" "$(cat "$R/changes/C-17-orquestador-headless/check.sh")" '"Bash(git merge *)" '
t "AC7.1 changes/README.md names the Usage line and make checks" "grep -q 'make checks' '$R/changes/README.md' && grep -q 'Usage: check.sh' '$R/changes/README.md'"

[ "$fail" = 0 ] && echo "C-22: all ok" || echo "C-22: some case is WRONG"
exit "$fail"
