# Forest Cabin

- **id:** `forest_cabin` · **theme:** horror · **players:** up to 4 · **raid:** 10 min · **footprint:** 420 x 420 studs (OT-269; was 320 x 320)
- A foggy pine forest with a cabin (cellar cache), a shed, a campsite, a bog hazard, a
  logging-road extract (8 s) and an old-bridge extract (12 s). The Masked Slasher and the Phantom Bride hunt different routes.
- Everything is built in `src/map/Build.luau` from primitives; data is in `src/map/Manifest.luau`.
- CI variable: `RBX_EXTRACT_MAP_FOREST_CABIN_DEV_PLACE_ID` (and `_PROD_`). Dev place id: `108261530688573`.

## Forest and trails

From either southwest spawn, follow the dirt trail to the cabin clearing. The
east fork joins the logging road for the Logging Truck extraction. The lower
fork angles southeast toward Old Bridge. Look for the cabin's warm east window,
the woodpile and outhouse beyond the shed, and the old rowboat north of the bridge.

The fixed-seed forest uses three pine sizes, lighter birches, and patches of
ferns, brush, rocks, stumps and fallen logs. Trail strips are eight studs wide;
small foliage does not collide and only tall trunks add tree shadows. The
campfire is still the map's only light. Dressing stays four studs clear of the
existing map markers, including both killers' patrol routes. No objectives,
spawns, hazards, drops or killer data changed.

## Outer ring (OT-269)

The map grew from 320 x 320 to 420 x 420 studs. The original core (cabin, shed, camp, bog,
shelters, road, bridge, every marker and container) is exactly where it was; the ground and the
four boundary walls moved out 50 studs on each side, and the logging road runs on to the new edge.

Three spurs leave the old trail network for the new outer land, each with a fingerpost where it
starts and lantern posts along the way (dark iron and amber plastic: no lights, no Neon):

| Spur | Leaves from | Point of interest | Centre (x, z) |
|---|---|---|---|
| `StoneCircle` | the logging road's west edge at (96, 108) | **Standing Stones**: a broken ring of mossy stones around a cairn, open to the south where the trail arrives | (0, 188) |
| `Kilns` | the Cabin trail at (-65, -72) | **Charcoal Kilns**: two soot-dark domed kilns facing the trail, a log stack between them, a charcoal heap and a rake | (-186, -30) |
| `Sawmill` | the Cabin trail at (-86, -98) | **Sawmill Ruin**: a cobbled floor under a half-fallen roof, a rusted blade in its saw table, a log carriage, planks and sawdust | (-40, -188) |

The ring forest runs after the original passes (so their layout is unchanged) and is sparser
than the core so the whole map stays under the scene caps: layered pines up to 1.4x scale,
birches, bare dead snags, and undergrowth weighted toward mossy boulders and deadfall. The new
trails cut a few original trees where they cross the core forest.

No marker, spawn, loot spot, extract, rift or container moved, and no mob or killer marker was
added: spreading enemies into the ring is the follow-up rebalance (OT-272). Budget after:
2,442 parts (was 1,830), 1 light, 49 transparent, 2 Neon.

Phone check: from the Southwest Trail rift, take the Sawmill spur south and the Kilns spur
west; from the logging road, take the Standing Stones spur north. Each fingerpost should read
from the junction and each landmark from about 30 studs.

## Cabin and shed interiors

The cabin has a bunk and wardrobe along the west wall, a trestle table tucked
off the entry, and a pantry counter with crockery and preserved goods along
the east wall. The hatch-side nook has a small safe near the iron-bound cellar
hatch. The hatch marks the old cellar cache; it is a closed floor prop, not a
stairway or a separate enterable room. The shed has a supported tool bench,
wall hooks and a stock crate. The tent and outhouse remain outdoor landmarks;
neither is an enterable room in this build.

Five searchable containers wrap the same thirteen existing loot spots: a
cabin drawer, pantry cabinet and hatch-side safe, plus the shed's crate and
bench toolbox. No extra loot rolls, lights, or asset IDs. The doorway lanes
remain open, and each container faces toward the room rather than a wall.
The cabin entry opens onto a clear center aisle. Dining is tucked against the
west wall, with a short slatted screen distinguishing the bunk nook. The east
wall holds a compact prep counter and pantry; the rear hatch approach stays
open. In the shed, the east-wall workbench, peg rail and fastener shelf read as
one work area, opposite the supply crate. The five indoor searches and their
loot positions are unchanged.

Phone check: walk straight through both entries, turn from the cabin aisle
toward the bunk and hatch, and approach both shed searches without snagging on
the bench or stool. Check that the toolbox drops remain reachable.

## Search shelters

The eastern camp has a canvas lean-to beside the tent, with supplies and a
locked box. A low hunter's blind sits in the western clearing. A shallow-step
ranger lookout and an open-faced woodshed sit off their patrol waypoints.
Their entrances face open ground; timber bracing and roof seams distinguish
them from the cabin from a distance.

Five existing outdoor loot spots sit in these four shelters. The interior pass
does not change the shelters, trails, road corridor, extracts or forest landmarks.
Check the canvas front, lookout step and container drop clearance on a phone.

## Rift points

Forest Cabin is a one-region map (`regions` with the id `forest_cabin`; its tier 1 now sits on the region, as OT-191 requires) with two rift points (OT-209, [`rift_points.md`](../../../docs/rift_points.md) section 10). Each is both a drop and an exit. Each is a 16 x 10 x 16 invisible zone with `RiftId` and `RiftName`, over a thin opaque teal floor mark (10 x 10), so only the zones add to the transparent-part count (47 to 49). The Logging Truck and Old Bridge extracts stay as field exits; the two raid spawns stay but are unused once rift drops land (OT-202).

| Id | Name | Centre (x, z) | Notes |
|---|---|---|---|
| `southwest_trail` | Southwest Trail (**default**) | (-120, -130) | On the south-west spawn area; the two spawns, 15 studs apart, become one rift. |
| `northwest_clearing` | North-West Clearing | (-132, 100) | The target was (-120, 100), but its square overlapped the bog (x -120 to -80, z 85 to 115). Moved 12 west, the least that clears it with margin. It is clear of the cabin, shed and campsite. |

The forest pass keeps clear of the zones, so a few pines, ferns, a bush, a fallen log and a stump around the two squares are no longer placed (1,850 to 1,830 parts); the rest of the forest is unchanged. `lune run games/extract/tools/rift_check.luau` checks the distances and the floor. If a check fails, move the rift, never a killer, patrol or loot marker. The rift ids, names and default are mirrored in `MapList.luau` for Drop Select.

## Killers

| Killer | Spawn (x, z) | Territory | Counterplay |
| --- | --- | --- | --- |
| The Masked Slasher (`masked_slasher`) | Woods northeast of the cabin (60, 60) | Existing 200-stud radius and eight waypoints; two moved into the outer ring by OT-272 | It stalks first and freezes while watched, so face it while you back off. |
| The Phantom Bride (`phantom_bride`) | East logging road, west of the Old Bridge approach (103, -107) | 43-stud radius, five waypoints on the south logging road | Staring at her makes her come, so look away and move on. |

Counterplay is from [Killer balance §4](../../../docs/killer-balance.md#4-counterplay-per-killer).
The Bride's waypoints are outside the Slasher's waypoint radius. The two can
still cross paths in a chase; keep moving and check the road before extracting.

### Alternate lineups

Ideas for a future rotation, not active in the manifest:

| Lineup | Would change |
| --- | --- |
| Masked Slasher only | Restore the original single-hunter raid. |
| Phantom Bride only | Make the quieter bridge-side hunt the focus. |

## Mobs

- **Thornlings** crouch among the tree line and around the shed. They dart in for a thorn-bite,
  then retreat into the fog before rearming. They can drop cloth, scrap metal, canned food, and
  a small horror trinket called a `bramble_knot`.
- **Glimmers** drift over the clearing and cabin yard as pale lantern-lights. They drain 12
  seconds of flashlight charge before popping away from a bright beam. They can drop a battery,
  cloth, and a `wisp_glass` trinket.

## Spawn plan (OT-272)

After the OT-269 expansion all ten mob markers sat within about 60 studs of the cabin, so the
outer ring and the far loot had no mobs. OT-272 moves six of them outward and keeps the counts,
leash radii and caps:

| Mob | Spot (x, z) | Why |
| --- | --- | --- |
| Thornling | (-42, -28) | The shed and workbench (unchanged) |
| Thornling | (-45, 60) | The west camp (unchanged) |
| Thornling | (-90, 140) | North of the bog, by the rare cache |
| Thornling | (55, -62) | The Old Bridge road, by the woodpile cache |
| Thornling | (-170, -8) | The Charcoal Kilns trail; also covers the west valuables |
| Thornling | (-40, -168) | The Sawmill Ruin |
| Glimmer | (35, 25) | The cabin clearing (unchanged) |
| Glimmer | (0, -55) | The south path into the clearing (unchanged) |
| Glimmer | (5, 172) | The Standing Stones |
| Glimmer | (120, 80) | The Logging Truck approach; its 30-stud leash stops short of the extract |

- **Caps:** `cap = 8`, `raidTotalCap = 20`, respawn 80 to 130 s, weights 5 Thornling to 3 Glimmer, all unchanged. With the markers spread out, fewer are in range at once, so the caps are not reached (about 2.4 alive on average in `encounter_sim`).
- **Coverage:** every one of the 13 loot spots has a mob marker within 60 studs (the rule is 70%), and each outer-ring landmark has one within 40.
- **Safe starts:** every mob marker and patrol point is at least 40 studs from both rift points, and both killer spawns at least 60.
- **Spacing:** no packs on this map; mob markers are at least 25 studs apart.
- **Killers:** the Thornmother's patrol now includes the Standing Stones (0, 165) and the east woods (168, 20), in place of (-40, 110) and (107, 40). Her spawn, territory and other six points are unchanged, and the Bride is unchanged. The Bride covers the Old Bridge, and the Glimmer covers the Logging Truck.
- **Pacing (`encounter_sim`, 30 raids):** first mob seen at a median of 44 s (target 60 s), 3 mobs passed by 3 minutes (target 3), killer seen at a median of 41 s and a 90th percentile of 81 s (targets 150 s and 220 s). The sim only loots the core, so its mob numbers fall from 4 passed and 8 spawned; the ring and far loot now get encounters the sim does not walk.

Copy this folder to start a new map (see `../README.md` and `studio/prompts/new-map.md`).
