#!/usr/bin/env python3
"""Upload Extract PNG icon packs as Open Cloud Image assets.

Reuses the same creator and API as the TouchIcons / procedural sound uploads
(docs/audio-assets.md): systemic_creator (user 12118687553),
POST https://apis.roblox.com/assets/v1/assets, then poll operations until done.

Idempotent: each pack keeps its own manifest mapping SHA-256(file) -> image id
so a re-run skips files that have not changed. Re-runs refresh moderation
state. Approved image ids are written into the pack's Luau module; failed or
still-pending glyphs keep a nil / missing id so the existing text or initials
fallback stays.

Usage (repo root):
  # ROBLOX_API_KEY must already be in the environment (e.g. after
  # `source ~/.secrets/roblox.env`). This script never prints the key.
  python3 studio/tools/upload_ui_icons.py          # UI glyphs (default)
  python3 studio/tools/upload_ui_icons.py items    # inventory icons
  python3 studio/tools/upload_item_icons.py        # same as the items pack

preview.png contact sheets are not uploaded.
"""
from __future__ import annotations

import hashlib
import json
import os
import re
import sys
import time
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path
from typing import Callable

import requests

ROOT = Path(__file__).resolve().parents[2]
# Same creator as TouchIcons and the procedural sound uploads (docs/audio-assets.md).
CREATOR_USER_ID = "12118687553"
ASSET_TYPE = "Image"  # texture properties need the Image id, not a Decal container
ASSETS = "https://apis.roblox.com/assets/v1"
POLL_TRIES = 30
POLL_SLEEP = 4
UPLOAD_GAP = 1.0
TIMEOUT = 30
APPROVED = "Approved"


@dataclass(frozen=True)
class Pack:
    name: str
    icons_dir: Path
    manifest_path: Path
    luau_path: Path
    expected_count: int
    display_prefix: str
    description: str
    label: str  # used in the summary line
    update_luau: Callable[[Path, dict[str, int | None], int], None]


def fail(msg: str) -> None:
    print(f"error: {msg}", file=sys.stderr)
    sys.exit(1)


def update_ui_luau(path: Path, name_to_id: dict[str, int | None], expected: int) -> None:
    src = path.read_text(encoding="utf-8")

    def repl(match: re.Match[str]) -> str:
        name = match.group(1)
        file_name = match.group(2)
        ident = name_to_id.get(name)
        if ident is None:
            return f'\t{name} = {{ file = "{file_name}", id = nil }},'
        return f'\t{name} = {{ file = "{file_name}", id = {ident} }},'

    new, n = re.subn(
        r'\t([A-Za-z_][A-Za-z0-9_]*) = \{ file = "([^"]+)", id = [^}]+ \},',
        repl,
        src,
    )
    if n != expected:
        fail(f"{path.name}: expected to rewrite {expected} rows, rewrote {n}")
    header = (
        "--!strict\n"
        "-- Image ids of the uploaded art/ui-icons PNGs (Open Cloud Image assets owned by systemic_creator).\n"
        "-- Set an id to nil to fall back to the text title. See art/ui-icons/README.md.\n"
    )
    new = re.sub(r"^--!strict\n(?:--[^\n]*\n)+", header, new, count=1)
    path.write_text(new, encoding="utf-8")


def update_item_luau(path: Path, name_to_id: dict[str, int | None], expected: int) -> None:
    src = path.read_text(encoding="utf-8")
    files_block = re.search(r"local files: \{ \[string\]: string \} = \{([^}]*)\}", src, re.S)
    if not files_block:
        fail(f"{path.name}: could not find the files table")
    order = re.findall(r"\t([A-Za-z_][A-Za-z0-9_]*) = ", files_block.group(1))
    if len(order) != expected:
        fail(f"{path.name}: files table has {len(order)} entries, expected {expected}")
    rows = []
    for name in order:
        ident = name_to_id.get(name)
        if ident is not None:
            rows.append(f"\t{name} = {ident},")
    inner = ("\n".join(rows) + "\n") if rows else ""
    new_table = "local icons: { [string]: number } = {" + (f"\n{inner}" if inner else "") + "}"
    new, n = re.subn(
        r"local icons: \{ \[string\]: number \} = \{[^}]*\}",
        new_table,
        src,
        count=1,
    )
    if n != 1:
        fail(f"{path.name}: could not rewrite the icons table")
    header = (
        "--!strict\n"
        "-- Image ids of the uploaded art/item-icons PNGs (Open Cloud Image assets owned by systemic_creator).\n"
        "-- Source filenames stay in `files`. Omit an id (or leave it unset) to keep the initials fallback.\n"
        "-- See art/item-icons/README.md. Never invent an id.\n"
    )
    new = re.sub(r"^--!strict\n(?:--[^\n]*\n)+", header, new, count=1)
    path.write_text(new, encoding="utf-8")


PACKS: dict[str, Pack] = {
    "ui": Pack(
        name="ui",
        icons_dir=ROOT / "games/extract/art/ui-icons",
        manifest_path=ROOT / "games/extract/art/ui-icons/upload-manifest.json",
        luau_path=ROOT / "games/extract/shared/src/shared/UiIcons.luau",
        expected_count=26,
        display_prefix="Extract UI",
        description=(
            "Original Extract UI glyph (white stroke, transparent background). "
            "Authored for Extract; no third-party art."
        ),
        label="glyphs",
        update_luau=update_ui_luau,
    ),
    "items": Pack(
        name="items",
        icons_dir=ROOT / "games/extract/art/item-icons",
        manifest_path=ROOT / "games/extract/art/item-icons/upload-manifest.json",
        luau_path=ROOT / "games/extract/shared/src/shared/ItemIcons.luau",
        expected_count=75,
        display_prefix="Extract item",
        description=(
            "Original Extract inventory icon (colored silhouette, transparent background). "
            "Authored for Extract; no third-party art."
        ),
        label="item icons",
        update_luau=update_item_luau,
    ),
}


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


def load_manifest(pack: Pack) -> dict:
    if not pack.manifest_path.is_file():
        return {"creatorUserId": CREATOR_USER_ID, "assetType": ASSET_TYPE, "files": {}}
    data = json.loads(pack.manifest_path.read_text(encoding="utf-8"))
    data.setdefault("files", {})
    return data


def save_manifest(pack: Pack, data: dict) -> None:
    data["creatorUserId"] = CREATOR_USER_ID
    data["assetType"] = ASSET_TYPE
    pack.manifest_path.write_text(json.dumps(data, indent=2, sort_keys=False) + "\n", encoding="utf-8")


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


def post_asset(key: str, pack: Pack, png: Path, display_name: str) -> dict:
    request = {
        "assetType": ASSET_TYPE,
        "displayName": display_name,
        "description": pack.description,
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
            fail(f"upload {png.name} failed: {http_error_text(err)}")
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
    image; texture properties need the image id (TouchIcons / audio-assets.md).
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
            headers={"User-Agent": "rbx-dev-studio-upload-icons"},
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


def icon_pngs(pack: Pack) -> list[Path]:
    files = sorted(p for p in pack.icons_dir.glob("*.png") if p.name != "preview.png")
    if len(files) != pack.expected_count:
        fail(f"expected {pack.expected_count} PNGs in {pack.icons_dir}, found {len(files)}")
    return files


def now_iso() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def parse_pack(argv: list[str]) -> Pack:
    args = [a for a in argv if not a.startswith("-")]
    if not args:
        return PACKS["ui"]
    name = args[0]
    if name not in PACKS:
        fail(f"unknown pack {name!r}; expected one of: {', '.join(PACKS)}")
    return PACKS[name]


def run_pack(pack: Pack) -> int:
    key = api_key()
    manifest = load_manifest(pack)
    files_map: dict = manifest["files"]
    results: list[tuple[str, str, int | None, str]] = []

    for png in icon_pngs(pack):
        name = png.stem
        digest = sha256_file(png)
        entry = files_map.get(digest)
        if entry is None:
            for rec in files_map.values():
                if rec.get("sha256") == digest:
                    entry = rec
                    break

        if entry and entry.get("imageId"):
            asset = None
            asset_id = int(entry.get("assetId") or entry["imageId"])
            try:
                asset = get_asset(key, asset_id)
                state = moderation_of(asset)
                image_id = image_id_of(asset) or int(entry["imageId"])
            except SystemExit:
                raise
            except Exception as err:
                state = entry.get("moderationState") or "Unknown"
                image_id = int(entry["imageId"])
                print(f"warn  {png.name}: could not refresh asset {asset_id}: {err}")
            entry.update(
                {
                    "file": png.name,
                    "sha256": digest,
                    "assetId": int(entry.get("assetId") or image_id),
                    "imageId": image_id,
                    "moderationState": state,
                    "assetType": (asset or {}).get("assetType", entry.get("assetType", ASSET_TYPE)),
                }
            )
            files_map[digest] = entry
            for old in list(files_map):
                if old != digest and files_map[old].get("file") == png.name:
                    del files_map[old]
            results.append((name, "skipped", image_id, state))
            print(f"skip  {png.name}: image {image_id} ({state})")
            continue

        display = f"{pack.display_prefix} {name}"
        op = post_asset(key, pack, png, display)
        path = op.get("path")
        if not path:
            fail(f"upload {png.name} returned no operation path: {json.dumps(op)[:300]}")
        print(f"upload {png.name}: {path}")
        asset = poll_operation(key, path)
        image_id = image_id_of(asset)
        state = moderation_of(asset)
        raw_id = asset.get("assetId")
        try:
            asset_id = int(raw_id)
        except (TypeError, ValueError):
            asset_id = image_id
        if not image_id:
            results.append((name, "failed", None, "no image id in operation response"))
            print(f"FAIL  {png.name}: no image id (moderation {state})")
            time.sleep(UPLOAD_GAP)
            continue
        rec = {
            "file": png.name,
            "sha256": digest,
            "assetId": asset_id,
            "imageId": image_id,
            "assetType": asset.get("assetType") or ASSET_TYPE,
            "moderationState": state,
            "operation": path,
            "uploadedAt": now_iso(),
        }
        files_map[digest] = rec
        results.append((name, "uploaded", image_id, state))
        print(f"ok    {png.name}: image {image_id} ({state})")
        time.sleep(UPLOAD_GAP)

    save_manifest(pack, manifest)

    approved = sum(1 for _n, s, i, st in results if i and st == APPROVED and s == "uploaded")
    skipped = sum(1 for _n, s, i, st in results if i and st == APPROVED and s == "skipped")
    pending = sum(1 for _n, _s, i, st in results if i and st != APPROVED)
    failed = sum(1 for _n, _s, i, _st in results if not i)
    name_to_id = {
        name: image_id if (image_id and state == APPROVED) else None
        for name, _status, image_id, state in results
    }
    pack.update_luau(pack.luau_path, name_to_id, pack.expected_count)
    wired = sum(1 for v in name_to_id.values() if v)
    print(
        f"summary: {len(results)} {pack.label}, {approved} uploaded+approved, "
        f"{skipped} already on file and approved, {pending} pending moderation, "
        f"{failed} failed; {wired} ids written to {pack.luau_path.name}"
    )
    return 1 if failed else 0


def main(argv: list[str] | None = None) -> int:
    pack = parse_pack(sys.argv[1:] if argv is None else argv)
    return run_pack(pack)


if __name__ == "__main__":
    sys.exit(main())
