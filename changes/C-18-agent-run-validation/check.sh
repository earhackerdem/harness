#!/usr/bin/env bash
# C-18: reproducible check that validation.md is run by the agent before the human gets it: a setup block, cases per criterion
# that try to break it (six categories, each a case or a reason), a result with its artifact per case, and an Expected that
# does not drift after it was committed. Usage: check.sh <harness root>. Exits 1 if any case is wrong. Runs on bash 3.2.
set -u
R=$(cd "$1" && pwd); G="$R/scripts/validation-check.py"; fail=0
ok() { printf 'ok     %s\n' "$1"; }
no() { printf 'WRONG  %s\n' "$1"; fail=1; }
t() { if eval "$2" >/dev/null 2>&1; then ok "$1"; else no "$1"; fi; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
C="$T/changes/x"; mkdir -p "$C/validation"
gate() {  # gate [--stage cases] <dir>: prints "rc|output" (cwd = $T)
  local out rc
  out=$(cd "$T" && python3 "$G" "$@" 2>&1); rc=$?
  printf '%s|%s' "$rc" "$out"
}
has() { printf '%s' "$1" | grep -q -- "$2"; }  # has <text> <regex>
expect() {  # expect <case> <rc> <args for gate…> -- <regex that must be in the output>…
  local name=$1 want=$2 out; shift 2; local args=()
  while [ $# -gt 0 ] && [ "$1" != "--" ]; do args+=("$1"); shift; done; [ $# -gt 0 ] && shift
  out=$(gate "${args[@]}")
  [ "${out%%|*}" = "$want" ] || { no "$name (rc ${out%%|*}, expected $want)"; printf '%s\n' "${out#*|}" | sed 's/^/         /'; return; }
  for re in "$@"; do has "$out" "$re" || { no "$name: output lacks /$re/"; printf '%s\n' "${out#*|}" | sed 's/^/         /'; return; }; done
  ok "$name"
}
cat > "$C/story.md" <<'EOF'
## X: a story
**AC1 — Save a name**
Given … When … Then …
**AC2 — The README says it**
Given … When … Then …
**AC3 — Read the record**
Given … When … Then …
EOF
cat > "$C/good.md" <<'EOF'
# Validation — x

## Setup
```bash
just up
just ramas-ui
```
- Ready when: http://localhost:8069/web/login answers 200
- Run: npx playwright test changes/x/validation/
- Fixture: `validation/fixture.py` builds a throwaway database with the contacts «Ana» and «Contact 7»
- Masking: none — only fixture data is on screen

## Check steps

### AC1 — Save a name
1. Open **Contacts → New**, type `Ana`, press Save.
- [ ] You see: «Ana» in the list.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC1.1 | happy | `Ana`, Save | saved, shown in the list | PASS | validation/AC1.1.png |
| AC1.2 | boundary (3-value BVA) | 254 / 255 / 256 characters | 254 and 255 saved; 256 refused with «max 255» | PASS | ![AC1.2](validation/AC1.2.png) |
| AC1.3 | invalid | empty name, only spaces | refused with «name is required» | FIXED abc1234 | validation/AC1.3.png |
| AC1.4 | zero-many | 0 contacts, 500 contacts | empty state; 500 paged | PASS | validation/AC1.4.png |
| AC1.5 | concurrency | two tabs save the same record | the second is told it changed | ESCALATED PR comment on AC1 | |
| AC1.6 | permission | a viewer opens /new by hand | refused, nothing saved | PASS | validation/AC1.6.png, commit def5678 |
Not applicable: dependency — no external service in this flow.

### AC2 — The README says it
1. Open the README.
- [ ] You see: the new section.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC2.1 | happy | grep the README for the section | the section is there | PASS | validation/AC2.txt#AC2.1 |
Not applicable: all — documentation only, nothing else to execute.

### AC3 — Read the record
1. Open a contact.
- [ ] You see: its name.

| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |
|---|---|---|---|---|---|
| AC3.1 | happy | open contact 7 | its name is shown | PASS | validation/AC3.1.png |
| AC3.2 | boundary | contact id 0, id 2147483648 | not found, no error page | PASS | validation/AC3.2.png |
| AC3.3 | hostile-string | a name with emoji and `<script>` | shown as text | PASS | validation/AC3.3.png |
Not applicable: invalid — no input on this screen; zero-many — one record by definition; interruption — read-only, nothing to
interrupt; permission — every role reads it (roles-permisos.md); dependency — none.

## What it does NOT do yet
- Nothing else.
EOF
for f in AC1.1 AC1.2 AC1.3 AC1.4 AC1.6 AC3.1 AC3.2 AC3.3; do : > "$C/validation/$f.png"; done; : > "$C/validation/AC2.txt"
use() { cp "$C/$1" "$C/validation.md"; }       # use <fixture>: becomes the change's validation.md
mk() { sed "$2" "$C/good.md" > "$C/$1"; }     # mk <fixture> <sed script>: a variant of the good one

# AC1 — the template is one the agent can run
V="$R/.agents/skills/epe-0-new/templates/development/validation.md"
t "AC1 template has a ## Setup block"                    "grep -q '^## Setup' '$V'"
t "AC1 template has Ready when: and Run:"               "grep -q 'Ready when:' '$V' && grep -q 'Run:' '$V'"
t "AC1 template has the six-column cases header"         "grep -q '| Case | Technique | Attempt | Expected (from the criterion) | Agent result | Evidence |' '$V'"
t "AC1 template keeps the human's [ ] box"               "grep -q '^- \[ \] You see' '$V'"
t "AC1 template names the six categories"                "( for k in boundary invalid zero-many interruption permission dependency; do grep -q \"\$k\" '$V' || exit 1; done )"

# AC2 — the gate refuses an unrun case and accepts a resolved one
use good.md
expect "AC2 every case resolved with its evidence → exit 0, ready" 0 "$C" -- 'ready'
mkrun() { local out rc; out=$(cd "$R" && make -s validation-check "$@" 2>&1); rc=$?; printf '%s|%s' "$rc" "$out"; }
out=$(mkrun CHANGE="$C"); if [ "${out%%|*}" = 0 ] && has "$out" 'ready for the human'; then ok "AC2 the make recipe passes CHANGE"; else no "AC2 the make recipe passes CHANGE ($out)"; fi
mk bad-results.md 's/| AC2.1 | happy | grep the README for the section | the section is there | PASS |/| AC2.1 | happy | grep the README for the section | the section is there | pending |/; s/| AC3.2 | boundary | contact id 0, id 2147483648 | not found, no error page | PASS |/| AC3.2 | boundary | contact id 0, id 2147483648 | not found, no error page | FAIL |/'
use bad-results.md; rm "$C/validation/AC1.1.png"
expect "AC2 pending, FAIL and a missing screenshot → exit 1 naming each" 1 "$C" -- 'AC2\.1.*pending' 'AC3\.2.*FAIL' 'AC1\.1.*validation/AC1\.1\.png' 'NOT ready'
: > "$C/validation/AC1.1.png"
mk bad-refs.md 's/| FIXED abc1234 |/| FIXED |/; s/| ESCALATED PR comment on AC1 |/| ESCALATED |/; s/| AC3.3 | hostile-string | a name with emoji and `<script>` | shown as text | PASS |/| AC3.3 | hostile-string | a name with emoji and `<script>` | shown as text | OK |/'
use bad-refs.md
expect "AC2 FIXED/ESCALATED without a reference, an unknown result → exit 1" 1 "$C" -- 'AC1\.3.*FIXED' 'AC1\.5.*ESCALATED' 'AC3\.3.*OK'
mk no-evidence.md 's/| PASS | validation\/AC3.1.png |/| PASS | |/'
use no-evidence.md
expect "AC2 PASS with no evidence → exit 1" 1 "$C" -- 'AC3\.1.*evidence'

# AC3 — a criterion nobody tried to break
awk '/^### AC3/{exit} {print}' "$C/good.md" > "$C/no-ac3.md"; printf '\n## What it does NOT do yet\n- x\n' >> "$C/no-ac3.md"
use no-ac3.md
expect "AC3 a story criterion without its section → exit 1 naming AC3" 1 "$C" -- 'AC3.*no section'
mk ac2-happy-only.md 's/^Not applicable: all — documentation only, nothing else to execute\.$//'
use ac2-happy-only.md
expect "AC3 a criterion with only its happy case → names each of the six" 1 "$C" -- 'AC2.*boundary' 'AC2.*invalid' 'AC2.*zero-many' 'AC2.*interruption' 'AC2.*permission' 'AC2.*dependency'
mk ac1-two.md '/^| AC1.4 /d; /^| AC1.5 /d; /^| AC1.6 /d; s/^Not applicable: dependency — no external service in this flow\.$//'
use ac1-two.md
out=$(gate "$C")
if has "$out" 'AC1.*zero-many' && has "$out" 'AC1.*interruption' && has "$out" 'AC1.*permission' && has "$out" 'AC1.*dependency' \
   && ! has "$out" 'AC1.*boundary' && ! has "$out" 'AC1.*invalid'; then ok "AC3 AC1 with boundary and invalid only → names the other four, not those two"
else no "AC3 AC1 with boundary and invalid only → names the other four, not those two"; printf '%s\n' "${out#*|}" | sed 's/^/         /'; fi
mk na-no-reason.md 's/^Not applicable: dependency — no external service in this flow\.$/Not applicable: dependency/'
use na-no-reason.md
expect "AC3 not applicable without a reason → exit 1" 1 "$C" -- 'AC1.*dependency.*reason'
mk na-unknown.md 's/^Not applicable: dependency — no external service in this flow\.$/Not applicable: dependency — none; colour — not a thing/'
use na-unknown.md
expect "AC3 an unknown category in Not applicable → exit 1" 1 "$C" -- 'colour'
# found by C-18's own validation run: a reason that contains «;» is still one reason
mk na-semicolon.md 's/^Not applicable: all — documentation only, nothing else to execute\.$/Not applicable: all — read by people; AC2 and AC3 run the gate; what it says is checked by grep./'
use na-semicolon.md
expect "AC3 a reason with «;» inside is one reason, not an unknown category" 0 "$C" -- 'ready'
mk no-happy.md 's/| AC3.1 | happy |/| AC3.1 | boundary |/'
use no-happy.md
expect "AC3 a criterion without its happy case → exit 1" 1 "$C" -- 'AC3.*happy'
mk dup.md 's/| AC3.3 | hostile-string |/| AC3.2 | hostile-string |/'
use dup.md
expect "AC3 a duplicated case id → exit 1" 1 "$C" -- 'AC3\.2.*twice'
mk wrong-ac.md 's/| AC3.3 | hostile-string |/| AC1.9 | hostile-string |/'
use wrong-ac.md
expect "AC3 a case id outside its criterion → exit 1" 1 "$C" -- 'AC1\.9'
mk no-setup.md '/^## Setup$/,/^## Check steps$/{/^## Check steps$/!d;}'
use no-setup.md
expect "AC3 no ## Setup → exit 1" 1 "$C" -- 'Setup'
mk no-ready.md '/Ready when:/d; /- Run:/d'
use no-ready.md
expect "AC3 Setup without Ready when: and Run: → exit 1 naming both" 1 "$C" -- 'Ready when' 'Run:'
mk none-cmds.md '/^```bash$/,/^```$/d; s/^- Ready when:.*$/Commands: none — a CLI, nothing to start\
- Ready when: `make -v` prints a version/'
use none-cmds.md
expect "AC3 Commands: none — <reason> is a valid setup" 0 "$C" -- 'ready'
mk pending-all.md 's/| PASS |/| pending |/g; s/| FIXED abc1234 |/| pending |/; s/| ESCALATED PR comment on AC1 |/| pending |/'
use pending-all.md
expect "AC3 STAGE=cases: all pending but every category accounted → exit 0" 0 --stage cases "$C" -- 'cases'
expect "AC3 STAGE=ready on the same file → exit 1" 1 "$C" -- 'pending'
sed 's/^Not applicable: dependency — no external service in this flow\.$//' "$C/pending-all.md" > "$C/pending-gap.md"
use pending-gap.md
expect "AC3 STAGE=cases still refuses a category with neither case nor reason" 1 --stage cases "$C" -- 'AC1.*dependency'
mk placeholder.md 's/| 254 and 255 saved; 256 refused with «max 255» |/| <expected result> |/'
use placeholder.md
expect "AC3 a <placeholder> Expected → exit 1" 1 --stage cases "$C" -- 'AC1\.2.*placeholder'
rm "$C/story.md"; use good.md
expect "AC3 no story.md (OpenSpec): criteria from validation.md, said" 0 "$C" -- 'no story.md'
cat > "$C/story.md" <<'EOF'
**AC1 — a**
**AC2 — b**
**AC3 — c**
EOF
expect "AC2 exit 2 without validation.md" 2 "$T/changes" -- 'validation.md'
expect "AC2 exit 2 for a folder that does not exist" 2 "$T/nope" -- 'nope'

# AC4 — Expected comes from the criterion, not from what was observed
P="$T/repo"; mkdir -p "$P/changes"; cp -R "$C" "$P/changes/x"
git -C "$P" init -q -b main && git -C "$P" config user.email t@t && git -C "$P" config user.name t
cp "$C/pending-all.md" "$P/changes/x/validation.md"
gate_p() { local out rc; out=$(cd "$P" && python3 "$G" "$@" 2>&1); rc=$?; printf '%s|%s' "$rc" "$out"; }
out=$(gate_p changes/x)
if [ "${out%%|*}" = 1 ] && has "$out" 'not tracked'; then ok "AC4 untracked: the drift check is skipped and the output says so"; else no "AC4 untracked: the drift check is skipped and the output says so ($out)"; fi
git -C "$P" add -A && git -C "$P" commit -qm "test: cases, pending"
sed 's/| 254 and 255 saved; 256 refused with «max 255» | PASS |/| 255 saved; 256 accepted | PASS |/' "$C/good.md" > "$P/changes/x/validation.md"
git -C "$P" commit -qam "results"
out=$(gate_p changes/x)
if [ "${out%%|*}" = 1 ] && has "$out" 'AC1\.2.*Expected'; then ok "AC4 an Expected changed after it was committed → exit 1 naming the case"; else no "AC4 an Expected changed after it was committed → exit 1 naming the case ($out)"; fi
sed 's/| 254 and 255 saved; 256 refused with «max 255» | PASS |/| 255 saved; 256 accepted (revised: criterion clarified by the approver in the PR) | PASS |/' "$C/good.md" > "$P/changes/x/validation.md"
out=$(gate_p changes/x)
if [ "${out%%|*}" = 0 ]; then ok "AC4 (revised: <reason>) lets it through"; else no "AC4 (revised: <reason>) lets it through ($out)"; fi
sed 's/| 254 and 255 saved; 256 refused with «max 255» | PASS |/| 255 saved; 256 accepted (revised: ) | PASS |/' "$C/good.md" > "$P/changes/x/validation.md"
out=$(gate_p changes/x)
if [ "${out%%|*}" = 1 ]; then ok "AC4 (revised: ) with no reason does not"; else no "AC4 (revised: ) with no reason does not ($out)"; fi
sed 's/| 254 and 255 saved; 256 refused with «max 255» | PASS |/| 255 saved; 256 accepted | PASS |/' "$C/good.md" > "$P/changes/x/validation.md"
git -C "$P" commit -qam drift >/dev/null 2>&1  # the same drift as "results": usually nothing new to commit
mkdir -p "$P/changes/_archive" && git -C "$P" mv changes/x changes/_archive/x && git -C "$P" commit -qm archive
out=$(gate_p changes/_archive/x)
if [ "${out%%|*}" = 1 ] && has "$out" 'AC1\.2.*Expected'; then ok "AC4 after the archive (a rename) the drift is still seen"; else no "AC4 after the archive (a rename) the drift is still seen ($out)"; fi
cp "$C/good.md" "$P/changes/_archive/x/validation.md"
printf '| AC3.4 | uniqueness | two contacts named Ana | both saved, told apart by id | PASS | validation/AC3.3.png |\n' > "$T/row"
awk -v row="$(cat "$T/row")" '{print} /^\| AC3\.3 /{print row}' "$C/good.md" > "$P/changes/_archive/x/validation.md"
git -C "$P" commit -qam "a row found while exploring, committed with its result"
out=$(gate_p changes/_archive/x)
if [ "${out%%|*}" = 0 ] && has "$out" 'AC3\.4'; then ok "AC4 a row first committed with its result passes with a warning naming it"; else no "AC4 a row first committed with its result passes with a warning naming it ($out)"; fi

# review (R1, one round, three finders): each confirmed finding, red first
pstep() {  # pstep <case> <rc> <regex>…: runs the gate on changes/_archive/x in $P
  local name=$1 want=$2 out; shift 2; out=$(gate_p changes/_archive/x)
  [ "${out%%|*}" = "$want" ] || { no "$name (rc ${out%%|*}, expected $want)"; printf '%s\n' "${out#*|}" | sed 's/^/         /'; return; }
  for re in "$@"; do has "$out" "$re" || { no "$name: output lacks /$re/"; printf '%s\n' "${out#*|}" | sed 's/^/         /'; return; }; done
  ok "$name"
}
X="$P/changes/_archive/x/validation.md"
grep -v '^| AC3\.3 ' "$X" > "$T/x" && cp "$T/x" "$X"
pstep "R1 a committed case deleted later → exit 1 naming it" 1 'AC3\.3.*gone'
printf '\nRemoved: AC3.3 — the approver merged it into AC3.1 (PR comment)\n' >> "$X"
pstep "R1 Removed: <id> — <reason> lets the deletion through" 0
git -C "$P" checkout -q -- changes/_archive/x/validation.md
sed 's/| AC3.3 | hostile-string |/| AC3.03 | hostile-string |/' "$X" > "$T/x" && cp "$T/x" "$X"
pstep "R1 a renumbered case (AC3.3 → AC3.03) is a deleted one" 1 'AC3\.3.*gone'
git -C "$P" checkout -q -- changes/_archive/x/validation.md
pstep "R1 the summary counts escalations and names them, without «every one run»" 0 'ESCALATED.*AC1\.5'
out=$(gate_p changes/_archive/x); if has "$out" 'every one run'; then no "R1 the summary does not claim every case was run"; else ok "R1 the summary does not claim every case was run"; fi
sed 's/| FIXED abc1234 |/| FIXED <commit> |/; s/| ESCALATED PR comment on AC1 |/| ESCALATED TODO |/' "$X" > "$T/x" && cp "$T/x" "$X"
pstep "R1 FIXED <commit> and ESCALATED TODO are placeholders" 1 'AC1\.3.*placeholder' 'AC1\.5.*placeholder'
git -C "$P" checkout -q -- changes/_archive/x/validation.md
pstep "R1 FIXED <sha> that is not a commit here → a warning naming it" 0 'abc1234'
for ev in '—' 'TBD' 'pytest: 3/3 passed' 'validation/'; do
  sed "s#| PASS | validation/AC3.1.png |#| PASS | $ev |#" "$X" > "$T/x" && cp "$T/x" "$X"
  pstep "R1 PASS with evidence «${ev}» (no artifact file) → exit 1" 1 'AC3\.1'
  git -C "$P" checkout -q -- changes/_archive/x/validation.md
done
sed 's#| PASS | validation/AC3.1.png |#| PASS | validation/AC2.txt:3 — pytest: 3/3 passed, HTTP 400 on /web/dataset/call_kw |#' "$X" > "$T/x" && cp "$T/x" "$X"
pstep "R1 an artifact plus inline output (3/3, /web/…) and file:line → passes" 0
git -C "$P" checkout -q -- changes/_archive/x/validation.md
mkdir -p "$P/changes/_archive/x/test-results" && : > "$P/changes/_archive/x/test-results/AC3.1.png" && printf 'test-results/\n' > "$P/.gitignore"
sed 's#| PASS | validation/AC3.1.png |#| PASS | test-results/AC3.1.png |#' "$X" > "$T/x" && cp "$T/x" "$X"
pstep "R1 evidence under a gitignored folder never reaches the PR → exit 1" 1 'AC3\.1.*ignored'
git -C "$P" checkout -q -- changes/_archive/x/validation.md; rm -f "$P/.gitignore"
out=$(cd "$P" && env PATH=/nonexistent "$(command -v python3)" "$G" changes/_archive/x 2>&1)
if has "$out" 'git is not available'; then ok "R1 git missing from PATH is said as such"; else no "R1 git missing from PATH is said as such ($out)"; fi
# rename and rewrite in one commit: git stops seeing a rename, the slug still ties the versions
mkdir -p "$P/changes/y" && cp -R "$C/validation" "$C/story.md" "$P/changes/y/" && cp "$C/pending-all.md" "$P/changes/y/validation.md"
git -C "$P" add -A && git -C "$P" commit -qm "y: cases"
git -C "$P" mv changes/y changes/_archive/y
sed 's/| 254 and 255 saved; 256 refused with «max 255» | PASS |/| 255 saved; 256 accepted | PASS |/' "$C/good.md" > "$P/changes/_archive/y/validation.md"
i=0; while [ $i -lt 120 ]; do printf 'Note %d: what the agent saw on the run, line by line, long enough to change most of the file.\n' $i; i=$((i+1)); done >> "$P/changes/_archive/y/validation.md"
git -C "$P" commit -qam "y: archive and results in one commit"
if git -C "$P" log --follow --format=%H -- changes/_archive/y/validation.md | sed -n 2p | grep -q .; then no "R1 the fixture really hides the rename from git --follow"; else ok "R1 the fixture really hides the rename from git --follow"; fi
out=$(gate_p changes/_archive/y)
if [ "${out%%|*}" = 1 ] && has "$out" 'AC1\.2.*Expected'; then ok "R1 archive and rewrite in one commit: the drift is still seen"; else no "R1 archive and rewrite in one commit: the drift is still seen ($out)"; fi
# the gate on files it cannot read
use good.md; chmod 000 "$C/validation.md"
expect "R1 an unreadable validation.md → exit 2 with a message, no traceback" 2 "$C" -- 'cannot read'
chmod 644 "$C/validation.md"; printf '\377\n' >> "$C/validation.md"
expect "R1 a validation.md that is not UTF-8 → exit 2 with a message" 2 "$C" -- 'UTF-8'
use good.md
# the grammar a real project writes
printf -- '- **AC4 — a list item**\n' >> "$C/story.md"
expect "R1 a story criterion written as a list item is required too" 1 "$C" -- 'AC4.*no section'
printf '**AC1 — a**\n**AC2 — b**\n**AC3 — c**\n' > "$C/story.md"
mk run-ph.md 's#^- Run: .*#- Run: <command that runs the cases, e.g. npx playwright test changes/<slug>/validation/>#'
use run-ph.md
expect "R1 a Run: placeholder with a nested <slug> → exit 1" 1 "$C" -- 'Run:'
mk comment.md 's/^Not applicable: dependency — no external service in this flow\.$/<!-- Not applicable: dependency — no external service in this flow. -->/'
use comment.md
expect "R1 what is inside an HTML comment does not count" 1 "$C" -- 'AC1.*dependency'
mk na-trivial.md 's/^Not applicable: dependency — no external service in this flow\.$/Not applicable: dependency — n\/a/'
use na-trivial.md
expect "R1 «n/a» is not a reason" 1 "$C" -- 'AC1.*dependency.*reason'
mk md-variants.md 's/^Not applicable: dependency — no external service in this flow\.$/Not applicable: Dependency — no external service in this flow./; s/^| Case | Technique |/| **Case** | **Technique** |/; s/^## Setup$/### Setup/; s/^```bash$/~~~bash/; s/^```$/~~~/; s/^### AC3 — Read the record$/### AC3 — Read the record\
#### AC3.1 notes\
Seen on a phone too./'
use md-variants.md
expect "R1 a capital category, bold header cells, ### Setup, ~~~ fences, an #### AC3.1 subheading → still ready" 0 "$C" -- 'ready'
use good.md
out=$(mkrun CHANGE="$C" STAGE=cases); if [ "${out%%|*}" = 0 ] && has "$out" 'cases written'; then ok "R1 make passes STAGE"; else no "R1 make passes STAGE ($out)"; fi
use bad-results.md; out=$(mkrun CHANGE="$C"); if [ "${out%%|*}" != 0 ] && has "$out" 'NOT ready'; then ok "R1 make fails on a NOT ready file"; else no "R1 make fails on a NOT ready file ($out)"; fi
use good.md

# AC7 — what the first real run (odoo-harness PR #37) was missing
mk no-fixture.md '/^- Fixture:/d; /^- Masking:/d'
use no-fixture.md
expect "AC7 Setup without Fixture: and Masking: → exit 1 naming both" 1 --stage cases "$C" -- 'Fixture:' 'Masking:'
mk fixture-none.md 's/^- Fixture:.*/- Fixture: none — every case runs on the seeded demo data, nothing real/'
use fixture-none.md
expect "AC7 Fixture: none — <reason> is valid" 0 "$C" -- 'ready'
mk fixture-noreason.md 's/^- Masking:.*/- Masking: none/'
use fixture-noreason.md
expect "AC7 Masking: none without a reason → exit 1" 1 "$C" -- 'Masking:'
use good.md
out=$(gate "$C")
if [ "${out%%|*}" = 0 ] && has "$out" '⚠.*AC1\.6' && has "$out" 'verifiable'; then ok "AC7 an Expected with no verifiable datum («refused, nothing saved») → ready with a warning naming it"
else no "AC7 an Expected with no verifiable datum («refused, nothing saved») → ready with a warning naming it ($out)"; fi
w=$(printf '%s' "$out" | grep 'verifiable')
if printf '%s' "$w" | grep -q 'AC1\.2\|AC1\.3'; then no "AC7 an Expected with a number or a quoted text is not warned ($w)"; else ok "AC7 an Expected with a number or a quoted text is not warned"; fi
out=$(gate --stage cases "$C"); if has "$out" '⚠.*AC1\.6'; then ok "AC7 the warning shows at STAGE=cases, when the Expected is written"; else no "AC7 the warning shows at STAGE=cases, when the Expected is written ($out)"; fi
# AC7 review (one validator over the AC7 diff)
for v in 'n/a' '-' 'not applicable' 'none.' 'none — n/a.' 'none — none'; do
  mk fx.md "s#^- Fixture:.*#- Fixture: ${v}#"
  use fx.md
  expect "AC7 R2 Fixture: «${v}» is not a value" 1 "$C" -- 'Fixture:'
done
mk fx.md 's/^- Fixture:/**Fixture**:/; s/^- Masking:/+ Masking:/'
use fx.md
expect "AC7 R2 «**Fixture**:» and a «+» bullet are read" 0 "$C" -- 'ready'
mk vg.md 's/| refused, nothing saved |/| refused, nothing saved (revised: 2026-11-01 the approver) |/; s/| the second is told it changed |/| as in AC1.1, the second is told it changed |/'
use vg.md
out=$(gate "$C"); w=$(printf '%s' "$out" | grep 'verifiable')
if printf '%s' "$w" | grep -q 'AC1\.6' && printf '%s' "$w" | grep -q 'AC1\.5'; then ok "AC7 R2 a date in (revised: …) or an «AC1.1» reference is not a verifiable datum"
else no "AC7 R2 a date in (revised: …) or an «AC1.1» reference is not a verifiable datum ($w)"; fi
mk vg.md 's/| its name is shown |/| redirected to \/web\/login |/; s/| shown as text |/| refused with **Access denied** |/'
use vg.md
out=$(gate "$C"); w=$(printf '%s' "$out" | grep 'verifiable')
if printf '%s' "$w" | grep -q 'AC3\.1\|AC3\.3'; then no "AC7 R2 a path or a **bold** exact text counts as verifiable ($w)"; else ok "AC7 R2 a path or a **bold** exact text counts as verifiable"; fi
use good.md
t "AC7 R2 epe-3-execute asks for the Data: glossary and the exact Expected" "grep -q 'Data:' '$R/.agents/skills/epe-3-execute/SKILL.md' && grep -qi 'exact' '$R/.agents/skills/epe-3-execute/SKILL.md'"
t "AC7 R2 the template's agent notes are in an HTML comment (the approver does not read them)" "grep -B2 'smoke run' '$V' | grep -q '<!--'"
t "AC7 R2 the template's Fixture: placeholder closes once" "! grep -q 'exists\">>' '$V'"
t "AC7 R2 research says which facts come only from the orchestrator's summary" "grep -q 'NOT VERIFIED on the files' '$R/memory/research/edge-cases.md'"
for w in 'Fixture:' 'Masking:' 'Data:'; do
  t "AC7 template has $w"                                "grep -q '$w' '$V'"
done
t "AC7 template asks for the exact datum in Expected"    "grep -qi 'exact' '$V'"
for w in 'Fixture:' 'Masking:' 'Data:' 'smoke run' 'exact'; do
  t "AC7 docs/validation.md says: $w"                    "grep -qi -- '$w' '$R/docs/validation.md'"
done
t "AC7 epe-3-execute: smoke run of the script before believing its failures" "grep -qi 'smoke run' '$R/.agents/skills/epe-3-execute/SKILL.md'"
t "AC7 research records the first real run, measured" "grep -q 'PR #37' '$R/memory/research/edge-cases.md' && grep -q '51 ok' '$R/memory/research/edge-cases.md'"

# AC5 — hooked where the validation is handed over
S="$R/.agents/skills"
for f in epe-3-execute epe-5-apply epe-autopilot epe-4-review; do
  t "AC5 $f names make validation-check"                "grep -q 'make validation-check' '$S/$f/SKILL.md'"
done
t "AC5 epe-3-execute: cases from the story before the first task, STAGE=cases" "grep -q 'STAGE=cases' '$S/epe-3-execute/SKILL.md'"
for w in '## Setup' 'FIXED' 'ESCALATED' 'screenshot' 'Playwright'; do
  t "AC5 epe-3-execute says: $w"                         "grep -q -- '$w' '$S/epe-3-execute/SKILL.md'"
done
t "AC5 epe-5-apply re-runs Setup and the cases"          "grep -q 'Setup' '$S/epe-5-apply/SKILL.md'"
for f in epe-5-apply epe-autopilot epe-4-review; do       # review R1: the whole hand-over, not only the command
  for w in 'Setup' 'screenshot' 'FIXED' 'ESCALATED'; do
    t "R1 $f says: $w"                                   "grep -q -- '$w' '$S/$f/SKILL.md'"
  done
done
t "R1 epe-3-execute: the cases get their own test: commit before the first red" "grep -q 'test(<slug>): validation cases' '$S/epe-3-execute/SKILL.md'"
t "R1 epe-3-execute: a defect's red follows the task's Execution (tester under test→impl)" "grep -q 'tester writes it from the case' '$S/epe-3-execute/SKILL.md'"
t "R1 epe-3-execute deliverables and epe-autopilot scope it to the development flavor" "grep -q 'development flavor' '$S/epe-autopilot/SKILL.md' && grep -A3 '^- \`validation.md\` \*\*for whoever approves' '$S/epe-3-execute/SKILL.md' | grep -qi 'development flavor'"
t "R1 epe-6-archive: clean means validation-check ready, and Run:/Setup paths follow the archive" "grep -q 'validation-check' '$S/epe-6-archive/SKILL.md' && grep -q 'Run:' '$S/epe-6-archive/SKILL.md'"
t "R1 OpenSpec rules and tasks name the gate"            "grep -q 'validation-check' '$S/epe-0-new/templates/openspec/config-rules.yaml' && grep -q 'validation-check' '$S/epe-0-new/templates/openspec/tasks.md'"
t "R1 the PR template checklist names the gate and (revised:)" "grep -q 'validation-check' '$S/epe-0-new/templates/common/pull_request_template.md' && grep -q 'revised:' '$S/epe-0-new/templates/common/pull_request_template.md'"
t "R1 docs: pytest-playwright needs python ≥ 3.10 on PyPI" "grep -q '3.10' '$R/docs/validation.md' && grep -q 'requires_python' '$R/memory/research/edge-cases.md'"
t "R1 docs: the gate proves the expectation predates the result, not the code" "grep -q 'not that it predates the code' '$R/docs/validation.md'"
t "R1 docs cite the primary sources inline (a project has no memory/research)" "grep -q 'arxiv.org/abs/2607.05139' '$R/docs/validation.md' && grep -q 'arxiv.org/abs/2607.05139' '$S/epe-3-execute/SKILL.md'"
t "AC5 AGENTS.md Execute row and repo map"               "grep -q 'validation-check' '$R/AGENTS.md'"
t "AC5 docs/epe-cycle.md"                                "grep -q 'validation-check' '$R/docs/epe-cycle.md'"

# AC6 — portable, and written where people read it
t "AC6 the gate imports only the standard library"       "python3 - '$G' <<'PY'
import ast, sys
tree = ast.parse(open(sys.argv[1], encoding='utf-8').read())
mods = {a.name.split('.')[0] for n in ast.walk(tree) if isinstance(n, ast.Import) for a in n.names}
mods |= {n.module.split('.')[0] for n in ast.walk(tree) if isinstance(n, ast.ImportFrom) and n.module}
sys.exit(0 if mods <= {'argparse', 'os', 're', 'subprocess', 'sys', '_track', '_config', '_approvals'} else 1)  # + the harness's own hooks modules, stdlib-only too (C-21: the lane; C-36: the ledger)
PY"
t "AC6 the gate parses with the python 3.8 grammar"      "python3 -c \"import ast,sys; ast.parse(open('$G',encoding='utf-8').read(), feature_version=(3, 8))\""
[ -x /usr/bin/python3 ] && { out=$(cd "$T" && /usr/bin/python3 "$G" "$C" 2>&1) && ok "AC6 runs on the system python ($(/usr/bin/python3 -V 2>&1))" || no "AC6 runs on the system python ($out)"; }
t "AC6 check.sh is valid bash 3.2 syntax"                "[ ! -x /bin/bash ] || /bin/bash -n '$R/changes/C-18-agent-run-validation/check.sh'"
D="$R/docs/validation.md"; RS="$R/memory/research/edge-cases.md"
t "AC6 docs/validation.md exists"                        "[ -f '$D' ]"
for w in '## Setup' 'boundary' 'invalid' 'zero-many' 'interruption' 'permission' 'dependency' 'Playwright' 'WSL' 'macOS 14' 'property-based' 'mutation' 'project.mk'; do
  t "AC6 docs/validation.md says: $w"                    "grep -q -- '$w' '$D'"
done
t "AC6 research note, verified 2026-11-01, with primary sources" "grep -q 'verified 2026-11-01' '$RS' && grep -q 'playwright.dev/docs/intro' '$RS' && grep -q 'arxiv.org/abs/2607.05139' '$RS'"
# ≥ 0.4.7, not equal: the next change that bumps the version must not break this check (C-19 bumped it to 0.4.8)
t "AC6 version ≥ 0.4.7 in VERSION and harness.json"     "python3 -c 'import json,sys;v=lambda s:tuple(map(int,s.strip().split(\".\")));sys.exit(v(open(sys.argv[1]).read())<(0,4,7) or v(json.load(open(sys.argv[2]))[\"harness_version\"])<(0,4,7))' '$R/VERSION' '$R/harness.json'"
exit $fail
