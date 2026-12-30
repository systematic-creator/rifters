"""Offline tests for upload.py. Run: python3 tools/assets/test_upload.py"""
import contextlib, io, json, os, sys, tempfile, unittest
from unittest import mock
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import upload

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "..")
BATCH = os.path.join(ROOT, "games", "extract", "tools", "assets", "batch1")


class UploadTest(unittest.TestCase):
    def setUp(self):
        with open(os.path.join(ROOT, upload.MANIFEST)) as f:
            self.text = f.read()
        self.tmp = tempfile.mkdtemp()
        self.man = os.path.join(self.tmp, "m.luau")
        self.text = upload.re.sub(r'id = "\d+"', 'id = ""', self.text)
        with open(self.man, "w") as f:
            f.write(self.text)

    def test_batch_matches_manifest(self):
        self.assertEqual(len(upload.plan(BATCH, "all", upload.parse(self.text))), len(os.listdir(BATCH)))

    def test_rejects_other_licenses(self):
        e = upload.parse(self.text)
        e["mdl_prop_stash_chest"]["license"] = "CC-BY-4.0"
        with self.assertRaises(upload.Stop):
            upload.plan(BATCH, "mdl_prop_stash_chest", e)

    def run_main(self, fake):
        rep = os.path.join(self.tmp, "r.json")
        with mock.patch.object(upload, "call", fake), mock.patch.object(upload.time, "sleep"), \
                mock.patch.dict(os.environ, {"ROBLOX_API_KEY": "test"}), contextlib.redirect_stdout(io.StringIO()):
            code = upload.main([BATCH, "--keys", "mdl_prop_stash_chest,mdl_prop_craft_bench", "--manifest", self.man,
                                "--report", rep, "--moderation-wait", "0"])
        with open(self.man) as f, open(rep) as r:
            return code, upload.parse(f.read()), json.load(r)

    def test_only_approved_ids_are_written(self):
        states = iter(["Approved", "Reviewing"])
        def fake(url, key=None, data=None, ctype=None):
            if url == upload.USERS:
                return {"data": [{"id": int(upload.OWNER_ID)}]}
            if url.endswith("/assets"):
                self.assertIn(b"model/fbx", data)
                return {"path": "operations/abc"}
            return {"done": True, "response": {"assetId": "42", "moderationResult": {"moderationState": next(states)}}}
        code, e, _ = self.run_main(fake)
        self.assertEqual(code, 0)
        self.assertEqual(e["mdl_prop_stash_chest"]["id"], "42")
        self.assertEqual(e["mdl_prop_craft_bench"]["id"], "")

    def test_permission_error_stops(self):
        calls = []
        def fake(url, key=None, data=None, ctype=None):
            if url == upload.USERS:
                return {"data": [{"id": int(upload.OWNER_ID)}]}
            calls.append(url)
            raise upload.Stop("permission denied")
        code, _, r = self.run_main(fake)
        self.assertEqual((code, len(calls)), (1, 1))
        self.assertIn("permission", r["error"])


if __name__ == "__main__":
    unittest.main()
