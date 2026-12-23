#!/usr/bin/env python3
"""Upload pending Extract art/sfx/*.ogg files as Open Cloud Audio assets.

Uses the same creator and API as the original OT-027 procedural SFX upload
(docs/audio-assets.md): systemic_creator (user 12118687553),
POST https://apis.roblox.com/assets/v1/assets, then poll operations until done.

By default only files whose Sounds.luau id is still nil are uploaded (the
OT-054 mob pack). Already-wired oggs are left alone. Idempotent: a SHA-256
manifest skips unchanged files and refreshes moderation state.

The API key is read from ROBLOX_API_KEY and is never printed.

Usage (repo root):
  source ~/.secrets/roblox.env
  python3 studio/tools/upload_sfx.py
"""
from __future__ import annotations

import hashlib
import json
import os
import re
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

import requests

ROOT = Path(__file__).resolve().parents[2]
SFX_DIR = ROOT / "games/extract/art/sfx"
SOUNDS_PATH = ROOT / "games/extract/shared/src/shared/Sounds.luau"
MANIFEST_PATH = SFX_DIR / "upload-manifest.json"
CREATOR_USER_ID = "12118687553"
ASSET_TYPE = "Audio"
ASSETS = "https://apis.roblox.com/assets/v1"
POLL_TRIES = 30
POLL_SLEEP = 4
UPLOAD_GAP = 1.0
TIMEOUT = 30
APPROVED = "Approved"
DESCRIPTION = (
    "Original Extract procedural sound, synthesized from sines, noise and "
    "envelopes with no samples or third-party audio. Dedicated to the public "
    "domain under CC0 1.0."
)


def fail(msg: str) -> None:
    print(f"error: {msg}", file=sys.stderr)
    sys.exit(1)


def api_key() -> str:
    key = os.environ.get("ROBLOX_API_KEY") or ""
    if not key.strip():
        fail("ROBLOX_API_KEY is not set (source ~/.secrets/roblox.env first)")
    return key.strip()


def headers(key: str) -> dict[str, str]:
    return {"x-api-key": key}


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 16), b""):
            h.update(chunk)
    return h.hexdigest()


def now_iso() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def http_error_text(err: requests.RequestException) -> str:
    # Do not include request headers (they carry the API key).
    status = ""
    body = ""
    if err.response is not None:
        status = f" HTTP {err.response.status_code}"
        try:
            body = " " + err.response.text[:500]
        except Exception:
            body = ""
    return f"{err.__class__.__name__}{status}{body}"


def get_json(key: str, url: str) -> dict:
    try:
        r = requests.get(url, headers=headers(key), timeout=TIMEOUT)
        r.raise_for_status()
        return r.json()
    except requests.RequestException as err:
        fail(f"GET {url.split('?')[0]} failed: {http_error_text(err)}")
        raise


def post_asset(key: str, ogg: Path, display_name: str) -> dict:
    request = {
        "assetType": ASSET_TYPE,
        "displayName": display_name,
        "description": DESCRIPTION,
        "creationContext": {"creator": {"userId": CREATOR_USER_ID}},
    }
    with ogg.open("rb") as fh:
        try:
            r = requests.post(
                f"{ASSETS}/assets",
                headers=headers(key),
                data={"request": json.dumps(request)},
                files={"fileContent": (ogg.name, fh, "audio/ogg")},
                timeout=60,
            )
            r.raise_for_status()
            return r.json()
        except requests.RequestException as err:
            fail(f"upload {ogg.name} failed: {http_error_text(err)}")
            raise


def poll_operation(key: str, path: str) -> dict:
    url = f"{ASSETS}/{path}"
    last: dict = {}
    for _ in range(POLL_TRIES):
        last = get_json(key, url)
        if last.get("done"):
            if "error" in last:
                fail(f"operation {path} failed: {json.dumps(last['error'])}")
            return last.get("response") or {}
        time.sleep(POLL_SLEEP)
    fail(f"timed out waiting for operation {path}")
    raise SystemExit(1)


def moderation_of(asset: dict) -> str:
    return (asset.get("moderationResult") or {}).get("moderationState") or "Unknown"


def get_asset(key: str, asset_id: int) -> dict:
    return get_json(
        key,
        f"{ASSETS}/assets/{asset_id}?readMask=moderationResult,state,assetType,creationContext",
    )


def asset_id_of(asset: dict) -> int | None:
    raw = asset.get("assetId") or (asset.get("path") or "").rsplit("/", 1)[-1]
    try:
        return int(raw)
    except (TypeError, ValueError):
        return None


def load_manifest() -> dict:
    if not MANIFEST_PATH.is_file():
        return {"creatorUserId": CREATOR_USER_ID, "assetType": ASSET_TYPE, "files": {}}
    data = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    data.setdefault("files", {})
    return data


def save_manifest(data: dict) -> None:
    data["creatorUserId"] = CREATOR_USER_ID
    data["assetType"] = ASSET_TYPE
    MANIFEST_PATH.write_text(json.dumps(data, indent=2, sort_keys=False) + "\n", encoding="utf-8")


def pending_from_sounds() -> list[str]:
    src = SOUNDS_PATH.read_text(encoding="utf-8")
    # Match each entry's key and its id field (number or nil).
    pending: list[str] = []
    for m in re.finditer(
        r"\t([A-Za-z_][A-Za-z0-9_]*) = \{\n\t\tid = ([^\n]+),",
        src,
    ):
        name, id_field = m.group(1), m.group(2).strip()
        if id_field == "nil" or id_field.startswith("nil,"):
            pending.append(name)
    return pending


def update_sounds(name_to_id: dict[str, int]) -> int:
    src = SOUNDS_PATH.read_text(encoding="utf-8")
    written = 0

    def repl(match: re.Match[str]) -> str:
        nonlocal written
        name = match.group(1)
        rest = match.group(2)
        ident = name_to_id.get(name)
        if ident is None:
            return match.group(0)
        written += 1
        return f"\t{name} = {{\n\t\tid = {ident},"

    new, n = re.subn(
        r"\t([A-Za-z_][A-Za-z0-9_]*) = \{\n\t\tid = nil,( --[^\n]*)?",
        repl,
        src,
    )
    if written != len(name_to_id):
        fail(f"Sounds.luau: expected to write {len(name_to_id)} ids, wrote {written} (matched {n})")
    SOUNDS_PATH.write_text(new, encoding="utf-8")
    return written


def run() -> int:
    key = api_key()
    pending = pending_from_sounds()
    if not pending:
        print("no Sounds.luau entries with a nil id")
        return 0

    manifest = load_manifest()
    files_map: dict = manifest["files"]
    results: list[tuple[str, str, int | None, str]] = []

    for name in pending:
        ogg = SFX_DIR / f"{name}.ogg"
        if not ogg.is_file():
            fail(f"{name} has a nil id in Sounds.luau but {ogg} is missing")
        digest = sha256_file(ogg)
        entry = files_map.get(digest)
        if entry is None:
            for rec in files_map.values():
                if rec.get("sha256") == digest or rec.get("file") == ogg.name:
                    if rec.get("sha256") == digest:
                        entry = rec
                        break

        if entry and entry.get("assetId"):
            asset = None
            asset_id = int(entry["assetId"])
            try:
                asset = get_asset(key, asset_id)
                state = moderation_of(asset)
                asset_id = asset_id_of(asset) or asset_id
            except SystemExit:
                raise
            except Exception as err:
                state = entry.get("moderationState") or "Unknown"
                print(f"warn  {ogg.name}: could not refresh asset {asset_id}: {err}")
            entry.update(
                {
                    "file": ogg.name,
                    "sha256": digest,
                    "assetId": asset_id,
                    "moderationState": state,
                    "assetType": (asset or {}).get("assetType", entry.get("assetType", ASSET_TYPE)),
                }
            )
            files_map[digest] = entry
            for old in list(files_map):
                if old != digest and files_map[old].get("file") == ogg.name:
                    del files_map[old]
            results.append((name, "skipped", asset_id, state))
            print(f"skip  {ogg.name}: audio {asset_id} ({state})")
            continue

        display = f"Extract SFX {name} (procedural)"
        op = post_asset(key, ogg, display)
        path = op.get("path")
        if not path:
            fail(f"upload {ogg.name} returned no operation path: {json.dumps(op)[:300]}")
        print(f"upload {ogg.name}: {path}")
        asset = poll_operation(key, path)
        asset_id = asset_id_of(asset)
        state = moderation_of(asset)
        if not asset_id:
            results.append((name, "failed", None, "no asset id in operation response"))
            print(f"FAIL  {ogg.name}: no asset id (moderation {state})")
            time.sleep(UPLOAD_GAP)
            continue
        rec = {
            "file": ogg.name,
            "sha256": digest,
            "assetId": asset_id,
            "assetType": asset.get("assetType") or ASSET_TYPE,
            "moderationState": state,
            "operation": path,
            "uploadedAt": now_iso(),
        }
        files_map[digest] = rec
        results.append((name, "uploaded", asset_id, state))
        print(f"ok    {ogg.name}: audio {asset_id} ({state})")
        time.sleep(UPLOAD_GAP)

    save_manifest(manifest)

    approved = sum(1 for _n, s, i, st in results if i and st == APPROVED and s == "uploaded")
    skipped = sum(1 for _n, s, i, st in results if i and st == APPROVED and s == "skipped")
    pending_n = sum(1 for _n, _s, i, st in results if i and st != APPROVED)
    failed = sum(1 for _n, _s, i, _st in results if not i)
    name_to_id = {
        name: asset_id
        for name, _status, asset_id, state in results
        if asset_id and state == APPROVED
    }
    wired = update_sounds(name_to_id) if name_to_id else 0
    print(
        f"summary: {len(results)} pending sounds, {approved} uploaded+approved, "
        f"{skipped} already on file and approved, {pending_n} pending moderation, "
        f"{failed} failed; {wired} ids written to {SOUNDS_PATH.name}"
    )
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(run())
