#!/usr/bin/env python3
"""model-profile.py [economy | default | show] [--root DIR] — an OPTIONAL model profile for this machine (C-19, Saúl Pérez,
2026-11-02). `economy` writes `model: sonnet` and `advisorModel: opus` into the main checkout's `.claude/settings.local.json`
(ignored by git, read by Claude Code also from a worktree); `default` removes them again, but only while they still hold the
values `economy` wrote, so a model set by hand survives; `show` prints both. The committed `.claude/settings.json` is never
touched: the project does not impose a model. What was measured and what was not: docs/models.md.

Exit 0 done, 2 for an unknown mode or a local file that is not a JSON object (nothing is written then). Standard library only.
"""
import json
import os
import subprocess
import sys
import tempfile

ECONOMY = {"model": "sonnet", "advisorModel": "opus"}
MODES = ("economy", "default", "show")
WARN = (  # variables that silently change what the profile does (sources: docs/models.md)
    ("ANTHROPIC_MODEL", "overrides the `model` key: the session will not start on sonnet"),
    ("DISABLE_TELEMETRY", "turns feature-flag fetching off, and with it the advisor"),
    ("CLAUDE_CODE_DISABLE_ADVISOR_TOOL", "turns the advisor off; `advisorModel` is ignored"),
    ("CLAUDE_CODE_SUBAGENT_MODEL_FORCE", "makes Claude Code ignore every agent's `model:` (browser-runner would not run on haiku)"),
)


def main_root(start):
    """The main checkout of the repo `start` belongs to (a worktree's local settings live there); `start` without git."""
    try:
        common = subprocess.run(["git", "-C", start, "rev-parse", "--path-format=absolute", "--git-common-dir"],
                                capture_output=True, text=True, check=True).stdout.strip()
        return os.path.realpath(os.path.dirname(common))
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
    """Through a temporary file and a rename: a write cut short never leaves the person's permissions half written."""
    folder = os.path.dirname(path)
    os.makedirs(folder, exist_ok=True)
    fd, tmp = tempfile.mkstemp(prefix=".settings.local.", suffix=".json", dir=folder)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(json.dumps(data, indent=2, ensure_ascii=False) + "\n")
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

    for var, why in WARN:
        if os.environ.get(var):
            print("warning: %s is set: it %s" % (var, why), file=sys.stderr)
    before = dict(data)
    if mode == "economy":
        for k, v in ECONOMY.items():
            if k in data and data[k] != v:
                print("%s: %s replaced by %s" % (k, data[k], v))
            data[k] = v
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
