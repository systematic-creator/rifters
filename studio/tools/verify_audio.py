#!/usr/bin/env python3
"""Re-verifies every audio id in games/extract/shared/src/shared/Sounds.luau.

Uses only public, unauthenticated Roblox endpoints:
  https://economy.roblox.com/v2/assets/<id>/details
  https://apis.roblox.com/toolbox-service/v1/items/details?assetIds=<ids>
Entries named "... (procedural)" are our own uploads and are checked via Open Cloud when ROBLOX_API_KEY is set.
A sound passes when it is an Audio asset (type 3), public (IsPublicDomain), and uploaded by
an allowed creator (Roblox, or the verified ProSoundEffects account that holds the Pro Sound
Effects library Roblox licensed for all experiences). Exit code 1 if any id fails.

Usage (repo root): python3 studio/tools/verify_audio.py
"""
import json
import os
import re
import sys
import time
import urllib.request

SOUNDS = "games/extract/shared/src/shared/Sounds.luau"
ALLOWED_CREATORS = {1: "Roblox", 7462895450: "ProSoundEffects"}


def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "rbx-dev-studio-verify-audio"})
    with urllib.request.urlopen(req, timeout=20) as r:
        return json.load(r)


def main():
    src = open(SOUNDS, encoding="utf-8").read()
    all_entries = re.findall(r'^\t([a-z_]+) = \{\n\t\tid = (\d+),\n\t\tname = "([^"]*)"', src, re.M)
    own = [(n, i) for n, i, nm in all_entries if "(procedural)" in nm]
    entries = [(n, i) for n, i, nm in all_entries if "(procedural)" not in nm]
    if not entries:
        print("no ids found in", SOUNDS)
        return 1
    ids = ",".join(i for _, i in entries)
    toolbox = {}
    try:
        for x in get("https://apis.roblox.com/toolbox-service/v1/items/details?assetIds=" + ids)["data"]:
            toolbox[x["asset"]["id"]] = x
    except Exception as e:  # toolbox is a second opinion; economy is required
        print("warning: toolbox details unavailable:", e)
    failed = 0
    for name, sid in entries:
        sid = int(sid)
        try:
            e = get(f"https://economy.roblox.com/v2/assets/{sid}/details")
        except Exception as err:
            print(f"FAIL {name} {sid}: {err}")
            failed += 1
            continue
        creator = e.get("Creator") or {}
        ok = e.get("AssetTypeId") == 3 and e.get("IsPublicDomain") and creator.get("Id") in ALLOWED_CREATORS
        t = toolbox.get(sid)
        if t is not None and not t["creator"].get("isVerifiedCreator"):
            ok = False
        print(("ok   " if ok else "FAIL ") + f"{name} {sid} {e.get('Name')!r} by {creator.get('Name')}")
        failed += 0 if ok else 1
        time.sleep(0.4)
    print(f"{len(entries) - failed}/{len(entries)} verified")
    failed += check_own(own)
    return 1 if failed else 0


def check_own(own):
    """Our own uploads (docs/audio-assets.md): need ROBLOX_API_KEY (asset:read) to read the state."""
    key = os.environ.get("ROBLOX_API_KEY")
    if not own:
        return 0
    if not key:
        print(f"skip: {len(own)} own procedural uploads (set ROBLOX_API_KEY to check them)")
        return 0
    bad = 0
    for name, sid in own:
        url = f"https://apis.roblox.com/assets/v1/assets/{sid}?readMask=moderationResult,state,assetType,creationContext"
        req = urllib.request.Request(url, headers={"x-api-key": key})
        try:
            with urllib.request.urlopen(req, timeout=20) as r:
                a = json.load(r)
        except Exception as err:
            print(f"FAIL {name} {sid}: {err}")
            bad += 1
            continue
        state = (a.get("moderationResult") or {}).get("moderationState")
        ok = a.get("assetType") == "Audio" and state in ("Approved", "Reviewing")
        print(("ok   " if ok else "FAIL ") + f"{name} {sid} own upload, moderation {state}")
        bad += 0 if ok else 1
        time.sleep(0.2)
    print(f"{len(own) - bad}/{len(own)} own uploads fine")
    return bad


if __name__ == "__main__":
    sys.exit(main())
