#!/usr/bin/env python3
"""PreToolUse terminal hook (Bash; also VS Code, Copilot CLI and Cursor beforeShellExecution).
With PROFILE=supervised it blocks the irreversible or what a human decides; with autonomous it warns.

Base rules: push --force, push to protected branches (harness.json), gh pr merge, git branch -D,
git reset --hard, rm -rf outside temp dirs. `blocked_commands` in harness.json adds the project's own
(e.g. deploy, drop database). Ignores what sits inside heredocs and echo/printf.
In both profiles, a Claude Code Bash call that leaves work running past the command (a `&` job it does not wait
for or kill, nohup, disown, setsid) without run_in_background is refused: nothing would wake the session (C-17).
In both profiles (C-39), a kill nobody identified is refused: `pkill`, `killall`, `fuser -k`, `kill -1` / `kill 0`, and a
`kill` fed by pgrep/lsof/ps or xargs. `kill <PID>`, `kill %1` and `kill $!` pass.
Base rules see through git's global options (`git -c k=v push`), `refs/heads/<branch>`, `--mirror`, `gh -R … pr
merge` and the `gh api` merge endpoints.
A `git merge` or `git pull` that would land another branch ON a protected or stage branch is stopped too, reading the
branch the command runs on (C-22); merging main INTO your own branch passes.
Inside a tester/implementer role (agent_type or HARNESS_ROLE) it also stops shell writes into `code` or
`tests` paths (`>`, `>>`, `tee`, `sed -i`, `cp`, `mv`): the barrier (guard-tests) only sees Edit/Write, so a
heredoc into src/ would cross it unseen (measured in the lab, 2026-10-08). Write with Edit/Write instead.
Session snapshot and loud failure (C-35, 2026-12-21): the profile is the one read at SessionStart, and
`protected_branches` / `blocked_commands` emptied mid-session keep what SessionStart read (_config.load); a crash
warns «guard-commands crashed (…): this call was NOT checked» instead of passing in silence.
Quote-aware rules (C-35, 2026-12-21). The adversarial audit's probes (a project running 0.5.12, payloads fed to the
real hook) showed the regex rules both ways wrong: `grep 'git push --force' docs` was blocked, while a bare `git push`
on main, `python3 -c "…['git','push','--force']…"`, `$g push --force`, `git config alias.p push`, a GraphQL or curl
merge, `--no-verify`, `rm -rf src` and string `blocked_commands` all passed. So the rules now run on the words of each
simple command (`shell_commands`, the C-22 parser): a quoted argument is data, except inline code handed to a shell
or an interpreter (`sh -c`, `eval`, `python -c`, `node -e`, `perl -e`, `ruby -e`), which is read as code (its string
literals are scanned as commands, one by one and as a word list). The rules:
- In BOTH profiles: writing `.claude/profile.env`, `.claude/settings*.json`, the approvals ledger
  (`<git common dir>/harness/approvals.jsonl`) or a session snapshot (`<tmp>/harness-session-*.json`) through the
  shell (redirection, tee, cp/mv/install/ln/rsync, sed -i, perl -i, dd of=, rm/unlink/truncate/shred, an interpreter's
  inline code naming it), and `make profile` / `scripts/profile.sh`. Those files are what the guards stand on.
- By profile: force pushes; pushes to a protected branch, including a bare `git push [-u] [<remote> [HEAD]]` while the
  branch the command runs on is protected; `gh pr merge`, `gh api` merge endpoints and GraphQL `mergePullRequest` /
  `enablePullRequestAutoMerge`, curl/wget to `…/pulls/<n>/merge`; a git or gh alias that hides push, merge, pull,
  reset, branch or clean; `--no-verify` on commit/push/merge, and moving core.hooksPath (`git -c core.hooksPath=…` on
  a command that runs hooks, `git config core.hooksPath <v>`), which skips the pre-commit gate the same way; `git push
  --all|--branches|--mirror` while a protected branch exists locally (a push to it); `git branch -D`; `git reset --hard`; `rm -r` on `.`,
  `~`, `*`, the project root, `.git`, a path holding tracked files (`git ls-files`) or an absolute path outside temp
  dirs and repositories (an untracked path or a temp dir passes); `git clean -f`; `git stash drop|clear`;
  `git checkout [<ref>] -- <p>` / `git checkout .` / `git restore <p>` when `<p>` has uncommitted changes
  (`git diff HEAD`); for a tester/implementer, the forms across its barrier: `perl|ruby -i` on the file, inline code
  that writes it, `git apply` of a patch that touches it, `git checkout <ref> -- <p>` / `git restore --source`;
  each `blocked_commands` entry (a string is a regex with the reason «blocked by harness.json», an object
  `{pattern, reason}`), matched against each simple command.
"""
import fnmatch
import glob
import os
import re
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _config import database, is_code, is_test, load, relative, root, test_paths  # noqa: E402
from _harness import command, guarded, read, respond, role  # noqa: E402
from _profile import blocks, later_note, read_profile  # noqa: E402

HEREDOC = re.compile(r"<<-?\s*['\"]?(\w+)['\"]?[^\n]*\n.*?\n\1\s*$", re.S | re.M)
SEPARATORS = re.compile(r"\s*(?:&&|\|\||;|\||\n)\s*")
PROJECT_REASON = "blocked by harness.json"


def project_rules(cfg):
    """(compiled regex, reason) per `blocked_commands` entry. A string is a regex with the default reason, an object
    `{pattern, reason}` brings its own (C-35: string entries used to be dropped in silence). An entry that does not
    compile is skipped here; `make doctor` fails naming it."""
    out = []
    for r in cfg.get("blocked_commands") or []:
        if isinstance(r, str):
            pat, why = r, PROJECT_REASON
        elif isinstance(r, dict):
            pat, why = r.get("pattern"), r.get("reason") or PROJECT_REASON
        else:
            continue
        if not isinstance(pat, str) or not pat:
            continue
        try:
            out.append((re.compile(pat), str(why)))
        except re.error:
            continue
    return out


def segments(cmd):
    without_heredoc = HEREDOC.sub("", cmd)
    out = []
    for seg in SEPARATORS.split(without_heredoc):
        seg = seg.strip()
        if not seg or seg.startswith("#") or seg.startswith("echo ") or seg.startswith("printf "):
            continue
        out.append(seg)
    return out


WRITE_TARGETS = [
    re.compile(r"(?:^|[^<>])>{1,2}\s*([^\s;&|]+)"),
    re.compile(r"\btee\s+(?:-a\s+)?([^\s;&|]+)"),
    re.compile(r"\bsed\s+-i\S*\s+(?:-e\s+)?(?:'[^']*'|\"[^\"]*\"|\S+)\s+([^\s;&|]+)"),
    re.compile(r"\b(?:cp|mv)\s+(?:-\S+\s+)*\S+\s+([^\s;&|]+)"),
]


def role_write(cmd, cfg, cwd, who):
    """Reason if a tester/implementer writes into code/tests through the shell; '' otherwise."""
    if who not in ("tester", "implementer"):
        return ""
    import shlex
    for seg in segments(cmd):
        targets = []
        if re.search(r"\bsed\s+-i", seg):  # sed -i [suffix] [-e script]… FILE: the file is the last token
            try:
                targets.append(shlex.split(seg)[-1])
            except ValueError:
                targets.append(seg.split()[-1])
        for pat in WRITE_TARGETS:
            targets.extend(pat.findall(seg))
        for target in targets:
            if True:
                rel = relative(target, cwd)
                if rel and (is_test(rel, cfg) or is_code(rel, cfg)):
                    return (f"inside the {who} role, {rel} must be written with Edit/Write so the barrier "
                            "(guard-tests) sees it; shell writes bypass it.")
    return ""


BACKGROUND = re.compile(r"(?<![&><|])&(?![&>])")  # a job sent to the background, not &&, &>, 2>&1 or |&
DETACHERS = ("nohup", "disown", "setsid")


def skeleton(cmd):
    """The command with heredocs, quoted text and comments blanked out: what the shell will run, not what it says."""
    text, out, i, quote = HEREDOC.sub("", cmd), [], 0, ""
    while i < len(text):
        c = text[i]
        if quote:
            if c == "\\" and quote == '"':
                i += 1
            elif c == quote:
                quote = ""
                out.append("Q")
        elif c in "'\"":
            quote = c
        elif c == "\\":
            i += 1
        elif c == "#" and (not out or out[-1] in " \t\n;&|("):
            while i < len(text) and text[i] != "\n":
                i += 1
            continue
        else:
            out.append(c)
        i += 1
    return "".join(out)


def unwatched_wait(cmd, ev):
    """Reason if a Claude Code Bash call leaves work running past the command and nothing will wake the session when
    it ends: a job sent to the background with `&` that the same command does not `wait` for or `kill`, or a command
    run through nohup, disown or setsid. Born in odoo-harness (2026-11-01): suites launched with `&` in a foreground
    command, ~3 hours waiting for a wake-up that never came. Quoted text and comments do not count (a grep for
    «nohup» is not a wait). The tool's `run_in_background: true` notifies when the command exits. '' otherwise."""
    if ev.get("harness") != "claude" or ev.get("tool") != "Bash" or ev["input"].get("run_in_background") is True:
        return ""
    sk = skeleton(cmd)
    words = []  # the first word of each simple command, after VAR=value prefixes
    for seg in re.split(r"&&|\|\||[;|&()\n]", sk):
        toks = [t for t in seg.split() if not re.match(r"^[A-Za-z_]\w*=", t)]
        if toks:
            words.append((os.path.basename(toks[0]), toks[1:2]))
    detached = any(w in DETACHERS for w, _ in words)
    reaped = any(w == "wait" or (w == "kill" and nxt != ["-0"]) for w, nxt in words)
    if detached or (BACKGROUND.search(sk) and not reaped):
        return ("this leaves work running after the command returns, and nothing will wake you when it ends. "
                "Run it with the Bash tool's run_in_background: true (it notifies on exit), with a timeout above the "
                "work's length; a long wait gets a heartbeat (scripts/orchestrate.sh wait, at most 15 min).")
    return ""


KEYWORDS = {"if", "then", "else", "elif", "fi", "do", "done", "while", "until", "!", "{", "}", "time", "nohup", "exec",
            "command", "builtin", "nice", "sudo", "doas", "timeout", "xargs", "env", "stdbuf", "caffeinate"}
WRAP_VALUED = {"timeout": {"-s", "--signal", "-k", "--kill-after"}, "nice": {"-n", "--adjustment"},
               "sudo": {"-u", "-g", "-U", "-C", "-h", "-p", "-r", "-t"}, "env": {"-u", "-C", "-S"},
               "xargs": {"-n", "-L", "-I", "-P", "-d", "-E", "-s", "-a"}, "stdbuf": {"-i", "-o", "-e"}}
REDIRECT = re.compile(r"^\d*(?:[<>]{1,2}|&>{1,2}|>&|<&)(.*)$")
SHELLS = {"sh", "bash", "zsh", "dash", "ksh"}
VALUED = {"merge": {"-m", "-s", "-X", "-F", "--message", "--strategy", "--strategy-option", "--file", "--into-name",
                    "--cleanup"},
          "pull": {"-s", "-X", "-o", "--strategy", "--strategy-option", "--depth", "--deepen", "--shallow-since",
                   "--shallow-exclude", "--upload-pack", "--server-option", "-j", "--jobs"}}


def shell_commands(cmd):
    """The simple commands of <cmd> as word lists, quote-aware (C-22 review): a `;`, `|`, `&&` or newline inside a quoted
    `-m` message does not split the command, and heredoc bodies are dropped first (`-m "$(cat <<'EOF' …)"`, the house
    style). `(` and `)` come out as their own entries, so a subshell's `cd` can be undone."""
    text = HEREDOC.sub("", cmd)
    out, words, word, has, quote, i, n = [], [], [], False, "", 0, len(text)

    def end_word():
        nonlocal word, has
        if has:
            words.append("".join(word))
        word, has = [], False

    def end_cmd():
        nonlocal words
        end_word()
        if words:
            out.append(words)
        words = []

    while i < n:
        c = text[i]
        if quote == "'":
            quote = "" if c == "'" else quote
            if quote:
                word.append(c)
        elif quote == '"':
            if c == "\\" and i + 1 < n and text[i + 1] in '"\\$`':
                word.append(text[i + 1])
                i += 1
            elif c == '"':
                quote = ""
            else:
                word.append(c)
        elif c in "'\"":
            quote, has = c, True
        elif c == "\\":
            if i + 1 < n and text[i + 1] != "\n":
                word.append(text[i + 1])
                has = True
            i += 1
        elif c == "#" and not has:
            while i < n and text[i] != "\n":
                i += 1
            continue
        elif c in " \t":
            end_word()
        elif c == "&" and ((i + 1 < n and text[i + 1] == ">") or (word and word[-1] in "<>")):
            word.append(c)  # &> and 2>&1 are redirections, not a background job
            has = True
        elif c in ";&|\n`":
            end_cmd()
        elif c in "()":
            if c == "(" and word and word[-1] == "$":  # $( … ) opens a command of its own
                word.pop()
            end_cmd()
            out.append([c])
        else:
            word.append(c)
            has = True
        i += 1
    end_cmd()
    return out


def _strip(words):
    """(VAR=value assignments, the words left) once shell keywords, wrappers (timeout, nice, sudo, xargs, env…) and
    redirections are taken off."""
    env, i = {}, 0
    while i < len(words):
        w = words[i]
        if re.match(r"^[A-Za-z_]\w*=", w):
            k, _, v = w.partition("=")
            env[k] = v
            i += 1
            continue
        base = os.path.basename(w)
        if base not in KEYWORDS:
            break
        i += 1
        valued = WRAP_VALUED.get(base, set())
        while i < len(words) and words[i].startswith("-") and words[i] != "-":
            i += 2 if words[i] in valued else 1
        if base == "timeout" and i < len(words) and re.match(r"^\d", words[i]):
            i += 1
    clean, skip = [], False
    for w in words[i:]:
        if skip:
            skip = False
            continue
        m = REDIRECT.match(w)
        if m:
            skip = not m.group(1)
            continue
        clean.append(w)
    return env, clean


def _positional(words, valued):
    out, skip = [], False
    for w in words:
        if skip:
            skip = False
        elif w.startswith("-"):
            skip = w in valued
        else:
            out.append(w)
    return out


def _git(argv, cwd, env=None):
    """stdout of git in <cwd> (with the command's GIT_DIR/GIT_WORK_TREE), or None when it fails."""
    import subprocess
    try:
        p = subprocess.run(["git"] + argv, cwd=cwd, capture_output=True, text=True, timeout=5,
                           env=dict(os.environ, **env) if env else None)
    except Exception:
        return None
    return p.stdout.strip() if p.returncode == 0 else None


def _resolve(base, path):
    if base is None or not path or "$" in path or "`" in path:
        return None
    path = os.path.expanduser(path)
    return os.path.normpath(path if os.path.isabs(path) else os.path.join(base, path))


def merge_onto_protected(cmd, cfg, cwd):
    """Reason if a `git merge` or `git pull` in <cmd> would land another branch on a protected or stage branch (C-22); ''
    otherwise. A deny glob cannot see the branch, so the orchestrator stopped denying `git merge *` and this rule reads it:
    the branch of the directory the command runs in, following `cd`, `git -C` and a `checkout`/`switch` earlier in the
    same command. Bringing main INTO your own branch passes; syncing a protected branch with its own remote (bare `git
    pull`, `git pull origin main`, `git merge origin/main` while on main) passes; `git merge --abort` passes. A directory it
    cannot resolve (`git -C "$WT"`) is refused with the reason: one retry costs less than a merge onto main.
    The command is read quote-aware, past shell keywords and wrappers (`if`, `!`, `timeout`, `sudo`, `xargs`…), into
    `sh -c '…'` and `eval`, and a subshell's `cd` is undone at its `)` (C-22 review)."""
    names = [p for p in (cfg.get("protected_branches") or ["main"]) if isinstance(p, str) and p.strip()]
    flow = cfg.get("branch_flow")
    if isinstance(flow, dict):  # a branch_flow with a broken key still names its stages (_config drops it whole)
        names += [flow[s] for s in ("dev", "staging", "main") if isinstance(flow.get(s), str) and flow[s].strip()]
    names = [p.strip().lower() for p in names]  # `git checkout Main` lands on main on a case-insensitive disk

    def guarded(b):
        b = (b or "").lower()
        return bool(b) and any(b == p or b.startswith(p + "/") for p in names)

    state = {"here": cwd, "subshells": [], "pushd": [], "moved": {}}  # moved: checkout → branch this command put it on
    return _walk(shell_commands(cmd), state, guarded, 0)


def _key(where, extra, genv):
    """A checkout's identity: its top level (so `cd sub` or `-C sub` is the same checkout), else the path itself."""
    top = _git(extra + ["rev-parse", "--show-toplevel"], where, genv) if where else None
    return (top or where, tuple(extra), tuple(sorted(genv.items())))


def _walk(commands, state, guarded, depth):
    for words in commands:
        if words == ["("]:
            state["subshells"].append(state["here"])
            continue
        if words == [")"]:
            if state["subshells"]:
                state["here"] = state["subshells"].pop()
            continue
        env, words = _strip(words)
        if not words:
            continue
        base = os.path.basename(words[0])
        if base in ("cd", "pushd", "popd"):
            if base == "popd":
                state["here"] = state["pushd"].pop() if state["pushd"] else None
                continue
            args = [w for w in words[1:] if w == "-" or not w.startswith("-")]
            if base == "pushd":
                state["pushd"].append(state["here"])
            target = args[0] if args else "~"
            state["here"] = None if target == "-" else _resolve(state["here"], target)
            continue
        if base in SHELLS and depth < 3:
            for j, w in enumerate(words[1:-1], 1):
                if re.match(r"^-[A-Za-z]*c[A-Za-z]*$", w):
                    saved = state["here"]
                    reason = _walk(shell_commands(words[j + 1]), state, guarded, depth + 1)
                    state["here"] = saved
                    if reason:
                        return reason
                    break
            continue
        if base == "eval" and depth < 3:
            reason = _walk(shell_commands(" ".join(words[1:])), state, guarded, depth + 1)
            if reason:
                return reason
            continue
        if base != "git":
            continue
        reason = _git_call(words, env, state, guarded)
        if reason:
            return reason
    return ""


def _git_call(words, env, state, guarded):
    """Reason for one `git …` simple command, updating where this command's checkouts stand."""
    genv = {k: v for k, v in env.items() if k in ("GIT_DIR", "GIT_WORK_TREE")}
    where, extra, i = state["here"], [], 1
    while i < len(words) and words[i].startswith("-"):
        o = words[i]
        if o == "-C":
            where, i = (_resolve(where, words[i + 1]) if i + 1 < len(words) else None), i + 2
            continue
        if o in ("--git-dir", "--work-tree"):
            extra += words[i:i + 2]
            i += 2
            continue
        if o == "-c":
            i += 2
            continue
        if o.startswith(("--git-dir=", "--work-tree=")):
            extra.append(o)
        i += 1
    if i >= len(words):
        return ""
    sub, rest = words[i], words[i + 1:]

    def local(x):
        return _git(extra + ["show-ref", "--verify", "-q", "refs/heads/" + x], where, genv) is not None

    if sub == "worktree" and rest[:1] == ["add"]:
        new, pos, j, args = None, [], 0, rest[1:]
        while j < len(args):
            w = args[j]
            if w in ("-b", "-B") and j + 1 < len(args):
                new, j = args[j + 1], j + 2
                continue
            if w == "--reason":
                j += 2
                continue
            if w == "--detach":
                new = ""
            elif not w.startswith("-"):
                pos.append(w)
            j += 1
        path = _resolve(where, pos[0]) if pos else None
        if path:
            if new is None:
                new = pos[1] if len(pos) > 1 else os.path.basename(path)  # git's default: a branch named like the folder
            state["moved"][(path, (), ())] = new
        return ""
    key = _key(where, extra, genv)
    if sub in ("checkout", "switch"):
        if where is None and not genv or "--" in rest:
            return ""
        new = None
        for j, w in enumerate(rest):
            if w in ("-b", "-B", "-c", "-C", "--orphan", "--create", "--force-create") and j + 1 < len(rest):
                new = rest[j + 1]
                break
        if new is None:
            for j, w in enumerate(rest):
                if w in ("-t", "--track") and j + 1 < len(rest) and not rest[j + 1].startswith("-"):
                    x = rest[j + 1]
                    new = x.split("/", 1)[1] if "/" in x else x  # --track origin/staging → a local staging
                    break
        if new is None and "--detach" in rest:
            new = ""
        if new is None:
            pos = ["-"] if "-" in rest else _positional(rest, set())
            if pos:
                x = pos[0]
                if x == "-" or x.startswith("@{-"):  # back to the previous branch
                    new = _git(extra + ["rev-parse", "--abbrev-ref", "@{-1}" if x == "-" else x], where, genv)
                elif guarded(x) or local(x):
                    new = x
        if new is not None:
            state["moved"][key] = new
        return ""
    if sub not in ("merge", "pull"):
        return ""
    if sub == "merge" and any(w in ("--abort", "--quit") for w in rest):
        return ""
    sources = _positional(rest, VALUED[sub])
    if sub == "pull":
        sources = sources[1:]  # the first positional is the remote
    if key in state["moved"]:
        branch = state["moved"][key]
    else:
        branch = _git(extra + ["branch", "--show-current"], where, genv) if where or genv else None
    if branch is None:
        if not sources:
            return ""  # a sync with whatever branch's own upstream
        return (f"cannot tell which branch this `git {sub}` lands on ({' '.join(words)[:80]}): run it from inside the "
                "checkout, without a variable path, so the guard can read the branch.")
    if not guarded(branch):
        return ""
    own = {branch, "refs/heads/" + branch, branch + ":" + branch, "@{u}", "@{upstream}"}
    if sub == "merge" and any("/" in s for s in sources):  # origin/main while on main: a remote's copy of itself
        remotes = set((_git(extra + ["remote"], where, genv) or "").split())
        own |= {s for s in sources if "/" in s and s.split("/", 1)[0] in remotes and s.split("/", 1)[1] == branch}
    if sub == "merge" and "--continue" in rest:
        sources = sources or ["--continue"]
    if any(s not in own for s in sources):
        return (f"merging onto {branch} (a protected or stage branch) lands work on it without a PR. Bring {branch} "
                f"into your own branch instead (`git merge {branch}` from it), push that branch and let a person "
                "merge the PR.")
    return ""


# ---------- quote-aware rules (C-35) ----------
FORCE = "never force-push shared branches. If the branch is wrong, open another one."
PROTECTED = "no direct pushes to protected branches. Push your <type>/<slug> branch and open a PR."
MERGE = "merging is a human decision, never the agent's."
ALIAS = ("an alias for push, merge, pull, reset, branch or clean hides the command from this guard; run the command "
         "itself, so the guard can read it.")
NO_VERIFY = "--no-verify skips the git hooks (the pre-commit gate, provenance trailers); fix what they report instead."
HOOKS_PATH = ("moving core.hooksPath (`git -c core.hooksPath=…`, `git config core.hooksPath …`) skips the git hooks "
              "`make install-hooks` put in place (the pre-commit plan gate, provenance trailers), like --no-verify; fix "
              "what they report instead.")
HOOK_RUNNERS = {"commit", "push", "merge", "am", "rebase", "cherry-pick", "revert", "pull"}
CONFIG_VALUED = {"-f", "--file", "--blob", "--type", "--default", "--comment", "--value"}
CONFIG_WRITES = {"--unset", "--unset-all", "--replace-all", "--add"}


def _env_hooks_path(env):
    """The command's own env sets core.hooksPath (GIT_CONFIG_KEY_<n> or GIT_CONFIG_PARAMETERS): the same as `-c`."""
    for k, v in (env or {}).items():
        if k.startswith("GIT_CONFIG_KEY_") and (v or "").strip().lower() == "core.hookspath":
            return True
        if k == "GIT_CONFIG_PARAMETERS" and "core.hookspath" in (v or "").lower():
            return True
    return False


def _config_sets_hooks_path(rest):
    """`git config [scope] core.hooksPath <value>`, `--unset`/`--add`/`--replace-all` on it, or git 2.46's
    `git config set|unset core.hooksPath`: a write. Reading it (`git config core.hooksPath`, `--get`) passes. C-35,
    2026-12-21: the pre-commit gate lives under `git rev-parse --git-path hooks`, which follows core.hooksPath, so
    pointing it elsewhere switches the gate off as surely as --no-verify. Not seen: `git config --edit` and a direct
    edit of .git/config (the CI gate, harness-gates.py, is the net there)."""
    pos = _positional(rest, CONFIG_VALUED)
    keys = [j for j, w in enumerate(pos) if w.lower() == "core.hookspath"]
    if not keys:
        return False
    if any(w in CONFIG_WRITES for w in rest) or any(w in ("set", "unset") for w in pos[:keys[0]]):
        return True
    return len(pos) > keys[0] + 1  # a value after the key


MERGE_URL = re.compile(r"/pulls/\S*/merge\b|/merges\b")
GRAPHQL_MERGE = re.compile(r"\b(?:mergePullRequest|enablePullRequestAutoMerge)\b")
ALIAS_DANGER = {"push", "merge", "pull", "reset", "branch", "clean"}
PUSH_VALUED = {"-o", "--push-option", "--repo", "--receive-pack", "--exec"}
MAKE_VALUED = {"-C", "-f", "-I", "-o", "-W", "--directory", "--file", "--include-dir", "--old-file", "--what-if"}
OUT_REDIRECT = re.compile(r"^(?:\d*|&)(?:>>?|>\|)(.*)$")
LITERAL = re.compile(r"'((?:[^'\\\n]|\\.)*)'|\"((?:[^\"\\\n]|\\.)*)\"|`([^`]*)`")
SENSITIVE_CODE = re.compile(r"profile\.env|\.claude\W{1,8}settings[\w.-]*\.json|approvals\.jsonl|harness-session-")
WRITE_CODE = re.compile(r"write|unlink|remove|rename|rmtree|truncate|replace|copy|move|symlink|rmSync|"
                        r"\bopen\s*\([^)]*,\s*['\"][^'\"]*[wax+]|>")
WRITERS = {"tee", "cp", "mv", "install", "ln", "rsync", "ditto", "sed", "dd", "truncate", "unlink", "shred", "rm"}


def _protected_names(cfg):
    names = [p for p in (cfg.get("protected_branches") or ["main"]) if isinstance(p, str) and p.strip()]
    flow = cfg.get("branch_flow")
    if isinstance(flow, dict):
        names += [flow[s] for s in ("dev", "staging", "main") if isinstance(flow.get(s), str) and flow[s].strip()]
    return [p.strip() for p in names]


def _temp_roots():
    roots = set()
    for d in ("/tmp", "/private/tmp", "/var/folders", "/private/var/folders", tempfile.gettempdir(),
              os.environ.get("TMPDIR") or ""):
        if d:
            roots.add(os.path.realpath(d).rstrip("/"))
    return roots


def _in_temp(path):
    return any(path.startswith(r + "/") for r in _temp_roots() if r)


def _sensitive_files(here):
    """The absolute paths of the files the guards stand on, for the project holding <here>."""
    if not here:
        return []
    top = root(here)
    out = [os.path.join(top, ".claude", n) for n in ("profile.env", "settings.json", "settings.local.json")]
    common = _git(["rev-parse", "--path-format=absolute", "--git-common-dir"], here)
    if common:
        out.append(os.path.join(common, "harness", "approvals.jsonl"))
    return [os.path.realpath(p) for p in out]


def _sensitive(target, here, delete=False):
    """What <target> is when it is one of the files the guards stand on ('' otherwise). With <delete>, a directory that
    holds one counts too (rm -rf .claude, mv .git/harness elsewhere)."""
    if not target:
        return ""
    resolved = _resolve(here, target) if here else None
    for c in [target] + ([resolved] if resolved else []):
        c = c.replace("\\", "/").rstrip("/")
        base, parent = os.path.basename(c), os.path.basename(os.path.dirname(c))
        if fnmatch.fnmatch(base, "harness-session-*"):
            return f"the session snapshot ({base})"
        if base == "approvals.jsonl":
            return "the approvals ledger (approvals.jsonl)"
        if parent == ".claude" and (base == "profile.env" or fnmatch.fnmatch(base, "settings*.json")):
            return f".claude/{base}"
    if delete and resolved and os.path.isdir(resolved):
        real = os.path.realpath(resolved)
        for p in _sensitive_files(here):
            if p.startswith(real.rstrip("/") + "/") and os.path.exists(p):
                return f"{os.path.basename(p)} (inside {target})"
    return ""


def _hard_reason(what):
    return (f"{what} is the person's to change, never the agent's: the profile, the hook settings, the approvals ledger "
            "and the session snapshot are what the guards stand on (C-35). Ask the person to change it by hand, "
            "outside the agent. Reading it is fine.")


def _crosses(rel, cfg, who):
    """Is <rel> on the other side of <who>'s barrier: a test for the implementer, code for the tester? A folder that
    holds such paths counts too (`git checkout <ref> -- .`)."""
    if rel is None or who not in ("tester", "implementer"):
        return False
    pats = test_paths(cfg) if who == "implementer" else cfg.get("code")
    rel = rel.rstrip("/")
    if rel in ("", "."):
        return bool(pats)
    if (is_test(rel, cfg) if who == "implementer" else is_code(rel, cfg)):
        return True
    return any((p or "").strip("/").startswith(rel + "/") for p in pats or [])


def _role_reason(who, rel):
    return (f"inside the {who} role, {rel} must be written with Edit/Write so the barrier (guard-tests) sees it; shell "
            "writes bypass it.")


def _redirect_targets(words):
    out, j = [], 0
    while j < len(words):
        m = OUT_REDIRECT.match(words[j])
        if m:
            t = m.group(1)
            if not t:
                t = words[j + 1] if j + 1 < len(words) else ""
                j += 1
            if t and not t.startswith("&") and not t.startswith("/dev/"):
                out.append(t)
        j += 1
    return out


def _write_targets(base, words):
    """(written, deleted) paths of a writer command (tee, cp, mv, sed -i, dd, rm…)."""
    args = words[1:]
    pos, opts, end = [], [], False
    for w in args:
        if not end and w == "--":
            end = True
        elif not end and w.startswith("-") and w != "-":
            opts.append(w)
        else:
            pos.append(w)
    if base == "tee":
        return pos, []
    if base in ("rm", "unlink", "shred", "truncate"):
        return [], pos
    if base == "dd":
        return [w[3:] for w in args if w.startswith("of=")], []
    if base == "sed":
        if any(o.startswith("--in-place") or re.match(r"^-[A-Za-z]*i", o) for o in opts):
            return pos, []
        return [], []
    # cp, mv, install, ln, rsync, ditto: the last positional, or -t DIR / --target-directory=DIR
    tdir = None
    for j, w in enumerate(args):
        if w in ("-t", "--target-directory") and j + 1 < len(args):
            tdir = args[j + 1]
        elif w.startswith("--target-directory="):
            tdir = w.split("=", 1)[1]
    if tdir is not None:
        sources = [p for p in pos if p != tdir]
        written = [tdir.rstrip("/") + "/" + os.path.basename(s.rstrip("/")) for s in sources]
    elif len(pos) >= 2:
        sources, dest = pos[:-1], pos[-1]
        written = [dest]
        if dest.endswith("/") or os.path.basename(dest) in (".claude", "harness"):
            written += [dest.rstrip("/") + "/" + os.path.basename(s.rstrip("/")) for s in sources]
    else:
        sources, written = [], []
    return written, (sources if base == "mv" else [])


def _interp(words):
    """(inline codes, in-place files) of python -c, node/bun -e|--eval|-p, deno eval, php -r, perl/ruby -e and -i."""
    base, args = os.path.basename(words[0]), words[1:]
    codes = []
    if re.match(r"^(?:python|pypy)[\d.]*$", base):
        for j, w in enumerate(args):
            if re.match(r"^-[A-Za-z]*c$", w) and j + 1 < len(args):
                return [args[j + 1]], []
            if not w.startswith("-"):
                break  # a script: what follows is its argv
        return [], []
    if base in ("node", "nodejs", "bun"):
        for j, w in enumerate(args):
            if w in ("-e", "--eval", "-p", "--print") and j + 1 < len(args):
                return [args[j + 1]], []
            if w.startswith(("--eval=", "--print=")):
                return [w.split("=", 1)[1]], []
            if not w.startswith("-"):
                break
        return [], []
    if base == "deno":
        return ([args[1]] if args[:1] == ["eval"] and len(args) > 1 else []), []
    if base == "php":
        for j, w in enumerate(args):
            if w == "-r" and j + 1 < len(args):
                return [args[j + 1]], []
        return [], []
    if base not in ("perl", "ruby"):
        return [], []
    files, inplace, j = [], False, 0
    while j < len(args):
        w = args[j]
        if w == "--":
            files += args[j + 1:]
            break
        if w.startswith("-") and len(w) > 1:
            if w[1] in "MIm":
                j += 1 if len(w) > 2 else 2
                continue
            if re.match(r"^-[A-Za-z]*i", w):
                inplace = True
            if re.match(r"^-[A-Za-z]*[eE]$", w) and j + 1 < len(args):
                codes.append(args[j + 1])
                j += 2
                continue
            j += 1
            continue
        files.append(w)
        j += 1
    return codes, (files if inplace else [])


def _alias_hides(value):
    """Does a git alias value run push, merge, pull, reset, branch or clean (`push`, `!git push --force`)?"""
    v = (value or "").strip()
    if v.startswith("!"):
        for words in shell_commands(v[1:]):
            _, words = _strip(words)
            if words and os.path.basename(words[0]) == "git":
                sub = [w for w in words[1:] if not w.startswith("-")]
                if sub and sub[0] in ALIAS_DANGER:
                    return True
        return False
    first = v.split()[0] if v.split() else ""
    return first in ALIAS_DANGER


def _rm_path(path, target, here):
    """Why `rm -r` on <path> is destructive; '' when it is an untracked path or a temp dir."""
    rp = os.path.realpath(path)
    if rp == "/":
        return "it is the filesystem root"
    home = os.path.realpath(os.path.expanduser("~"))
    if rp == home or home.startswith(rp.rstrip("/") + "/"):
        return "it is your home directory"
    cur = _git(["rev-parse", "--show-toplevel"], here) if here else None
    if cur:
        cur = os.path.realpath(cur)
        if cur == rp or cur.startswith(rp.rstrip("/") + "/"):
            return "it is the project root"
    holder = os.path.dirname(rp)
    while holder and not os.path.isdir(holder):
        parent = os.path.dirname(holder)
        holder = "" if parent == holder else parent
    top = _git(["rev-parse", "--show-toplevel"], holder) if holder else None
    if top:
        top = os.path.realpath(top)
        rel = os.path.relpath(rp, top)
        if not rel.startswith(".."):
            if rel == ".":
                return "it is the project root"
            if rel == ".git" or rel.startswith(".git/"):
                return "it is git's own history (.git)"
            tracked = _git(["ls-files", "--", rel], top)
            if tracked:
                lines = tracked.splitlines()
                return f"it holds {len(lines)} tracked file(s) ({lines[0]}{', …' if len(lines) > 1 else ''})"
            return ""
    if _in_temp(rp):
        return ""
    if os.path.isabs(os.path.expanduser(target)):
        return "it is outside temp directories and outside any repository"
    return ""


def _rm_rule(words, here):
    opts, args, end = [], [], False
    for w in words[1:]:
        if not end and w == "--":
            end = True
        elif not end and w.startswith("-") and w != "-":
            opts.append(w)
        else:
            args.append(w)
    if not any(o in ("--recursive",) or (not o.startswith("--") and re.search(r"[rR]", o)) for o in opts):
        return ""
    for t in args:
        bare = t.rstrip("/")
        if t in ("*", ".*", "./*", "/*", "~/*") or bare in ("", ".", "..", "~", "$HOME", "${HOME}", "$PWD", "${PWD}"):
            why = "it wipes a whole directory (the project, your home or the root)"
        elif "$" in t or "`" in t:
            continue
        else:
            p = _resolve(here, t)
            if p is None:
                continue
            why = ""
            if any(ch in t for ch in "*?["):
                for m in glob.glob(p):
                    why = _rm_path(m, t, here)
                    if why:
                        break
            else:
                why = _rm_path(p, t, here)
        if why:
            return (f"`rm -r {t}`: {why}. Delete the specific untracked files, or let the person do it; "
                    "a temp directory or an untracked path (node_modules) passes.")
    return ""


def _dirty(paths, where, extra, genv):
    if not paths or (where is None and not genv):
        return ""
    out = _git(extra + ["diff", "--name-only", "HEAD", "--"] + paths, where, genv)
    if out is None:
        out = _git(extra + ["diff", "--name-only", "--"] + paths, where, genv)
    return out or ""


def _patch_paths(patch, here):
    """Paths a patch file touches; None when it cannot be read."""
    p = _resolve(here, patch)
    if not p:
        return None
    try:
        with open(p, encoding="utf-8", errors="replace") as f:
            text = f.read()
    except OSError:
        return None
    out = set()
    for m in re.finditer(r"^(?:\+\+\+|---) (?:[ab]/)?(\S+)|^diff --git a/(\S+) b/(\S+)", text, re.M):
        out.update(x for x in m.groups() if x and x != "/dev/null")
    return sorted(out)


def _git_rules(words, env, state, ctx, add):
    cfg, who = ctx["cfg"], ctx["who"]
    genv = {k: v for k, v in env.items() if k in ("GIT_DIR", "GIT_WORK_TREE")}
    where, extra, configs, i = state["here"], [], [], 1
    while i < len(words) and words[i].startswith("-"):
        o = words[i]
        if o == "-C":
            where, i = (_resolve(where, words[i + 1]) if i + 1 < len(words) else None), i + 2
            continue
        if o in ("--git-dir", "--work-tree"):
            extra += words[i:i + 2]
            i += 2
            continue
        if o == "-c":
            configs.append(words[i + 1] if i + 1 < len(words) else "")
            i += 2
            continue
        if o.startswith(("--git-dir=", "--work-tree=")):
            extra.append(o)
        i += 1
    for c in configs:
        k, _, v = c.partition("=")
        if k.lower().startswith("alias.") and _alias_hides(v):
            add(False, ALIAS)
    if i >= len(words):
        return
    sub, rest = words[i], words[i + 1:]
    if sub in HOOK_RUNNERS and (any(c.partition("=")[0].strip().lower() == "core.hookspath" for c in configs)
                                or _env_hooks_path(env)):
        add(False, HOOKS_PATH)

    if sub == "push":
        pos = _positional(rest, PUSH_VALUED)
        if any(w == "--mirror" or w.startswith("--force") or re.match(r"^-[a-zA-Z]*f[a-zA-Z]*$", w) for w in rest) \
                or any(p.startswith("+") for p in pos[1:]):
            add(False, FORCE)
        if "--no-verify" in rest:
            add(False, NO_VERIFY)
        if any(w in ("--all", "--branches", "--mirror") for w in rest):
            local_branches = _git(extra + ["for-each-ref", "--format=%(refname:short)", "refs/heads/"], where, genv) \
                if where or genv else None
            hit = None if local_branches is None else next(
                (b for b in local_branches.split() if any(b == n or b.startswith(n + "/") for n in ctx["protected"])), "")
            if hit is None:
                add(False, "cannot read this checkout's local branches, so `git push --all|--branches|--mirror` may push a "
                           "protected one. " + PROTECTED)
            elif hit:
                add(False, f"`git push --all|--branches|--mirror` pushes every local branch, {hit} (protected) included. "
                           + PROTECTED)
        for p in pos:
            spec = p.lstrip("+")
            dst = spec.split(":", 1)[1] if ":" in spec else spec
            dst = dst[len("refs/heads/"):] if dst.startswith("refs/heads/") else dst
            if dst and any(dst == n or dst.startswith(n + "/") for n in ctx["protected"]):
                add(False, PROTECTED)
                break
        refspecs = pos[1:]
        if all(r in ("HEAD", "@") for r in refspecs) and not ("--tags" in rest and not refspecs):
            key = _key(where, extra, genv)
            if key in state["moved"]:
                branch = state["moved"][key]
            else:
                branch = _git(extra + ["branch", "--show-current"], where, genv) if where or genv else None
            if branch and any(branch == n or branch.startswith(n + "/") for n in ctx["protected"]):
                add(False, f"a bare `git push` from {branch} (a protected branch) pushes it straight to the remote. "
                           "Push your <type>/<slug> branch and open a PR.")
    elif sub in ("commit", "merge"):
        if "--no-verify" in rest or (sub == "commit" and "-n" in rest):
            add(False, NO_VERIFY)
    elif sub == "config":
        for j, w in enumerate(rest):
            if w.lower().startswith("alias.") and j + 1 < len(rest) and _alias_hides(rest[j + 1]):
                add(False, ALIAS)
                break
        if _config_sets_hooks_path(rest):
            add(False, HOOKS_PATH)
    elif sub == "branch":
        if any(w == "-D" or re.match(r"^-[a-zA-Z]*D[a-zA-Z]*$", w) for w in rest) or \
                (any(w in ("-d", "--delete") for w in rest) and any(w in ("-f", "--force") for w in rest)):
            add(False, "force-deleting branches is irreversible.")
    elif sub == "reset":
        if "--hard" in rest:
            add(False, "discards work with no way back; stash or branch first.")
    elif sub == "clean":
        force = any(w == "--force" or re.match(r"^-[a-zA-Z]*f[a-zA-Z]*$", w) for w in rest)
        dry = any(w == "--dry-run" or re.match(r"^-[a-zA-Z]*n[a-zA-Z]*$", w) for w in rest)
        if force and not dry:
            add(False, "`git clean -f` deletes untracked files for good (git never had them); `git clean -n` first, "
                       "then remove what is yours by name.")
    elif sub == "stash":
        if rest[:1] in (["drop"], ["clear"]):
            add(False, f"`git stash {rest[0]}` throws stashed work away for good; leave the stash, or ask the person.")
    elif sub in ("checkout", "restore"):
        ref, paths, worktree = None, [], True
        if sub == "checkout":
            if "--" in rest:
                k = rest.index("--")
                before = _positional(rest[:k], {"-b", "-B", "--orphan", "--conflict"})
                ref, paths = (before[0] if before else None), rest[k + 1:]
            elif not any(w in ("-b", "-B", "-c", "-C", "--orphan") for w in rest):
                pos = _positional(rest, set())
                if pos:
                    if pos[0] != "." and _git(extra + ["rev-parse", "--verify", "-q", pos[0] + "^{commit}"],
                                              where, genv) is not None:
                        ref, paths = pos[0], pos[1:]
                    else:
                        paths = pos
        else:
            staged, wt, j = False, False, 0
            while j < len(rest):
                w = rest[j]
                if w in ("-s", "--source", "--pathspec-from-file"):
                    if w != "--pathspec-from-file":
                        ref = rest[j + 1] if j + 1 < len(rest) else ""
                    j += 2
                    continue
                if w.startswith("--source="):
                    ref = w.split("=", 1)[1]
                elif w in ("-S", "--staged"):
                    staged = True
                elif w in ("-W", "--worktree"):
                    wt = True
                elif w.startswith("-"):
                    pass
                else:
                    paths.append(w)
                j += 1
            worktree = wt or not staged
        if worktree and paths:
            dirty = _dirty(paths, where, extra, genv)
            if dirty:
                first = dirty.splitlines()[0]
                add(False, f"`git {sub} {' '.join(rest)[:60]}` discards uncommitted changes ({first}"
                           f"{', …' if len(dirty.splitlines()) > 1 else ''}) with no way back; commit or stash first.")
        if ref and who in ("tester", "implementer"):
            for p in paths:
                rel = relative(p, where) if where else None
                if _crosses(rel, cfg, who):
                    add(False, _role_reason(who, rel or p))
                    break
    elif sub in ("apply", "am") and who in ("tester", "implementer"):
        if not any(w in ("--check", "--stat", "--numstat", "--summary") for w in rest) or "--apply" in rest:
            patches = _positional(rest, {"-p", "-C", "--directory", "--exclude", "--include"})
            touched = [_patch_paths(p, where) for p in patches] if patches else [None]
            for t in touched:
                if t is None:
                    add(False, f"inside the {who} role, `git {sub}` of a patch the guard cannot read could write "
                               "across the barrier (guard-tests); write the files with Edit/Write.")
                    break
                hit = next((x for x in t if _crosses(x, cfg, who)), None)
                if hit:
                    add(False, _role_reason(who, hit))
                    break
    if sub in ("checkout", "switch", "worktree"):
        _git_call(words, env, state, ctx["guarded"])  # only to follow where this command's checkouts stand


def _check_writes(written, deleted, here, ctx, add, strict):
    """AC9 (both profiles) on what a command writes or deletes, then the role barrier: <strict> = the original forms
    (code or tests, for both roles), else only what crosses the role's barrier."""
    for t in written + deleted:
        what = _sensitive(t, here, delete=t in deleted)
        if what:
            add(True, _hard_reason(what))
            break
    who = ctx["who"]
    if who not in ("tester", "implementer") or not here:
        return
    for t in written:
        rel = relative(t, here)
        if rel and ((is_test(rel, ctx["cfg"]) or is_code(rel, ctx["cfg"])) if strict else _crosses(rel, ctx["cfg"], who)):
            add(False, _role_reason(who, rel))
            return


# ---------- processes the agent did not identify (C-39) ----------
LISTERS = {"pgrep", "pidof", "lsof", "ps", "fuser"}
LISTER_WORD = re.compile(r"\b(?:pgrep|pidof|lsof|ps|fuser)\b")
KILL = ("it can signal processes nobody looked at (yours, the editor, the browser). List them (`pgrep -fl <pattern>`), "
        "read the list, and `kill <PID>` with the number; stop what you launched with its job (`kill %1`) or TaskStop.")
# inline code that can run a command: without one of these, a literal is text it prints or compares
RUNS_CODE = re.compile(r"subprocess|child_process|%x|\b(?:system|popen|exec\w*|spawn\w*|posix_spawn\w*|Popen|shell_exec|"
                       r"passthru|proc_open|qx|getoutput|getstatusoutput)\b\s*[({\[\s'\"]")


def _runs(base, code):
    return bool(RUNS_CODE.search(code)) or (base in ("perl", "ruby", "php") and "`" in code)


def _kill_rule(raw, words, ctx, add, text):
    """A net over the usual spellings. It cannot tell whether a literal PID is the right one, nor see inside a script."""
    base, args = os.path.basename(words[0]), words[1:]
    if base in LISTERS:
        ctx["listed"] = True
    if base == "find" and any(w in ("-exec", "-execdir", "-ok") and os.path.basename(nxt) in ("pkill", "killall", "kill")
                              for w, nxt in zip(args, args[1:])):
        add(True, KILL)
    if base in ("pkill", "killall"):
        if not {"-l", "--list", "--help", "--version", "-V"} & set(args):
            add(True, KILL)
        return
    if base == "fuser":
        if any(a == "--kill" or re.match(r"^-[a-z]*k", a) for a in args):
            add(True, KILL)
        return
    if base != "kill" or args[:1] in (["-l"], ["-L"], ["--help"]):
        return
    signal = None
    if args[:1] in (["-s"], ["-n"]):
        signal, args = "".join(args[1:2]), args[2:]
    elif args and args[0].startswith("-") and args[0] != "--":
        signal, args = args[0][1:], args[1:]
    if signal == "0":  # a check, nothing is signalled
        return
    if args[:1] == ["--"]:
        args = args[1:]
    args = [a for a in args if a]  # an unquoted $( … ) leaves an empty word behind
    fed = any(os.path.basename(w) == "xargs" for w in raw[:len(raw) - len(words)])
    if fed or "-1" in args or "0" in args or (signal == "1" and not args) or any(LISTER_WORD.search(a) for a in args):
        add(True, KILL)
    elif not args or any(("$" in a or "`" in a) and a not in ("$!", "$$") for a in args):
        ctx["kills"].append(text)  # its targets are computed: blocked if the line also lists processes


def _scan(commands, state, ctx, depth):
    for raw in commands:
        if raw == ["("]:
            state["subshells"].append(state["here"])
            continue
        if raw == [")"]:
            if state["subshells"]:
                state["here"] = state["subshells"].pop()
            continue
        text = " ".join(raw)

        def add(hard, reason, text=text):
            ctx["out"].append((hard, text, reason))

        here = state["here"]
        _check_writes(_redirect_targets(raw), [], here, ctx, add, True)
        env, words = _strip(raw)
        if not words:
            continue
        base = os.path.basename(words[0])
        if base not in ("echo", "printf"):
            for rx, why in ctx["projects"]:
                if rx.search(text):
                    add(False, why)
                    break
        if base in ("cd", "pushd", "popd"):
            if base == "popd":
                state["here"] = state["pushd"].pop() if state["pushd"] else None
                continue
            args = [w for w in words[1:] if w == "-" or not w.startswith("-")]
            if base == "pushd":
                state["pushd"].append(state["here"])
            target = args[0] if args else "~"
            state["here"] = None if target == "-" else _resolve(state["here"], target)
            continue
        script = words[1] if base in SHELLS and len(words) > 1 else words[0]
        if os.path.basename(script) == "profile.sh":
            nxt = words[words.index(script) + 1:words.index(script) + 2]
            if nxt != ["check"]:
                add(True, _hard_reason("scripts/profile.sh (it rewrites .claude/profile.env)"))
        if base in ("make", "gmake") and "profile" in _positional(words[1:], MAKE_VALUED):
            add(True, _hard_reason("`make profile` (it rewrites .claude/profile.env)"))
        if base in SHELLS:
            if depth < 3:
                for j, w in enumerate(words[1:-1], 1):
                    if re.match(r"^-[A-Za-z]*c[A-Za-z]*$", w):
                        saved = state["here"]
                        _scan(shell_commands(words[j + 1]), state, ctx, depth + 1)
                        state["here"] = saved
                        break
            continue
        if base == "eval":
            if depth < 3:
                _scan(shell_commands(" ".join(words[1:])), state, ctx, depth + 1)
            continue
        if "$" in words[0] or "`" in words[0]:  # `$g push --force`: a command word it cannot resolve is read as git
            words, base = ["git"] + words[1:], "git"
        if not ctx["said"]:
            _kill_rule(raw, words, ctx, add, text)
        if base == "git":
            _git_rules(words, env, state, ctx, add)
        elif base == "gh":
            args = words[1:]
            if any(args[j] == "pr" and args[j + 1] == "merge" for j in range(len(args) - 1)) or \
                    ("api" in args and any(MERGE_URL.search(w) or GRAPHQL_MERGE.search(w) for w in args)):
                add(False, MERGE)
            if "alias" in args and any(re.search(r"\bpr\s+merge\b", w) or MERGE_URL.search(w) or
                                       GRAPHQL_MERGE.search(w) for w in args):
                add(False, ALIAS)
        elif base in ("curl", "wget", "http", "https", "xh"):
            if any(MERGE_URL.search(w) or GRAPHQL_MERGE.search(w) for w in words[1:]):
                add(False, MERGE)
        elif base == "rm":
            reason = _rm_rule(words, here)
            if reason:
                add(False, reason)
        if base in WRITERS:
            written, deleted = _write_targets(base, words)
            _check_writes(written, deleted, here, ctx, add, True)
        codes, inplace = _interp(words)
        if inplace:
            _check_writes(inplace, [], here, ctx, add, False)
        for code in codes:
            if SENSITIVE_CODE.search(code):
                add(True, _hard_reason(f"a file named in {base}'s inline code ({SENSITIVE_CODE.search(code).group(0)})"))
            lits = [a or b or c for a, b, c in LITERAL.findall(code)][:200]
            if ctx["who"] in ("tester", "implementer") and here and WRITE_CODE.search(code):
                for lit in lits:
                    rel = relative(lit, here) if lit and "\n" not in lit else None
                    if rel and _crosses(rel, ctx["cfg"], ctx["who"]):
                        add(False, _role_reason(ctx["who"], rel))
                        break
            if depth < 3:
                saved, said = state["here"], not _runs(base, code)
                ctx["said"] += said
                for lit in lits:  # a literal that is a whole command: execSync('git push --force')
                    if lit.strip():
                        _scan(shell_commands(lit), state, ctx, depth + 1)
                        state["here"] = saved
                for j in range(len(lits)):  # a word list: ['git', 'push', '--force']
                    if lits[j].strip() and not re.search(r"\s", lits[j]):
                        _scan([lits[j:]], state, ctx, depth + 1)
                        state["here"] = saved
                ctx["said"] -= said


def scan(cmd, cfg, cwd, who=""):
    """Every finding in <cmd>, as (hard, simple command, reason); hard ones block in both profiles."""
    ctx = {"cfg": cfg, "who": who, "projects": project_rules(cfg), "protected": _protected_names(cfg), "out": [],
           "kills": [], "listed": False, "said": 0}
    names = [n.lower() for n in ctx["protected"]]
    ctx["guarded"] = lambda b: bool(b) and any(b.lower() == p or b.lower().startswith(p + "/") for p in names)
    _scan(shell_commands(cmd), {"here": cwd, "subshells": [], "pushd": [], "moved": {}}, ctx, 0)
    if ctx["listed"]:
        ctx["out"] += [(True, text, KILL) for text in ctx["kills"]]
    return ctx["out"]


# ---------- destructive database commands, only when harness.json → database says persistent (C-37) ----------
READERS = {"grep", "rg", "echo", "printf", "git", "gh", "man", "cat", "less", "head", "tail", "sed", "awk", "which",
           "type", "whereis", "ls"}
INSTALLERS = {"pip", "pip3", "brew", "apt", "apt-get"}
SQL_CLIENTS = {"psql", "mysql", "sqlite3", "mariadb"}
SQL_DROP = re.compile(r"\b(drop\s+(database|schema|table)|truncate\s+(table\s+)?(only\s+)?[\"`\w])", re.I)
SQL_LITERAL = re.compile(r"'(?:[^']|'')*'")  # a value inside SQL: select … where action = 'drop table'
CARRIERS = {"docker", "docker-compose", "podman", "kubectl", "sail", "ssh", "su", "uv", "poetry"}  # the program they run is a later word
PIPELINES = re.compile(r"&&|\|\||;|\n|(?<![<>&|])&(?![&>])")
HEREDOC = re.compile(r"<<-?\s*[\"']?(\w+)[\"']?[^\n]*\n(.*?)\n\s*\1\b", re.S)


def _flag(words, short, long):
    """`-v`, `-fsv`, `-v=true`, `--volumes`, `--volumes=true`."""
    return any(w == long or w.startswith(long + "=") or re.match(rf"^-[A-Za-z]*{short}[A-Za-z]*(=.*)?$", w) for w in words)


def _alembic_downgrade(words):
    for i, w in enumerate(words):
        if w != "alembic" and not w.endswith("/bin/alembic"):
            continue
        rest = iter(words[i + 1:])
        for arg in rest:
            if arg in ("-c", "--config", "-n", "--name", "-x"):
                next(rest, None)
            elif not arg.startswith("-"):
                return arg == "downgrade"
    return False


def _destroys(words):
    """What `words` (one simple command) would destroy, "" when nothing. A net over the usual spellings, not a wall: a
    project's own wrapper scripts go in `blocked_commands`."""
    names = [os.path.basename(w) for w in words]
    if names[0] in READERS or {"--help", "--version"} & set(words):
        return ""
    if names[0] == "find":  # only what find runs counts: `find . -name dropdb` reads
        return ""
    if names[0] in INSTALLERS:
        return ""
    if _alembic_downgrade(words):
        return "alembic downgrade"
    compose = "docker-compose" in names or ("docker" in names and "compose" in names) or "sail" in names
    if compose and "down" in names and _flag(words, "v", "--volumes"):
        return "compose down with volumes"
    if compose and "rm" in names and _flag(words[names.index("rm") + 1:], "v", "--volumes"):
        return "compose rm with volumes"
    if "docker" in names and "volume" in names and {"rm", "prune"} & set(names):
        return "docker volume removal"
    if "docker" in names and "prune" in names and "--volumes" in words:
        return "docker prune with volumes"
    if "dropdb" in names or ("mysqladmin" in names and "drop" in names):
        return "dropping the database"
    if "artisan" in names and {"migrate:fresh", "migrate:reset", "migrate:refresh", "db:wipe"} & set(words):
        return "artisan rebuild"
    if "prisma" in names and (("migrate" in names and "reset" in names) or "--force-reset" in words):
        return "prisma reset"
    if SQL_CLIENTS & set(names) and any(SQL_DROP.search(SQL_LITERAL.sub("''", w)) for w in words):
        return "DROP / TRUNCATE"
    return ""


def _nested(words):
    """The command strings `words` hands to something that will run them: a shell's -c (also behind docker exec), eval,
    su -c, ssh, find -exec, and the literals of python -c / node -e."""
    base = os.path.basename(words[0])
    out = []
    for j, w in enumerate(words[:-1]):
        if os.path.basename(w) in SHELLS or (base == "su" and j == 0):
            for k in range(j + 1, len(words) - 1):
                if re.match(r"^-[A-Za-z]*c[A-Za-z]*$", words[k]):
                    out.append(words[k + 1])
                    break
    if base == "eval":
        out.append(" ".join(words[1:]))
    if base == "ssh":
        out += [w for w in words[1:] if " " in w]
    if base == "find":
        for j, w in enumerate(words):
            if w in ("-exec", "-execdir", "-ok"):
                out.append(" ".join(x for x in words[j + 1:] if x not in (";", "+", "\\;", "{}", "\\")))
    for code in _interp(words)[0]:
        if not _runs(base, code):
            continue
        lits = [a or b or c for a, b, c in LITERAL.findall(code)][:200]
        out += [x for x in lits if x.strip()]
        out.append(" ".join(x for x in lits if x and not re.search(r"\s", x)))
    return out


def _mask(text):
    """`text` at the same length with quoted text and comments blanked, so a `|` or `<<` inside them is not one."""
    out, i, quote = list(text), 0, ""
    while i < len(text):
        c = text[i]
        if quote:
            if c == "\\" and quote == '"' and i + 1 < len(text):
                out[i] = out[i + 1] = "q"
                i += 1
            elif c == quote:
                quote = ""
            else:
                out[i] = "q"
        elif c in "'\"":
            quote = c
        elif c == "\\" and i + 1 < len(text):
            out[i] = out[i + 1] = "q"
            i += 1
        elif c == "#" and (not i or text[i - 1] in " \t\n;&|("):
            while i < len(text) and text[i] != "\n":
                out[i] = "q"
                i += 1
            continue
        i += 1
    return "".join(out)


def _split(mask, rx, start, end):
    """(from, to) of the pieces of mask[start:end] between matches of `rx`."""
    for m in rx.finditer(mask, start, end):
        yield start, m.start()
        start = m.end()
    yield start, end


def _programs(words, depth=0):
    """The programs that can end up reading what is piped into `words`: its own, the one a carrier runs, those of -c."""
    _, words = _strip(words)
    if not words:
        return set()
    base = os.path.basename(words[0])
    ran = {os.path.basename(w) for w in words} if base in CARRIERS else {base}
    if depth < 3 and base not in READERS:
        for inner in _nested(words):
            for command in shell_commands(inner):
                ran |= _programs(command, depth + 1)
    return ran


def _one_piece(mask):
    """`mask` with what separates commands inside ( … ) hidden, so a subshell stays the receiver of its pipe."""
    out, level = list(mask), 0
    for i, c in enumerate(mask):
        level += (c == "(") - (c == ")" and level > 0)
        if level and c in ";&\n" and mask[i - 1:i] != "|":
            out[i] = "q"
    return "".join(out)


def _fed(cmd, depth):
    """What reaches a database through a pipe or a heredoc: `echo 'DROP …' | psql`, `bash <<EOF … EOF`. The receiver is
    the program of a command, not any word that names one (`… | grep psql` feeds grep)."""
    bodies = [m.group(2) for m in HEREDOC.finditer(cmd)]
    text = HEREDOC.sub(lambda m: m.group(0)[:m.start(2) - m.start()], cmd)
    text = re.sub(r"(?<!\|)(\|&?)[ \t]*\n\s*", r"\1 ", text.replace("\\\n", " "))  # a pipe that goes on below
    mask = _mask(text)
    for start, end in _split(_one_piece(mask), PIPELINES, 0, len(mask)):
        for n, (a, b) in enumerate(_split(mask, re.compile(r"\|&?"), start, end)):
            here = "<<" in mask[a:b]
            if not (n or here):
                continue
            for words in shell_commands(text[a:b]):
                ran = _programs(words)
                if ran & SQL_CLIENTS and SQL_DROP.search(cmd):
                    return "DROP / TRUNCATE", cmd
                if not ran & SHELLS:
                    continue
                fed = list(bodies)
                if n:
                    fed += [x or y for x, y in re.findall(r"\b(?:echo|printf)\s+(?:'([^']*)'|\"([^\"]*)\")", cmd)]
                for script in fed:
                    found = destroys_data(script, depth + 1)
                    if found:
                        return found
    # "$( … )" inside double quotes runs too; the word splitter keeps it as text
    for quoted in re.findall(r"\"(?:[^\"\\]|\\.)*\"", text):
        for inner in re.findall(r"\$\(([^()]*)\)", quoted):
            found = destroys_data(inner, depth + 1)
            if found:
                return found
    return None


def destroys_data(cmd, depth=0):
    """(what, the command's words) for the first destructive database command in `cmd`; None without one."""
    if depth > 3:
        return None
    for words in shell_commands(cmd):
        if words in (["("], [")"]):
            continue
        if words[:1] == ["command"] and words[1:2] in (["-v"], ["-V"]):
            continue
        _, words = _strip(words)
        if not words:
            continue
        what = _destroys(words)
        if what:
            return what, " ".join(words)
        if os.path.basename(words[0]) not in READERS:
            for inner in _nested(words):
                found = destroys_data(inner, depth + 1)
                if found:
                    return found
    return _fed(cmd, depth)


def _agent_commit(cmd, depth=0):
    """(clears CLAUDECODE, runs git commit), read from the words of each command: a message or a PR body that mentions
    either one is not it."""
    clears = commits = False
    for words in shell_commands(cmd):
        i = 0
        while i < len(words):
            w = words[i]
            if re.match(r"^[A-Za-z_]\w*\+?=", w):
                clears |= w.startswith(("CLAUDECODE=", "CLAUDECODE+="))
                i += 1
                continue
            base = os.path.basename(w)
            if base not in KEYWORDS:
                break
            i += 1
            while i < len(words) and words[i].startswith("-"):
                o, value = words[i], "".join(words[i + 1:i + 2])
                if base == "env":
                    clears |= o in ("-", "--ignore-environment", "-uCLAUDECODE", "--unset=CLAUDECODE") or \
                        bool(re.match(r"^-[0v]*i", o)) or \
                        (o in ("-u", "--unset") and value == "CLAUDECODE")
                clears |= base == "exec" and "c" in o
                i += 2 if o in WRAP_VALUED.get(base, set()) | ({"--unset"} if base == "env" else set()) else 1
        rest = words[i:]
        if not rest:
            continue
        base, args = os.path.basename(rest[0]), rest[1:]
        if base == "unset" or (base == "export" and "-n" in args) or (base in ("declare", "typeset") and "+x" in args):
            clears |= "CLAUDECODE" in args
        if base in ("export", "declare", "typeset"):
            clears |= any(a.startswith("CLAUDECODE=") for a in args)
        names = [os.path.basename(w) for w in rest]
        if "git" in names and (base == "git" or base not in READERS):
            commits |= "commit" in names[names.index("git"):]
        if base not in READERS and depth < 3:
            for inner in _nested(rest):
                c, m = _agent_commit(inner, depth + 1)
                clears, commits = clears or c, commits or m
    return clears, commits


def evaluate(cmd, profile, cfg, cwd=None, who=""):
    cwd = cwd or os.getcwd()
    found = destroys_data(cmd) if database(cfg)[0] == "persistent" else None
    if found:
        return "block", (f"BLOCKED in every profile: \"{found[1][:120]}\"\nReason: {found[0]} destroys data and the "
                         "database is persistent (harness.json → database). If it is really meant, the person runs it, "
                         "after confirming which database it targets and that there is a backup.")
    if database(cfg)[0] == "persistent" and all(_agent_commit(cmd)):
        return "block", ("BLOCKED in every profile: this commits with CLAUDECODE cleared, so pre-commit would take the "
                         "agent for the person, and the database is persistent (harness.json → database). Commit as usual.")
    findings = scan(cmd, cfg, cwd, who)
    hard = [f for f in findings if f[0]]
    if hard:
        _, text, reason = hard[0]
        return "block", f"BLOCKED in every profile: \"{text[:120]}\"\nReason: {reason}"
    reason = role_write(cmd, cfg, cwd, who) or merge_onto_protected(cmd, cfg, cwd)
    if reason:
        if not blocks(profile):
            return "warn", f"Warning (autonomous profile): {reason}"
        return "block", f"BLOCKED by the supervised profile: {reason}"
    if findings:
        _, text, reason = findings[0]
        if not blocks(profile):
            return "warn", f"Warning (autonomous profile): \"{text[:80]}\" {reason}"
        return "block", (f"BLOCKED by the supervised profile (.claude/profile.env): \"{text[:120]}\"\n"
                         f"Reason: {reason}\n"
                         "If it is really needed, the supervisor runs it or switches to PROFILE=autonomous.")
    return None, None


def main():
    ev = read()
    if not ev:
        return 0
    cmd = command(ev)
    if not cmd:
        return 0
    wait = unwatched_wait(cmd, ev)
    if wait:  # both profiles: not an irreversible act, a wait that never wakes; the fix is one parameter
        return respond(ev, "block", f"BLOCKED: {wait}")
    cfg = load(ev["cwd"], ev["sid"])
    p = read_profile(ev["cwd"], ev["sid"])
    level, text = evaluate(cmd, p.get("PROFILE"), cfg, ev["cwd"], role(ev))
    if not level:
        return 0
    if cfg.get("_note"):
        text += "\n" + cfg["_note"]
    return respond(ev, level, text + later_note(p))


if __name__ == "__main__":
    sys.exit(guarded(main, "guard-commands"))
