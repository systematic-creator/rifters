#!/usr/bin/env python3
"""Upload Extract art/skies/*/{bk,dn,ft,lf,rt,up}.png as Open Cloud Image assets.

Same creator and API as upload_ui_icons.py / upload_sfx.py: systemic_creator
(user 12118687553), POST https://apis.roblox.com/assets/v1/assets, then poll
the operation and the asset's moderation state until Approved.

A Decal container id is resolved to the image id the Sky properties need
(same approach as the icon pipeline). Idempotent via a SHA-256 manifest.
preview.png is not uploaded. The API key is read from ROBLOX_API_KEY and is
never printed.

Usage (repo root):
  source ~/.secrets/roblox.env
  python3 studio/tools/upload_skybox.py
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
SKIES_DIR = ROOT / "games/extract/art/skies"
MANIFEST_PATH = SKIES_DIR / "upload-manifest.json"
CREATOR_USER_ID = "12118687553"
ASSET_TYPE = "Image"  # Sky.Skybox* need the Image id, not a Decal container
ASSETS = "https://apis.roblox.com/assets/v1"
SKIES = ("night_fog", "dusk", "hub_void")
FACES = ("bk", "dn", "ft", "lf", "rt", "up")
EXPECTED = len(SKIES) * len(FACES)
POLL_TRIES = 45
POLL_SLEEP = 4
APPROVAL_TRIES = 90
APPROVAL_SLEEP = 8
UPLOAD_GAP = 1.0
TIMEOUT = 30
APPROVED = "Approved"
DESCRIPTION = (
    "Original Extract procedural skybox face, generated from elevation gradients, "
    "seeded 3D value-noise and exponential glows with no photographs or third-party "
    "art. Authored for Extract."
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


def post_asset(key: str, png: Path, display_name: str) -> dict:
    request = {
        "assetType": ASSET_TYPE,
        "displayName": display_name,
        "description": DESCRIPTION,
        "creationContext": {"creator": {"userId": CREATOR_USER_ID}},
    }
    with png.open("rb") as fh:
        try:
            r = requests.post(
                f"{ASSETS}/assets",
                headers=headers(key),
                data={"request": json.dumps(request)},
                files={"fileContent": (png.name, fh, "image/png")},
                timeout=60,
            )
            r.raise_for_status()
            return r.json()
        except requests.RequestException as err:
            fail(f"upload {png.relative_to(SKIES_DIR).as_posix()} failed: {http_error_text(err)}")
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


def image_id_of(asset: dict) -> int | None:
    """Return the Image asset id to use in rbxassetid://.

    Image uploads already are that id. A Decal upload also creates a separate
    image; Sky texture properties need the image id (upload_ui_icons.py).
    """
    asset_type = asset.get("assetType")
    raw = asset.get("assetId") or (asset.get("path") or "").rsplit("/", 1)[-1]
    try:
        asset_id = int(raw)
    except (TypeError, ValueError):
        return None
    if asset_type == "Decal":
        return resolve_decal_image_id(asset_id)
    return asset_id


def resolve_decal_image_id(decal_id: int) -> int | None:
    url = f"https://assetdelivery.roblox.com/v1/asset/?id={decal_id}"
    try:
        r = requests.get(
            url,
            timeout=TIMEOUT,
            headers={"User-Agent": "rbx-dev-studio-upload-skybox"},
        )
        r.raise_for_status()
        text = r.content.decode("utf-8", "replace")
    except requests.RequestException:
        return None
    ids = [int(x) for x in re.findall(r"[?&]id=(\d+)", text)]
    for candidate in ids:
        if candidate != decal_id:
            return candidate
    return ids[0] if ids else None


def moderation_of(asset: dict) -> str:
    return (asset.get("moderationResult") or {}).get("moderationState") or "Unknown"


def get_asset(key: str, asset_id: int) -> dict:
    return get_json(
        key,
        f"{ASSETS}/assets/{asset_id}?readMask=moderationResult,state,assetType,creationContext",
    )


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


def sky_pngs() -> list[tuple[str, str, Path]]:
    found: list[tuple[str, str, Path]] = []
    missing: list[str] = []
    for sky in SKIES:
        for face in FACES:
            png = SKIES_DIR / sky / f"{face}.png"
            if png.is_file():
                found.append((sky, face, png))
            else:
                missing.append(png.relative_to(SKIES_DIR).as_posix())
    if missing or len(found) != EXPECTED:
        fail(f"expected {EXPECTED} sky faces, missing: {', '.join(missing) or '(count mismatch)'}")
    return found


def wait_until_approved(key: str, asset_id: int, label: str, start_state: str) -> tuple[dict, str]:
    state = start_state
    asset: dict = {}
    if state == APPROVED:
        return asset, state
    for attempt in range(APPROVAL_TRIES):
        asset = get_asset(key, asset_id)
        state = moderation_of(asset)
        if state == APPROVED:
            return asset, state
        if state in {"Rejected", "Moderated", "Declined"}:
            fail(f"{label}: asset {asset_id} moderation is {state}")
        if attempt == 0 or (attempt + 1) % 5 == 0:
            print(f"wait  {label}: asset {asset_id} ({state})")
        time.sleep(APPROVAL_SLEEP)
    fail(f"timed out waiting for approval of {label} (asset {asset_id}, last state {state})")
    raise SystemExit(1)


def run() -> int:
    key = api_key()
    manifest = load_manifest()
    files_map: dict = manifest["files"]
    results: list[tuple[str, str, int | None, int | None, str]] = []

    for sky, face, png in sky_pngs():
        label = f"{sky}/{png.name}"
        digest = sha256_file(png)
        entry = files_map.get(digest)
        if entry is None:
            for rec in files_map.values():
                if rec.get("sha256") == digest or rec.get("file") == f"{sky}/{png.name}":
                    if rec.get("sha256") == digest:
                        entry = rec
                        break

        if entry and (entry.get("imageId") or entry.get("assetId")):
            asset_id = int(entry.get("assetId") or entry["imageId"])
            image_id = int(entry["imageId"]) if entry.get("imageId") else None
            try:
                asset = get_asset(key, asset_id)
                state = moderation_of(asset)
                image_id = image_id_of(asset) or image_id
                asset_id = int(asset.get("assetId") or asset_id)
            except SystemExit:
                raise
            except Exception as err:
                state = entry.get("moderationState") or "Unknown"
                asset = {}
                print(f"warn  {label}: could not refresh asset {asset_id}: {err}")
            if image_id and state != APPROVED:
                asset, state = wait_until_approved(key, asset_id, label, state)
                image_id = image_id_of(asset) or image_id
            entry.update(
                {
                    "file": f"{sky}/{png.name}",
                    "sky": sky,
                    "face": face,
                    "sha256": digest,
                    "assetId": asset_id,
                    "imageId": image_id,
                    "moderationState": state,
                    "assetType": (asset or {}).get("assetType", entry.get("assetType", ASSET_TYPE)),
                }
            )
            files_map[digest] = entry
            for old in list(files_map):
                if old != digest and files_map[old].get("file") == entry["file"]:
                    del files_map[old]
            results.append((label, "skipped", asset_id, image_id, state))
            print(f"skip  {label}: image {image_id} ({state})")
            save_manifest(manifest)
            continue

        display = f"Extract sky {sky} {face} (procedural)"
        op = post_asset(key, png, display)
        path = op.get("path")
        if not path:
            fail(f"upload {label} returned no operation path: {json.dumps(op)[:300]}")
        print(f"upload {label}: {path}")
        asset = poll_operation(key, path)
        asset_id = None
        raw = asset.get("assetId") or (asset.get("path") or "").rsplit("/", 1)[-1]
        try:
            asset_id = int(raw)
        except (TypeError, ValueError):
            asset_id = None
        image_id = image_id_of(asset)
        state = moderation_of(asset)
        if not asset_id or not image_id:
            results.append((label, "failed", asset_id, image_id, state or "no asset id in operation response"))
            print(f"FAIL  {label}: no image id (moderation {state})")
            save_manifest(manifest)
            time.sleep(UPLOAD_GAP)
            continue
        if state != APPROVED:
            asset, state = wait_until_approved(key, asset_id, label, state)
            image_id = image_id_of(asset) or image_id
        rec = {
            "file": f"{sky}/{png.name}",
            "sky": sky,
            "face": face,
            "sha256": digest,
            "assetId": asset_id,
            "imageId": image_id,
            "assetType": asset.get("assetType") or ASSET_TYPE,
            "moderationState": state,
            "operation": path,
            "uploadedAt": now_iso(),
        }
        files_map[digest] = rec
        results.append((label, "uploaded", asset_id, image_id, state))
        print(f"ok    {label}: image {image_id} ({state})")
        save_manifest(manifest)
        time.sleep(UPLOAD_GAP)

    save_manifest(manifest)

    approved = sum(1 for _l, s, _a, i, st in results if i and st == APPROVED and s == "uploaded")
    skipped = sum(1 for _l, s, _a, i, st in results if i and st == APPROVED and s == "skipped")
    pending = sum(1 for _l, _s, _a, i, st in results if i and st != APPROVED)
    failed = sum(1 for _l, _s, _a, i, _st in results if not i)
    print(
        f"summary: {len(results)} sky faces, {approved} uploaded+approved, "
        f"{skipped} already on file and approved, {pending} pending moderation, "
        f"{failed} failed; manifest {MANIFEST_PATH.relative_to(ROOT).as_posix()}"
    )
    if failed or pending or len(results) != EXPECTED:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(run())
