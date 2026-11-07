#!/usr/bin/env bash
# C-25: reproducible check for the «fix» rung of /triage — ladder row, escalation list, recipe lines, the supervised caveat, AGENTS.md row,
# the evidence figures quoted in the recipe, 0.5.4 release files, public-clean. No model, no network.
# Usage: check.sh <harness root>
# Exits 1 if any case is wrong. /bin/bash 3.2 safe.
set -u
R=$(cd "$1" && pwd); K="$R/.agents/skills/triage/SKILL.md"; A="$R/AGENTS.md"; N="$R/memory/research/odd-vs-epe-fix.md"; fail=0
ok() { printf 'ok     %s\n' "$1"; }
no() { printf 'WRONG  %s\n' "$1"; fail=1; }
g() { grep -qF -- "$3" "$2" 2>/dev/null && ok "$1" || no "$1"; }
gn() { grep -qF -- "$3" "$2" 2>/dev/null && no "$1" || ok "$1"; }

# ---------- AC1: the row and what moves it up ----------
g  "AC1.1 ladder has a fix row" "$K" "| **fix** |"
n=$(grep -n -F -e '| **nothing** |' -e '| **fix** |' -e '| **change** |' "$K" 2>/dev/null | cut -d: -f1 | tr '\n' ' ')
set -- $n; [ $# = 3 ] && [ "$1" -lt "$2" ] && [ "$2" -lt "$3" ] && ok "AC1.2 order: nothing < fix < change" || no "AC1.2 order nothing < fix < change ($n)"
for w in "not reproducible" "security or access rules" "more than one module" "a schema or a migration" "which behavior is the correct one"; do g "AC1.3 moves up: $w" "$K" "$w"; done
g  "AC1.4 the count of files or lines does not decide" "$K" "The number of files or lines does not decide"

# ---------- AC2: the recipe ----------
g  "AC2.1 reproduce first" "$K" "**Reproduce first.**"
g  "AC2.2 0 of 0 is neither red nor green" "$K" "«0 of 0 tests»"
g  "AC2.3 boundary and neighbor" "$K" "one neighbor"
g  "AC2.4 the stale-data line" "$K" '`Stale data: none | <what stays wrong, who decides>`'
g  "AC2.5 never migrate silently" "$K" "never migrate silently"
g  "AC2.6 one [FIX] commit, no folder" "$K" "**One commit** \`[FIX] <module>: …\`"
g  "AC2.7 report of at most 15 lines" "$K" "≤ 15 lines"
g  "AC2.8 output block names fix" "$K" "Triage: <nothing | fix | change | brief | PRD | codebase-context>"
g  "AC2.9 description mentions the fix" "$K" "a fix (reproduce, fix, verify, no folder)"
gn "AC2.10 old four-way output line is gone" "$K" "Triage: <rung> —"

# ---------- AC3 / AC4 ----------
g  "AC3.1 AGENTS.md has the fix row" "$A" "the **fix** recipe in \`/triage\`"
g  "AC3.2 the row says autonomous profile" "$A" "autonomous profile |"
g  "AC4.1 supervised stays on change" "$K" "under \`supervised\`, \`gate-plan\` still blocks code edits"
g  "AC4.2 stale .epe/active of another client" "$K" "stale \`.epe/active\` of another"

# ---------- AC5: the figures in the recipe come from the table ----------
g  "AC5.1 recipe quotes 0.205 against 0.36" "$K" "0.205 USD"
g  "AC5.2 recipe quotes 4 of 4 against 0 of 4" "$K" "(4 of 4 against 0 of 4)"
g  "AC5.3 the note's cost row" "$N" "0.36 USD (0.32–0.40) | 0.205 USD (0.18–0.22)"
g  "AC5.4 the note's stale-data row" "$N" "**4 of 4** | **0 of 4**"
# means recomputed from the per-run costs (A: .40 .34 .38 .32 · B: .20 .18 .22 .22)
m=$(awk 'BEGIN{printf "%.3f %.3f", (.40+.34+.38+.32)/4, (.20+.18+.22+.22)/4}'); [ "$m" = "0.360 0.205" ] && ok "AC5.5 means recompute to 0.36 / 0.205" || no "AC5.5 means ($m)"

# ---------- AC6: release ----------
python3 -c 'import sys;v=tuple(map(int,open(sys.argv[1]).read().split(".")));sys.exit(v<(0,5,4))' "$R/VERSION" && ok "AC6.1 VERSION 0.5.4 or later" || no "AC6.1 VERSION"
python3 -c 'import json,sys;v=tuple(map(int,json.load(open(sys.argv[1]))["harness_version"].split(".")));sys.exit(v<(0,5,4))' "$R/harness.json" && ok "AC6.2 harness.json 0.5.4 or later" || no "AC6.2 harness.json"

c=$(ls "$R"/changelog.d/*peldano-fix.md 2>/dev/null | head -1); [ -n "$c" ] && ok "AC6.3 changelog fragment" || no "AC6.3 changelog fragment"
m=$(ls "$R"/memory/meta-improvements/*peldano-fix.md 2>/dev/null | head -1); [ -n "$m" ] && grep -q "^status: applied" "$m" && ok "AC6.4 meta-improvement applied" || no "AC6.4 meta-improvement applied"

# ---------- AC7: public-clean ----------
PN="dic""consultores|odoo""-caso|Omn""ia|Ríos Vi""vos|Rios Vi""vos|\\bD""IC\\b|cate""ring"
if git -C "$R" rev-parse -q --verify origin/main >/dev/null 2>&1; then
  files=$( { git -C "$R" diff --name-only origin/main; git -C "$R" ls-files -o --exclude-standard; } | sort -u ); h=0
  for f in $files; do [ -f "$R/$f" ] && grep -nE "$PN" "$R/$f" >/dev/null 2>&1 && { echo "         $f"; h=1; }; done
  [ "$h" = 0 ] && ok "AC7.1 no client or company name in the changed files" || no "AC7.1 private name in a changed file"
  [ -z "$(git -C "$R" log origin/main..HEAD --format=%B | grep -E "$PN")" ] && ok "AC7.2 none in the commit messages" || no "AC7.2 private name in a commit message"
else ok "AC7 no origin/main here: skipped by construction"; fi

[ "$fail" = 0 ] || { echo "RESULT: some cases WRONG"; exit 1; }
echo "RESULT: all ok"
