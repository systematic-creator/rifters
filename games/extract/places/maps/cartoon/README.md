# Wacky World — Sprinkle Square (cartoon, region 1)

Bright and goofy on the surface, wrong underneath; slapstick stakes only.
**Status: Part 1 ground plan built (OT-321).** The lead registers the map in
`MapList` and `PlaceIds` and creates its place when this merges. This map is
not registered yet, and no Roblox place has been created for it.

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
  `cartoon_room` (the default) and `cartoon_cache` (three spots).

## Layout (-Z is north)

```text
                    N (-Z)
  +----------------------------------------------------+
  | Candy Factory plot      |        Mushroom Park plot |
  | (reserved)              |        (reserved)         |
  |            North path   |   Mushroom Gate (rift)    |
  | West path  [ Sprinkle Square ]  East path           |
  | Candy Lane |  fountain + plaza  |                   |
  | exit       Toy Parade Route (reserved strip)        |
  | Sprinkle Gate (rift)    |        Big Top plot       |
  |                         |        (reserved)         |
  +----------------------------------------------------+
                    S (+Z)
```

- **Ground and boundary:** one grass ground slab and four low boundary
  walls at the 400-stud edge, with four pastel paths from the square.
- **Sprinkle Square (centre):** a 96 × 96 plaza, a fountain, four benches
  and four lamp posts (no light instances in Part 1).
- **Reserved plots (Part 2 builds the landmarks here):**
  - `CandyFactoryPlot` (north-west, 84 × 62 pad, posts and a sign board)
    for the candy factory;
  - `ToyParadeRoute` (the 360 × 16 strip at z = 68, two arches and two
    float bases) for the toy parade route;
  - `BigTopPlot` (south-east, 84 × 84 pad, posts and a centre pole) for
    the big top;
  - `MushroomParkPlot` (north-east, 84 × 62 pad, posts and three giant
    mushrooms) for the giant-mushroom park.

## Markers

| What | Count | Where |
| --- | ---: | --- |
| Rift points | 2 | `cartoon_sprinkle_gate` (Sprinkle Gate, default, south-west) and `cartoon_mushroom_gate` (Mushroom Gate, north-east), each 18 × 10 × 18 on flat grass |
| Field exits | 2 | Parade Arch Exit (east) and Candy Lane Exit (west) |
| Loot spots | 16 | spread across all four quadrants and the square edges; 13 roll `cartoon_room`, 3 roll `cartoon_cache` |
| Raid spawns | 4 | around the default rift |
| Killer spawns | 2 | the Wind-Up Mayor (`windup_mayor`, radius 180) at the square and Jack-in-the-Box (`jack_in_the_box`, radius 55) at the big top plot |
| Patrol points | 7 | five around the Mayor's square, two at the big top plot |
| Mob spawns | 13 | seven Jelly Hecklers (`jelly_heckler`) and six Clockwork Chicks (`clockwork_chick`), spread away from the rifts |
| Containers | 5 | two crates, a drawer, a toolbox and a cabinet, each on its own loot spot |

No killer spawn lies within 60 studs of a rift, and no mob or patrol point
within 40 (`rift_check` passes). The two killer territories stay apart:
the Mayor works the square and its north lane, Jack works the big top plot,
and the parade strip leaves an open side route around both.

## Budget

Measured with `lune run games/extract/tools/map_budget.luau`: **149 parts
of 4,999, 0 lights of 21, 46 transparent of 132, 0 Neon of 29, lowest Y
-2** (containers counted, as the tool counts them). It uses no lights and
no Neon parts; the transparent count is the hidden markers plus the two
rift zones and two field exits. `clip_scan --place cartoon`: 0 errors,
0 warnings. `rift_check`: 0 findings.

## Content rules

Primitives only; no invented asset ids. Bright saturated colours. No
alcohol anywhere, no blood, and no real-looking weapons: the Mayor's key
and Jack's lid are toys, and every prop here is a pad, post, bench, arch
or mushroom. Player-facing copy says Rifters, Realm and Credits (C).

## Framework requests

- **Registration (lead):** a `MapList` entry (genre `cartoon`, region
  `cartoon`, the two rift ids and names above), `PlaceIds`, and a Roblox
  place for `cartoon`. The `LoadingTips` card for `cartoon` is added in
  this part and matches the manifest.
- **Sounds:** a verified id for `cartoon_xylophone_bed` in `Sounds.luau`.
- **Part 2 (OT-145 split):** build the candy factory, the toy parade
  route dressing, the big top and the giant-mushroom park on the reserved
  plots above, keeping every doorway at least 5 studs wide.
- **Phone and Xbox checks** are pending until the lead creates the place.
