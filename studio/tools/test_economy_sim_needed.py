"""Unit tests for economy_sim_needed.py (run: python3 -m unittest discover -s studio/tools -p 'test_*.py')."""

import subprocess
import sys
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent))
import economy_sim_needed as e  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
SCRIPT = Path(__file__).resolve().parent / "economy_sim_needed.py"


class EconomyFiles(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.econ = e.economy_files(ROOT)

    def test_sim_and_modules_it_loads_are_economy(self):
        for p in (
            "games/extract/tools/economy_sim.luau",
            "games/extract/shared/src/shared/Config.luau",
            "games/extract/shared/src/shared/ItemDb.luau",
            "games/extract/shared/src/shared/LootTables.luau",
            "games/extract/shared/src/shared/Stash.luau",
            "games/extract/shared/src/shared/Faction.luau",
            "games/extract/shared/src/shared/Shop.luau",
            "games/extract/shared/src/server/RewardTaper.luau",
            "games/extract/shared/src/shared/Factions/western.luau",
            "games/extract/shared/src/shared/Mobs/dust_coyote.luau",
            "games/extract/places/maps/dust_creek/src/map/Build.luau",
        ):
            self.assertIn(p, self.econ, p)

    def test_stash_dependencies_are_followed(self):
        for p in ("LastDrop", "GearSlots", "GearAffixes", "Cosmetics", "LevelCurve"):
            self.assertIn(f"games/extract/shared/src/shared/{p}.luau", self.econ, p)

    def test_lazy_profile_store_edge_is_not_followed(self):
        self.assertNotIn("games/extract/shared/src/server/ProfileStore.luau", self.econ)
        self.assertNotIn("games/extract/shared/src/shared/Tutorial.luau", self.econ)

    def test_ui_and_docs_are_not_economy(self):
        for p in (
            "games/extract/shared/src/client/FactionPanel.luau",
            "games/extract/shared/src/client/UiTheme.luau",
            "games/extract/docs/economy.md",
            "studio/tools/pre_pr.sh",
        ):
            self.assertNotIn(p, self.econ, p)


class Decide(unittest.TestCase):
    def decide(self, changed, env=None, base="origin/main"):
        with mock.patch.object(e, "changed_files", return_value=changed):
            return e.decide(base, ROOT, env or {})[0]

    def test_ui_only_change_skips(self):
        self.assertEqual(self.decide(["games/extract/shared/src/client/UiTheme.luau"]), e.SKIP)

    def test_economy_change_runs(self):
        self.assertEqual(self.decide(["games/extract/shared/src/shared/ItemDb.luau"]), e.RUN)

    def test_force_runs(self):
        self.assertEqual(self.decide(["README.md"], env={"ECONOMY_SIM": "1"}), e.RUN)

    def test_unknown_diff_runs(self):
        with mock.patch.object(e, "changed_files", side_effect=subprocess.CalledProcessError(128, "git")):
            self.assertEqual(e.decide("origin/does-not-exist", ROOT, {})[0], e.RUN)

    def test_cli_exit_codes(self):
        bad = subprocess.run([sys.executable, str(SCRIPT), "--base", "origin/rs222-no-such-ref"],
                             cwd=ROOT, capture_output=True, text=True)
        self.assertEqual(bad.returncode, e.RUN, bad.stdout + bad.stderr)


if __name__ == "__main__":
    unittest.main()
