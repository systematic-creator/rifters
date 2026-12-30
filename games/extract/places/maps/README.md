# Maps: the MAP CONTRACT

Every map is **its own Roblox place** in the Rifters universe. Players pick a map on
the hub's deploy board, teleport into a reserved server of that place, loot, and either
**extract** (teleport back to the hub with their loot) or **die** (lose what they carried).
The shared framework does all of that. A map only supplies **data** (a manifest) and
**geometry** (a Build function that places parts and tagged markers).

Themes vary: horror, survival, mystery, adventure, sci-fi, fantasy, other. The framework is
theme-neutral; the theme comes from your geometry, lighting preset, ambience and killer choices.

Reference maps: [`forest_cabin/`](forest_cabin/) (small, copy it to start) and
[`slasher_town/`](slasher_town/) (a full town: buildings with doors, landmarks, 36 loot spots).

## Rules for map agents

1. Branch `map/<map_id>`; **one map per PR**.
2. Change files **only** in `games/extract/places/maps/<map_id>/`. Do not edit
   `shared/`, the hub, `MapList.luau`, `PlaceIds.luau`, tests, CI or docs outside your folder.
   The lead agent registers your map when it merges.
3. `<map_id>` is lowercase `a-z0-9_`, starts with a letter, unique, and equals `manifest.id`.
4. Built in code (or `.rbxm` models committed inside your folder). Nothing by hand in Studio.
5. Never invent asset IDs. Primitives, materials, colors, lights and particles are fine. Sounds
   are picked by **name** from `shared/src/shared/Sounds.luau` (verified ids). Need a sound or
   mesh that is not there? List it in your PR; the lead agent verifies and adds it.
6. Need a new item, killer, marker or lighting preset? Ask in the PR. The lead agent adds
   framework features in a separate PR. New killers follow `games/extract/docs/killers.md`.

## Files (exact layout)

```
places/maps/<map_id>/
  default.project.json         # copy from forest_cabin; change only "name"
  README.md                    # plan + status: theme, layout sketch, loot, killers, extracts
  src/server/Main.server.luau  # copy unchanged (starts RaidManager)
  src/client/Main.client.luau  # copy unchanged (starts the raid HUD)
  src/map/Manifest.luau        # data, see below
  src/map/Build.luau           # return function(root: Folder, manifest) ... end
```

`default.project.json` maps the shared framework from `../../../shared/src/...` and your
`src/map` folder to `ServerScriptService.Map`. Keep those paths as they are.

## Manifest (`src/map/Manifest.luau`)

Validated by `shared/src/shared/ManifestSchema.luau` at server start and in the tests.

| Field | Type / limits | Notes |
|---|---|---|
| `id` | string `^[a-z][a-z0-9_]*$` | equals the folder name |
| `name` | 1-40 chars | shown on the deploy board |
| `theme` | `horror` `survival` `mystery` `adventure` `scifi` `fantasy` `other` | |
| `description` | string | one or two sentences for the board |
| `author`, `version` | strings | e.g. `"0.1.0"` |
| `size` | `{ x, z }`, 64-2048 studs each | everything must sit inside ±size/2 (+16) around the origin |
| `playerCap` | 1-8 | squad size cap for this map (hub squads are at most 4) |
| `raidSeconds` | 120-3600 | base raid timer for the whole map (600-720 under D143); at 0 Rift Escalation starts (D169), and anyone left at the later collapse is MIA and loses their loot |
| `extractSeconds` | 3-60, optional | default stand time in an extract zone |
| `lighting` | a `LightingPresets` name | `night_fog`, `overcast`, `dusk`, `daylight` |
| `ambience` | list of `Sounds` names, optional | looping beds, e.g. `{ "town_ambience", "wind" }` |
| `defaultLootTable` | a loot table name, optional | used when a LootSpawn has no `LootTable` |
| `lootTableOverrides` | `{ [name] = { rolls?, entries = { { item?, weight, min?, max? } } } }` | items must exist in `ItemDb`; an entry without `item` means "nothing" |
| `containers` | `{ { type, at = { x, z }, yaw?, lootTable? } }`, optional | lootable containers (`docs/containers.md`); each must sit on its own `EX_LootSpawn` (within 3 studs) and holds that spot's loot until searched |
| `killers` | list of `{ archetype = <id in shared/src/shared/Killers>, count 0-4 }`, at most 6 in total | may be empty `{}` for a calm map; tuning lives in the archetype, not the map |

Shared loot tables: `common_room`, `storage`, `valuables`, `rare_cache`, `weapons`,
`horror_room`, `horror_cache` (see
`shared/src/shared/LootTables.luau`). Items and their values are in `ItemDb.luau`; a map
chooses which items appear, never their value.

## Build (`src/map/Build.luau`)

```lua
return function(root: Folder, manifest)
	-- create Parts/Models under root; tag markers with root-level helpers
end
```

- Create everything under `root` (the framework parents it to `workspace.Map`).
- Use only `Instance`, `Vector3`, `CFrame`, `Color3`, `Enum`, `math`, `table`, `string`
  (the tests run Build inside Lune). Set positions with `CFrame`, not `Position`.
- Deterministic: use a fixed-seed generator (see forest_cabin's LCG), not `math.random` without a seed.
- Anchor static parts. Keep under ~5000 parts. Nothing below y = -50.
- Leave a clear floor under every RaidSpawn and give players a way back from every corner.

## Markers (CollectionService tags on BaseParts)

Defined in `shared/src/shared/Markers.luau`. Point markers (RaidSpawn, LootSpawn,
KillerSpawn, PatrolPoint) are hidden at load, so build visible scenery separately. Zone
markers (Extract, Hazard) keep their look but become non-colliding: make them
semi-transparent and clearly colored so players can read them (extracts also get a label).

| Tag | Min | Attributes | Purpose |
|---|---|---|---|
| `EX_RaidSpawn` | 1 (2+ recommended) | none | where players appear |
| `EX_LootSpawn` | 4 (10-20 recommended) | `LootTable` (string, optional) | one loot roll each |
| `EX_RiftPoint` | **2 per region** (planned, rift_points.md; required once OT-200 and the map's retrofit land) | `RiftId` (must match a manifest `rifts` id), `RiftName` (must match), `ExtractSeconds` (optional, 6 to 12) | zone **and** drop point: where the squad lands (chosen on Drop Select) and an exit (sealed for the first 60 s, the home rift for 150 s). 14 to 24 studs a side, flat floor, 60 studs from killer spawns and other rifts, 40 from patrol points and mob spawns, outside hazards |
| `EX_Extract` | 1 (2 recommended) | `ExtractName` (string, required), `ExtractSeconds` (number, optional) | zone: stand inside until the countdown ends |
| `EX_KillerSpawn` | 1 per configured archetype | `Killer` (archetype id; omit = any), `TerritoryRadius` (studs, optional, >= 20) | the killer's home; its territory is a circle around it |
| `EX_PatrolPoint` | optional | none | wander waypoints; a killer uses the ones inside its territory |
| `EX_Hazard` | optional | `Damage` (per second), `HazardName` | zone that hurts (bog, fire, gas) |
| `EX_Door` | optional | `HingeSide` (`"left"` default, `"right"`) | a door part sitting in its doorway (closed); survivors toggle it, killers push it open |

Tag with `part:AddTag("EX_LootSpawn")` and `part:SetAttribute("LootTable", "storage")`.
Extract and Hazard zones are box zones: the part's size and CFrame define the volume.

### Optional mob spawns

Tag an anchored marker `EX_MobSpawn`. Optional attributes: `Mob` (registered ID; omit to use
the manifest pool), `Radius` (wander distance, default 25 studs), and `PackSize` (inside that
mob's pack range). No markers are required. The loader hides them at runtime.

The optional manifest field is
`mobs = { cap = 14, raidTotalCap = 36, respawnSeconds = { 70, 120 }, spawns = { { mob = "gremlin", weight = 1 } } }`.
Caps are 1–20 alive and 1–80 total; respawn ranges start at 20 seconds or later. Put markers
away from player starts, around corners or otherwise out of sight. Maps with no block or no
markers continue to run without mobs.

## What the framework gives every map (you don't write these)

Raid timer and phases, spawning at RaidSpawns, loot rolls and pickups (server-validated,
slots + weight backpack), extraction countdown, death = loot lost, stash save and teleport
back to the hub, flashlight with battery, sprint with stamina, footstep and extract noise,
killers (archetypes from `Shared/Killers`), melee weapons, doors, hazards, lighting preset,
ambience, HUD.

## Checks before you open the PR

```bash
stylua --check games && selene games && studio/tools/typecheck.sh
lune run games/extract/tests/run.luau        # validates your manifest and runs your Build
rojo build games/extract/places/maps/<map_id>/default.project.json -o build/<map_id>.rbxl
```

The lead agent's review checklist: the internal process docs.

## After merge (lead agent + owner)

1. The lead agent adds your map to `shared/src/shared/MapList.luau` and `PlaceIds.luau` (0 until published).
2. The owner creates a new place in the universe for it (Creator Hub; see
   `studio/docs/open-cloud-publishing.md`) and the lead agent sets the GitHub variable
   `RBX_EXTRACT_MAP_<MAP_ID>_DEV_PLACE_ID` (and `_PROD_`) and the place id in `PlaceIds.luau`.
3. CI publishes the map place; the hub's deploy board shows it as available.

## Budgets

From the repository root, run `lune run games/extract/tools/map_budget.luau`. It builds every raid
map folder offline and exits nonzero if a budget fails. The shared caps are **fewer than 5,000
parts**, **21 lights**, **132 transparent parts**, and **29 Neon parts**. The three visual caps are
the highest observed values plus about 15% headroom, rounded up. All static parts must be anchored;
no unions or uploaded asset references are allowed. Rotated part extents must stay at or above
Y = −50 and inside the manifest footprint plus the existing **16-stud boundary apron**. The report
also shows nominal-footprint crossings separately; the four boundary walls in Forest Cabin and
Slasher Town extend one stud beyond the nominal footprint but stay inside the allowed apron.

Measured at introduction (OT-096):

| Map | Parts | Lights (point / spot / surface) | Transparent | Neon | Lowest Y |
|---|---:|---|---:|---:|---:|
| Dust Creek | 2,054 | 10 (10 / 0 / 0) | 47 | 10 | −4 |
| Forest Cabin | 527 | 1 (1 / 0 / 0) | 41 | 1 | −4 |
| Slasher Town | 774 | 18 (8 / 10 / 0) | 114 | 25 | −4 |

All three are 100% anchored, with zero emitters, unions, MeshParts, uploaded asset references, or
parts outside the contract bounds. Counts cover the static Build output, not players, mobs,
or effects spawned during a live raid.

## Regions (OT-141, `docs/maps_genres.md` section 2)

A map is a **list of regions**. `regions` in the manifest is optional: a map without it is
**one region whose id is the map id**, and nothing about it changes. Each region is:

```lua
regions = {
	{
		id = "slasher_town", -- a-z0-9_, at most 32; the FIRST region's id is the map id (the default region)
		name = "Slasher Town", -- 1-40 characters
		genre = "horror", -- horror | western | postapoc | cartoon | fantasy
		origin = { 0, 0, 0 }, -- studs; the region builds at this origin (no absolute coordinates inside a region)
		size = { 400, 400 }, -- footprint x, z (64-2048); origin +- size/2 stays inside the manifest size
		neighbors = {}, -- other region ids of this map, listed both ways
		entry = "EX_RegionEntry:slasher_town", -- optional; a one-region map uses its EX_RaidSpawn markers
		raidSeconds = 720, -- optional; not read today: the map-level raidSeconds is the one timer
		budget = { parts = 4000 }, -- optional; may only LOWER the region caps below
		unlock = { kind = "open" }, -- or { kind = "date", utc = "2027-01-15" } or { kind = "community", metric = "extractions", target = 50000 }
		killers = { ... }, mobs = { ... }, -- optional, same rules as the map-level fields
	},
}
```

- **Geometry:** a region builder puts everything under `Regions/<regionId>`. Anything outside
  the region folders counts toward **every** region's budget and window.
- **Markers:** each region carries its own loot spots (at least 4), extract (at least 1) and
  spawns, so it works when its neighbours are not loaded. `EX_RegionEntry` (attribute `Region`)
  marks where a squad enters a region.
- **Rift points (rev 9, `docs/rift_points.md`):** a region lists `rifts = { { id, name, blurb?, default? } }` (2 to 8; ids `a-z0-9_`, unique across the map; at most one `default`) and builds one `EX_RiftPoint` zone per entry. A map with rifts declares `regions`, even a one-entry block. `MapList` mirrors the rift ids and names for the hub's Drop Select. The old `EX_Extract` zones stay as **field exits**; `EX_RaidSpawn` stays but is unused on a map with rifts. `tools/rift_check.luau` (planned, OT-201) checks every distance and count. **Planned:** none of this is enforced until OT-200 and OT-201 merge, and the three current maps are retrofitted by OT-208 to OT-210.
- **Queues and teleports:** the hub queues a squad by map id **and** region id (the default
  region's key is the plain map id, so old queue keys still work). `TeleportData` carries
  `regionId`, which defaults to the map id (and, planned, `riftId`, which defaults to the region's default rift). The map server never trusts it:
  `ManifestSchema.resolveRegion` keeps only an open region of that map and falls back to the
  default region otherwise.
- **`MapList`:** each entry has a `genre` and `regions` (the region ids, first = the map id),
  and optional `legacyIds` (retired map ids that resolve to this map). The lead keeps these in
  step with the manifest; tests check them.
- **Budgets:** `map_budget` reports every region and its **streamed window** (the region plus its
  neighbours plus the shared parts). Region caps (proposed in OT-141, confirmed by the lead):
  **4,999 parts, 21 lights, 132 transparent, 29 Neon**, the same as today's whole-map caps, since
  Slasher Town as one region already uses 18 lights, 119 transparent and 27 Neon. Window caps are
  1.5 times the single-map caps: **7,498 parts, 31 lights, 198 transparent, 43 Neon**. A region's
  `budget` may lower its caps, never raise them, and no agent edits a cap to make work fit.
