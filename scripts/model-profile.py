#!/usr/bin/env python3
"""model-profile.py [economy | default | show] [--root DIR] — an OPTIONAL model profile for this machine (C-19, Saúl Pérez,
2026-11-02). `economy` writes `model: sonnet` and `advisorModel: opus` into the main checkout's `.claude/settings.local.json`
(ignored by git, read by Claude Code also from a worktree); `default` removes them again, but only while they still hold the
values `economy` wrote, so a model set by hand survives; `show` prints both. `economy` refuses to replace a value set by hand
unless FORCE=1 (then `default` cannot restore it, and says so). The committed `.claude/settings.json` is never touched: the
project does not impose a model. What was measured and what was not: docs/models.md.

Exit 0 done, 2 for an unknown mode, a hand-set value without FORCE=1, a local file that is not a JSON object, or a file that
cannot be written (nothing is written then). Standard library only.
"""
import json
import os
import subprocess
import sys
import tempfile

ECONOMY = {"model": "sonnet", "advisorModel": "opus"}
MODES = ("economy", "default", "show")
NO_FETCH = "turns feature-flag fetching off, and with it the advisor"
THIRD_PARTY = "selects a third-party provider, where the advisor is not available"
WARN = (  # variables that silently change what the profile does (code.claude.com/docs/en/env-vars, 2026-11-02)
    # (name, any non-empty value counts: True | only a true-ish value: False, why)
    ("ANTHROPIC_MODEL", True, "overrides the `model` key: the session will not start on sonnet"),
    ("DISABLE_TELEMETRY", True, NO_FETCH),
    ("CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC", True, NO_FETCH),
    ("DISABLE_GROWTHBOOK", False, NO_FETCH),
    ("DO_NOT_TRACK", False, NO_FETCH),
    ("CLAUDE_CODE_DISABLE_ADVISOR_TOOL", False, "turns the advisor off; `advisorModel` is ignored"),
    ("CLAUDE_CODE_USE_BEDROCK", False, THIRD_PARTY),
    ("CLAUDE_CODE_USE_VERTEX", False, THIRD_PARTY),
    ("CLAUDE_CODE_USE_FOUNDRY", False, THIRD_PARTY),
    ("CLAUDE_CODE_USE_ANTHROPIC_AWS", False, THIRD_PARTY),
    ("CLAUDE_CODE_SUBAGENT_MODEL_FORCE", False,
     "makes Claude Code ignore every agent's `model:` (browser-runner would not run on haiku)"),
)


def git(start, *args):
    return subprocess.run(["git", "-C", start, "rev-parse", "--path-format=absolute"] + list(args),
                          capture_output=True, text=True, check=True).stdout.strip()


def main_root(start):
    """The main checkout of the repo `start` belongs to (a worktree's local settings live there); `start` without git.
    A linked worktree's git dir differs from the common dir, whose parent is the main checkout; otherwise (a plain
    repo, a submodule, a --separate-git-dir) the work tree's top level is the root."""
    try:
        if git(start, "--git-dir") != git(start, "--git-common-dir"):
            return os.path.realpath(os.path.dirname(git(start, "--git-common-dir")))
        return os.path.realpath(git(start, "--show-toplevel"))
    except (OSError, subprocess.CalledProcessError):
        return os.path.realpath(start)


def load(path):
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    if not isinstance(data, dict):
        raise ValueError("it is not a JSON object")
    return data


def save(path, data):
    """Through a temporary file and a rename: a write cut short never leaves the person's permissions half written. A
    symlinked file is written at its target, which keeps its mode."""
    path = os.path.realpath(path)
    folder = os.path.dirname(path)
    os.makedirs(folder, exist_ok=True)
    mode = os.stat(path).st_mode & 0o777 if os.path.exists(path) else 0o644
    fd, tmp = tempfile.mkstemp(prefix=".settings.local.", suffix=".json", dir=folder)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(json.dumps(data, indent=2, ensure_ascii=False) + "\n")
        os.chmod(tmp, mode)
        os.replace(tmp, path)
    except BaseException:
        if os.path.exists(tmp):
            os.unlink(tmp)
        raise


def main():
    args = sys.argv[1:]
    root = os.getcwd()
    if "--root" in args:
        i = args.index("--root")
        if i + 1 >= len(args):
            print("model-profile: --root needs a directory", file=sys.stderr)
            return 2
        root = args[i + 1]
        del args[i:i + 2]
    mode = args[0] if args else "show"
    if mode not in MODES or len(args) > 1:
        print("model-profile: unknown value %r: use MODELS=economy (sonnet + opus advisor) or MODELS=default (remove them); "
              "bare `make model-profile` shows the current ones" % " ".join(args), file=sys.stderr)
        return 2
    path = os.path.join(main_root(root), ".claude", "settings.local.json")
    try:
        data = load(path)
    except (ValueError, UnicodeDecodeError, OSError) as e:
        print("model-profile: %s is not a readable JSON object (%s): fix it by hand; nothing was written" % (path, e),
              file=sys.stderr)
        return 2

    if mode == "show":
        for k in ECONOMY:
            print("%s: %s" % (k, data.get(k, "(unset)")))
        print("(from %s; user and project settings may still set them: /status shows what loaded)" % path)
        return 0

    for var, any_value, why in WARN:
        value = os.environ.get(var, "")
        if value and (any_value or value.strip().lower() not in ("0", "false", "no", "off")):
            print("warning: %s is set: it %s" % (var, why), file=sys.stderr)
    before = dict(data)
    if mode == "economy":
        hand = {k: data[k] for k, v in ECONOMY.items() if k in data and data[k] != v}
        if hand and os.environ.get("FORCE") != "1":
            print("model-profile: %s set by hand in %s; economy would replace it and default could not restore it. "
                  "Remove it yourself, or run again with FORCE=1; nothing was written" % (
                      ", ".join("%s: %s" % kv for kv in hand.items()), path), file=sys.stderr)
            return 2
        for k, v in hand.items():
            print("%s: %s replaced by %s (default will not restore it: note it if you want it back)" % (k, v, ECONOMY[k]))
        data.update(ECONOMY)
    else:
        for k, v in ECONOMY.items():
            if k not in data:
                continue
            if data[k] == v:
                del data[k]
            else:
                print("%s: %s kept (set by hand, not by the economy profile)" % (k, data[k]))
    if data == before:
        print("model-profile %s: nothing to change in %s" % (mode, path))
        return 0
    try:
        save(path, data)
    except OSError as e:
        print("model-profile: cannot write %s (%s); nothing was changed" % (path, e.strerror or e), file=sys.stderr)
        return 2
    print("model-profile %s: %s written (model: %s · advisorModel: %s); new sessions pick it up" % (
        mode, path, data.get("model", "(unset)"), data.get("advisorModel", "(unset)")))
    return 0


if __name__ == "__main__":
    sys.exit(main())
