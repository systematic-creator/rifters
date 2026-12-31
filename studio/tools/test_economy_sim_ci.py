"""Tests for the conditional economy simulation in the pr-gate workflow."""

import os
import subprocess
import tempfile
import textwrap
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WORKFLOW = ROOT / ".github/workflows/pr-gate.yml"


def step(name):
    lines = WORKFLOW.read_text(encoding="utf-8").splitlines()
    start = lines.index(f"      - name: {name}")
    out = [lines[start]]
    for line in lines[start + 1:]:
        if line and (len(line) - len(line.lstrip(" ")) <= 6) and not line.lstrip().startswith("#"):
            break
        if line.lstrip().startswith("#") and len(line) - len(line.lstrip(" ")) <= 6:
            break
        out.append(line)
    return "\n".join(out)


def run_script(name):
    lines = step(name).splitlines()
    i = lines.index("        run: |") + 1
    body = []
    for line in lines[i:]:
        if line and not line.startswith("          "):
            break
        body.append(line)
    return textwrap.dedent("\n".join(body))


class EconomySimCI(unittest.TestCase):
    def classify(self, event="pull_request", classifier=10, fetch=0, base="abc", real=False):
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            output = tmp / "output"
            env = dict(os.environ)
            env.pop("ECONOMY_SIM", None)
            env.update(GITHUB_EVENT_NAME=event, PR_BASE_SHA=base, GITHUB_OUTPUT=str(output))
            cwd = ROOT
            if not real:
                bindir = tmp / "bin"
                bindir.mkdir()
                git = bindir / "git"
                git.write_text(f"#!/bin/sh\nexit {fetch}\n")
                git.chmod(0o755)
                py = bindir / "python3"
                py.write_text(f'#!/bin/sh\necho "classifier $@"\nexit {classifier}\n')
                py.chmod(0o755)
                env["PATH"] = f"{bindir}{os.pathsep}{env['PATH']}"
                cwd = tmp
            else:
                # Use the real classifier and the existing local refs, without network access.
                script = run_script("Economy sim classification")
                self.assertIn("git fetch --no-tags origin", script)
                return self._run(script.replace(
                    "git fetch --no-tags origin +refs/heads/main:refs/remotes/origin/main", "false"),
                    cwd, env, output)
            return self._run(run_script("Economy sim classification"), cwd, env, output)

    def _run(self, script, cwd, env, output):
        p = subprocess.run(["bash", "--noprofile", "--norc", "-eo", "pipefail", "-c", script],
                           cwd=cwd, env=env, capture_output=True, text=True)
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        return output.read_text().strip(), p.stdout

    def test_non_economy_pr_skips(self):
        result, out = self.classify(classifier=10)
        self.assertEqual(result, "run_sim=false")
        self.assertIn("studio/tools/economy_sim_needed.py --base origin/main", out)

    def test_economy_pr_runs(self):
        self.assertEqual(self.classify(classifier=0)[0], "run_sim=true")

    def test_classifier_error_runs(self):
        for code in (1, 2, 127):
            with self.subTest(code=code):
                self.assertEqual(self.classify(classifier=code)[0], "run_sim=true")

    def test_push_to_main_and_other_events_run(self):
        for event in ("push", "workflow_dispatch", ""):
            with self.subTest(event=event):
                self.assertEqual(self.classify(event=event, classifier=10)[0], "run_sim=true")

    def test_fetch_failure_uses_pr_base(self):
        result, out = self.classify(classifier=10, fetch=1, base="abc")
        self.assertEqual(result, "run_sim=false")
        self.assertIn("--base abc", out)

    def test_missing_base_runs(self):
        self.assertEqual(self.classify(fetch=1, base="")[0], "run_sim=true")

    def test_real_classifier_unknown_base_runs(self):
        self.assertEqual(self.classify(base="0000000000000000000000000000000000000001", real=True)[0],
                         "run_sim=true")

    def test_simulation_step_and_required_gate(self):
        sim = step("Economy sim")
        self.assertIn("if: steps.economy.outputs.run_sim != 'false'", sim)
        self.assertIn("run: lune run games/extract/tools/economy_sim.luau", sim)
        self.assertNotIn("continue-on-error", sim)
        text = WORKFLOW.read_text(encoding="utf-8")
        self.assertEqual(text.count("games/extract/tools/economy_sim.luau"), 1)
        other = run_script("Require graph, budgets, clipping")
        self.assertIn("for t in require_graph hub_budget map_budget hub_clipping; do", other)
        self.assertNotIn("economy_sim", other)
        gate = text.split("\n  pr-gate:\n", 1)[1]
        self.assertIn("    name: pr-gate\n", gate)
        self.assertIn("    needs: [rules, lint, typecheck, tests, tools, economy, build]\n", gate)
        self.assertIn("    if: always()\n", gate)


if __name__ == "__main__":
    unittest.main()
