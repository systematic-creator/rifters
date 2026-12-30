> Part of the [Game Bible](../GAME_BIBLE.md) (revision on the index page). Edit the chunk, then bump the revision and add a decision-log line as section 0 says.

## 11. Tech rules

- **Rojo and code-built content:** the repo is the source of truth; anything done by hand in Studio is lost at the next publish. Places are built in code (`Build.luau`, hub builders) from primitive parts; `--!strict` at the top of Luau files (`--!nonstrict` for data files, like their neighbours). No unions and no content the publishing API skips.
- **Checks you run before pushing** (CI repeats them):
  ```
  stylua --check games packages studio
  selene games packages
  studio/tools/typecheck.sh
  lune run games/extract/tests/run.luau
  python3 studio/tools/check_test_guard.py
  ```
  plus the budget and clip tools that match your change: `lune run games/extract/tools/map_budget.luau`, `hub_budget.luau`, `mob_budget.luau`, `hub_clipping.luau`, `clip_scan.luau`, `require_graph.luau`, and `economy_sim.luau` for anything touching money or drops; `rojo build games/extract/places/<place>/default.project.json -o build/<place>.rbxl` for the places you changed.
- **The test guard:** you may **add** tests (new test blocks only). You may **not edit, rename or remove existing tests** unless the listing names them, and then they must be listed in the PR under `## Test removals` with the exact form `` - `suite` :: `case name` :: why `` (`studio/tools/check_test_guard.py`). Never weaken a test to make a check pass. Never change a budget cap to fit your work.
- **Where tests go:** add a new file `games/extract/tests/specs/<job-or-feature>.spec.luau`. The runner `tests/run.luau` discovers every `*.spec.luau` automatically. Never edit `run.luau` or `harness.luau` just to add tests (those files are shared and will conflict). The usual listing Scope names the new spec file, not the runner.
- **Budgets** are in [art direction](07-art.md#7-art-direction). They are enforced by Lune tools that the test suite runs; CI fails on a breach.
- **Clipping checks:** `tools/clip_scan.luau` (every code-built place: spawns, loot spots, extracts, prompts) and `tools/hub_clipping.luau` (72 hub scenes: sunk, floating, overlap, hidden signs, horizon) run in CI. A new prop must sit on the surface under it. Docs: `docs/clip-scan.md`, `docs/hub-clipping.md`.
- **Server authority:** the server owns every inventory and the stash; the client only asks. **All loot is rolled and created on the server** (loot spots, containers, mob drops, knockout and final-death loot), pickups are validated again on the server (range, cooldown, alive, weight). Walk speed and stamina are owned by the server; swings and container searches are timed and checked there. Teleport data is never trusted for value.
- **No new remotes without a reason.** Every RemoteEvent is an attack surface. Prefer attributes, existing remotes and server-side reads; a new client-to-server remote needs a written reason in the PR, `RemoteArgs` validation of every argument, a rate limit, at most 4 arguments (use one table), and lead approval. (The mob, container and weapon systems all shipped with no new client-to-server remote.)
- **Anti-cheat** is basic and flags only (D19): speed, noclip, remote flood, pickup range, interaction cooldowns. No bans.
- **Never commit secrets** (API keys, cookies, tokens, `.ROBLOSECURITY`, absolute personal paths). Never print `ROBLOX_API_KEY` or `GH_WORKFLOW_TOKEN`. Place ids are not secret.
- **CI and publishing:** a merge to `main` publishes changed places to **Dev (which is the public game)**; Prod publishes only from an owner-approved `v*` tag. So `main` must always be shippable. Never push to `main` directly if you are an outside agent.
- **Git etiquette:** one branch per task `out/OT-NNN-<slug>` off latest `main`; never force-push a branch you did not create; never rebase someone else's commits; never `git add -A` (add the files you changed); never merge internal board branches into `main`.
- **Phone-only owner:** the owner reviews on an Android phone and an Xbox. Your PR's "Results" section must say honestly what you ran and what you could not test (see the PR template).

**Owner decisions, rev 51 (2026-12-29).** These win over older text above. Full text: `games/extract/docs/DECISIONS.md`; open conflicts: [research 24](../research/24-owner-decisions-consistency-check.md).

- **D251 Per-region part limits.** Map part limits become **per region, set after phone tests**. Current whole-map limits hold until then.
- **D254 Phone graphics default.** Phones default to **Medium** graphics, lowered if tests fail.
- **D255 Memory targets.** Memory targets come **from baseline device tests**.
- **D274 Update cadence.** Planned updates ship **every two weeks**. *Lead interpretation, pending owner change:* four weeks is the fallback if quality slips.
- **D275 Retention goals.** Set **no retention goals until measured**.
