"""No-network checks for the Dev smoke runner and strict success report."""

from contextlib import redirect_stdout
import io
import unittest
from unittest.mock import patch

import smoke_places as smoke


class SmokeRunnerTest(unittest.TestCase):
    def setUp(self):
        self.label = "hub"
        self.path = (
            f"universes/{smoke.DEV}/places/{smoke.PLACES[self.label]}"
            "/versions/17/luau-execution-sessions/test-session/tasks/test-task"
        )

    def test_fixed_dev_endpoints(self):
        self.assertEqual(
            smoke.create_path("hub"),
            "universes/10781154263/places/86461897014183/luau-execution-session-tasks",
        )
        self.assertEqual(smoke.checked_task_path(self.path, "hub"), self.path)
        for foreign in ("https://example.invalid/task", "../tasks", self.path.replace("86461897014183", "1")):
            with self.subTest(foreign=foreign), self.assertRaises(smoke.SmokeError):
                smoke.checked_task_path(foreign, "hub")

    def test_report_requires_success_for_the_exact_place(self):
        for state, label, count in (
            ("FAILED", "hub", 1), ("COMPLETE", "forest_cabin", 1),
            ("COMPLETE", "hub", 0), ("COMPLETE", "hub", True),
        ):
            with self.subTest(state=state, label=label, count=count), self.assertRaises(smoke.SmokeError):
                smoke.verify_report({"state": state, "output": {"results": [smoke.MARKER, label, count]}}, "hub")
        good = {"state": "COMPLETE", "output": {"results": [smoke.MARKER, "hub", 1]}}
        self.assertEqual(smoke.verify_report(good, "hub"), 1)

    def test_requires_exact_log_marker(self):
        good = {"luauExecutionSessionTaskLogs": [{"messages": ["EXTRACT_SMOKE_OK hub"]}]}
        bad = {"luauExecutionSessionTaskLogs": [{"messages": ["prefix EXTRACT_SMOKE_OK hub"]}]}
        self.assertTrue(smoke.has_success_log(good, "hub"))
        self.assertFalse(smoke.has_success_log(bad, "hub"))
        self.assertFalse(smoke.has_success_log(good, "forest_cabin"))

    def test_fake_post_poll_and_paginated_logs(self):
        replies = [
            {"state": "QUEUED", "path": self.path},
            {"state": "PROCESSING"},
            {"state": "COMPLETE", "output": {"results": [smoke.MARKER, "hub", 1]}},
            {"nextPageToken": "page 2"},
            {"luauExecutionSessionTaskLogs": [{"messages": ["EXTRACT_SMOKE_OK hub"]}]},
        ]
        with patch.object(smoke, "request_json", side_effect=replies) as request, patch.object(
            smoke.time, "sleep"
        ), redirect_stdout(io.StringIO()) as out:
            smoke.run_place("hub", "return", "fake-test-key")
        self.assertEqual(request.call_count, 5)
        self.assertEqual(request.call_args.args[0], self.path + "/logs?pageToken=page+2")
        self.assertNotIn("fake-test-key", out.getvalue())
        self.assertIn("hub: passed", out.getvalue())

    def test_missing_dev_publish_variables_fail_closed(self):
        with patch.dict(smoke.os.environ, {}, clear=True), self.assertRaisesRegex(smoke.SmokeError, "UNIVERSE_ID_DEV"):
            smoke.check_ci_target()


if __name__ == "__main__":
    unittest.main()
