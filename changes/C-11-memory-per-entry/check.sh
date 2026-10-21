#!/usr/bin/env bash
# C-11: reproducible check of memory as one file per entry. Usage: check.sh [<harness-root>] (default: this repo).
# Runs the migration on a synthetic fixture with a real project's shapes and on this template's own monoliths
# (pinned at 1b36fdf), the readers before and after, `make new` / `make adopt`, and two branches that each add one
# record of every kind and merge. One line per case; exits 1 if any case is wrong. Against `main` it must fail.
set -u
H=$(cd "${1:-$(dirname "$0")/../..}" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
PINNED=1b36fdf
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
fail=0
case_() {  # case_ <label> <ok|WRONG>
  local mark=$2 detail=""
  [ "$mark" = ok ] || { detail=" ${mark#WRONG}"; mark=WRONG; fail=1; }
  printf '%-6s %s%s\n' "$mark" "$1" "$detail"
}
is() { [ "$1" = "$2" ] && echo ok || echo "WRONG (got «$1», expected «$2»)"; }
mig() { python3 "$H/scripts/memory-migrate.py" --root "$1" ${2:-} 2>&1; }
count() { find "$1" -maxdepth 1 -name '*.md' ! -name README.md 2>/dev/null | wc -l | tr -d ' '; }
snap() { (cd "$1" && { find . -type f | LC_ALL=C sort; find . -type f | LC_ALL=C sort | xargs cat; } | shasum | cut -c1-40); }
pyh() { python3 -c "import sys; sys.path.insert(0, '$H/.claude/hooks'); import _memory as M; $1"; }

# ---------- AC2: the migration is lossless ----------
FX="$T/fx"; mkdir -p "$FX" && cp -R "$HERE/fixtures/." "$FX/"
cp "$FX/CHANGELOG.md" "$T/changelog.before"
before=$(snap "$FX"); out=$(mig "$FX" --dry-run); rc=$?
case_ "AC2 dry run exits 0 and says what it would do" "$([ $rc = 0 ] && grep -q 'would write' <<<"$out" && echo ok)"
case_ "AC2 dry run writes nothing" "$(is "$(snap "$FX")" "$before")"
out=$(mig "$FX"); rc=$?
case_ "AC2 real run exits 0 with the coverage check passed" "$([ $rc = 0 ] && grep -q 'Coverage: every' <<<"$out" && echo ok)"
case_ "AC2 the old single files are gone" "$(is "$(ls "$FX"/memory/*.md 2>/dev/null | wc -l | tr -d ' ')" 0)"
case_ "AC2 inbox: 8 entries (6 table rows + 2 bullets)" "$(is "$(count "$FX/memory/inbox")" 8)"
case_ "AC2 closed: 2 · decisions: 3 · meta-improvements: 3" "$(is "$(count "$FX/memory/closed") $(count "$FX/memory/decisions") $(count "$FX/memory/meta-improvements")" "2 3 3")"
case_ "AC2 research: one file per anchored heading, placeholder kept in README" "$(is "$(LC_ALL=C ls "$FX/memory/research" | tr '\n' ' ')" "README.md a-topic-without-an-anchor-verified.md anchored.md sub-anchored.md ")"
case_ "AC2 a bullet under Closed with no mark stays open (and the dry run said so)" "$(grep -q 'status: open' "$FX"/memory/inbox/2026-01-06-*.md && grep -q 'under `## Closed`' <<<"$out" && echo ok)"
case_ "AC2 CHANGELOG.md renders the same text from changelog.d/_legacy.md" "$(cmp -s "$FX/CHANGELOG.md" "$T/changelog.before" && [ -f "$FX/changelog.d/_legacy.md" ] && echo ok)"
after=$(snap "$FX"); out=$(mig "$FX")
case_ "AC2 second run changes nothing" "$(grep -q 'nothing to migrate' <<<"$out" && [ "$(snap "$FX")" = "$after" ] && echo ok)"
miss=$(python3 -c "
import importlib.util, sys
s = importlib.util.spec_from_file_location('m', '$H/scripts/memory-migrate.py'); m = importlib.util.module_from_spec(s); s.loader.exec_module(m)
print(len(m.missing('| 2026-01-01 | kept | lost cell |\nprose that vanished\n## Open', m.norm_text('kept'))))" 2>&1)
case_ "AC2 the coverage check bites: a lost cell and a lost line are both reported" "$(is "$miss" 2)"
TP="$T/tpl"; mkdir -p "$TP/memory"
for f in inbox closed decisions research meta-improvements; do git -C "$H" show "$PINNED:memory/$f.md" > "$TP/memory/$f.md"; done
git -C "$H" show "$PINNED:CHANGELOG.md" > "$TP/CHANGELOG.md"; cp -R "$TP" "$T/tpl-old"
out=$(mig "$TP"); rc=$?
case_ "AC2 this template's real monoliths ($PINNED) migrate with full coverage" "$([ $rc = 0 ] && grep -q 'Coverage: every' <<<"$out" && echo ok)"
case_ "AC2 template inbox: 36 rows → 36 files · decisions: 18" "$(is "$(count "$TP/memory/inbox") $(count "$TP/memory/decisions")" "36 18")"

# ---------- AC3: the readers keep working ----------
mkdir -p "$T/tpl-old/scripts" && git -C "$H" show "$PINNED:scripts/inbox.py" > "$T/tpl-old/scripts/inbox.py"
open_old=$(python3 "$T/tpl-old/scripts/inbox.py" | sed -n '/^🆕 OPEN/,/^$/p' | grep '^   \[' | sort)
open_new=$(HARNESS_ROOT="$TP" python3 "$H/scripts/inbox.py" | sed -n '/^🆕 OPEN/,/^$/p' | grep '^   \[' | sort)
case_ "AC3 make inbox: the same open items before and after migrating the template ($(wc -l <<<"$open_new" | tr -d ' '))" "$([ -n "$open_new" ] && [ "$open_old" = "$open_new" ] && echo ok)"
hook() { printf '{"cwd":"%s"}' "$1" | python3 "$H/.claude/hooks/inbox.py" | python3 -c 'import json,sys; t=sys.stdin.read(); print(json.loads(t)["hookSpecificOutput"]["additionalContext"] if t.strip() else "")'; }
mkdir -p "$T/tpl-old/.claude/hooks"; for f in inbox.py _config.py; do git -C "$H" show "$PINNED:.claude/hooks/$f" > "$T/tpl-old/.claude/hooks/$f"; done
shape() { grep -E '^  · \[|more not shown' | sed -E 's/^  · \[([0-9-]+)\].*/\1/'; }
old_hook=$(printf '{"cwd":"%s"}' "$T/tpl-old" | python3 "$T/tpl-old/.claude/hooks/inbox.py" | python3 -c 'import json,sys; print(json.load(sys.stdin)["hookSpecificOutput"]["additionalContext"])' | shape)
case_ "AC3 SessionStart hook: same dates shown and same hidden count as before" "$(is "$(hook "$TP" | shape | tr '\n' ' ')" "$(tr '\n' ' ' <<<"$old_hook")")"
inbox_fx=$(HARNESS_ROOT="$FX" python3 "$H/scripts/inbox.py")
case_ "AC3 make inbox on the fixture: 3 open, 2 snoozed, 3 closed" "$(grep -q 'OPEN (3)' <<<"$inbox_fx" && grep -q 'SNOOZED (2)' <<<"$inbox_fx" && grep -q 'CLOSED (3)' <<<"$inbox_fx" && echo ok)"
case_ "AC3 hook: oldest first, the expired snooze is back, the future one hidden" "$(is "$(hook "$FX" | shape | tr '\n' ' ')" "2026-01-02 2026-01-04 2026-01-06 ")"
FXO="$T/fx-old"; mkdir -p "$FXO" && cp -R "$HERE/fixtures/." "$FXO/"
case_ "AC3 an unmigrated project reads the same (old single file still parsed)" "$(is "$(hook "$FXO" | shape | tr '\n' ' ')" "2026-01-02 2026-01-04 2026-01-06 ")"
brief() { printf '%s' "$1" | python3 -c 'import json,sys; print(json.dumps({"tool_name":"Agent","cwd":sys.argv[1],"tool_input":{"prompt":sys.stdin.read()}}))' "$FX" | python3 "$H/.claude/hooks/guard-review-brief.py" >/dev/null 2>&1; echo $?; }
closed_doc=$(cd "$FX" && pyh 'print(M.render_closed("."))')
case_ "AC3 guard-review-brief blocks a finder without the index" "$(is "$(brief 'You are finder F-Security. Review the diff.')" 2)"
case_ "AC3 guard-review-brief passes a finder carrying \`make closed\`" "$(is "$(brief "You are finder F-Security. $closed_doc")" 0)"
case_ "AC3 make closed prints the legend and every verdict" "$(grep -q '^# Closed' <<<"$closed_doc" && grep -q 'Port 5433' <<<"$closed_doc" && grep -q 'Missing index' <<<"$closed_doc" && echo ok)"
printf -- '- 2026-01-03 · third · PR #3 · Third.\n' > "$FX/changelog.d/2026-01-03-third.md"
printf -- '- 2026-01-04 · fourth · PR #4 · Fourth.\n' > "$FX/changelog.d/2026-01-04-fourth.md"
order=$(cd "$FX" && pyh 'print(M.render_changelog("."))' | grep -oE '· [a-z-]+ · PR' | awk '{print $2}' | tr '\n' ' ')
case_ "AC3 make changelog: fragments newest first, then the legacy text" "$(is "$order" "fourth third second-change first-change ")"

# ---------- AC4: mistakes are caught ----------
printf -- '---\nid: D3\ndate: 2026-01-05\nstatus: accepted\n---\n\n## D3 — Same id from another branch\n' > "$FX/memory/decisions/D3-other-branch.md"
printf -- '---\ndate: 2026-01-08\nstatus: maybe\n---\n\nAn entry with an unknown status\n' > "$FX/memory/inbox/2026-01-08-unknown.md"
cp "$HERE/fixtures/memory/inbox.md" "$FX/memory/inbox.md"
mc=$(python3 "$H/scripts/check-memory.py" --root "$FX" --dir "$T/none")
case_ "AC4 memory-check reports a duplicate decision id" "$(grep -q 'D3 also in' <<<"$mc" && echo ok)"
case_ "AC4 memory-check reports an unknown status" "$(grep -q 'unknown status `maybe`' <<<"$mc" && echo ok)"
case_ "AC4 memory-check reports an old single file that came back" "$(grep -q 'memory/inbox.md: old single file' <<<"$mc" && echo ok)"
case_ "AC4 decision-next skips taken ids" "$(is "$(cd "$FX" && pyh 'print("D%d" % (max([n for n, _ in M.decision_ids(".")] or [0]) + 1))')" D4)"

# ---------- AC5: new and adopted projects start on the new layout ----------
NP="$T/newp"
make -s -C "$H" new DEST="$NP" FLAVOR=development NAME=np AUTHOR=Tester EMAIL=t@example.com OWNER=t >/dev/null 2>&1
case_ "AC5 make new: no single memory file, only README.md at memory/" "$(is "$(ls "$NP"/memory/*.md 2>/dev/null | xargs -n1 basename 2>/dev/null | tr '\n' ' ')" "README.md ")"
dirs=$(for k in inbox closed decisions research meta-improvements journal; do [ -f "$NP/memory/$k/README.md" ] && printf '%s ' "$k"; done)
case_ "AC5 make new: one folder per kind, each with its README" "$(is "$dirs" "inbox closed decisions research meta-improvements journal ")"
case_ "AC5 make new: D1 as its own file, changelog.d/ seeded, no template changelog" "$(ls "$NP"/memory/decisions/D1-*.md >/dev/null 2>&1 && [ -f "$NP/changelog.d/README.md" ] && [ ! -f "$NP/changelog.d/_legacy.md" ] && [ ! -f "$NP/CHANGELOG.md" ] && echo ok)"
doc=$(cd "$NP" && bash scripts/doctor.sh 2>&1 | sed -n '/== Memory/,/== Profile/p')
case_ "AC5 doctor on the new project: memory section clean" "$(! grep -qE '❌|⚠️' <<<"$doc" && echo ok)"
AP="$T/adp"; mkdir -p "$AP" && git -C "$AP" init -q -b main && printf 'print(1)\n' > "$AP/app.py"
make -s -C "$H" adopt DEST="$AP" NAME=adp AUTHOR=Tester EMAIL=t@example.com OWNER=t >/dev/null 2>&1
dirs=$(for k in inbox closed decisions research meta-improvements journal; do [ -f "$AP/memory/$k/README.md" ] && printf '%s ' "$k"; done)
case_ "AC5 make adopt: one folder per kind, D1 as a file, no single memory file" "$([ "$dirs" = "inbox closed decisions research meta-improvements journal " ] && ls "$AP"/memory/decisions/D1-*.md >/dev/null 2>&1 && [ "$(ls "$AP"/memory/*.md | wc -l | tr -d ' ')" = 1 ] && echo ok)"
cp "$HERE/fixtures/memory/inbox.md" "$NP/memory/inbox.md"
case_ "AC4 doctor warns on a project still on single files" "$(cd "$NP" && bash scripts/doctor.sh 2>&1 | grep -q 'make memory-migrate' && echo ok)"
rm "$NP/memory/inbox.md"

# ---------- AC1: two branches that add records merge clean ----------
cd "$NP" && git add -A >/dev/null && git commit -qm init
add() {  # add <tag>
  local d; d=$(cd "$NP" && pyh 'print("D%d" % (max([n for n, _ in M.decision_ids(".")] or [0]) + 1))')
  printf -- '---\ndate: 2026-02-01\nstatus: open\n---\n\nIdea %s\n' "$1" > "memory/inbox/2026-02-01-idea-$1.md"
  printf -- '---\ndate: 2026-02-01\nstate: frozen\n---\n\nVerdict %s\n' "$1" > "memory/closed/2026-02-01-verdict-$1.md"
  printf -- '## Topic %s\n- **Fact:** %s\n' "$1" "$1" > "memory/research/topic-$1.md"
  printf -- '---\nid: %s\ndate: 2026-02-01\nstatus: accepted\n---\n\n## %s — Decision %s\n' "$d" "$d" "$1" > "memory/decisions/$d-decision-$1.md"
  printf -- '---\ndate: 2026-02-01\nstatus: proposed\n---\n\nProposal %s\n' "$1" > "memory/meta-improvements/2026-02-01-proposal-$1.md"
  printf -- '- 2026-02-01 · change-%s · PR #1 · %s.\n' "$1" "$1" > "changelog.d/2026-02-01-change-$1.md"
  git add memory changelog.d && git commit -qm "records $1"
}
git checkout -qb a && add a && git checkout -q main && git checkout -qb b && add b && git checkout -q main
git merge -q --no-edit a >/dev/null 2>&1; m1=$?; git merge -q --no-edit b >/dev/null 2>&1; m2=$?
n=$(ls memory/inbox/*-idea-* memory/closed/*-verdict-* memory/research/topic-* memory/decisions/*-decision-* \
      memory/meta-improvements/*-proposal-* changelog.d/*-change-* 2>/dev/null | wc -l | tr -d ' ')
case_ "AC1 branches A and B each add one record of every kind: both merges exit 0" "$(is "$m1 $m2" "0 0")"
case_ "AC1 all 12 records are present after the merge" "$(is "$n" 12)"
case_ "AC1+AC4 both branches took D2: memory-check says so after the merge" "$(python3 "$H/scripts/check-memory.py" --root "$NP" --dir "$T/none" | grep -q 'D2 also in' && echo ok)"
exit $fail
