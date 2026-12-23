#!/usr/bin/env python3
"""Run a read-only Luau smoke script in a published Roblox place via Open Cloud Luau Execution.

Uses the stable Luau Execution v2 API (one-shot tasks, up to 5 minutes, 10 concurrent per
place). The beta Game Server API (Team Test / Team Create servers) is for multi-step
sessions and is not needed for a one-shot smoke check.

    python3 studio/tools/cloud_smoke_test.py --universe-id 10781154263 \\
        --place-id 86461897014183 --place-name hub \\
        --script games/extract/tools/cloud_smoke/hub_smoke.luau

The API key is read from the ROBLOX_API_KEY environment variable and is never printed.
The key needs the Creator Hub scopes "universe.place.luau-execution-session" read and write.
Exit code 0 only when the task completes and the script returns a summary with ok = true.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
import time
from typing import Any, Callable
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode
from urllib.request import HTTPRedirectHandler, Request, build_opener

BASE = "https://apis.roblox.com/cloud/v2/"
WRITE_SCOPE = "universe.place.luau-execution-session:write"
READ_SCOPE = "universe.place.luau-execution-session:read"
PENDING_STATES = ("QUEUED", "PROCESSING")
TERMINAL_STATES = ("COMPLETE", "FAILED", "CANCELLED")
MAX_SCRIPT_BYTES = 4 * 1024 * 1024
TASK_PATH = re.compile(
    r"universes/(\d+)/places/(\d+)/(?:versions/\d+/)?"
    r"(?:luau-execution-session-tasks/[\w-]+|luau-execution-sessions/[\w-]+/tasks/[\w-]+)",
    re.ASCII,
)
# Calls that would persist changes or write player data. Smoke scripts must stay read-only.
FORBIDDEN_CALLS = (
    "SavePlaceAsync",
    "SetAsync",
    "UpdateAsync",
    "RemoveAsync",
    "IncrementAsync",
    "PublishAsync",
)


class SmokeError(Exception):
    """The smoke check could not be completed or did not pass."""


class AuthError(SmokeError):
    """The API key is missing, invalid, or lacks the Luau Execution scopes."""


class _RefuseRedirects(HTTPRedirectHandler):
    """Never forward a request carrying the API key to a redirect target."""

    def redirect_request(self, req, fp, code, msg, headers, newurl):  # noqa: D401
        return None


def scope_message(status: int, write: bool) -> str:
    scope = WRITE_SCOPE if write else READ_SCOPE
    what = "missing or invalid" if status == 401 else "not allowed for this universe/place or missing a scope"
    return (
        f"Open Cloud returned HTTP {status}: the ROBLOX_API_KEY is {what}. "
        f"In Creator Hub (Credentials > API key) enable the scope "
        f"'universe.place.luau-execution-session' with both Read ({READ_SCOPE}) and "
        f"Write ({WRITE_SCOPE}) for this experience; this request needs {scope}. "
        "Also check the key's IP allow list and expiry."
    )


def make_transport(api_key: str) -> Callable[..., dict[str, Any]]:
    """Return request(method, path, body=None, query=None) -> parsed JSON."""
    opener = build_opener(_RefuseRedirects())

    def request(method: str, path: str, body: dict | None = None, query: dict | None = None) -> dict[str, Any]:
        url = BASE + path + ("?" + urlencode(query) if query else "")
        data = json.dumps(body).encode("utf-8") if body is not None else None
        headers = {"x-api-key": api_key, "Accept": "application/json"}
        if data is not None:
            headers["Content-Type"] = "application/json"
        delay = 2.0
        for attempt in range(5):
            req = Request(url, data=data, headers=headers, method=method)
            try:
                with opener.open(req, timeout=30) as response:
                    payload = json.loads(response.read().decode("utf-8") or "{}")
                if not isinstance(payload, dict):
                    raise SmokeError("Open Cloud returned an unexpected JSON response.")
                return payload
            except HTTPError as error:
                if error.code in (401, 403):
                    raise AuthError(scope_message(error.code, method == "POST")) from None
                # Retry rate limits, and transient GET failures. Never re-send a POST after a
                # 5xx or a dropped connection: the task may already have been created.
                retryable = error.code == 429 or (method == "GET" and error.code in (500, 502, 503, 504))
                if retryable and attempt < 4:
                    time.sleep(delay)
                    delay *= 2
                    continue
                raise SmokeError(f"Open Cloud returned HTTP {error.code} for {method}.") from None
            except (URLError, TimeoutError, OSError):
                if method == "GET" and attempt < 4:
                    time.sleep(delay)
                    delay *= 2
                    continue
                raise SmokeError(f"Open Cloud {method} request timed out or could not connect.") from None
            except ValueError:
                raise SmokeError("Open Cloud returned invalid JSON.") from None
        raise SmokeError("Open Cloud retries exhausted.")

    return request


def read_script(path: str) -> str:
    try:
        with open(path, encoding="utf-8") as handle:
            script = handle.read()
    except OSError as error:
        raise SmokeError(f"Cannot read script {path}: {error.strerror}.") from None
    if not script.strip():
        raise SmokeError(f"Script {path} is empty.")
    if len(script.encode("utf-8")) > MAX_SCRIPT_BYTES:
        raise SmokeError(f"Script {path} is larger than the 4 MB Luau Execution limit.")
    for call in FORBIDDEN_CALLS:
        if re.search(r"\b" + call + r"\b", script):
            raise SmokeError(f"Script {path} calls {call}; cloud smoke scripts must be read-only.")
    return script


def check_id(value: str, name: str) -> str:
    if not re.fullmatch(r"[0-9]{1,20}", value or ""):
        raise SmokeError(f"{name} must be a numeric Roblox id.")
    return value


def create_path(universe_id: str, place_id: str) -> str:
    return f"universes/{universe_id}/places/{place_id}/luau-execution-session-tasks"


def checked_task_path(path: Any, universe_id: str, place_id: str) -> str:
    match = TASK_PATH.fullmatch(path) if isinstance(path, str) else None
    if not match or match.group(1) != universe_id or match.group(2) != place_id:
        raise SmokeError("Open Cloud returned an unexpected task path.")
    return path


def build_payload(script: str, timeout: float) -> dict[str, Any]:
    # Leave headroom under the API's 5 minute maximum.
    seconds = int(max(30, min(290, timeout - 10)))
    return {"script": script, "timeout": f"{seconds}s"}


def poll_task(
    request: Callable[..., dict[str, Any]],
    path: str,
    deadline: float,
    sleep: Callable[[float], None] = time.sleep,
    clock: Callable[[], float] = time.monotonic,
) -> dict[str, Any]:
    delay = 2.0
    while True:
        task = request("GET", path, query={"view": "FULL"})
        state = task.get("state")
        if state in TERMINAL_STATES:
            return task
        if state not in PENDING_STATES:
            raise SmokeError(f"Open Cloud reported an unknown task state {state!r}.")
        if clock() + delay > deadline:
            raise SmokeError("The Luau Execution task did not finish before the timeout.")
        sleep(delay)
        delay = min(delay * 1.5, 10.0)


def fetch_logs(request: Callable[..., dict[str, Any]], path: str) -> list[tuple[str, str]]:
    """Return [(messageType, message)] from the task logs, following pagination."""
    lines: list[tuple[str, str]] = []
    token = None
    for _ in range(20):
        query = {"view": "STRUCTURED"}
        if token:
            query["pageToken"] = token
        page = request("GET", path + "/logs", query=query)
        chunks = page.get("luauExecutionSessionTaskLogs") or []
        if not isinstance(chunks, list):
            raise SmokeError("Open Cloud returned invalid task logs.")
        for chunk in chunks:
            if not isinstance(chunk, dict):
                continue
            structured = chunk.get("structuredMessages")
            if isinstance(structured, list) and structured:
                for item in structured:
                    if isinstance(item, dict):
                        lines.append((str(item.get("messageType") or "OUTPUT"), str(item.get("message") or "")))
                continue
            messages = chunk.get("messages")
            if isinstance(messages, list):
                lines.extend(("OUTPUT", str(m)) for m in messages)
            elif isinstance(messages, str):
                lines.extend(("OUTPUT", m) for m in messages.splitlines())
        token = page.get("nextPageToken")
        if not isinstance(token, str) or not token:
            break
    return lines


def parse_summary(task: dict[str, Any]) -> dict[str, Any]:
    output = task.get("output")
    results = output.get("results") if isinstance(output, dict) else None
    if not isinstance(results, list) or not results:
        raise SmokeError("The task returned no summary from the smoke script.")
    summary = results[0]
    if isinstance(summary, str):
        try:
            summary = json.loads(summary)
        except ValueError:
            raise SmokeError("The smoke script returned a non-JSON summary.") from None
    if not isinstance(summary, dict) or not isinstance(summary.get("ok"), bool):
        raise SmokeError("The smoke script summary is missing a boolean 'ok' field.")
    return summary


def describe_summary(summary: dict[str, Any]) -> str:
    checks = summary.get("checks")
    errors = summary.get("errors")
    passed = 0
    total = 0
    if isinstance(checks, list):
        total = len(checks)
        passed = sum(1 for c in checks if isinstance(c, dict) and c.get("ok") is True)
    elif isinstance(checks, dict):
        total = len(checks)
        passed = sum(1 for v in checks.values() if v is True or (isinstance(v, dict) and v.get("ok") is True))
    text = f"{passed}/{total} checks passed"
    if isinstance(errors, list) and errors:
        text += "; errors: " + " | ".join(str(e) for e in errors)
    return text


def run(
    universe_id: str,
    place_id: str,
    script_path: str,
    place_name: str | None = None,
    timeout: float = 300.0,
    dry_run: bool = False,
    request: Callable[..., dict[str, Any]] | None = None,
    api_key: str | None = None,
    sleep: Callable[[float], None] = time.sleep,
    clock: Callable[[], float] = time.monotonic,
    out: Callable[[str], None] = print,
) -> int:
    label = place_name or place_id
    try:
        check_id(universe_id, "--universe-id")
        check_id(place_id, "--place-id")
        if timeout <= 0:
            raise SmokeError("--timeout must be positive.")
        script = read_script(script_path)
        payload = build_payload(script, timeout)
        path = create_path(universe_id, place_id)
        if dry_run:
            out(
                f"{label}: dry run OK; would POST {BASE}{path} "
                f"(script {script_path}, {len(script.encode('utf-8'))} bytes, task timeout {payload['timeout']}); "
                "no request sent."
            )
            return 0
        if request is None:
            key = api_key if api_key is not None else os.environ.get("ROBLOX_API_KEY", "")
            if not key.strip():
                raise AuthError("ROBLOX_API_KEY is not set; no cloud smoke task was sent.")
            request = make_transport(key.strip())

        deadline = clock() + timeout
        created = request("POST", path, body=payload)
        task_path = checked_task_path(created.get("path"), universe_id, place_id)
        out(f"{label}: submitted Luau Execution task {task_path}")
        task = created if created.get("state") in TERMINAL_STATES else poll_task(request, task_path, deadline, sleep, clock)
        state = task.get("state")

        try:
            logs = fetch_logs(request, task_path)
        except SmokeError as error:
            logs = []
            out(f"{label}: could not read task logs ({error})")
        for kind, message in logs:
            out(f"{label}: log [{kind}] {message}")

        if state != "COMPLETE":
            error = task.get("error") if isinstance(task.get("error"), dict) else {}
            detail = f"{error.get('code', 'unknown')}: {error.get('message', '')}".strip()
            raise SmokeError(f"task ended in state {state} ({detail}).")
        summary = parse_summary(task)
        out(f"{label}: summary {json.dumps(summary, sort_keys=True)}")
        if summary.get("ok") is not True:
            raise SmokeError(f"smoke checks failed: {describe_summary(summary)}")
        out(f"{label}: PASSED ({describe_summary(summary)})")
        return 0
    except SmokeError as error:
        print(f"{label}: cloud smoke FAILED: {error}", file=sys.stderr)
        return 1


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--universe-id", required=True, help="Roblox universe (experience) id")
    parser.add_argument("--place-id", required=True, help="Roblox place id inside that universe")
    parser.add_argument("--script", required=True, help="Path to the read-only .luau smoke script")
    parser.add_argument("--place-name", help="Label used in output (e.g. hub, slasher_town)")
    parser.add_argument("--timeout", type=float, default=300.0, help="Overall seconds to wait (default 300)")
    parser.add_argument("--dry-run", action="store_true", help="Validate inputs and payload without any network call")
    args = parser.parse_args(argv)
    return run(
        args.universe_id,
        args.place_id,
        args.script,
        place_name=args.place_name,
        timeout=args.timeout,
        dry_run=args.dry_run,
    )


if __name__ == "__main__":
    sys.exit(main())
