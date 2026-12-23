"""No-network unit tests for studio/tools/cloud_smoke_test.py (Open Cloud Luau Execution smoke runner)."""

from contextlib import redirect_stderr, redirect_stdout
import io
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch
from urllib.error import HTTPError

sys.path.insert(0, str(Path(__file__).resolve().parent))

import cloud_smoke_test as smoke  # noqa: E402

UNIVERSE = "10781154263"
PLACE = "86461897014183"
TASK = f"universes/{UNIVERSE}/places/{PLACE}/versions/3/luau-execution-sessions/s1/tasks/t1"
TOOLS = Path(__file__).resolve().parents[2] / "games" / "extract" / "tools" / "cloud_smoke"


class FakeOpener:
    def __init__(self, fn):
        self.open = fn


class FakeClock:
    def __init__(self):
        self.now = 0.0
        self.sleeps = []

    def __call__(self):
        return self.now

    def sleep(self, seconds):
        self.sleeps.append(seconds)
        self.now += seconds


class FakeRequest:
    def __init__(self, replies):
        self.replies = list(replies)
        self.calls = []

    def __call__(self, method, path, body=None, query=None):
        self.calls.append((method, path, body, query))
        reply = self.replies.pop(0)
        if isinstance(reply, Exception):
            raise reply
        return reply


def summary(ok=True):
    return {
        "ok": ok,
        "place": "hub",
        "kind": "hub",
        "checks": [{"name": "a", "ok": ok, "detail": ""}, {"name": "b", "ok": True, "detail": ""}],
        "errors": [] if ok else ["a: boom"],
    }


def run_with(request, script, clock=None, **kwargs):
    clock = clock or FakeClock()
    out, err = io.StringIO(), io.StringIO()
    with redirect_stdout(out), redirect_stderr(err):
        code = smoke.run(
            UNIVERSE, PLACE, str(script), place_name="hub", request=request,
            sleep=clock.sleep, clock=clock, **kwargs
        )
    return code, out.getvalue(), err.getvalue(), clock


class CloudSmokeTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.script = Path(self.tmp.name) / "smoke.luau"
        self.script.write_text("return { ok = true }\n", encoding="utf-8")

    def tearDown(self):
        self.tmp.cleanup()

    def test_submission_payload_and_polling_to_complete(self):
        request = FakeRequest([
            {"path": TASK, "state": "QUEUED"},
            {"path": TASK, "state": "PROCESSING"},
            {"path": TASK, "state": "COMPLETE", "output": {"results": [summary()]}},
            {"luauExecutionSessionTaskLogs": [{"structuredMessages": [
                {"message": "CLOUD_SMOKE hub hub: OK", "messageType": "OUTPUT"}]}]},
        ])
        code, out, err, clock = run_with(request, self.script)
        self.assertEqual(code, 0, err)
        method, path, body, _ = request.calls[0]
        self.assertEqual(method, "POST")
        self.assertEqual(path, f"universes/{UNIVERSE}/places/{PLACE}/luau-execution-session-tasks")
        self.assertEqual(body["script"], "return { ok = true }\n")
        self.assertEqual(body["timeout"], "290s")
        self.assertEqual(request.calls[1][0:2], ("GET", TASK))
        self.assertEqual(request.calls[3][1], TASK + "/logs")
        self.assertEqual(request.calls[3][3]["view"], "STRUCTURED")
        self.assertIn("PASSED", out)
        self.assertIn("CLOUD_SMOKE hub hub: OK", out)
        self.assertEqual(len(clock.sleeps), 1)

    def test_accepts_task_path_without_session(self):
        path = f"universes/{UNIVERSE}/places/{PLACE}/luau-execution-session-tasks/abc"
        self.assertEqual(smoke.checked_task_path(path, UNIVERSE, PLACE), path)
        for bad in ("https://evil.invalid/x", TASK.replace(PLACE, "1"), "../" + TASK, None):
            with self.subTest(bad=bad), self.assertRaises(smoke.SmokeError):
                smoke.checked_task_path(bad, UNIVERSE, PLACE)

    def test_failed_task_state_exits_nonzero(self):
        request = FakeRequest([
            {"path": TASK, "state": "QUEUED"},
            {"path": TASK, "state": "FAILED", "error": {"code": "SCRIPT_ERROR", "message": "boom"}},
            {"luauExecutionSessionTaskLogs": []},
        ])
        code, _, err, _ = run_with(request, self.script)
        self.assertEqual(code, 1)
        self.assertIn("FAILED", err)
        self.assertIn("SCRIPT_ERROR", err)

    def test_cancelled_task_exits_nonzero(self):
        request = FakeRequest([
            {"path": TASK, "state": "CANCELLED"},
            {},
        ])
        code, _, err, _ = run_with(request, self.script)
        self.assertEqual(code, 1)
        self.assertIn("CANCELLED", err)

    def test_complete_but_summary_not_ok_fails(self):
        request = FakeRequest([
            {"path": TASK, "state": "COMPLETE", "output": {"results": [summary(ok=False)]}},
            {"luauExecutionSessionTaskLogs": [{"messages": ["CLOUD_SMOKE error: a: boom"]}]},
        ])
        code, out, err, _ = run_with(request, self.script)
        self.assertEqual(code, 1)
        self.assertIn("a: boom", err)
        self.assertIn("1/2 checks passed", err)

    def test_missing_summary_fails(self):
        request = FakeRequest([
            {"path": TASK, "state": "COMPLETE", "output": {"results": []}},
            {},
        ])
        code, _, err, _ = run_with(request, self.script)
        self.assertEqual(code, 1)
        self.assertIn("no summary", err)

    def test_paginated_logs(self):
        request = FakeRequest([
            {"luauExecutionSessionTaskLogs": [{"messages": ["one", "two"]}], "nextPageToken": "p 2"},
            {"luauExecutionSessionTaskLogs": [{"messages": "three"}]},
        ])
        logs = smoke.fetch_logs(request, TASK)
        self.assertEqual([m for _, m in logs], ["one", "two", "three"])
        self.assertEqual(request.calls[1][3]["pageToken"], "p 2")

    def test_poll_timeout(self):
        request = FakeRequest([{"path": TASK, "state": "QUEUED"}] + [{"state": "PROCESSING"}] * 200 + [{}])
        code, _, err, clock = run_with(request, self.script, timeout=60)
        self.assertEqual(code, 1)
        self.assertIn("timeout", err)
        self.assertLessEqual(clock.now, 60)
        self.assertGreater(clock.sleeps[-1], clock.sleeps[0])  # backoff grows

    def test_403_on_submit_names_scopes(self):
        request = FakeRequest([smoke.AuthError(smoke.scope_message(403, True))])
        code, _, err, _ = run_with(request, self.script)
        self.assertEqual(code, 1)
        self.assertIn("HTTP 403", err)
        self.assertIn("universe.place.luau-execution-session:read", err)
        self.assertIn("universe.place.luau-execution-session:write", err)

    def test_transport_maps_401_and_403_without_leaking_key(self):
        for status in (401, 403):
            def fake_open(req, timeout=None, status=status):
                raise HTTPError(req.full_url, status, "denied", {}, io.BytesIO(b"{}"))

            with patch.object(smoke, "build_opener", return_value=FakeOpener(fake_open)):
                transport = smoke.make_transport("super-secret-test-key")
                with self.assertRaises(smoke.AuthError) as ctx:
                    transport("POST", "universes/1/places/2/luau-execution-session-tasks", body={"script": "x"})
            self.assertIn(f"HTTP {status}", str(ctx.exception))
            self.assertIn("universe.place.luau-execution-session", str(ctx.exception))
            self.assertNotIn("super-secret-test-key", str(ctx.exception))

    def test_transport_sends_api_key_header(self):
        seen = {}

        class Resp(io.BytesIO):
            def __enter__(self):
                return self

            def __exit__(self, *a):
                return False

        def fake_open(req, timeout=None):
            seen["key"] = req.get_header("X-api-key")
            seen["method"] = req.get_method()
            seen["url"] = req.full_url
            return Resp(b'{"path": "p", "state": "QUEUED"}')

        with patch.object(smoke, "build_opener", return_value=FakeOpener(fake_open)):
            transport = smoke.make_transport("k")
            result = transport("POST", "universes/1/places/2/luau-execution-session-tasks", body={"script": "x"})
        self.assertEqual(result["state"], "QUEUED")
        self.assertEqual(seen["key"], "k")
        self.assertEqual(seen["method"], "POST")
        self.assertTrue(seen["url"].startswith(smoke.BASE))

    def test_missing_key_fails_cleanly(self):
        out, err = io.StringIO(), io.StringIO()
        with patch.dict(os.environ, {}, clear=False), redirect_stdout(out), redirect_stderr(err):
            os.environ.pop("ROBLOX_API_KEY", None)
            code = smoke.run(UNIVERSE, PLACE, str(self.script))
        self.assertEqual(code, 1)
        self.assertIn("ROBLOX_API_KEY is not set", err.getvalue())

    def test_dry_run_makes_no_request(self):
        def explode(*a, **k):
            raise AssertionError("network used during dry run")

        with patch.object(smoke, "make_transport", side_effect=explode):
            out, err = io.StringIO(), io.StringIO()
            with redirect_stdout(out), redirect_stderr(err):
                code = smoke.main([
                    "--universe-id", UNIVERSE, "--place-id", PLACE, "--place-name", "hub",
                    "--script", str(self.script), "--dry-run",
                ])
        self.assertEqual(code, 0, err.getvalue())
        self.assertIn("dry run OK", out.getvalue())
        self.assertIn("luau-execution-session-tasks", out.getvalue())

    def test_repo_smoke_scripts_pass_dry_run(self):
        for name in ("hub_smoke.luau", "raid_smoke.luau"):
            with self.subTest(name=name):
                script = smoke.read_script(str(TOOLS / name))
                self.assertIn("return summary", script)

    def test_rejects_scripts_that_persist_or_write_data(self):
        for call in ("SavePlaceAsync", "SetAsync", "UpdateAsync"):
            bad = Path(self.tmp.name) / "bad.luau"
            bad.write_text(f"game:GetService('DataStoreService'):GetDataStore('x'):{call}('k', 1)\n", encoding="utf-8")
            with self.subTest(call=call), self.assertRaises(smoke.SmokeError):
                smoke.read_script(str(bad))

    def test_rejects_bad_ids(self):
        code, _, err, _ = run_with(FakeRequest([]), self.script, dry_run=True)
        self.assertEqual(code, 0)
        with redirect_stderr(io.StringIO()):
            self.assertEqual(smoke.run("abc", PLACE, str(self.script), dry_run=True), 1)


if __name__ == "__main__":
    unittest.main()
