#!/usr/bin/env bash
# C-31: antigravity-permisos.py translates .claude/settings.json permissions into Antigravity's allow rules and merges them
# into the person's config without ever touching anything else. Only temp files: the real ~/.gemini is never read.
# Usage: check.sh <harness root>     Exits 1 if any case is wrong. /bin/bash 3.2 safe.
set -u
R=$(cd "$1" && pwd); fail=0
ok() { printf 'ok     %s\n' "$1"; }
no() { printf 'WRONG  %s\n' "$1"; fail=1; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mkdir -p "$T/.claude"
cat > "$T/.claude/settings.json" <<'J'
{"permissions":{"allow":["Bash(git status *)","Bash(make *)","Bash(python3 scripts/*)","Bash(just *)","WebSearch","Bash(ls)"]}}
J
S="python3 $R/scripts/antigravity-permisos.py --root $T"
CFG="$T/cfg.json"
printf '{"userSettings":{"permissionPreset":"AGENT_PERMISSION_PRESET_TURBO","globalPermissionGrants":{"allow":["command(just)","execute_url(localhost)"]}},"other":1}\n' > "$CFG"
before=$(cat "$CFG")

out=$($S --file "$CFG"); [ "$(cat "$CFG")" = "$before" ] && ok "dry run writes nothing" || no "dry run changed the file"
echo "$out" | grep -q 'command(git status)' && ok "Bash(git status *) → command(git status)" || no "git status not translated"
echo "$out" | grep -q 'command(regex:python3 scripts/.\*)' && ok "path prefix becomes the documented regex" || no "python3 scripts/* not a regex"
echo "$out" | grep -q 'command(ls)' && ok "a bare command stays as it is" || no "bare command"
echo "$out" | grep -q 'not translated: WebSearch' && ok "entries with no equivalent are listed, not invented" || no "WebSearch not reported"
echo "$out" | grep -q '+ command(just)' && no "an existing rule is proposed again" || ok "an existing rule is not proposed again"

$S --file "$CFG" --apply >/dev/null
python3 - "$CFG" <<'P' && ok "apply merges: keeps the preset, the other keys and the existing grants" || no "apply damaged the config"
import json, sys
d = json.load(open(sys.argv[1])); a = d["userSettings"]["globalPermissionGrants"]["allow"]
assert d["other"] == 1 and d["userSettings"]["permissionPreset"].endswith("TURBO")
assert a[:2] == ["command(just)", "execute_url(localhost)"] and "command(make)" in a and "command(git status)" in a
P
[ -f "$CFG.bak" ] && [ "$(cat "$CFG.bak")" = "$before" ] && ok "backup holds the previous content" || no "no backup"
n1=$(cat "$CFG"); $S --file "$CFG" --apply >/dev/null; [ "$(cat "$CFG")" = "$n1" ] && ok "second apply changes nothing" || no "not idempotent"

printf '{ not json' > "$T/bad.json"; $S --file "$T/bad.json" --apply | grep -q 'left untouched' && [ "$(cat "$T/bad.json")" = "{ not json" ] && ok "invalid JSON is left untouched" || no "invalid JSON touched"
$S --file "$T/new/dir/c.json" --target cli --apply >/dev/null && python3 -c "import json,sys;assert 'command(make)' in json.load(open(sys.argv[1]))['permissions']['allow']" "$T/new/dir/c.json" && ok "cli target creates permissions.allow" || no "cli target"
exit $fail
