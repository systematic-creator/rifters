# Tests

`run.luau` is a thin runner. It discovers every `specs/*.spec.luau` file and runs them
offline with [Lune](https://lune-org.github.io/docs) (pinned in `rokit.toml`):

```bash
lune run games/extract/tests/run.luau      # from the repo root; exit code 1 on failure
```

**Adding tests:** create a new `specs/<job-or-feature>.spec.luau` file (one file per job
is the usual shape). The runner picks it up automatically. Do not edit `run.luau` or
`harness.luau` to add tests; those files are shared and will conflict.

A spec returns a function that receives the shared test context:

```luau
-- games/extract/tests/specs/ot-NNN-short-slug.spec.luau
return function(_ExtractTestCtx)
	local test = _ExtractTestCtx.test
	local eq = _ExtractTestCtx.eq
	-- also: check, seeded, loadModule, GAME, SHARED, and modules already loaded
	-- by harness.luau (ItemDb, Config, …). See a neighbouring spec for the pattern.

	test("OT-NNN: a short description of the case", function()
		eq(1 + 1, 2, "example")
	end)
end
```

Existing cases are grouped by module or feature under `specs/`. The suite covers:

- **Items and loot:** `ItemDb` (ids, rarity bands), loot tables and `Weighted` (seeded
  distribution, zero and negative weights, empty lists, roll counts), `Inventory` (slot and
  weight edges, bad counts, untrusted counts via `fromCounts`).
- **Profile and economy:** `Stash` and the raid lifecycle, profile sanitizing and
  migration, the hub `Shop` (offer shape, prices, no buy/sell loop), `Settings` and
  `Tutorial` sanitize (NaN, infinity, wrong types, extra keys, metatables), factions
  (`FactionSchema` on every faction file, `Faction` shop, CP and quests, `FactionRegistry`
  loading, ordering and skipping bad modules through a fake `script` tree).
- **Remotes:** `Net` (unique PascalCase names, both commented sections, every remote used in
  code exists and every event is used).
- **Killers:** weapons vs. items and loot, weapon damage / stun / immunity / drive-off /
  durability, every killer archetype against `KillerSchema` (found by listing
  `shared/src/shared/Killers/`), the killer brain's state transitions (wander, investigate,
  stalk and its breaks, chase, wind-up / lunge / recover, losing the target, territory
  leash, stunned, retreat), the abilities with a fake `ctx`, and the balance bands.
- **Maps:** every map manifest against `ManifestSchema` (plus one bad manifest per
  validation rule), `MapList`/`PlaceIds` registration, `LightingPresets` (every field, sane
  ranges), `Markers` (unique `EX_` tags), and every map's `Build` run against Lune's Roblox
  `Instance` API (required markers, bounds, loot table names, part count, killer spawns),
  plus Slasher Town's landmarks and killer lineup.
- **Sounds:** sound coverage.
- **Sources:** source scans (controller keys and reserved buttons, no RobloxScript-only
  engine calls such as `UserInputService:GetPlatform()`).
- **Client boot:** `Device` loads on a fake phone and a fake PlayStation where
  RobloxScript-only methods throw like the real engine.
- **Require graph:** `tools/require_graph.luau` builds every place with rojo and follows
  every `require` from each running Script/LocalScript through the built tree (missing
  targets, non-ModuleScripts, cycles). Skipped with a note when rojo is not installed.

New maps, killers and factions are picked up automatically.

Known bugs found by tests are written as a `-- KNOWN BUG` comment and a `note` line that
does not fail the run, for the lead to fix.

Not covered (needs Roblox servers): DataStores, teleports, PathfindingService, physics,
humanoids and UI. Those are checked by a Dev publish and a phone playtest
(`studio/docs/testing.md`).

## Naming (Dec 16, 2026 docs pass, audit S11)

Use the `ot-NNN-short-slug.spec.luau` name only, with no order-number prefix. Today 97 specs mix the old numbered names (63, 64, 65 and 79 each have two or three files) with three outliers (OT-175, OT-186 and ot-162). The runner sorts by filename, so nothing fails. Renaming the collisions is a separate tests-only change (open).

