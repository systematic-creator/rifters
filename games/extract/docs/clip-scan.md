# Clip scan (`tools/clip_scan.luau`)

An offline check for geometry that clips, buries or floats. It runs every code-built place
(the hub world, booths, courtyard and scenery, plus each map's `Build`) inside Lune and needs no
Roblox Studio or credentials.

```bash
lune run games/extract/tools/clip_scan.luau              # errors only, exit 1 on any
lune run games/extract/tools/clip_scan.luau --verbose    # also list warnings
lune run games/extract/tools/clip_scan.luau --place hub  # one place (hub or a map id)
```

It runs in under a second and is part of `tests/run.luau`, so CI fails on any ERROR.

## What it reports

**ERROR (fails the scan)**

| Check | Rule |
|---|---|
| Raid and killer spawns | the character's root lands 3 studs above the marker (RaidManager / KillerAI); feet, root and head must be clear of solid geometry and a floor must be within 6 studs |
| Mob spawns | the point 1.3 studs above the marker is clear, and a floor is within 4 studs |
| Loot spawns | LootSpawner places roll *i* at `marker + (1.6 * (i - 1), 0.6, 0)` in **world** axes; none may be inside a solid part (a pickup inside a table, shelf or wall is invisible and unreachable) |
| Extract zones | a floor within 6 studs of the zone's bottom |
| Hub prompts (stalls, deploy boards, booth NPCs) | not inside another part, and a standing spot within the 12-stud prompt range |
| Signs | the point 0.6 studs in front of a `SurfaceGui` face must not be solid |
| Hub structures | every `HubLayout.Structures` footprint stands on land that varies by under 0.6 studs |

**WARN (printed with `--verbose`)**

- `buried` - a part at least 85 % inside another solid part (it can never be seen).
- `overlap` - two solid blocks interpenetrate by 1 stud or more and 30 % of the smaller part's volume (thin trim under 1.2 studs is ignored: it embeds on purpose).
- `sunk` / `underground` - a solid part more than half below the ground, or fully under it.
- `floating` - a cluster of parts (including non-colliding decoration) that touches nothing connected to the ground and ends more than 0.5 studs above it.
- `faces away from the plaza` - a hub `SurfaceGui` whose face points away from the plaza centre.
- `PatrolPoint` inside a solid part.

## How it works and its limits

- Oriented bounding boxes with the 15-axis separating-axis test, a 16-stud spatial hash for pairs,
  and a 5x5x5 sample grid for the overlap fraction.
- Balls count as 70 % and cylinders as 80 % of their box; wedges are skipped for overlaps. Balls and
  cylinders are only reported when buried.
- The ground of a map is its part named `Ground`. The hub ground is `HubTerrainShape.topY` of the main
  island (the same function the terrain is written from) plus the plaza disc.
- **Terrain written at runtime (`HubTerrain.build`) cannot be scanned offline.** The scan trusts
  `HubTerrainShape` and checks the structures on it; the voxel write itself (4-stud cells with smooth
  occupancy) is reasoned about from the code.
- Dust Creek still has hanging lanterns and signs that touch nothing (7 warnings): placeholders for
  the art pass.

## Findings and fixes (first run, 2026-12-04)

| Place | Finding | Fix |
|---|---|---|
| hub | stall signs (TRADER / SHOP / STASH) and the three deploy boards had their `SurfaceGui` on the `Front` face, which looks down -Z, away from the plaza, so the text was on the far side | boards rotated 180 degrees about Y (`CFrame.Angles(0, pi, 0)`) |
| hub | stall signs hovered 5.5 studs above their counters; deploy boards hovered 0.9 studs above the plaza | signs stand on the counter top (y 6.5, on the counter); deploy boards at y 3.5 on the plaza |
| hub | no `SpawnLocation` although `HubLayout.Structures` lists one at (0, 30) | `HubWorld.fill` adds an invisible, non-colliding `HubSpawn` pad at `HubLayout.Spawn` |
| forest_cabin | three loot markers inside solid furniture: the table (-8, 16), the shelf (12, 14) and the tent (32, -38) | the table loot sits on the table top (y 3), the shelf loot in front of the shelf, the tent loot at the tent flap |
| slasher_town | two Toy Shop loot markers inside shelves | moved into the aisles between the shelves (x = +-4.5) |
| slasher_town | a Ferris wheel car floated 0.5 studs under its spoke; window dolls floated 1.6 studs above the floor; a patrol point sat inside a door | car moved up to touch the spoke; a plinth under each doll; patrol point moved 6 studs |
| dust_creek | the pale "Rim Band" stripe was fully inside every 7-stud-deep Rim Bluff, so it never showed | the band now sticks out 0.3 studs from the bluff face |

Procedural placement reviewed by reading the code, with no change needed: `HubTerrain.buildPlaza`
(a cylinder rotated about Z so its axis is vertical, top at y 0.05 over terrain at 0), the roots
(three tapered cylinders hanging from the underside), the rim rocks (sunk 20 % on purpose),
`MobDirector` (root centre at marker + 0.46 x height, which matches `HipHeight` 0.35 x height + half
the root), `RaidManager` spawns (+3 studs), and `FactionBooths` (sign flush under the awning, posts
clear of the sign, trims touching their parents).

## Rift points (`tools/rift_check.luau`, OT-201)

Rift points have their own check, `lune run games/extract/tools/rift_check.luau` (also run by the
Lune tests). It builds every map the way `map_budget` does and, per region, matches the
`EX_RiftPoint` markers to the manifest's `regions[i].rifts` in both directions, then checks the
footprint (14 to 24 studs a side, 8 to 14 high), the clearances from the region edge, other rifts,
killer, patrol, mob, quest and loot markers and hazards, and that 8 landing slots stand on a flat,
clear floor (this scan's standing test). The numbers are in `RiftCheck.limits`; the rules are in
[`rift_points.md`](rift_points.md) section 3.2. A map without rifts passes with a note.
