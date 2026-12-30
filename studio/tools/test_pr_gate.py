"""Unit tests for pr_gate.py (run: python3 -m unittest discover -s studio/tools -p 'test_*.py')."""

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import pr_gate as g  # noqa: E402

BT = chr(96)
LISTING = f"""## OT-230 — Example

| **Type** | bug |
| **Auto-merge** | no |

### Scope

Only these files:

- {BT}games/extract/shared/src/server/MobLoot.luau{BT}
- {BT}games/extract/tests/specs/ot-230-mob-loot-cleanup.spec.luau{BT} (new)
- {BT}games/extract/docs/maps/{BT}

### Deliverables

- {BT}not/a/scope/path.luau{BT}
"""

BODY = f"""Task: OT-230

- [x] **Read GAME_BIBLE (rev 28)**

## How this fits the game

Mob loot stays a small side income, so faction progression stays slow.

## Checks

- [x] I ran {BT}studio/tools/pre_pr.sh{BT} and it passed
"""


class BranchTests(unittest.TestCase):
    def test_kinds(self):
        self.assertEqual(g.branch_kind("out/OT-230-mob-loot"), ("out", "230"))
        self.assertEqual(g.branch_kind("lead/process-round1-ci"), ("lead", None))
        self.assertEqual(g.branch_kind("fix/loot-gc"), ("lead", None))
        self.assertEqual(g.branch_kind("feature/thing"), ("other", None))
        self.assertEqual(g.branch_kind("out/no-task"), ("other", None))


class SpecNameTests(unittest.TestCase):
    def test_new_names(self):
        ok = g.check_spec_names(["games/extract/tests/specs/ot-230-mob-loot-cleanup.spec.luau"],
                                ["games/extract/tests/specs/ot-230-mob-loot-cleanup.spec.luau"], "out", "230")
        self.assertEqual(ok, [])
        bad = g.check_spec_names(["games/extract/tests/specs/98-thing.spec.luau"], [], "lead", None)
        self.assertTrue(bad and "new spec files" in bad[0])
        wrong_task = g.check_spec_names(["games/extract/tests/specs/ot-231-x.spec.luau"], [], "out", "230")
        self.assertTrue(wrong_task and "ot-230-" in wrong_task[0])

    def test_clashes(self):
        errs = g.check_spec_names([], ["s/63-a.spec.luau", "s/63-b.spec.luau", "s/OT-1-x.spec.luau", "s/ot-1-x.spec.luau"],
                                  "lead", None)
        self.assertEqual(len(errs), 2)


class ScopeTests(unittest.TestCase):
    def test_globs_from_scope_only(self):
        globs = g.scope_globs(LISTING)
        self.assertIn("games/extract/shared/src/server/MobLoot.luau", globs)
        self.assertNotIn("not/a/scope/path.luau", globs)

    def test_allowed(self):
        globs = g.scope_globs(LISTING)
        self.assertTrue(g.path_allowed("games/extract/shared/src/server/MobLoot.luau", globs))
        self.assertTrue(g.path_allowed("games/extract/docs/maps/a/b.md", globs))
        self.assertFalse(g.path_allowed("games/extract/shared/src/shared/Config.luau", globs))
        self.assertTrue(g.path_allowed("a/b/c.luau", ["a/**/c.luau"]))
        self.assertTrue(g.path_allowed("a/c.luau", ["a/**/c.luau"]))


class BodyTests(unittest.TestCase):
    def test_good_body(self):
        self.assertEqual(g.check_body(BODY, "out", "230", 28), [])

    def test_bad_body(self):
        errs = g.check_body("Task: OT-231\n- [ ] Read GAME_BIBLE (rev 28)", "out", "230", 28)
        self.assertEqual(len(errs), 3)

    def test_old_bible(self):
        errs = g.check_body(BODY.replace("rev 28", "rev 14"), "out", "230", 28)
        self.assertTrue(any("rev 14" in e for e in errs))

    def test_body_without_pre_pr_checkbox_passes(self):
        # The local pre_pr.sh checkbox is no longer required: pr-gate CI is the proof.
        body = BODY.replace(f"- [x] I ran {BT}studio/tools/pre_pr.sh{BT} and it passed\n", "")
        self.assertNotIn("pre_pr.sh", body)
        self.assertEqual(g.check_body(body, "out", "230", 28), [])
        self.assertEqual(g.check_body(body.replace("Task: OT-230", "Task: lead"), "lead", None, 28), [])
        unticked = BODY.replace("- [x] I ran", "- [ ] I ran")
        self.assertEqual(g.check_body(unticked, "out", "230", 28), [])

    def test_body_without_checkbox_still_needs_other_rules(self):
        body = BODY.replace(f"- [x] I ran {BT}studio/tools/pre_pr.sh{BT} and it passed\n", "")
        errs = g.check_body(body.replace("- [x] **Read GAME_BIBLE (rev 28)**", ""), "out", "230", 28)
        self.assertTrue(any("GAME_BIBLE" in e for e in errs))
        errs = g.check_body(body.replace("Task: OT-230", "Task: OT-231"), "out", "230", 28)
        self.assertTrue(any("Task line" in e for e in errs))
        errs = g.check_body(body.split("## How this fits the game")[0], "out", "230", 28)
        self.assertTrue(any("How this fits the game" in e for e in errs))
        self.assertFalse(any("pre_pr" in e for e in errs))

    def test_lead_task_line(self):
        self.assertEqual(g.check_body(BODY.replace("Task: OT-230", "Task: lead"), "lead", None, 28), [])


class FixAndSecretsTests(unittest.TestCase):
    def test_fix_detection(self):
        self.assertTrue(g.needs_fix_test("fix/x", "", None))
        self.assertTrue(g.needs_fix_test("out/OT-230-x", "Fix mob cap", None))
        self.assertTrue(g.needs_fix_test("out/OT-230-x", "Mob loot", LISTING))
        self.assertFalse(g.needs_fix_test("out/OT-231-x", "Add thing", "| **Type** | feature |"))

    def test_secrets(self):
        token = "gh" + "p_" + "A" * 36
        diff = "+++ b/a.luau\n+local t = '" + token + "'\n+ok line\n"
        self.assertEqual(len(g.scan_added_lines(diff)), 1)
        mail = "+++ b/README.md\n+contact someone" + "@" + "gmail.com\n+see dev" + "@" + "example.com\n"
        self.assertEqual(len(g.scan_added_lines(mail)), 1)
        removed = "+++ b/a.luau\n-" + token + "\n"
        self.assertEqual(g.scan_added_lines(removed), [])

    def test_protected(self):
        pats = ["docs/**", "games/extract/shared/src/shared/Config.luau"]
        self.assertEqual(g.protected_hit(["docs/bible/x.md", "games/a.luau"], pats), ["docs/bible/x.md"])


class BibleGraceTests(unittest.TestCase):
    def test_out_pr_one_revision_behind_passes_with_note(self):
        notes = []
        body = BODY.replace("rev 28", "rev 37")
        self.assertEqual(g.check_body(body, "out", "230", 38, notes), [])
        self.assertTrue(notes and "rev 37" in notes[0])

    def cases(self):
        return (("out", "230", BODY), ("lead", None, BODY.replace("Task: OT-230", "Task: lead")))

    def test_exact_match_passes(self):
        for kind, task, body in self.cases():
            with self.subTest(kind=kind):
                notes = []
                self.assertEqual(g.check_body(body.replace("rev 28", "rev 38"), kind, task, 38, notes), [])
                self.assertEqual(notes, [])

    def test_five_revisions_behind_passes(self):
        for kind, task, body in self.cases():
            for cited in range(33, 38):
                with self.subTest(kind=kind, cited=cited):
                    notes = []
                    self.assertEqual(g.check_body(body.replace("rev 28", f"rev {cited}"), kind, task, 38, notes), [])
                    self.assertTrue(notes and f"rev {cited}" in notes[0])

    def test_six_revisions_behind_fails(self):
        for kind, task, body in self.cases():
            with self.subTest(kind=kind):
                errs = g.check_body(body.replace("rev 28", "rev 32"), kind, task, 38, [])
                self.assertTrue(any("rev 32" in e and "too old" in e and "33 to 38" in e for e in errs))

    def test_ahead_of_current_revision_fails(self):
        for kind, task, body in self.cases():
            with self.subTest(kind=kind):
                errs = g.check_body(body.replace("rev 28", "rev 39"), kind, task, 38, [])
                self.assertTrue(any("rev 39" in e and "ahead" in e and "33 to 38" in e for e in errs))

    def test_missing_bible_tick_fails(self):
        line = "- [x] **Read GAME_BIBLE (rev 28)**"
        for kind, task, body in self.cases():
            for replacement in ("", "- [ ] **Read GAME_BIBLE (rev 28)**", f"<!-- {line} -->"):
                with self.subTest(kind=kind, replacement=replacement):
                    errs = g.check_body(body.replace(line, replacement), kind, task, 28, [])
                    self.assertTrue(any("tick '- [x] Read GAME_BIBLE (rev N)'" in e for e in errs))

    def test_current_revision_passes_without_note(self):
        notes = []
        self.assertEqual(g.check_body(BODY.replace("rev 28", "rev 38"), "out", "230", 38, notes), [])
        self.assertEqual(notes, [])

    def test_unticked_box_still_fails(self):
        errs = g.check_body(BODY.replace("- [x] **Read", "- [ ] **Read"), "out", "230", 28, [])
        self.assertTrue(any("GAME_BIBLE" in e for e in errs))

    def test_no_grace_below_rev_2(self):
        errs = g.check_body(BODY.replace("rev 28", "rev 0"), "out", "230", 1, [])
        self.assertTrue(errs)


if __name__ == "__main__":
    unittest.main()
