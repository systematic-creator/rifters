#!/usr/bin/env python3
"""Run read-only Lua smoke checks in the four existing Extract Dev places."""

import argparse
import json
import os
from pathlib import Path
import re
import sys
import time
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode
from urllib.request import HTTPRedirectHandler, Request, build_opener

ORIGIN = "https://apis.roblox.com/cloud/v2/"
DEV = "10781154263"
PLACES = {
    "hub": "86461897014183",
    "slasher_town": "101203462784230",
    "forest_cabin": "108261530688573",
    "dust_creek": "119437572634299",
}
SCRIPT = Path(__file__).with_name("extract_smoke.luau")
MARKER = "EXTRACT_SMOKE_OK"
UPLOAD_SCOPE = "universe.place.luau-execution-session:write"
READ_SCOPE = "universe.place.luau-execution-session:read"


class SmokeError(Exception):
    pass


class AuthError(SmokeError):
    pass


class RefuseRedirects(HTTPRedirectHandler):
    """Do not forward anything carrying the API key to a redirect target."""

    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def create_path(label):
    return f"universes/{DEV}/places/{PLACES[label]}/luau-execution-session-tasks"


def checked_task_path(path, label):
    prefix = f"universes/{DEV}/places/{PLACES[label]}/"
    pattern = re.escape(prefix) + r"(?:versions/\d+/)?(?:luau-execution-session-tasks/|luau-execution-sessions/[\w-]+/tasks/)[\w-]+"
    if not isinstance(path, str) or not re.fullmatch(pattern, path, re.ASCII):
        raise SmokeError("Open Cloud returned an unexpected task path for Dev.")
    return path


def request_json(path, key, *, body=None):
    data = json.dumps(body).encode() if body is not None else None
    request = Request(
        ORIGIN + path,
        data=data,
        headers={"x-api-key": key, "content-type": "application/json"},
        method="POST" if data is not None else "GET",
    )
    client = build_opener(RefuseRedirects())
    for attempt in range(4):
        try:
            with client.open(request, timeout=15) as response:
                payload = json.load(response)
                if not isinstance(payload, dict):
                    raise SmokeError("Open Cloud returned an unexpected JSON response.")
                return payload
        except HTTPError as error:
            code = error.code
            if code in (401, 403):
                scope = UPLOAD_SCOPE if data is not None else READ_SCOPE
                raise AuthError(f"Open Cloud HTTP {code}; verify the Dev key and {scope}.") from None
            # A rate-limit response did not create a task. Never retry an
            # ambiguous POST connection/5xx error that might have created one.
            if attempt < 3 and (code == 429 or (data is None and code in (502, 503, 504))):
                time.sleep(2 ** attempt)
                continue
            raise SmokeError(f"Open Cloud returned HTTP {code}.") from None
        except (URLError, TimeoutError, OSError):
            raise SmokeError("Open Cloud request timed out or could not connect.") from None
        except ValueError:
            raise SmokeError("Open Cloud returned invalid JSON.") from None
    raise SmokeError("Open Cloud retries exhausted.")


def verify_report(task, label):
    output = task.get("output")
    results = output.get("results") if isinstance(output, dict) else None
    if (
        task.get("state") != "COMPLETE"
        or not isinstance(results, list)
        or len(results) != 3
        or results[:2] != [MARKER, label]
        or type(results[2]) not in (int, float)
        or not (results[2] >= 1 and results[2] % 1 == 0)
    ):
        raise SmokeError("Task did not report successful smoke assertions for this place.")
    return int(results[2])


def has_success_log(payload, label):
    marker = f"{MARKER} {label}"
    chunks = payload.get("luauExecutionSessionTaskLogs", [])
    if not isinstance(chunks, list):
        raise SmokeError("Open Cloud returned invalid task logs.")
    for chunk in chunks:
        if not isinstance(chunk, dict):
            raise SmokeError("Open Cloud returned an invalid log chunk.")
        messages = chunk.get("messages", [])
        if isinstance(messages, list) and marker in messages:
            return True
    return False


def verify_logs(path, label, key):
    page = None
    for _ in range(20):
        suffix = "?" + urlencode({"pageToken": page}) if page else ""
        response = request_json(path + "/logs" + suffix, key)
        if has_success_log(response, label):
            return
        page = response.get("nextPageToken")
        if not isinstance(page, str) or not page:
            break
    raise SmokeError("Smoke success was not found in the task logs.")


def run_place(label, script, key):
    result = request_json(create_path(label), key, body={"script": script, "timeout": "120s"})
    path = checked_task_path(result.get("path"), label)
    print(f"{label}: submitted Dev task ({path})", flush=True)
    stop = time.monotonic() + 240
    while result.get("state") in ("QUEUED", "PROCESSING"):
        if time.monotonic() >= stop:
            raise SmokeError("Dev smoke did not finish before the poll deadline.")
        time.sleep(6)
        result = request_json(path, key)
    if result.get("state") in ("FAILED", "CANCELLED"):
        # Do not echo untrusted response bodies, task scripts, or arbitrary logs.
        raise SmokeError("Engine task failed or was cancelled; inspect its logs in Roblox.")
    count = verify_report(result, label)
    verify_logs(path, label, key)
    print(f"{label}: passed ({count} supported spawn locations).", flush=True)


def check_ci_target():
    expected = {
        "RBX_EXTRACT_UNIVERSE_ID_DEV": DEV,
        "RBX_EXTRACT_HUB_DEV_PLACE_ID": PLACES["hub"],
        **{f"RBX_EXTRACT_MAP_{n.upper()}_DEV_PLACE_ID": p for n, p in PLACES.items() if n != "hub"},
    }
    for variable, pinned_id in expected.items():
        if os.environ.get(variable) != pinned_id:
            raise SmokeError(f"{variable} is missing or does not match Extract Dev.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--place", choices=PLACES, help="Check just one place (default: all four)")
    parser.add_argument("--dry-run", action="store_true", help="Print planned targets without making requests")
    parser.add_argument("--ci-target", action="store_true", help="Require Dev publish variables to match")
    args = parser.parse_args()
    labels = [args.place] if args.place else list(PLACES)
    try:
        if args.ci_target:
            check_ci_target()
        if args.dry_run:
            for label in labels:
                print(f"{label}: POST {ORIGIN}{create_path(label)} (dry run; no task sent)")
            return 0
        key = os.environ.get("ROBLOX_API_KEY")
        if not key:
            raise AuthError("ROBLOX_API_KEY is missing; no Dev smoke was run.")
        script = SCRIPT.read_text(encoding="utf-8")
        for label in labels:
            try:
                run_place(label, script, key)
            except SmokeError as error:
                raise SmokeError(f"{label}: {error}") from None
        return 0
    except (SmokeError, OSError) as error:
        print(f"Dev smoke failed: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
