#!/usr/bin/env bash
# C-32: scripts/mutation.py tells a test that only confirms from one that checks. A fixture function, a weak test (happy path
# plus one side of the range) and a strong one: the weak one must leave a surviving mutant on the untested branch, the strong
# one none; --skip, --since and a failing baseline are honoured. No network, no model, only temp files.
# Usage: check.sh <harness root>     Exits 1 if any case is wrong. /bin/bash 3.2 safe.
set -u
R=$(cd "$1" && pwd); fail=0
ok() { printf 'ok     %s\n' "$1"; }
no() { printf 'WRONG  %s\n' "$1"; fail=1; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mkdir -p "$T/p"
cat > "$T/p/clamp.py" <<'P'
def clamp(x, lo, hi):
    if x < lo:
        return lo
    if x > hi:
        return hi
    return x
P
cat > "$T/p/weak.py" <<'P'
import sys; sys.path.insert(0, sys.argv[1] + "/p")
from clamp import clamp
assert clamp(5, 0, 10) == 5
assert clamp(-3, 0, 10) == 0
P
cat > "$T/p/strong.py" <<'P'
import sys; sys.path.insert(0, sys.argv[1] + "/p")
from clamp import clamp
assert clamp(5, 0, 10) == 5
assert clamp(-3, 0, 10) == 0
assert clamp(99, 0, 10) == 10
assert clamp(0, 0, 10) == 0 and clamp(10, 0, 10) == 10
P
M="python3 $R/scripts/mutation.py --root $T --file p/clamp.py --jobs 4"

out=$($M --cmd "python3 {root}/p/weak.py {root}"); echo "$out" | grep -q '^SURVIVED' && ok "a weak test leaves surviving mutants" || no "weak test killed everything"
echo "$out" | grep -E '^SURVIVED L(5|6) ' >/dev/null && ok "the survivors sit on the untested branch (lines 5-6)" || no "survivors not on the untested branch: $(echo "$out" | grep SURVIVED | head -3 | tr '\n' ' ')"
out=$($M --cmd "python3 {root}/p/strong.py {root}"); echo "$out" | grep -q 'survived=0' && ok "a strong test leaves no survivor" || no "strong test left survivors: $(echo "$out" | grep -E 'SURVIVED|DONE' | head -3 | tr '\n' ' ')"
echo "$out" | grep -q 'score=100.0%' && ok "score is reported (100.0%)" || no "score line missing"
echo "$out" | grep -q 'by kind' && ok "breakdown by kind is reported" || no "no breakdown"
[ "$(cd "$T" && git -C "$T" status >/dev/null 2>&1; echo $?)" != "0" ] && [ "$(cat "$T/p/clamp.py" | head -2 | tail -1)" = "    if x < lo:" ] && ok "the original file is never modified" || no "original modified"
out=$($M --cmd "python3 {root}/p/weak.py {root}" --skip ret,if,cmp,jump,not,bool,bconst,int,str); echo "$out" | grep -q 'mutants: 0' && ok "--skip with every kind leaves no mutant" || no "--skip ignored"
out=$($M --cmd "false"); echo "$out" | grep -q 'baseline rc=1' && ok "a failing baseline stops the run (no meaningless score)" || no "failing baseline not detected"
( cd "$T" && git init -q . && git config user.email t@t && git config user.name t && git add -A && git commit -qm base )
sed -i.bak 's/return hi/return hi + 0/' "$T/p/clamp.py" && rm -f "$T/p/clamp.py.bak"
out=$($M --cmd "python3 {root}/p/strong.py {root}" --since HEAD --list); n=$(echo "$out" | sed -n 's/^mutants: //p'); [ -n "$n" ] && [ "$n" -gt 0 ] && [ "$n" -lt 8 ] && ok "--since keeps only the mutants on changed lines ($n)" || no "--since did not narrow: $out"
exit $fail
