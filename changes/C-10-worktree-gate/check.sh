#!/usr/bin/env bash
# C-10: reproducible check of the plan gate across git worktrees. Usage: check.sh <hooks-dir>
# Builds a throwaway repo (code: src/) with a SECONDARY worktree outside the main folder and runs gate-plan.py
# and lint.py against edits in both. Prints one line per case and exits 1 if any case is wrong.
set -u
HOOKS=$(cd "$1" && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
git init -q -b main "$T/main" && cd "$T/main"
git config user.email t@example.com && git config user.name t
mkdir -p .claude/hooks src docs && cp "$HOOKS"/*.py .claude/hooks/
printf '{"code":["src/"],"plan_file":"plan.md","changes_dir":"changes"}\n' > harness.json
printf 'x = 1\n' > src/a.py && git add -A && git commit -qm init
git worktree add -q "$T/wt" -b feat/x
fail=0
gate() {  # gate <label> <expected pass|BLOCK> <file> <cwd>
  local out got
  out=$(printf '{"tool_name":"Edit","tool_input":{"file_path":"%s","old_string":"a","new_string":"b"},"cwd":"%s"}' "$3" "$4" \
    | HARNESS_PROFILE=supervised python3 "$HOOKS/gate-plan.py" 2>/dev/null)
  got=$([ -n "$out" ] && echo BLOCK || echo pass)
  [ "$got" = "$2" ] && mark=ok || { mark=WRONG; fail=1; }
  printf '%-6s %-62s expected %-5s got %s\n' "$mark" "$1" "$2" "$got"
}
gate "1 main worktree, code, no active change"                  BLOCK "$T/main/src/a.py"        "$T/main"
gate "2 secondary worktree, code, no active change (the bug)"   BLOCK "$T/wt/src/a.py"          "$T/main"
gate "3 same, session started inside the secondary worktree"     BLOCK "$T/wt/src/a.py"          "$T/wt"
gate "4 secondary worktree, new file in a new folder"           BLOCK "$T/wt/src/new/b.py"      "$T/main"
gate "5 secondary worktree, docs (not code)"                    pass  "$T/wt/docs/x.md"         "$T/main"
gate "6 file outside the project"                               pass  "$T/elsewhere.py"         "$T/main"
mkdir -p "$T/wt/.epe" "$T/wt/changes/c1" && printf 'changes/c1\n' > "$T/wt/.epe/active"
printf 'Status: DRAFT\n' > "$T/wt/changes/c1/plan.md"
gate "7 secondary worktree, own active change, plan DRAFT"      BLOCK "$T/wt/src/a.py"          "$T/main"
printf 'Status: APPROVED\n' > "$T/wt/changes/c1/plan.md"
# C-35: Status: APPROVED alone no longer opens the gate; a person's word in the approvals ledger does (here a delegation)
mkdir -p "$T/main/.git/harness" && printf '{"kind":"delegation","skill":"epe-autopilot","ts":"%s","session":"c10"}\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$T/main/.git/harness/approvals.jsonl"
gate "8 secondary worktree, own active change, plan APPROVED"   pass  "$T/wt/src/a.py"          "$T/main"
gate "9 main worktree still blocked (its own .epe is absent)"   BLOCK "$T/main/src/a.py"        "$T/main"
rm -rf "$T/wt/.epe" && mkdir -p "$T/main/.epe" && printf 'changes/c1\n' > "$T/main/.epe/active"
gate "10 main's active change, plan only on the worktree branch" pass "$T/wt/src/a.py"          "$T/main"
# lint.py must now see code in the secondary worktree too
printf 'def broken(:\n' > "$T/wt/src/bad.py"
out=$(printf '{"tool_name":"Write","tool_input":{"file_path":"%s"},"cwd":"%s"}' "$T/wt/src/bad.py" "$T/main" \
  | python3 "$HOOKS/lint.py" 2>&1)
if [ -n "$out" ]; then got=reported; else got=silent; fi
[ "$got" = reported ] && mark=ok || { mark=WRONG; fail=1; }
printf '%-6s %-62s expected %-5s got %s\n' "$mark" "11 lint.py on a broken file in the secondary worktree" reported "$got"
exit $fail
