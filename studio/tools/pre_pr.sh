#!/usr/bin/env bash
# Run before opening a PR (handbook section 5). Same checks as the pr-gate CI job,
# minus the policy rules that need the PR itself. Usage: studio/tools/pre_pr.sh
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 1
fail=0
step() { name="$1"; shift; if out=$("$@" 2>&1); then echo "[PASS] $name"; else echo "[FAIL] $name"; echo "$out" | tail -30; fail=1; fi; }

git fetch -q origin main 2>/dev/null || echo "note: could not fetch origin/main"
if git merge-base --is-ancestor origin/main HEAD 2>/dev/null; then echo "[PASS] up to date with main"; else echo "[FAIL] up to date with main (run: git merge origin/main)"; fail=1; fi

step "stylua --check" stylua --check games packages studio
step selene selene games packages
step typecheck bash studio/tools/typecheck.sh
step "asset record" lune run studio/tools/check_asset_record.luau
step "lune tests" lune run games/extract/tests/run.luau
step "test guard" python3 studio/tools/check_test_guard.py --base origin/main
step "require graph" lune run games/extract/tools/require_graph.luau
step "hub budget" lune run games/extract/tools/hub_budget.luau
step "map budget" lune run games/extract/tools/map_budget.luau
step "hub clipping" lune run games/extract/tools/hub_clipping.luau
# The economy sim takes 8+ minutes, so run it only when the PR changes economy-related
# files (see studio/tools/economy_sim_needed.py). ECONOMY_SIM=1 forces it; if the check
# itself fails or the diff cannot be computed, the sim runs.
econ_msg=$(python3 studio/tools/economy_sim_needed.py --base origin/main 2>&1)
econ_status=$?
if [ "$econ_status" = 10 ]; then
  echo "[SKIP] economy sim (no economy files changed)"
else
  [ -n "$econ_msg" ] && echo "note: $econ_msg"
  step "economy sim" lune run games/extract/tools/economy_sim.luau
fi
step "python tool tests" python3 -m unittest discover -s studio/tools -p 'test_*.py'
for p in $(find games -name default.project.json -not -path '*/node_modules/*' | sort); do
  step "rojo build $p" rojo build "$p" -o "/tmp/pre_pr_$(basename "$(dirname "$p")").rbxlx"
done
step "spec names, secrets" python3 studio/tools/pr_gate.py --local

if [ "$fail" = 0 ]; then echo "All checks passed. Tick the pre_pr.sh box in the PR body."; else echo "Fix the failures above before opening the PR."; fi
exit "$fail"
