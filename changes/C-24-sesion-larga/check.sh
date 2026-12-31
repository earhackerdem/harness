#!/usr/bin/env bash
# C-24: reproducible check for the long-session notice — memory-compaction.py `notify` counts the CURRENT session's compactions
# (by session_id) and, from LONG_SESSION_COMPACTIONS, asks for /epe-memory + /clear; the orchestrator skill closes the main session too;
# the skill-list cap is on record; 0.5.3. No model, no network: a fake HOME whose project dir is named from the RESOLVED cwd (pwd -P;
# on macOS /tmp resolves elsewhere and an unresolved slug would pass every "nothing new" case vacuously), a synthetic compactions.jsonl.
# Usage: check.sh <harness root>
# Exits 1 if any case is wrong. Runs the scripts with /bin/bash (3.2 on macOS).
set -u
R=$(cd "$1" && pwd); HK="$R/.claude/hooks/memory-compaction.py"; K="$R/.agents/skills/epe-orchestrator/SKILL.md"
N="$R/memory/research/models-and-cost.md"; fail=0
B=/bin/bash; [ -x "$B" ] || B=bash
ok() { printf 'ok     %s\n' "$1"; }
no() { printf 'WRONG  %s\n' "$1"; fail=1; }
t() { if eval "$2" >/dev/null 2>&1; then ok "$1"; else no "$1"; fi; }
has() { case "$2" in *"$3"*) ok "$1";; *) no "$1"; printf '%s\n' "$2" | head -n 6 | sed 's/^/         /';; esac; }
hasnt() { case "$2" in *"$3"*) no "$1"; printf '%s\n' "$2" | head -n 6 | sed 's/^/         /';; *) ok "$1";; esac; }
same() { if [ "$2" = "$3" ]; then ok "$1"; else no "$1"; printf '         got: %s\n         want: %s\n' "$2" "$3" | head -n 8; fi; }
gq() { grep -qF -- "$2" "$1" 2>/dev/null; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
T=$(cd "$T" && pwd -P)

# the OLD hook (0.5.2), to compare byte for byte where nothing new may appear
OLD="$T/old-hook.py"
if git -C "$R" show origin/main:.claude/hooks/memory-compaction.py > "$OLD" 2>/dev/null && ! gq "$OLD" LONG_SESSION_COMPACTIONS; then HAVE_OLD=1; else HAVE_OLD=0; fi

# ---------- fixture ----------
P="$T/proj"; H="$T/home"; mkdir -p "$P"
SLUG=$(printf '%s' "$P" | sed 's#/#-#g'); D="$H/.claude/projects/$SLUG"; LOG="$D/compactions.jsonl"
fresh() { rm -rf "$H"; mkdir -p "$D"; : > "$LOG"; }
row() { printf '{"when": "2026-11-04T10:%s:00", "trigger": "auto", "session_id": %s, "transcript": "/x/%s.jsonl"}\n' "$1" "$2" "$1" >> "$LOG"; }
run() { printf '%s' "$1" | env HOME="$H" python3 "$HK" notify 2>&1; }
runold() { printf '%s' "$1" | env HOME="$H" python3 "$OLD" notify 2>&1; }
J() { printf '{"cwd": "%s", "session_id": %s}' "$P" "$1"; }
cmp_old() { # cmp_old <label> <stdin>
  if [ "$HAVE_OLD" = 1 ]; then same "$1 (byte-identical to 0.5.2)" "$(run "$2")" "$(runold "$2")"; else ok "$1 (no origin/main here: byte compare skipped)"; fi; }

# ---------- AC1: the session count ----------
fresh; row 01 '"S"'; row 02 '"S"'; row 03 '"S"'; row 04 '"T"'
out=$(run "$(J '"S"')"); rc=$?
[ "$rc" = 0 ] && ok "AC1.1 3 rows of S: exits 0" || no "AC1.1 exits 0 (rc $rc)"
has "AC1.0 positive control: the fixture is read (old sweep notice shows)" "$out" "4 compactions without a memory sweep"
has "AC1.1 the session line says the number" "$out" "3 compactions in this session"
has "AC1.1 … asks for /epe-memory" "$out" "/epe-memory"
has "AC1.1 … and /clear or a new session" "$out" "/clear"
has "AC1.1 … because the state lives in the repo" "$out" "repo"
has "AC1.1 … at the close of the step in progress" "$out" "step"
t "AC1.1 the threshold is a named constant = 3" "grep -qE '^LONG_SESSION_COMPACTIONS = 3\$' '$HK'"
fresh; row 01 '"S"'; row 02 '"S"'; row 03 '"T"'
out=$(run "$(J '"S"')")
has "AC1.2 2 rows of S: the sweep notice still shows" "$out" "3 compactions without a memory sweep"
hasnt "AC1.2 … and no session line" "$out" "in this session"
cmp_old "AC1.2 2 rows of S"  "$(J '"S"')"
fresh; row 01 '"S"'; row 02 '"S"'; row 03 '"S"'; row 04 '"S"'; row 05 '"S"'
out=$(run "$(J '"S"')")
has "AC1.1b 5 rows: the line says 5" "$out" "5 compactions in this session"
# a sweep recorded AFTER the rows: the sweep notice goes, the session line stays (the early return must not hide it)
fresh; row 01 '"S"'; row 02 '"S"'; row 03 '"S"'; printf '2026-11-04T11:00:00' > "$D/last-sweep"
out=$(run "$(J '"S"')")
hasnt "AC1.3 swept after the rows: no sweep notice" "$out" "without a memory sweep"
has "AC1.3 … but the session line stays" "$out" "3 compactions in this session"
# other session only
fresh; row 01 '"T"'; row 02 '"T"'; row 03 '"T"'
out=$(run "$(J '"S"')")
hasnt "AC1.4 rows of another session only: nothing new" "$out" "in this session"
cmp_old "AC1.4 other session only" "$(J '"S"')"
# no / non-string / empty session_id
fresh; row 01 '"S"'; row 02 '"S"'; row 03 '"S"'
for sid in null 123 '["S"]' '""' '{"a":1}'; do
  out=$(run "$(J "$sid")"); rc=$?
  [ "$rc" = 0 ] && hasnt "AC1.5 session_id $sid: nothing new" "$out" "in this session" || no "AC1.5 session_id $sid exits 0 (rc $rc)"
  cmp_old "AC1.5 session_id $sid" "$(J "$sid")"
done
no_sid=$(printf '{"cwd": "%s"}' "$P")
out=$(run "$no_sid"); hasnt "AC1.5 no session_id key: nothing new" "$out" "in this session"
cmp_old "AC1.5 no session_id key" "$no_sid"
# rows with a null / odd session_id never count for anyone
fresh; row 01 null; row 02 null; row 03 null; row 04 5
out=$(run "$(J '"S"')"); hasnt "AC1.5 rows with a null or numeric id do not count" "$out" "in this session"
# robustness: garbage stdin, garbage lines in the log, no log, no state dir
out=$(printf 'not json at all' | env HOME="$H" python3 "$HK" notify 2>&1); rc=$?
[ "$rc" = 0 ] && ok "AC1.6 garbage stdin: exit 0" || no "AC1.6 garbage stdin (rc $rc)"
fresh; printf 'garbage line\n{"broken": \n' >> "$LOG"; row 01 '"S"'; printf '\n' >> "$LOG"; row 02 '"S"'; row 03 '"S"'
out=$(run "$(J '"S"')"); rc=$?
[ "$rc" = 0 ] && ok "AC1.6 garbage lines in the log: exit 0" || no "AC1.6 garbage lines (rc $rc)"
has "AC1.6 … and the good rows still count" "$out" "3 compactions in this session"
# found by the review: a row whose "when" is not a string made the comparison raise and silenced the whole notice
fresh; printf '{"when": 5, "session_id": "S", "transcript": "/x"}\n{"session_id": "S"}\n' >> "$LOG"; row 03 '"S"'; printf '2026-11-04T09:00:00' > "$D/last-sweep"
out=$(run "$(J '"S"')"); rc=$?
[ "$rc" = 0 ] && ok "AC1.9 a row with a non-string «when»: exit 0" || no "AC1.9 non-string when (rc $rc)"
has "AC1.9 … and the session line still shows" "$out" "3 compactions in this session"
rm -f "$LOG"; out=$(run "$(J '"S"')"); rc=$?
[ "$rc" = 0 ] && [ -z "$out" ] && ok "AC1.6 no log: silent, exit 0" || no "AC1.6 no log (rc $rc, out: $out)"
rm -rf "$H"; out=$(run "$(J '"S"')"); rc=$?
[ "$rc" = 0 ] && [ -z "$out" ] && ok "AC1.6 no state dir: silent, exit 0" || no "AC1.6 no state dir (rc $rc)"
# mark and swept keep working, and mark keeps writing the session_id
fresh
printf '{"cwd": "%s", "session_id": "Z", "trigger": "auto", "transcript_path": "/x/z.jsonl"}' "$P" | env HOME="$H" python3 "$HK" mark
t "AC1.7 mark still appends a row with the session_id" "grep -q '\"session_id\": \"Z\"' '$LOG'"
printf '{"cwd": "%s"}' "$P" | env HOME="$H" python3 "$HK" swept >/dev/null
t "AC1.7 swept still writes last-sweep" "[ -s '$D/last-sweep' ]"
t "AC1.8 the docstring no longer says «only if a sweep is pending»" "! gq '$HK' 'only if a sweep is pending'"

# ---------- AC2: the orchestrator closes the main session too ----------
# everything is asserted over the NEW paragraph only (it starts at «close the main session too»), not over the whole file
PAR=$(sed -n '/close the main session too/,/^$/p' "$K" | tr '\n' ' ')
[ -n "$PAR" ] && ok "AC2.0 the paragraph «close the main session too» exists" || no "AC2.0 the paragraph «close the main session too» exists"
has "AC2.1 it proposes /epe-memory" "$PAR" "/epe-memory"
has "AC2.1 … and /clear" "$PAR" "/clear"
has "AC2.1 … at ≥ 3 compactions" "$PAR" "≥ 3 compactions"
has "AC2.1 … or when it is not the first batch" "$PAR" "not its first batch"
has "AC2.2 … only when no child is still live" "$PAR" "no child is still live"
has "AC2.2 … naming the ORCH_DIR" "$PAR" "ORCH_DIR"
has "AC2.3 … the next batch starts in a new session that reads the repo" "$PAR" "new session that reads the repo"

# ---------- AC3: the skill-list cap, on record ----------
SEC=$(sed -n '/^## The skill list/,$p' "$N")
[ -n "$SEC" ] && ok "AC3.1 a section «The skill list…» exists" || no "AC3.1 a section «The skill list…» exists"
for k in "10k" "1 260" "160" "9.9k" "name-only" "2.1.317" "16k" "2026-11-04" "code.claude.com/docs/en/skills" "[VERIFIED]" "[OPINION]" "n = 1"; do
  has "AC3.2 the section holds «${k}»" "$SEC" "$k"
done
t "AC3.3 it says name-only chooses what is visible, it does not save tokens" "printf '%s' \"\$SEC\" | tr '\\n' ' ' | grep -qi 'not save tokens'"

# ---------- AC4: citers and release ----------
t "AC4.1 docs/memory.md says the session count" "grep -i 'compaction' '$R/docs/memory.md' | grep -qi 'session'"
t "AC4.1 … and /clear" "grep -i 'compaction' '$R/docs/memory.md' | grep -q '/clear'"
# found by the review: «Cursor sends no session_id» was asserted, not verified; what is true is that nothing writes rows under Cursor (no PreCompact there)
t "AC4.1 the docs do not claim what was not verified about Cursor's input" "! grep -q 'Cursor sends none' '$R/docs/memory.md' '$R'/changelog.d/*sesion-larga.md"
t "AC4.1 … and say rows come from the PreCompact hook" "grep -i 'without a .session_id' '$R/docs/memory.md' | grep -qi 'PreCompact'"
t "AC4.2 CLAUDE.md's notify row says the long session" "grep 'memory-compaction.py notify' '$R/CLAUDE.md' | grep -qi 'session'"
# later releases move the version on (C-25 → 0.5.4): this asserts "0.5.3 or later", not "exactly 0.5.3"
t "AC4.3 VERSION is 0.5.3 or later" "python3 -c 'import sys;v=tuple(map(int,open(sys.argv[1]).read().split(\".\")));sys.exit(v<(0,5,3))' '$R/VERSION'"
t "AC4.3 harness.json harness_version is 0.5.3 or later" "python3 -c 'import json,sys;v=tuple(map(int,json.load(open(sys.argv[1]))[\"harness_version\"].split(\".\")));sys.exit(v<(0,5,3))' '$R/harness.json'"
t "AC4.4 a changelog.d fragment says 0.5.3" "grep -l '0\\.5\\.3' '$R'/changelog.d/*.md"
t "AC4.4 a meta-improvement entry with status: applied" "grep -l 'C-24' '$R'/memory/meta-improvements/*.md | xargs grep -l '^status: applied'"
t "AC4.4 the journal has C-24" "grep -l 'C-24' '$R'/memory/journal/*.md"
t "AC4.5 the C-23 check accepts a later version" "! grep -qE 'VERSION is 0\\.5\\.2\"' '$R/changes/C-23-esfuerzo/check.sh' || grep -q 'sort -V\\|later' '$R/changes/C-23-esfuerzo/check.sh'"

# ---------- AC5: public-clean ----------
# the private names are assembled from pieces so this file does not contain them itself
PN="dic""consultores|odoo""-caso|Omn""ia|Ríos Vi""vos|Rios Vi""vos|\\bD""IC\\b"
if git -C "$R" rev-parse -q --verify origin/main >/dev/null 2>&1; then
  files=$( { git -C "$R" diff --name-only origin/main; git -C "$R" ls-files -o --exclude-standard; } | sort -u )
  hits=""
  for f in $files; do [ -f "$R/$f" ] && grep -nE "$PN" "$R/$f" 2>/dev/null | sed "s#^#$f:#"; done > "$T/hits.txt"
  [ ! -s "$T/hits.txt" ] && ok "AC5.1 no client or company name in the changed files" || { no "AC5.1 private name in the changed files"; head -n 5 "$T/hits.txt" | sed 's/^/         /'; }
  [ -z "$(git -C "$R" log origin/main..HEAD --format=%B | grep -E "$PN")" ] && ok "AC5.2 none in the commit messages" || no "AC5.2 private name in a commit message"
  # a scope guard of C-24's own branch: measured against origin/main it failed every later change that edits the skill (C-35)
  if [ "$(git -C "$R" branch --show-current)" = "improve/C-24-sesion-larga" ]; then
    t "AC5.3 epe-4-review untouched against origin/main" "[ -z \"\$(git -C '$R' diff --name-only origin/main -- .agents/skills/epe-4-review)\" ]"
  else ok "AC5.3 epe-4-review scope guard: only on C-24's branch"; fi
else
  ok "AC5 no origin/main here: skipped by construction"
fi

[ "$fail" = 0 ] || { echo "RESULT: some cases WRONG"; exit 1; }
echo "RESULT: all ok"
