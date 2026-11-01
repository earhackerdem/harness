#!/usr/bin/env bash
# orchestrate.sh — a main session hands one request to a headless `claude -p` child that runs /epe-autopilot, reads its
# progress as a few lines and never its raw transcript (skill: .agents/skills/epe-orchestrator). Born by hand in odoo-harness
# (Saúl Pérez, 2026-11-01: two children in parallel, PRs #36 and #37); here generic. Subcommands:
#   deny [<root>]                                  the forbidden list, one Claude Code deny rule per line, from <root>/harness.json
#   worktree <slug> <branch> [--link <path>]...    ../.wt-<repo>-<slug> on a new <branch> from the default branch, with .env,
#                                                  .claude/profile.env and each --link symlinked from the main checkout
#   launch <cwd> <brief.md> <name>                 starts the child DETACHED in <cwd>, then waits like `wait <name>`
#   wait [<name>...]                               exits within 15 min with ONE line: FINISHED <n> · STALLED <n> · HEARTBEAT
#                                                  (with a summary per live child) · IDLE; no names = every running child
#   resume <name> <follow-up.md>                   `claude -p --resume <its session>` with the same rules, then waits
#   stop <name>                                    kills a child (its whole process group) and records it
#   progress <name|file.jsonl> [--final]           the summary (scripts/orchestrate-progress.py)
# Run launch, wait and resume with the Bash tool's run_in_background: true and a timeout above 15 min (1200000 ms): the
# notification is the wake-up. Measured with Claude Code 2.1.303 (2026-11-01): a detached child outlives a background
# command that EXITS, and dies with one the tool KILLS at its timeout; hence the cap below the timeout.
# Environment: ORCH_DIR (where <name>.jsonl/.err/.meta/.deny go; default .harness/orchestrate of the current dir),
# ORCH_HEARTBEAT_S (900, never more), ORCH_STALL_S (1500: silent this long = stalled; set it above the child's longest
# tool run, a suite writes nothing while it runs), ORCH_POLL_S (30), ORCH_MODEL (--model), ORCH_BUDGET_USD
# (--max-budget-usd), ORCH_HOOKS_PROFILE (the child's hooks; default supervised: they block, not warn), ORCH_ALLOW_DIRTY=1,
# ORCH_BASE (worktree base), ORCH_CLAUDE (the binary). Portable to bash 3.2 (macOS), Linux and WSL: the C-17 check greps out
# the GNU-only and bash 4 constructs.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ORCH_DIR="${ORCH_DIR:-.harness/orchestrate}"
die() { echo "orchestrate: $*" >&2; exit 2; }

main_root() {  # the MAIN checkout of the repo <dir> belongs to (where harness.json lives, as the hooks read it); <dir> without git
  local c
  c=$(git -C "$1" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || c=""
  if [ -n "$c" ]; then (cd "$(dirname "$c")" && pwd -P); else (cd "$1" && pwd -P); fi
}

deny() {  # deny <root>: base rules + each protected branch + blocked_commands reduced to globs; what does not reduce → stderr
  python3 - "$1" <<'PY'
import json, os, re, sys
try:
    cfg = json.load(open(os.path.join(sys.argv[1], "harness.json"), encoding="utf-8"))
except Exception:
    cfg = {}
cfg = cfg if isinstance(cfg, dict) else {}
protected = [b.strip() for b in (cfg.get("protected_branches") or []) if isinstance(b, str) and b.strip()] or ["main"]
# `git merge *`, not `git merge*` (that would also deny `git merge-base`, which /epe-autopilot step 0 runs)
git = ["merge *", "push --force*", "push -f *", "push * --force*", "push * -f", "push * -f *", "push * +*",
       "reset --hard *", "branch -D *", "branch --delete --force *"]
for b in protected:
    git += [f"push * {b}", f"push * {b} *", f"push * *:{b}", f"push * *:{b} *"]
rules = [f"git {g}" for g in git] + [f"git -C * {g}" for g in git]
rules += ["gh pr merge *", "gh repo create *", "gh repo delete *"]


def to_glob(rx):
    """A regex that reads as words and gaps (\\b, \\s+, .*) as a deny glob; None if it does not reduce."""
    out, i, end = "", 0, False
    if rx.startswith("^"):
        i = 1
    while i < len(rx):
        two = rx[i:i + 2]
        if two == r"\b":
            i += 2
        elif two == r"\s" or rx[i] == " ":
            out += " "
            i += 2 if two == r"\s" else 1
            if rx[i:i + 1] in ("+", "*"):
                i += 1
        elif two in (".*", ".+") or rx[i:i + 3] in (r"\S*", r"\S+"):
            out += "*"
            i += 2 if two in (".*", ".+") else 3
        elif rx[i] == "\\" and rx[i + 1:i + 2] and rx[i + 1] in ".-/:=@_ ":
            out += rx[i + 1]
            i += 2
        elif rx[i] == "$" and i == len(rx) - 1:
            end = True
            i += 1
        elif rx[i].isalnum() or rx[i] in "-_/:=@,~%":
            out += rx[i]
            i += 1
        else:
            return None
    out = re.sub(r" {2,}", " ", out).strip()
    return (out if end else out + "*") if out else None


for entry in cfg.get("blocked_commands") or []:
    if not isinstance(entry, dict):
        continue
    if isinstance(entry.get("deny"), list):
        rules += [d[5:-1] if d.startswith("Bash(") and d.endswith(")") else d for d in entry["deny"] if isinstance(d, str)]
        continue
    g = to_glob(str(entry.get("pattern", "")))
    if g:
        rules.append(g)
    else:
        print("orchestrate: blocked_commands pattern is not a glob, left to the guard-commands hook "
              f"(or give it \"deny\": [globs]): {entry.get('pattern')}", file=sys.stderr)
seen = set()
for r in rules:
    if r not in seen:
        seen.add(r)
        print(f"Bash({r})")
PY
}

worktree() {
  local slug=${1:?usage: orchestrate.sh worktree <slug> <branch> [--link <path>]...}
  local branch=${2:?usage: orchestrate.sh worktree <slug> <branch> [--link <path>]...}
  shift 2
  local links=".env .claude/profile.env" root wt base p exclude
  while [ $# -gt 0 ]; do
    case "$1" in
      --link) links="$links ${2:?--link <path>}"; shift 2;;
      *) die "unknown argument: $1";;
    esac
  done
  root=$(main_root "$PWD")
  wt="$(dirname "$root")/.wt-$(basename "$root")-$slug"
  [ ! -e "$wt" ] || die "$wt exists: pick another slug, or remove it once merged (make worktrees)"
  base=${ORCH_BASE:-$(git -C "$root" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null || true)}
  if [ -z "$base" ]; then
    for p in main master; do git -C "$root" rev-parse -q --verify "refs/heads/$p" >/dev/null && { base=$p; break; }; done
  fi
  git -C "$root" worktree add -q -b "$branch" "$wt" "${base:-HEAD}"
  exclude="$(git -C "$wt" rev-parse --path-format=absolute --git-common-dir)/info/exclude"
  for p in $links; do
    if [ ! -e "$root/$p" ]; then
      case " .env .claude/profile.env " in *" $p "*) continue;; esac
      die "nothing to link at $root/$p"
    fi
    [ -e "$wt/$p" ] || [ -L "$wt/$p" ] && continue  # tracked: the worktree already has it
    mkdir -p "$(dirname "$wt/$p")"
    ln -s "$root/$p" "$wt/$p"
    # a `dir/` pattern does not ignore a symlink to a directory: git status is the judge, info/exclude the fix
    if [ -n "$(git -C "$wt" status --porcelain -- "$p")" ]; then
      mkdir -p "$(dirname "$exclude")"
      grep -qxF "/$p" "$exclude" 2>/dev/null || printf '/%s\n' "$p" >> "$exclude"
    fi
    echo "linked $p"
  done
  echo "worktree on $branch from ${base:-HEAD}; the child's hooks read harness.json and profile.env from $root"
  echo "$wt"
}

getm() { sed -n "s/^$2=//p" "$1" | tail -n 1; }  # getm <meta> <key>: the later value wins

running() {  # running <meta>: no end recorded and its process alive
  local pid
  ! grep -q '^rc=' "$1" || return 1
  pid=$(getm "$1" pid)
  [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null
}

lock() {  # lock <dir> <cwd> <name>: one child per checkout
  local m
  for m in "$1"/*.meta; do
    [ -f "$m" ] && [ "$(basename "$m" .meta)" != "$3" ] || continue
    grep -qxF "cwd=$2" "$m" || continue
    if running "$m"; then
      die "child $(basename "$m" .meta) is still running in $2 (pid $(getm "$m" pid)): one child per checkout; give this one a worktree"
    fi
  done
}

spawn() {  # spawn <dir> <name> <prompt file> [claude args]: the child in its own session (stop kills its group); pid → meta
  python3 -c 'import os, sys; os.setsid(); os.execvp(sys.argv[1], sys.argv[1:])' \
    bash "$HERE/orchestrate.sh" _run "$@" </dev/null >/dev/null 2>&1 &
  printf 'pid=%s\n' "$!" >> "$1/$2.meta"
}

run_child() {  # _run <dir> <name> <prompt file> [claude args]: runs detached; everything it needs is in the meta and .deny
  local dir=$1 name=$2 prompt=$3 meta rc=0 rules=() extra=() r cwd
  shift 3
  meta="$dir/$name.meta"; cwd=$(getm "$meta" cwd)
  while IFS= read -r r; do [ -n "$r" ] && rules+=("$r"); done < "$dir/$name.deny"
  [ -z "$(getm "$meta" model)" ] || extra+=(--model "$(getm "$meta" model)")
  [ -z "$(getm "$meta" budget)" ] || extra+=(--max-budget-usd "$(getm "$meta" budget)")
  # --disallowedTools is variadic: it goes last. Deny rules hold in bypassPermissions; the hooks still run in -p.
  (cd "$cwd" && HARNESS_PROFILE="$(getm "$meta" hooks_profile)" "$(getm "$meta" claude)" -p "$(cat "$prompt")" "$@" \
    --permission-mode bypassPermissions --output-format stream-json --verbose ${extra[@]+"${extra[@]}"} \
    --disallowedTools ${rules[@]+"${rules[@]}"}) >> "$dir/$name.jsonl" 2>> "$dir/$name.err" || rc=$?
  printf 'ended=%s\nbranch_end=%s\ndirty=%s\nrc=%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$(git -C "$cwd" branch --show-current)" \
    "$(git -C "$cwd" status --porcelain | wc -l | tr -d ' ')" "$rc" >> "$meta"
}

launch() {
  local usage="usage: orchestrate.sh launch <cwd> <brief.md> <name>"
  local cwd brief=${2:?$usage} name=${3:?$usage} dir dirty claude
  cwd=$(cd "${1:?$usage}" && pwd -P) || die "no such directory: $1"
  [ -f "$brief" ] || die "brief $brief does not exist"
  brief=$(cd "$(dirname "$brief")" && pwd -P)/$(basename "$brief")
  case "$name" in ''|*[!A-Za-z0-9._-]*) die "name: letters, digits, . _ - only";; esac
  git -C "$cwd" rev-parse --git-dir >/dev/null 2>&1 || die "$cwd is not a git checkout"
  claude=$(command -v "${ORCH_CLAUDE:-claude}") || die "${ORCH_CLAUDE:-claude} is not in the PATH"
  mkdir -p "$ORCH_DIR"; dir=$(cd "$ORCH_DIR" && pwd -P)
  [ ! -e "$dir/$name.jsonl" ] || die "$dir/$name.jsonl exists: pick another name"
  dirty=$(git -C "$cwd" status --porcelain | wc -l | tr -d ' ')
  [ "$dirty" = 0 ] || [ "${ORCH_ALLOW_DIRTY:-}" = 1 ] || \
    die "$cwd is dirty ($dirty files): a child starts from a clean tree (ORCH_ALLOW_DIRTY=1 if they are its to take)"
  lock "$dir" "$cwd" "$name"
  deny "$(main_root "$cwd")" > "$dir/$name.deny" 2> "$dir/$name.err"
  printf 'name=%s\ncwd=%s\nbrief=%s\nstarted=%s\nbranch_start=%s\nhooks_profile=%s\nmodel=%s\nbudget=%s\nclaude=%s\n' \
    "$name" "$cwd" "$brief" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$(git -C "$cwd" branch --show-current)" \
    "${ORCH_HOOKS_PROFILE:-supervised}" "${ORCH_MODEL:-}" "${ORCH_BUDGET_USD:-}" "$claude" > "$dir/$name.meta"
  : > "$dir/$name.jsonl"
  spawn "$dir" "$name" "$brief"
  echo "started child $name (pid $(getm "$dir/$name.meta" pid)) in $cwd"
  wait_children "$name"
}

resume() {
  local usage="usage: orchestrate.sh resume <name> <follow-up.md>"
  local name=${1:?$usage} brief=${2:?$usage} dir meta sid
  [ -f "$brief" ] || die "follow-up $brief does not exist"
  brief=$(cd "$(dirname "$brief")" && pwd -P)/$(basename "$brief")
  dir=$(cd "$ORCH_DIR" 2>/dev/null && pwd -P) || die "no $ORCH_DIR"
  meta="$dir/$name.meta"
  [ -f "$meta" ] || die "no child $name in $dir"
  ! running "$meta" || die "child $name is still running (pid $(getm "$meta" pid)): wait for it, or stop it first"
  sid=$(python3 "$HERE/orchestrate-progress.py" "$dir/$name.jsonl" --session) || sid=""
  [ -n "$sid" ] || die "child $name has no session id in $name.jsonl: launch a new one"
  lock "$dir" "$(getm "$meta" cwd)" "$name"
  grep -vE '^(ended|branch_end|dirty|rc|pid)=' "$meta" > "$meta.tmp" && mv "$meta.tmp" "$meta"
  printf 'resumed=%s\nsession=%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$sid" >> "$meta"
  spawn "$dir" "$name" "$brief" --resume "$sid"
  echo "resumed child $name (session $sid, pid $(getm "$meta" pid))"
  wait_children "$name"
}

stop_child() {
  local name=${1:?usage: orchestrate.sh stop <name>} meta pid i=0
  meta="$ORCH_DIR/$name.meta"
  [ -f "$meta" ] || die "no child $name in $ORCH_DIR"
  pid=$(getm "$meta" pid)
  if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
    kill -TERM -- "-$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null || true
    while kill -0 "$pid" 2>/dev/null && [ $i -lt 10 ]; do sleep 1; i=$((i + 1)); done
    ! kill -0 "$pid" 2>/dev/null || kill -KILL -- "-$pid" 2>/dev/null || kill -KILL "$pid" 2>/dev/null || true
  fi
  printf 'ended=%s\nrc=stopped\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$meta"
  echo "stopped child $name (pid ${pid:-?}); say why in the report"
}

silent_for() {  # seconds since <file> last grew (portable: no stat flags, which differ between BSD and GNU)
  python3 -c 'import os, sys, time; print(int(time.time() - os.path.getmtime(sys.argv[1])))' "$1" 2>/dev/null || echo 0
}

brief_of() {  # the lines of the summary a heartbeat needs, never the raw transcript
  progress "$1" 2>/dev/null | grep -E '^(child|last tool|last text|RESULT|running|ended|the launcher|denied|⚠️)' || true
}

wait_children() {
  local hb=${ORCH_HEARTBEAT_S:-900} stall=${ORCH_STALL_S:-1500} poll=${ORCH_POLL_S:-30} dir names="" n m t0 age
  if [ "$hb" -gt 900 ]; then
    echo "orchestrate: ORCH_HEARTBEAT_S=$hb capped at 900 (15 min): no wait outlasts it" >&2; hb=900
  fi
  [ "$poll" -le "$hb" ] || poll=$hb
  dir=$(cd "$ORCH_DIR" 2>/dev/null && pwd -P) || { echo "IDLE: no child in $ORCH_DIR"; return 0; }
  if [ $# -gt 0 ]; then
    names="$*"
  else
    for m in "$dir"/*.meta; do [ -f "$m" ] && running "$m" && names="$names $(basename "$m" .meta)"; done
  fi
  [ -n "$names" ] || { echo "IDLE: no child running"; return 0; }
  t0=$(date +%s)
  while :; do
    for n in $names; do
      m="$dir/$n.meta"
      [ -f "$m" ] || die "no child $n in $dir"
      if grep -q '^rc=' "$m"; then echo "FINISHED $n"; brief_of "$n"; return 0; fi
      if ! running "$m"; then echo "FINISHED $n (it died without recording an end: read $n.err)"; return 0; fi
      age=$(silent_for "$dir/$n.jsonl")
      if [ "$age" -ge "$stall" ]; then
        echo "STALLED $n ($age s without writing; ORCH_STALL_S=$stall): look at it, then resume or stop it and say why"
        brief_of "$n"; return 0
      fi
    done
    if [ $(( $(date +%s) - t0 )) -ge "$hb" ]; then
      echo "HEARTBEAT $(date +%H:%M): still running:$names; run wait again"
      for n in $names; do brief_of "$n"; done
      return 0
    fi
    sleep "$poll"
  done
}

progress() {
  local f=${1:?usage: orchestrate.sh progress <name|file.jsonl> [--final]}
  shift
  case "$f" in *.jsonl) ;; *) f="$ORCH_DIR/$f.jsonl";; esac
  python3 "$HERE/orchestrate-progress.py" "$f" "$@"
}

cmd=${1:-}
[ $# -gt 0 ] && shift
case "$cmd" in
  deny) deny "$(if [ $# -gt 0 ]; then (cd "$1" && pwd -P); else main_root "$PWD"; fi)";;
  worktree) worktree "$@";;
  launch) launch "$@";;
  wait) wait_children "$@";;
  resume) resume "$@";;
  stop) stop_child "$@";;
  _run) run_child "$@";;
  progress) progress "$@";;
  *) sed -n '2,25p' "$0" | sed 's/^# \{0,1\}//'; [ -z "$cmd" ] || exit 2;;
esac
