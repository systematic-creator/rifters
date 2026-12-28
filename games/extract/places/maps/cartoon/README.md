# Wacky World — Sprinkle Square (cartoon, region 1)

Bright and goofy on the surface, wrong underneath; slapstick stakes only.
**Status: Part 3 loot density, spawn spread and polish built (OT-335) on
the Part 2 landmarks (OT-329) and the Part 1 ground plan (OT-321).** The
map now meets the full map contract: 40 loot spots, 3 field exits, and
raid, mob and patrol spawns spread across the whole square. This map is
not registered yet: it is not in `MapList` or `PlaceIds`, and no Roblox
place has been created for it. It stays unregistered until registration
is done separately.

## Plan

- **Map id** `cartoon`, display name **Wacky World**, the cartoon Realm.
  Region genre `cartoon`; the manifest `theme` is `other` because
  `ManifestSchema.Themes` has no cartoon entry (the region genre carries the
  cartoon identity, as the genre list defines it).
- **Region 1:** id `cartoon` (the first region's id is the map id), named
  **Sprinkle Square**. One region, open from the start, tier 1 (levels 1–8).
- **Footprint:** 400 × 400 studs at origin (0, 0, 0), built under
  `Regions/cartoon` in `src/map/Build.luau`. Lighting `daylight`.
- **Ambience:** `cartoon_xylophone_bed`, by name from `Sounds.luau` only.
  Its id is still nil there, so it plays once the lead verifies it.
- **Raid:** 11 minutes, up to four players. Loot rolls the cartoon tables
  `cartoon_room` (the default, 32 spots) and `cartoon_cache` (8 spots:
  the deeper interior and landmark spots).

## Layout (-Z is north)

```text
                    N (-Z)
  +----------------------------------------------------+
  | Candy Factory           |        Mushroom Park      |
  | (building)              |        (giant mushrooms)  |
  |            North path   |   Mushroom Gate (rift)    |
  | West path  [ Sprinkle Square ]  East path           |
  | Candy Lane |  fountain + plaza  |                   |
  | exit       Toy Parade Route (dressed strip)         |
  | Sprinkle Gate (rift)    |        Big Top            |
  |                         |        (tent)             |
  +----------------------------------------------------+
                    S (+Z)
```

- **Ground and boundary:** one grass ground slab and four low boundary
  walls at the 400-stud edge, with four pastel paths from the square.
- **Sprinkle Square (centre):** a 96 × 96 plaza, a fountain, four benches
  and four lamp posts (no light instances), plus four market stalls with
  bunting, a clock tower and a square sign. The plaza stays walkable: the
  stalls sit at its corners, clear of the fountain and the benches.
- **Landmarks (Part 2, on the Part 1 plots):**
  - `CandyFactoryPlot` (north-west, 84 × 62 pad): a candy factory building
    (56 × 38, walls 9 tall, flat roof and two chimneys) with an interior
    holding three candy machines with tanks and pipes, two candy vats,
    crates and a shelf. A 6-stud doorway faces south and another faces
    north, so the interior can be entered and left both ways.
  - `ToyParadeRoute` (the 360 × 16 strip at z = 68): two dressed parade
    floats on the Part 1 bases (panels, gifts, drums and flags), bunting
    under both arches and toy blocks with balls along both edges. The
    middle of the strip stays open to walk along.
  - `BigTopPlot` (south-east, 84 × 84 pad): a big top tent (56 × 56,
    centred on the Part 1 pole) with a stepped roof, an interior ring,
    stepped seating on two sides and toy props. An 8-stud doorway faces
    south and another faces west. The tent walls keep the Jack-in-the-Box
    spawn, both patrol points and the loot spot at (150, 90) outside.
  - `MushroomParkPlot` (north-east, 84 × 62 pad): seven giant mushrooms
    (the three from Part 1 plus four more, with cap spots), crossing
    paths, a ring of six tiny mushrooms, a picnic table with benches and
    two toadstool seats.
- **Doorways:** every interior doorway is at least 4 studs wide and
  clear (the factory doorways are 6 studs, the big top doorways 8); the
  Part 2 spec checks each lintel width and walks each doorway in and out.
- **Loot and spawns (Part 3):** 24 added loot spots fill the plaza, both
  interiors, the parade strip middle, the mushroom park and the far
  corners; a third field exit (Sprinkle South Exit) joins the east and
  west exits; and new raid, mob and patrol markers spread into every
  quadrant and both interiors, clear of the rift clearances. The plaza
  and the parade middle lane stay walkable, and both killer spawns, both
  rift points and their spacing are unchanged.

## Markers

| What | Count | Where |
| --- | ---: | --- |
| Rift points | 2 | `cartoon_sprinkle_gate` (Sprinkle Gate, default, south-west) and `cartoon_mushroom_gate` (Mushroom Gate, north-east), each 18 × 10 × 18 on flat grass |
| Field exits | 3 | Parade Arch Exit (east), Candy Lane Exit (west) and Sprinkle South Exit (south), spread apart, each with an `ExtractName` |
| Loot spots | 40 | across the square, the candy factory, the parade route, the big top and the mushroom park, including 4 inside the factory and 4 inside the big top; 32 roll `cartoon_room`, 8 roll `cartoon_cache` |
| Raid spawns | 8 | four around the default rift, plus the west lane, the square, the mushroom park and the south-east grass |
| Killer spawns | 2 | the Wind-Up Mayor (`windup_mayor`, radius 180) at the square and Jack-in-the-Box (`jack_in_the_box`, radius 55) at the big top plot |
| Patrol points | 12 | five around the Mayor's square, two at the big top plot, plus the factory interior, the big top interior, the mushroom park, the parade strip and the square |
| Mob spawns | 19 | ten Jelly Hecklers (`jelly_heckler`) and nine Clockwork Chicks (`clockwork_chick`), across all four quadrants, both interiors, the parade strip, the square and the park, away from the rifts |
| Containers | 5 | two crates, a drawer, a toolbox and a cabinet, each on its own loot spot (unchanged; the new spots need no new containers) |

No killer spawn lies within 60 studs of a rift, and no mob or patrol point
within 40 (`rift_check` passes). The two killer territories stay apart:
the Mayor works the square and its north lane, Jack works the big top plot,
and the parade strip leaves an open side route around both.

## Budget

Measured with `lune run games/extract/tools/map_budget.luau`: **378 parts
of 4,999, 0 lights of 21, 47 transparent of 132, 0 Neon of 29, lowest Y
-2** (containers counted, as the tool counts them). All landmark parts
are opaque SmoothPlastic, wood or grass. The new Part 3 point markers
(loot, raid, mob and patrol) are built opaque — `MapLoader` hides every
point marker at load, so they never show in a raid — and the only new
transparent part is the third field exit zone, so the transparent count
rises by just 1 from Part 2. `clip_scan --place cartoon`: 0 errors,
0 warnings (354 parts scanned). `rift_check`: 0 findings.

## Content rules

Primitives only; no invented asset ids. Bright saturated colours. No
alcohol anywhere, no blood, and no real-looking weapons: the Mayor's key
and Jack's lid are toys, and every prop here is a stall, machine, float,
tent, bench, arch or mushroom. The Part 2 and Part 3 specs also check
that no part name carries a drink word. Player-facing copy says Rifters,
Realm and Credits (C).

## Framework requests

- **Registration:** a `MapList` entry (genre `cartoon`, region
  `cartoon`, the two rift ids and names above), `PlaceIds`, and a Roblox
  place for `cartoon` are still pending; this map stays unregistered in
  the meantime. The `LoadingTips` card for `cartoon` already matches the
  manifest.
- **Sounds:** a verified id for `cartoon_xylophone_bed` in `Sounds.luau`.
- **Phone and Xbox checks** are pending until a place exists for this map.
