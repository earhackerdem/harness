#!/usr/bin/env bash
# C-14: reproducible check for /epe-autopilot. Usage: check.sh <harness root>. Exits 1 if any case is wrong.
set -u
R=$(cd "$1" && pwd); S="$R/.agents/skills/epe-autopilot/SKILL.md"; fail=0
ok() { printf 'ok     %s\n' "$1"; }
no() { printf 'WRONG  %s\n' "$1"; fail=1; }
t() { if eval "$2" >/dev/null 2>&1; then ok "$1"; else no "$1"; fi; }
t "AC1 SKILL.md exists"                                  "[ -f '$S' ]"
t "AC1 skills-check passes for it"                       "python3 '$R/scripts/skills-check.py' epe-autopilot"
t "AC1 symlink in .claude/skills"                        "[ -L '$R/.claude/skills/epe-autopilot' ] && [ -f '$R/.claude/skills/epe-autopilot/SKILL.md' ]"
for w in "merge" "deploy" "protected branch" "--force" "blocked_commands" "delete data" "Stop and ask"; do
  t "AC2 names the edge: $w"                             "grep -qi -- '$w' '$S'"
done
t "AC3 'by delegation of <NAME> (<ROLE>)' in the plan"   "grep -q 'by delegation of <NAME> (<ROLE>)' '$S'"
t "AC3 'Assumptions by delegation' in the story"         "grep -q 'Assumptions by delegation' '$S'"
t "AC4 stranded PRs checked in step 0"                   "grep -q 'merge-base --is-ancestor' '$S'"
t "AC5 AGENTS.md table"                                  "grep -q '\`epe-autopilot\`' '$R/AGENTS.md'"
t "AC5 skills README"                                    "grep -q '\`epe-autopilot\`' '$R/.agents/skills/README.md'"
t "AC5 triage routes to it"                              "grep -q '/epe-autopilot' '$R/.agents/skills/triage/SKILL.md'"
t "AC5 docs/epe-cycle.md"                                "grep -q '/epe-autopilot' '$R/docs/epe-cycle.md'"
hint() {  # hint <prompt> <expected 1|0>
  python3 - "$R" "$1" "$2" <<'PY'
import json, re, sys
r, p, want = sys.argv[1], sys.argv[2].lower(), sys.argv[3]
rules = [h for h in json.load(open(f"{r}/harness.json")).get("skill_hints", []) if h["skill"] == "epe-autopilot"]
got = "1" if rules and re.search(rules[0]["pattern"], p, re.I) else "0"
sys.exit(0 if got == want else 1)
PY
}
for p in "no te frenes, continúa hasta terminar" "procede como con las tareas anteriores" "hazlo hasta dejar el PR con review" "run the full cycle on this" "como los últimos PRs"; do
  if hint "$p" 1; then ok "AC5 hint fires: $p"; else no "AC5 hint fires: $p"; fi
done
for p in "fix a typo in the README" "revisa el PR 12"; do
  if hint "$p" 0; then ok "AC5 hint silent: $p"; else no "AC5 hint silent: $p"; fi
done
exit $fail
