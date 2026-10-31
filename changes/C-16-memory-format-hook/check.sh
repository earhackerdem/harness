#!/usr/bin/env bash
# C-16: reproducible check that a memory entry with a broken frontmatter is refused after the edit (lint.py) and at the
# close (check-journal.py), whatever wrote it, with the same rules doctor uses.
# Usage: check.sh <harness root>. Exits 1 if any case is wrong.
set -u
R=$(cd "$1" && pwd); fail=0
ok() { printf 'ok     %s\n' "$1"; }
no() { printf 'WRONG  %s\n' "$1"; fail=1; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
P="$T/p"; mkdir -p "$P/memory/inbox" "$P/memory/closed" "$P/memory/decisions" "$P/memory/journal" "$P/memory/research" "$P/docs"
printf '{"harness_version": "0.4.4"}\n' > "$P/harness.json"
git -C "$P" init -q -b main && git -C "$P" config user.email t@t && git -C "$P" config user.name t
put() { printf '%b' "$2" > "$P/$1"; }
lint() {  # lint <rel>: runs lint.py as PostToolUse after an edit of <rel>; prints "rc|stderr"
  local err rc
  err=$(printf '{"tool_name":"Write","tool_input":{"file_path":"%s"},"cwd":"%s"}' "$P/$1" "$P" \
    | python3 "$R/.claude/hooks/lint.py" 2>&1 >/dev/null); rc=$?
  printf '%s|%s' "$rc" "$err"
}
refused() {  # refused <case> <rel> <text that must be in the message>...
  local name=$1 rel=$2 out; shift 2; out=$(lint "$rel")
  [ "${out%%|*}" = 2 ] || { no "$name (rc ${out%%|*}, expected 2)"; return; }
  case "$out" in *"$rel"*) ;; *) no "$name: message does not name the file"; return;; esac
  for want in "$@"; do case "$out" in *"$want"*) ;; *) no "$name: message lacks «${want}»"; return;; esac; done
  ok "$name"
}
silent() {  # silent <case> <rel>
  local out; out=$(lint "$2")
  if [ "$out" = "0|" ]; then ok "$1"; else no "$1 ($out)"; fi
}

# AC1 — refused at write time, with the fix
put memory/inbox/2026-10-31-sin-front.md '# A note with no frontmatter\n\nbody\n'
refused "AC1 no frontmatter → exit 2 with the block to paste" memory/inbox/2026-10-31-sin-front.md "date: YYYY-MM-DD" "status: open" "open | snoozed | done | discarded"
put memory/inbox/2026-10-31-pendiente.md '---\ndate: 2026-10-31\nstatus: pendiente\n---\n\n# Spanish status\n'
refused "AC1 status: pendiente → exit 2 with the allowed values" memory/inbox/2026-10-31-pendiente.md "pendiente" "open | snoozed | done | discarded"
put memory/inbox/2026-10-31-state.md '---\ndate: 2026-10-31\nstate: open\n---\n\n# Wrong key\n'
refused "AC1 state: in an inbox note → names status:" memory/inbox/2026-10-31-state.md "\`state:\`" "\`status:\`"
put memory/closed/2026-10-31-status.md '---\ndate: 2026-10-31\nstatus: frozen\n---\n\n# Wrong key in a verdict\n'
refused "AC1 status: in a verdict → names state:" memory/closed/2026-10-31-status.md "\`status:\`" "\`state:\`"
put memory/inbox/2026-10-31-sin-fecha.md '---\nstatus: open\n---\n\n# No date\n'
refused "AC1 no date: → exit 2" memory/inbox/2026-10-31-sin-fecha.md "date: YYYY-MM-DD"

# AC2 — only entries
put memory/inbox/2026-10-31-bien.md '---\ndate: 2026-10-31\nstatus: open\n---\n\n# Fine\n'
silent "AC2 a valid entry" memory/inbox/2026-10-31-bien.md
put memory/inbox/README.md '# Inbox\n\nno frontmatter here\n'
silent "AC2 a folder README" memory/inbox/README.md
put memory/journal/2026-10-31-x.md '# A journal entry needs no frontmatter\n'
silent "AC2 a journal entry" memory/journal/2026-10-31-x.md
put memory/research/tema.md '# Research note\n'
silent "AC2 a research note" memory/research/tema.md
put memory/decisions/D1-algo.md '---\nid: D1\nstatus: accepted\n---\n\n# A decision, no date\n'
silent "AC2 a decision without date" memory/decisions/D1-algo.md
put docs/notas.md '# Not memory\n'
silent "AC2 markdown outside memory/" docs/notas.md

# AC3 — at the close, whatever wrote it (no Edit/Write here: plain files, as a shell would leave them)
rm -f "$P"/memory/inbox/2026-10-31-* "$P"/memory/closed/2026-10-31-*
put memory/inbox/2026-10-01-legado.md '# Legacy note on the base, broken\n'
git -C "$P" add -A && git -C "$P" commit -qm base
git -C "$P" switch -qc improve/x
put memory/inbox/2026-10-31-commiteada.md '---\ndate: 2026-10-31\nstatus: pendiente\n---\n\n# Committed in the branch\n'
git -C "$P" add -A && git -C "$P" commit -qm "branch note"
put memory/inbox/2026-10-31-suelta.md '# Untracked, written by a heredoc\n'
stop() {  # stop <session id>: prints the Stop hook's stdout
  printf '{"session_id":"%s","cwd":"%s","transcript_path":""}' "$1" "$P" | python3 "$R/.claude/hooks/check-journal.py" 2>/dev/null
}
sid="c16-$$-$RANDOM"
s1=$(stop "$sid")
case "$s1" in *'"block"'*commiteada.md*) ok "AC3 a committed broken entry in the branch blocks the close";; *) no "AC3 a committed broken entry in the branch blocks the close ($s1)";; esac
case "$s1" in *suelta.md*) ok "AC3 an untracked broken entry is listed";; *) no "AC3 an untracked broken entry is listed";; esac
case "$s1" in *legado.md*) no "AC3 the base's legacy entry does not block";; *) ok "AC3 the base's legacy entry does not block";; esac
s2=$(stop "$sid")
if [ -z "$s2" ]; then ok "AC3 the next Stop lets it through"; else no "AC3 the next Stop lets it through ($s2)"; fi
rm -f "$P/memory/inbox/2026-10-31-suelta.md"; git -C "$P" rm -q memory/inbox/2026-10-31-commiteada.md && git -C "$P" commit -qm clean
s3=$(stop "c16-clean-$$-$RANDOM")
if [ -z "$s3" ]; then ok "AC3 a clean branch does not block"; else no "AC3 a clean branch does not block ($s3)"; fi
# revisión (R1): git cita las rutas con bytes no ASCII; una nota con «ñ» escrita por la shell también cuenta
put memory/inbox/2026-10-31-señal.md '# Accented name, no frontmatter\n'
s4=$(stop "c16-utf-$$-$RANDOM")
case "$s4" in *'"block"'*se*al.md*) ok "AC3 a non-ASCII file name is seen";; *) no "AC3 a non-ASCII file name is seen ($s4)";; esac
rm -f "$P/memory/inbox/2026-10-31-señal.md"
# revisión (R2): un problema NUEVO en la misma sesión vuelve a bloquear; el mismo conjunto, no
sid2="c16-again-$$-$RANDOM"
put memory/inbox/2026-10-31-a.md '# A, broken\n'
s5=$(stop "$sid2")
put memory/inbox/2026-10-31-a.md '---\ndate: 2026-10-31\nstatus: open\n---\n\n# A, fixed\n'
put memory/inbox/2026-10-31-b.md '# B, broken later in the session\n'
s6=$(stop "$sid2"); s7=$(stop "$sid2")
case "$s5$s6" in *a.md*'"block"'*b.md*) ok "AC3 a new broken entry later in the session blocks again";; *) no "AC3 a new broken entry later in the session blocks again ($s6)";; esac
if [ -z "$s7" ]; then ok "AC3 the same problems do not block twice"; else no "AC3 the same problems do not block twice ($s7)"; fi
rm -f "$P"/memory/inbox/2026-10-31-a.md "$P"/memory/inbox/2026-10-31-b.md
# revisión (R5): una entrada rastreada que se rompe sin commitear; el aviso del journal y el de memoria juntos
put memory/inbox/2026-10-31-rastreada.md '---\ndate: 2026-10-31\nstatus: open\n---\n\n# Tracked\n'
git -C "$P" add -A && git -C "$P" commit -qm tracked
put memory/inbox/2026-10-31-rastreada.md '---\ndate: 2026-10-31\nstatus: hecho\n---\n\n# Tracked, broken in the tree\n'
TR="$T/transcript.jsonl"
printf '{"message":{"content":[{"type":"tool_use","name":"Write","input":{"file_path":"%s"}}]}}\n' "$P/scripts/x.sh" > "$TR"
s8=$(printf '{"session_id":"c16-both-%s","cwd":"%s","transcript_path":"%s"}' "$$$RANDOM" "$P" "$TR" | python3 "$R/.claude/hooks/check-journal.py" 2>/dev/null)
case "$s8" in *rastreada.md*) ok "AC3 a tracked entry broken in the tree is listed";; *) no "AC3 a tracked entry broken in the tree is listed ($s8)";; esac
case "$s8" in *"journal entry"*) ok "AC3 the journal reminder still fires next to it";; *) no "AC3 the journal reminder still fires next to it ($s8)";; esac
git -C "$P" checkout -q -- memory/inbox/2026-10-31-rastreada.md
# revisión (R5): el camino real, con origin: la base es origin/HEAD, no la main local
C="$T/clon"; git clone -q "$P" "$C" 2>/dev/null; git -C "$C" config user.email t@t; git -C "$C" config user.name t
git -C "$C" switch -qc improve/y
printf '# Broken in the clone branch\n' > "$C/memory/inbox/2026-10-31-clon.md"
git -C "$C" add -A && git -C "$C" commit -qm clon
s9=$(printf '{"session_id":"c16-clone-%s","cwd":"%s","transcript_path":""}' "$$$RANDOM" "$C" | python3 "$R/.claude/hooks/check-journal.py" 2>/dev/null)
case "$s9" in *clon.md*) ok "AC3 with origin: the branch's entry blocks";; *) no "AC3 with origin: the branch's entry blocks ($s9)";; esac
case "$s9" in *legado.md*) no "AC3 with origin: the base's legacy entry does not";; *) ok "AC3 with origin: the base's legacy entry does not";; esac

# revisión (R3, R4): el bloque a pegar no decide por el agente y los mensajes no engañan
put memory/decisions/D3-x.md '# A decision with no frontmatter\n'
refused "AC1 a decision's block carries id: (make decision-next)" memory/decisions/D3-x.md "id: D" "decision-next"
put memory/closed/2026-10-31-v.md '# A verdict with no frontmatter\n'
refused "AC1 a verdict's block does not pick the state" memory/closed/2026-10-31-v.md "state: <frozen | reopenable | deferred | partial>"
put memory/inbox/2026-10-31-mayus.md '---\nDate: 2026-10-31\nStatus: open\n---\n\n# Title-case keys\n'
refused "AC1 a title-case key says keys are lowercase" memory/inbox/2026-10-31-mayus.md "\`Status:\`" "lowercase"
put memory/inbox/2026-10-31-fecha.md '---\ndate: 31/10/2026\nstatus: open\n---\n\n# Wrong date shape\n'
refused "AC1 a date in another shape says so" memory/inbox/2026-10-31-fecha.md "\`31/10/2026\`" "YYYY-MM-DD"
put memory/inbox/2026-10-31-bom.md '\xef\xbb\xbf---\ndate: 2026-10-31\nstatus: open\n---\n\n# BOM before the frontmatter\n'
silent "AC2 a BOM before a valid frontmatter" memory/inbox/2026-10-31-bom.md
rm -f "$P"/memory/inbox/2026-10-31-mayus.md "$P"/memory/inbox/2026-10-31-fecha.md "$P"/memory/inbox/2026-10-31-bom.md

# AC4 — one source for the rules
src=$(python3 -c "import sys, inspect; sys.path.insert(0, '$R/.claude/hooks'); import _memory
print('ok' if hasattr(_memory, 'entry_problems') and 'entry_problems' in inspect.getsource(_memory.problems) else 'no')" 2>&1)
if [ "$src" = ok ]; then ok "AC4 problems() uses entry_problems"; else no "AC4 problems() uses entry_problems ($src)"; fi
# revisión (R5): doctor y los hooks dan los MISMOS mensajes para la misma entrada
put memory/inbox/2026-10-31-igual.md '---\nstate: open\n---\n\n# Same verdict everywhere\n'
same=$(cd "$P" && python3 -c "import sys; sys.path.insert(0, '$R/.claude/hooks'); import _memory
rel = 'memory/inbox/2026-10-31-igual.md'
a = [m for w, m in _memory.problems('.') if w == rel]
b = _memory.file_problems(rel, rel)
print('ok' if a and a == b else f'no {a} vs {b}')" 2>&1)
if [ "$same" = ok ]; then ok "AC4 problems() and file_problems() agree on the same entry"; else no "AC4 problems() and file_problems() agree ($same)"; fi
rm -f "$P/memory/inbox/2026-10-31-igual.md"
for c in C-11-memory-per-entry C-15-meta-applied-same-pr; do
  if [ ! -f "$R/changes/$c/check.sh" ]; then no "AC4 $c check exists"
  elif bash "$R/changes/$c/check.sh" "$R" >/dev/null 2>&1; then ok "AC4 $c check still passes"; else no "AC4 $c check still passes"; fi
done

# AC5 — written where people read it
for f in CLAUDE.md docs/memory.md memory/README.md .agents/skills/epe-0-new/templates/common/memory/README.md; do
  if grep -qi "after each edit" "$R/$f" && grep -qi "at the close" "$R/$f"; then ok "AC5 $f"; else no "AC5 $f"; fi
done
# revisión (R6): el README dice que al cierre solo cuentan las entradas que tocó la rama
for f in memory/README.md .agents/skills/epe-0-new/templates/common/memory/README.md; do
  if grep -qi "touched" "$R/$f"; then ok "AC5 $f says only touched entries count"; else no "AC5 $f says only touched entries count"; fi
done
exit $fail
