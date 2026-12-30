"""Uploads approved assets through the Roblox Open Cloud Assets API and records their ids.

python3 games/extract/tools/assets/upload.py <dir> --keys k1,k2|all [--dry-run] [--report out.json]
Needs ROBLOX_API_KEY unless --dry-run. Standard library only.
"""
import argparse, json, os, re, sys, time, uuid
import urllib.error, urllib.request
API = "https://apis.roblox.com/assets/v1/"
USERS = "https://users.roblox.com/v1/usernames/users"
OWNER, OWNER_ID = "systemic_creator", "12118687553"
MANIFEST = "games/extract/shared/src/shared/AssetManifest.luau"
# From https://create.roblox.com/docs/cloud/guides/usage-assets
FORMATS = {".fbx": ("Model", "model/fbx"), ".png": ("Image", "image/png")}
MAX_BYTES = 20 * 1024 * 1024
LICENSES = {"own", "CC0-1.0"}
ENTRY = re.compile(r"^\t(\w+) = \{\n(.*?)^\t\},", re.S | re.M)


class Stop(Exception):
    pass


def parse(text):
    return {m[1]: dict(re.findall(r'(\w+) = "([^"]*)"', m[2])) for m in ENTRY.finditer(text)}


def set_id(text, key, asset_id):
    if not re.fullmatch(r"[1-9]\d*", asset_id):
        raise Stop(f"bad asset id for {key}: {asset_id!r}")
    def sub(m):
        return m[0].replace('id = ""', f'id = "{asset_id}"', 1) if m[1] == key else m[0]
    return ENTRY.sub(sub, text)


def plan(folder, keys, entries):
    files = {os.path.splitext(f)[0]: f for f in sorted(os.listdir(folder)) if os.path.splitext(f)[1] in FORMATS}
    chosen = list(files) if keys == "all" else [k.strip() for k in keys.split(",") if k.strip()]
    if not chosen:
        raise Stop("no assets chosen")
    todo = []
    for k in chosen:
        e = entries.get(k)
        if k not in files or not e:
            raise Stop(f"{k} needs both a file and a manifest entry")
        path = os.path.join(folder, files[k])
        kind, mime = FORMATS[os.path.splitext(path)[1]]
        if e.get("kind") != kind:
            raise Stop(f"{k}: manifest kind is not {kind}")
        if e.get("license") not in LICENSES or not all(e.get(f) for f in ("source", "author", "url", "edits")):
            raise Stop(f"{k}: missing source details or license not allowed")
        if e["license"] != "own" and not e.get("licenseUrl"):
            raise Stop(f"{k}: missing license link")
        if os.path.getsize(path) > MAX_BYTES:
            raise Stop(f"{k}: over 20 MB")
        if e.get("id"):
            print(f"skip {k}: already {e['id']}")
            continue
        todo.append((k, path, kind, mime))
    return todo


def call(url, key=None, data=None, ctype=None):
    headers = {"x-api-key": key} if key else {}
    if ctype:
        headers["Content-Type"] = ctype
    req = urllib.request.Request(url, data=data, headers=headers)
    for attempt in range(4):
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                return json.load(r)
        except urllib.error.HTTPError as err:
            body = err.read().decode("utf-8", "replace")[:500]
            if err.code in (401, 403):
                raise Stop(f"permission denied (HTTP {err.code}): {body}")
            if err.code == 429 and attempt < 3:
                time.sleep(15 * (attempt + 1))
                continue
            raise Stop(f"HTTP {err.code} from {url}: {body}")


def owner_id():
    body = json.dumps({"usernames": [OWNER], "excludeBannedUsers": True}).encode()
    found = call(USERS, data=body, ctype="application/json").get("data", [])
    if not found or str(found[0]["id"]) != OWNER_ID:
        raise Stop(f"could not confirm the user id of {OWNER}")
    return OWNER_ID


def multipart(meta, path, mime):
    b = uuid.uuid4().hex
    with open(path, "rb") as f:
        content = f.read()
    head = (f'--{b}\r\nContent-Disposition: form-data; name="request"\r\n\r\n{json.dumps(meta)}\r\n'
            f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{os.path.basename(path)}"\r\n'
            f"Content-Type: {mime}\r\n\r\n").encode()
    return head + content + f"\r\n--{b}--\r\n".encode(), f"multipart/form-data; boundary={b}"


def upload(api_key, user, k, path, kind, mime, wait=5, tries=60):
    meta = {"assetType": kind, "displayName": f"Rifters {k}", "description": "Rifters asset",
            "creationContext": {"creator": {"userId": user}}}
    data, ctype = multipart(meta, path, mime)
    op = call(API + "assets", api_key, data, ctype)
    where = op.get("path", "")
    for _ in range(tries):
        if op.get("done"):
            break
        if not re.fullmatch(r"operations/[\w-]+", where):
            raise Stop(f"{k}: unexpected operation {where!r}")
        time.sleep(wait)
        op = call(API + where, api_key)
    if not op.get("done"):
        raise Stop(f"{k}: {where} did not finish; check the Creator Dashboard before retrying")
    err = op.get("error") or op.get("status")
    res = op.get("response") or {}
    if err or not res.get("assetId"):
        raise Stop(f"{k}: upload failed: {err or op}")
    return str(res["assetId"]), state(res)


def state(asset):
    return (asset.get("moderationResult") or {}).get("moderationState", "Reviewing").capitalize()


def moderation(api_key, asset_id):
    url = API + f"assets/{asset_id}"
    try:
        return state(call(url + "?readMask=moderationResult", api_key))
    except Stop as err:
        if not str(err).startswith("HTTP 400"):
            raise
        return state(call(url, api_key))


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("folder")
    ap.add_argument("--keys", required=True)
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--manifest", default=MANIFEST)
    ap.add_argument("--report", default="upload-report.json")
    ap.add_argument("--moderation-wait", type=int, default=600)
    a = ap.parse_args(argv)
    with open(a.manifest) as f:
        text = f.read()
    report, failure = {}, None
    try:
        todo = plan(a.folder, a.keys, parse(text))
        if a.dry_run:
            for k, path, kind, _ in todo:
                print(f"would upload {path} as {kind}")
            return 0
        api_key = os.environ.get("ROBLOX_API_KEY")
        if not api_key:
            raise Stop("ROBLOX_API_KEY is not set")
        user = owner_id()
        for k, path, kind, mime in todo:
            asset_id, st = upload(api_key, user, k, path, kind, mime)
            report[k] = {"id": asset_id, "state": st}
            print(f"uploaded {k}: {asset_id} ({st})", flush=True)
        deadline = time.time() + a.moderation_wait
        while time.time() < deadline and any(r["state"] == "Reviewing" for r in report.values()):
            time.sleep(20)
            for r in report.values():
                if r["state"] == "Reviewing":
                    r["state"] = moderation(api_key, r["id"])
    except (Stop, OSError) as err:
        failure = str(err)
        print(f"::error::{failure}")
    for k, r in report.items():
        if r["state"] == "Approved":
            text = set_id(text, k, r["id"])
        else:
            print(f"::warning::{k} ({r['id']}) is {r['state']} and was left out of the manifest")
    with open(a.manifest, "w") as f:
        f.write(text)
    with open(a.report, "w") as f:
        json.dump({"assets": report, "error": failure}, f, indent=1)
    return 1 if failure else 0


if __name__ == "__main__":
    sys.exit(main())
