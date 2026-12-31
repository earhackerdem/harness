"""Shared reader of the local profile (.claude/profile.env). Imported by the hooks.

PROFILE=supervised  -> guardrails BLOCK (no code edits without an approved plan; no push to protected
                       branches, no force, no merge). Delivery ends at the PR.
PROFILE=autonomous  -> the same guardrails only WARN.
Without the file, supervised is assumed (the safe mode). HARNESS_PROFILE in the environment overrides
the file's PROFILE, not the person: NAME and ROLE still come from the file (tests, CI, and a headless child
that `scripts/orchestrate.sh` runs supervised). The names describe the session's working mode, not the person's level.
Frozen per session (C-35, 2026-12-21): with the session id, the profile is the one profile.py read at SessionStart
(`_config.read_snapshot`). In the adversarial audit the agent flipped profile.env to autonomous mid-session and every
hook after that only warned; now a change to the file applies from the next session. HARNESS_PROFILE still wins.
"""
import os

from _config import read_snapshot, root

BLOCKS = "supervised"
WARNS = "autonomous"


def _norm(value):
    p = (value or BLOCKS).strip().lower()
    return p if p in (BLOCKS, WARNS) else BLOCKS


def read_file(cwd):
    """profile.env as a dict (keys upper-cased); {} when there is no file or it cannot be read."""
    path = os.path.join(root(cwd), ".claude", "profile.env")
    data = {}
    if os.path.isfile(path):
        try:
            with open(path, encoding="utf-8") as f:
                for line in f:
                    line = line.strip()
                    if not line or line.startswith("#") or "=" not in line:
                        continue
                    k, v = line.split("=", 1)
                    data[k.strip().upper()] = v.strip().strip('"').strip("'")
        except Exception:
            data = {}
    return data


def file_profile(cwd):
    """The profile profile.env says right now (supervised without the file): what the snapshot freezes."""
    return _norm(read_file(cwd).get("PROFILE"))


def read_profile(cwd, sid=None):
    """dict with NAME, ROLE, PROFILE. Empty (except PROFILE) if there is no file. With `sid` and a snapshot, PROFILE is
    the one read at SessionStart, and PROFILE_LATER carries what the file says now when it differs."""
    forced = (os.environ.get("HARNESS_PROFILE") or "").strip().lower()
    data = read_file(cwd)
    now = _norm(data.get("PROFILE"))
    snap = read_snapshot(sid, root(cwd)) if sid else None
    frozen = snap.get("profile") if snap else None
    if forced in (BLOCKS, WARNS):
        data["PROFILE"] = forced
    elif frozen in (BLOCKS, WARNS):
        data["PROFILE"] = frozen
        if now != frozen:
            data["PROFILE_LATER"] = now
    else:
        data["PROFILE"] = now
    return data


def later_note(p):
    """The line a hook adds to a block when profile.env changed after SessionStart; '' otherwise."""
    later = p.get("PROFILE_LATER")
    if not later:
        return ""
    return (f"\n.claude/profile.env now says PROFILE={later}, but the profile is read once per session: this session "
            f"keeps PROFILE={p.get('PROFILE')} and the change applies from the next session.")


def blocks(profile):
    return profile != WARNS
