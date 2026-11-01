#!/usr/bin/env python3
"""orchestrate-progress.py <name.jsonl> [--final | --session] — a few lines about one headless child, so the orchestrator never reads
its raw stream-json (born as avance.py in odoo-harness, Saúl Pérez, 2026-11-01). Reads <name>.jsonl and, next to it,
<name>.meta and <name>.err written by `orchestrate.sh launch`.

Prints: messages and tools by count; tokens counted ONCE per message.id (stream-json repeats the same usage on every
content block of a message); the last tool and the last text; the result (turns, minutes, USD) or that it is still running;
each permission denial (a forbidden command the child tried); the session id (for `claude -p --resume <id>`); a warning if the checkout ended on another branch or dirty.
--final adds the child's final message (its delivery contract); --session prints only the session id. Exit 1 if the child
does not exist.
"""
import collections
import json
import os
import sys


def meta(path):
    data = {}
    try:
        with open(path, encoding="utf-8") as f:
            for line in f:
                k, sep, v = line.rstrip("\n").partition("=")
                if sep:
                    data[k] = v  # the later value wins: the end of the run is appended after the start
    except OSError:
        pass
    return data


def alive(pid):
    try:
        os.kill(int(pid), 0)
        return True
    except (ValueError, OSError):
        return False


def label(tool):
    inp = tool.get("input") or {}
    what = inp.get("description") or inp.get("command") or inp.get("file_path") or inp.get("pattern") or ""
    return ("%s %s" % (tool.get("name"), str(what).replace("\n", " ")[:120])).strip()


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    final = "--final" in sys.argv[1:]
    only_session = "--session" in sys.argv[1:]
    if not args:
        print("usage: orchestrate-progress.py <name.jsonl> [--final | --session]", file=sys.stderr)
        return 2
    path = args[0]
    name = os.path.basename(path)[:-len(".jsonl")] if path.endswith(".jsonl") else os.path.basename(path)
    if not os.path.isfile(path):
        print("orchestrate: no child %s: %s does not exist" % (name, path), file=sys.stderr)
        return 1
    stem = path[:-len(".jsonl")] if path.endswith(".jsonl") else path
    m = meta(stem + ".meta")

    seen, usage, tools = set(), collections.Counter(), collections.Counter()
    last_text, last_tool, result, session = "", "", None, ""
    try:  # after a resume, only this run: the previous run's result is still earlier in the same file
        offset = 0 if only_session else int(m.get("offset") or 0)
    except ValueError:
        offset = 0
    with open(path, "rb") as f:
        f.seek(offset)
        for raw in f:
            try:
                ev = json.loads(raw.decode("utf-8", "replace"))
            except ValueError:
                continue
            if not isinstance(ev, dict):
                continue
            session = ev.get("session_id") or session
            if ev.get("type") == "assistant":
                msg = ev.get("message") or {}
                mid = msg.get("id")
                if mid not in seen:
                    seen.add(mid)
                    for k, v in (msg.get("usage") or {}).items():
                        if isinstance(v, int):
                            usage[k] += v
                for c in msg.get("content") or []:
                    if c.get("type") == "text" and (c.get("text") or "").strip():
                        last_text = c["text"].strip()
                    elif c.get("type") == "tool_use":
                        tools[c.get("name")] += 1
                        last_tool = label(c)
            elif ev.get("type") == "result":
                result = ev

    if only_session:  # for `orchestrate.sh resume`
        print(session)
        return 0 if session else 1
    head = "child %s" % name
    if m.get("cwd"):
        head += " · %s · started %s on %s" % (m["cwd"], m.get("started", "?"), m.get("branch_start", "?"))
    if session:
        head += " · session %s" % session
    print(head)
    print("messages: %d | tools: %s" % (len(seen), " · ".join("%s %d" % kv for kv in tools.most_common(8)) or "none"))
    print("tokens: in %d · out %d · cache_read %d · cache_write %d" % (
        usage["input_tokens"], usage["output_tokens"], usage["cache_read_input_tokens"],
        usage["cache_creation_input_tokens"]))
    print("last tool: %s" % (last_tool or "none"))
    print("last text: %s" % (last_text.replace("\n", " ")[-400:] or "none"))
    if result:
        print("RESULT: %s%s · %s turns · %.1f min · %.2f USD" % (
            result.get("subtype"), " (is_error)" if result.get("is_error") else "", result.get("num_turns"),
            (result.get("duration_ms") or 0) / 60000.0, result.get("total_cost_usd") or 0))
        for d in result.get("permission_denials") or []:
            inp = d.get("tool_input") or {}
            what = inp.get("command") or inp.get("file_path") or ""
            print("denied: %s %s" % (d.get("tool_name"), str(what).replace("\n", " ")[:160]))
    elif "rc" in m:
        print("ended without a result event (rc %s): read the first lines of %s.err" % (m["rc"], stem))
    elif m.get("pid") and not alive(m["pid"]):
        print("the launcher (pid %s) is gone and left no result: the child died; read %s.err" % (m["pid"], stem))
    else:
        print("running: no result yet")
    if "rc" in m:
        if m.get("branch_end") and m.get("branch_end") != m.get("branch_start"):
            print("⚠️ checkout: started on %s, ended on %s: put it back (git -C %s switch %s)" % (
                m.get("branch_start"), m["branch_end"], m.get("cwd"), m.get("branch_start")))
        if m.get("dirty", "0") != "0":
            print("⚠️ checkout: %s dirty files at the end (the contract asks for a clean git status)" % m["dirty"])
    try:
        with open(stem + ".err", encoding="utf-8", errors="replace") as f:
            err = [line.strip() for line in f if line.strip()]
    except OSError:
        err = []
    if err:
        print("stderr: %d lines (first: %s)" % (len(err), err[0][:160]))
    if final and result:
        print("")
        print(result.get("result") or "")
    return 0


if __name__ == "__main__":
    sys.exit(main())
