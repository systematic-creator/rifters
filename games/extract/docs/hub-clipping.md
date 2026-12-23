# Hub clipping check (`tools/hub_clipping.luau`)

An offline check that nothing in the hub sinks into the ground, floats on nothing or
interpenetrates. Owner feedback pt58u: "things are clipping into the ground on the side islands and
the main island". It builds the real hub geometry in Lune (no Studio, no credentials), the same
builders and specs the server runs.

```bash
lune run games/extract/tools/hub_clipping.luau              # exit 1 on any finding
lune run games/extract/tools/hub_clipping.luau --verbose    # also list each whitelisted part
lune run games/extract/tools/hub_clipping.luau --selftest   # plants one fault of each kind; must fail
```

It takes about a second and is run by `tests/run.luau` (which CI runs), so a regression fails CI.

## What it builds (72 scenes)

- The main island: `HubWorld` (stalls, boards, booths, General Store, courtyard), `HubDressing`
  (plaza banners, stepping stones, lanterns, flower beds, benches, notice board and crystal
  clusters), the plaza disc, the rim rocks, the 7 bridges and the Beacon, on `HubTerrainShape.topY`.
- Every faction island at every stage 1 to 5 (`HubStageSpecs/*` through `HubIslands`, turf, plaque and
  pillar included), in the starting hub **and** in the evolved hub (each island slid 10 per cent closer
  by `HubEvolved.movedIsland`, with its crown).
- The evolved main island: moved rim, restyled bridges, the garden (crystals, flowers, veins, Tree of
  Light) on the grown terrain.

## Findings

| Kind | Rule |
|---|---|
| `sunk` | a part's lowest point is more than 0.05 below the top surface under it |
| `floating` | a cluster of touching parts (gap up to 0.5) ends more than 0.3 above the surface and rests on nothing |
| `overlap` | two solid parts interpenetrate by 1 stud or more, and that is 30 per cent of the smaller one |
| `plate` | an island's top plate differs between stages or islands: turf top vs the island-local y = 0 the specs assume, terrain flatness over the flat plate, turf rim over terrain, bridge landing heights |
| `hidden` | a sign's face (5 x 3 sample grid) is less than 70 per cent visible from the spawn or from straight in front of it at 15 and 30 studs, at eye height 4 and 9 (the Xbox camera) |
| `horizon` | a floating chunk, far chunk or faction island plate is partly seen and partly hidden behind the main island's grass from a plaza viewpoint: it reads as half-sunk into the horizon |
| `whitelist` | a whitelist rule matches nothing any more (stale rules must be deleted) |

`sunk` also covers the scenery (debris rocks that are less than 55 per cent outside their chunk's terrain core, or that sit more than 0.6 studs off it are reported as `sunk` and `floating`) and the corners of tilted parts. `overlap` also compares parts of two different assemblies (a booth, the General Store, one bench, one bridge, a stall; see `structureOf`) from 0.1 stud of depth, however thin, so a sign across a store or a plank across a bench is found. Parts of one assembly overlap on purpose (joints, shelves on their backs) and are not compared.

## Whitelist

`WHITELIST` at the top of the tool lists every intentional case: `kind`, `scene` and `part` Lua
patterns and a **reason** (rim rocks sunk into the lip, bridge decks flush with the landing, planted
crystals, bench legs in the paving, hovering holo rings, drones, billboards, the golden crest, the
Tree of Light's canopy, the crown gem before its socket exists, planted plaza crystal shards, and so on). Add a rule only for a
part that is meant to look like that; otherwise fix the placement at its source.

## What the first two rounds missed (pt62u, the owner's Xbox playtest)

The 72-scene check built only the stand-alone parts and measured them against the island surface, so it could not see
anything that depends on where the player stands or on what is hung in the void:

- **Signs hidden behind buildings.** The deploy boards (z = -67.5) stood 97 studs behind the spawn and the General Store
  (8.5 studs tall, 16 wide, z = -21) hides them: the middle board completely and half of each side board. No two parts
  interpenetrated, so nothing was reported. `hidden` casts rays from the spawn and from in front of each sign. The boards
  stood 13 studs up on two posts until the gateways replaced them (see "Gateways" below).
- **Debris and far chunks were never scanned** (`hub_clipping` took only the rim from the scenery). The slate rocks of the 14
  debris chunks sat inside their terrain cores (0 to 30 per cent showed), so each chunk read as a blob; they now rest on the core
  surface (`HubTerrainShape.debris`). Chunks and islands at the height of the horizon looked half-sunk into the grass;
  `horizon` finds them, `HubTerrainShape.crossesHorizon` keeps debris and far chunks out of that band, and the main island's
  hills are +2 instead of +7 (a +7 crest hid the flat plates of the cartoon, postapoc and horror islands from the plaza).
- **Tilted parts** were measured by the 90 per cent footprint samples only, and **thin parts** could never reach the 1-stud
  overlap depth. Both have their own checks now.
- The check still cannot see terrain written at runtime: it uses `HubTerrainShape.topY`. If a prop still looks sunk on a
  device, the terrain's real surface differs from that function there: note the spot and compare.

## Gateways (pt65u, `gateway` findings)

The PR #140 deploy boards are replaced by three walk-through gateways (`HubWorld.gateway`,
[`hub_redesign.md`](hub_redesign.md) section 3.1). For each gateway's `Shimmer` (tagged `EX_GatewayView`):

- **Opening seen from the approach:** from 12 and 24 studs in front, and 8 studs to each side at 24, at eye heights
  4 and 9, at least 70 per cent of a 5 x 3 grid on the opening is unobstructed. The gateway's own frame counts;
  trim under 2 cubic studs does not.
- **Walk-in corridor:** a 4-stud wide corridor from 0.6 to 6.5 studs up, from the shimmer to 6 studs out, holds no
  solid part.
- The plaques over the openings carry `EX_SightFrom = "approach"`, so `hidden` checks them from the approach only. The
  spawn reads the always-on-top squad billboards above the gateways instead, so a later rift or building between the
  spawn and a gateway does not fail the check.
- `--selftest` plants a crate in the first gateway's corridor and a wall across the approach; both must report `gateway`.

## What was wrong (and the rules that came out of it)

- The faction islands' turf was 0.3 thick with its top 0.35 to 0.75 above the terrain (different at
  every stage), over specs authored for island-local y = 0. Stage parts, the pillar and the plaque were
  buried, and so were players' feet. The turf is now `HubIslands.TURF_THICKNESS` 0.1 thick with its top
  at 0.04, the same at every stage, and its radius is capped at the island's `flatRadius`.
- Spec floors were written 0.03 to 0.5 above y = 0 (hovering once the turf is flush).
  `HubStageSchema.settle` lowers each ground group so its lowest part rests on y = 0; a group whose
  lowest part is above 0.6 (or below 0.02) is deliberate and left alone.
- A few spec parts were detached or sunk and are fixed in the specs.
- The General Store's shelves ignored the store's transform and sat 20 studs away with their items in
  the air.
- Evolved flowers on the hill now take the highest ground under their rim (`HubEvolved.groundHeight`).

## Limits

- Terrain written at runtime (4-stud voxels) cannot be scanned offline: the surface is
  `HubTerrainShape.topY`, the pure function the terrain is written from.
- New hub builders are not scanned until they are added to the scene list in the tool. The sight-line check only looks at
  signs (parts with a SurfaceGui) of the main island, from the viewpoints above; the horizon check uses the main island
  (start and evolved) as the occluder and the plaza viewpoints in `VIEWERS`.
- The `72 scenes` counted in the output are the island and main-island scenes; the sight, horizon and scenery checks run
  on top of them and are counted in the finding totals only.
