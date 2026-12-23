# Hub redesign: the salvage camp at the rift

> **Rustline (D144, owner Dec 16):** the merged Rust Lands hub district is named **Rustline**, replacing Sundown Flats and Scrapline. The district rows below keep their original names as the two halves of Rustline; internal ids (`western`, `postapoc`) stay unchanged.

> **Superseded (Dec 16, 2026, D54)** by [`hub.md`](hub.md). Keep this page for its plaza coordinates (the bus, wagon, vault, contract board and courtyard positions that OT-134 and OT-136 specify; the layout map below is read by a test). The three gateways, rope bridges, faction halls, torn-out islands and the five-slot ring are replaced by the 7-gate ring and the wedges. Section 11 (districts) continues as [`hub_districts.md`](hub_districts.md), the district appendix of hub.md.

The owner approved this rebuild after reviewing three concept images (t65u, "Yes, build the hub like those concepts"). The hub becomes a survivors' salvage camp, built where the worlds collided around the glowing Convergence rift. This document is the spec. The work is split into one lead PR (the gateways) and six board listings, OT-131 to OT-136.

| Concept | File |
|---|---|
| Hub overview: bus store, wagon trader, vault stash, rift and campfire, gateways, bridges to faction islands | [`concepts/hub/overview.jpg`](concepts/hub/overview.jpg) |
| Gateway map select: house doorway, tree arch, saloon doors, with a view of each Realm and a squad count above | [`concepts/hub/gateways.jpg`](concepts/hub/gateways.jpg) |
| Torn-out islands: horror, post-apocalyptic, cartoon | [`concepts/hub/islands.jpg`](concepts/hub/islands.jpg) |

The concepts set the mood and the layout. The build is blockier: primitives only (Parts and WedgeParts), no meshes, unions, decals or invented asset ids, and within the budgets below. The real geometry should read like the concepts from a phone screen and an Xbox at TV distance.

## 1. Rules for every piece

- **Rating and content:** Rifters is rated Moderate (13+). Horror means mood, not gore: no blood, wounds, corpses or body parts. **No alcohol anywhere** (no bottles, kegs, taps, "whiskey"/"beer" props or signs). The saloon gateway is swing doors and a cattle skull, not a bar. Barrels read as drink, so use crates and water drums instead.
- **Every existing hook keeps working:** the trader, shop and stash prompts (`HubServer.World.trader/shop/stash`), the faction booth prompts, the Onboarding beam targets and the `deploy_board` tutorial step, `Remotes.OpenPanel`, `SquadState`, the Convergence Beacon state (HubEvolution and HubEvolved), stage growth and the evolved hub. Moving a prompt part is fine; changing what it opens or how it is validated is not.
- **Checks:** `tools/hub_budget.luau`, `tools/hub_clipping.luau` (72 scenes, `0 hidden, 0 horizon`), `tools/clip_scan.luau`, `stylua`, `selene`, `typecheck.sh`, the Lune tests and `python3 studio/tools/check_test_guard.py` stay green. No budget cap is raised. Existing tests are never edited, renamed or removed unless the listing names them and the PR lists them under `## Test removals`.
- **Xbox and phone performance:** everything anchored. `CastShadow = false` on props under 4 studs. `CanQuery = false` and `CanTouch = false` on anything decorative. `CanCollide = false` on anything you cannot stand on or bump into usefully. No new `Light` unless the listing gives it a slot from a freed one, always `Shadows = false`. Particle emitters only where listed, `Rate <= 15`.
- **Readable at a glance:** each structure must be recognisable from the plaza at 30 studs with the Xbox camera. Silhouette first, then colour, then detail.
- **Coordinates** are hub world studs. `+x` is east, `-z` is north, toward the gateways and the Beacon. The plaza top is `y = 0.05` (`HubLayout.Plaza.top`). A coordinate here is a target: a PR may move a piece by up to 3 studs to pass `hub_clipping`, and says so in the PR.

## 2. Layout map

```
                              N (-z)
                    Beacon (0,-105)  r 7, 20 clear
      horror bridge                                   postapoc bridge
      (-86,-108)                                      (115,-81)
                 [Slasher]   [Forest]   [Dust]
                 x -26       x 0        x 26          gateways z -62
                 ===== diorama boxes z -64..-76 =====
                 .......  approach apron z -58..-46 .......
  booths                                                       booths
  x -88   [BUS  ]          ( rift (0,-8) )          [WAGON]    x 88
  z -45   x -64..-52       ( ring r 22   )          x 52..64   z -30
  ..45    z -20..8         ( fire (0,9)  )          z -19..7   ..30
                                spawn (0,30)
                             [ VAULT (0,44.5) ]   [BOARD (22,40)]
                             x -10..10, z 40.5..48.5
                     (old courtyard z 49..107 is freed)
                              S (+z)
```

| Area | Centre (x, z) | Footprint (studs) | Owner |
|---|---|---|---|
| Gateways (3) | x -26, 0, 26; threshold z -62, facing +z | `Gateways` structure: x 0, z -67, hx 46, hz 9 (z -76 to -58; room for a fourth gateway at the same 26-stud spacing) | **Lead** (this PR series) |
| Gateway approach apron | z -58 to -46, 8 studs wide in front of each gateway | kept clear of solids | everyone |
| Rift pillar | (0, -8) | radius 6, height 26 or less | OT-136 |
| Courtyard ring | (0, -8) | radius 22 (z -30 to 14): benches at r 15-18, string-light posts at r 20-21 | OT-136 |
| Campfire | (0, 9) | radius 2.5 | OT-136 |
| Store: rusty school bus | (-60, -6), long axis along z, counter faces +x | x -64 to -52 (awning included), z -20 to 8 | OT-134 |
| Trader: covered wagon | (60, -6), counter faces -x | x 52 to 64, z -19 to 7 | OT-134 |
| Stash: shipping container with vault door | (0, 44.5), long axis along x, door faces -z | x -10 to 10, z 40.5 to 48.5 | OT-134 |
| Faction booths | x +-88 (unchanged) | `HubLayout.Structures` Booth1-7 | unchanged |
| Rope bridges | `HubLayout.Bridges` ends (unchanged) | each 40 parts or less | OT-135 |
| Faction halls | each island's bridge landing (`HubLayout.Bridges[i].to`), moved 10 studs toward the island centre | 12 x 12 or less, facing the bridge | OT-135 |
| Torn-island dressing | each faction island, island-local | underside, rim band r 44-50, debris shell r 55-75 | OT-131, OT-132, OT-133 |
| Spawn | (0, 30) (unchanged) | pad 12 x 12, crystal ring r 12 | unchanged |
| Contract board | (22, 40), faces -z (the plaza) | x 17.4 to 26.6, z 38 to 41 (crate included); 16 parts, 0 lights; 7 studs from the vault | OT-138 |
| Beacon | (0, -105) (unchanged) | 20 studs clear of every structure | unchanged |

The current stalls (TRADER and STASH at z -21, the General Store at (0, -21)) and the old courtyard (`HubSocial`, z 49 to 107) are removed by OT-134 and OT-136. The vendors stay on the main island (`docs/hub-world.md`: a player never has to cross a bridge to play).

## 3. The pieces

### 3.1 Gateways (lead)

Three walk-through gateways replace the PR #140 deploy boards, pads and consoles. In `MapList` order:

| Map | Gateway | View through the opening |
|---|---|---|
| Slasher Town | a broken suburban house doorframe: clapboard jambs, a sagging porch roof, split planks | a night street: wet asphalt, a sidewalk, a house silhouette with a lit window, a street lamp, fog |
| Forest Cabin | a log-cabin door set in an arch of twisted dead trees | a moonlit pine clearing with a cabin and a glowing window, a full moon |
| Dust Creek | saloon swing doors in a plank frame with a cattle skull on the lintel | a dusk desert street: sand, a false-front building, mesas, an orange sky |

- **View:** a shallow lit diorama in a closed box behind the opening (z -64 to -76), seen through a faint shimmer plane. No surface images, no lights: the glow comes from Neon (moon, windows, lamp) and sky colours.
- **Squad indicator:** a `BillboardGui` above each gateway with the map name, a row of player pips and the squad count or countdown ("2/4 in squad", "Launching in 12s", "Walk in to join"). It is set server-side once a second from the same squad table `SquadState` uses. `AlwaysOnTop`, so the rift and the buildings never hide it from the spawn.
- **Queue:** walking into the opening (an invisible trigger volume in the threshold) joins that map's squad through the same server path as the prompt. Walking back out does nothing. Joining another gateway moves you to that squad. A `ProximityPrompt` on the threshold ("Join squad", X on a controller) is the fallback and still toggles join and leave. Touch joins are rate-limited and distance-checked on the server.
- **Sight lines:** `tools/hub_clipping.luau` checks that each opening is at least 70 per cent visible from the approach (12 and 24 studs out, and 8 studs to each side at 24, at eye heights 4 and 9) and that a 4 x 6-stud corridor through each opening is free of solids. It reports a `gateway` finding otherwise. The gateway plaques are read from the approach. The spawn reads the billboards, so the spawn sight line is not required for them.
- **Budget:** 150 parts or less for all three, 0 lights, 3 transparent parts (the shimmers), 15 Neon or less.

### 3.2 Plaza buildings (OT-134)

- **Store:** a converted rusty school bus. Faded yellow body, rust patches, flat tyres on blocks, a striped awning off the right side, a serving hatch with a counter, and the existing General Store clerk NPC behind it. The counter part is `world.shop`.
- **Trader:** a covered western wagon. Canvas hood on hoops, spoked wheels (cylinders and thin parts), a fold-down counter, crates of goods, a lantern. The counter part is `world.trader`.
- **Stash:** a corrugated shipping container with a heavy round vault door (a cylinder with a spoked wheel) on its north face. The door part is `world.stash`.
- **Budget:** 180 parts or less for all three, replacing the stalls and the General Store (49 parts today). 0 new lights, 4 transparent parts or less (bus windows), 6 Neon or less.

### 3.3 Rift and courtyard (OT-136)

- **The rift:** a jagged pillar of dark rock and violet Neon crystal at (0, -8), radius 6 or less and 26 studs tall or less, with a slow client-side pulse. It mirrors the Convergence state the Beacon already shows (read the existing workspace attributes, do not add new state). The Beacon at (0, -105) stays where it is.
- **The courtyard ring:** stone paving around the rift, 4 to 6 benches facing the campfire, string lights on posts (Neon bulbs on thin cables) and the campfire at (0, 9) with logs, stones and one fire emitter.
- **Removes** the old `HubSocial` courtyard (95 parts, 10 lights, 22 Neon) and moves any `HubDressing` piece that falls inside the ring.
- **Budget:** 140 parts or less, up to 6 lights (taken from the 10 the old courtyard frees), 1 emitter (rate 10 or less), 4 transparent or less, 30 Neon or less.

### 3.4 Rope bridges and faction halls (OT-135)

- **Rope bridges:** each `HubBridges` bridge becomes a plank-and-rope bridge with a slight sag, rope handrails on posts every 12 to 16 studs, and a post pair with the faction banner at each end. The deck stays walkable and keeps today's ends. `HubEvolved.restyleBridge` still turns them into light bridges when the hub evolves. 40 parts or less per bridge, as today.
- **Faction halls:** one small hall per faction island at its bridge landing, in the faction's colours, with the faction emblem and a plaque. It is persistent at every stage and fits around the stage specs. The vendors stay at the plaza booths. 28 parts or less per hall, 0 lights.

### 3.5 Torn-out islands (OT-131, OT-132, OT-133)

Each faction island should look like a chunk ripped out of its genre's Realm:

- **Underside:** jagged strata of rock and dirt in that Realm's colours, hanging roots, pipes, rebar or vines.
- **Rim band (island-local r 44 to 50):** that Realm's ground and props at the edge, as if the rest of the Realm was torn away there.
- **Debris shell (r 55 to 75):** pieces of that Realm drifting around the island, with a slow client-side orbit or bob.

| Island | Look |
|---|---|
| Horror (OT-131) | dead trees, broken white picket fence, tilted gravestones, a street lamp, grey-green fog spilling over the edge, roots and old iron pipes below. Mood only: no bodies, no blood. |
| Post-apocalyptic (OT-132) | cracked asphalt with a faded yellow line, a rusted car half off the edge, a chain-link fence section, a bent road sign, tyres, rebar and broken pipes below. |
| Cartoon (OT-133) | bright saturated grass, giant red mushrooms with white spots, big flowers, a floating chunk of a pink castle, rainbow blocks, green vines below. |

- **Where:** a pure data spec per island in `shared/src/shared/HubTornSpecs/<faction>.luau` (island-local positions, like `HubStageSpecs`), built by `places/hub/src/server/HubTornIslands.luau` under `HubWorld/Islands/<faction>/Torn`, so `HubEvolved.moveIsland` carries it when the hub evolves.
- **Hooks:** the first of OT-131 to OT-133 to merge creates the builder, its `Main.server.luau` step, its hub_budget group, its hub_clipping scene hook, one hub_clipping `floating` whitelist rule for the debris shell, and the client orbit module. Later PRs add only their spec file and a register line. On a rebase conflict, keep both sides.
- **Never** in the stage content's way: the dressing must pass `hub_clipping` at all 5 stages, in both the starting and the evolved hub.
- **Budget per island:** 90 parts or less, 6 Neon or less, 2 transparent or less, 0 lights. Only the horror island gets an emitter (1 fog emitter, rate 8 or less). The other four islands (fantasy, sci-fi, western, cyberpunk) follow in a later batch with 60 parts each held in reserve.

## 4. Budgets

Measured with `lune run games/extract/tools/hub_budget.luau` on `main` at d100a22 (before the redesign): hub peak steady total 2046 parts (cap 3200), 128 transparent (cap 150), core hub 19 lights (cap 19).

| Area | Parts | Lights | Transparent | Neon | Emitters | Replaces |
|---|---|---|---|---|---|---|
| Gateways (lead) | 150 or less | 0 | 3 | 15 | 0 | pads, boards, consoles (18 parts) |
| Plaza buildings (OT-134) | 180 or less | 0 | 4 | 6 | 0 | stalls and General Store (49 parts, 3 transparent) |
| Rift and courtyard (OT-136) | 140 or less | 6 or less | 4 | 30 | 1 | `HubSocial` (95 parts, 10 lights) |
| Rope bridges (OT-135) | 280 or less (40 each) | 0 | 0 | 14 | 0 | today's bridges (280 parts, 70 Neon) |
| Faction halls (OT-135) | 196 or less (28 each) | 0 | 0 | 14 | 0 | new |
| Torn islands (OT-131 to OT-133) | 270 or less (90 each) | 0 | 6 | 18 | 1 | new |
| Reserve: the other four islands | 240 | 0 | 0 | 0 | 0 | later batch |

Projected peak about 3060 of 3200 parts, about 142 of 150 transparent, core lights at 19 or below. If a piece comes in under budget, the headroom stays unspent.

## 5. Phases

| Phase | Work | Can start |
|---|---|---|
| 0 | This spec and the concept images | done |
| 1 | **Gateways** (lead PR): gateways, trigger queue, billboards, hub_clipping `gateway` check | built (93 parts) |
| 2 | OT-131, OT-132, OT-133 (islands), OT-134 (plaza buildings), OT-135 (bridges and halls) | now, in parallel |
| 3 | OT-136 (rift and courtyard): the ring covers today's stall row, so it merges after OT-134 | now; merges after OT-134 |
| 4 | Remaining four islands; Studio screenshot review (OT-089 tools); the owner's Xbox and phone pass | after phase 3 |

## 6. Owner check (Xbox and phone)

- From the spawn, all three gateways and their squad counts are visible, and each Realm shows through its opening.
- Walking into a gateway joins its squad, and the count goes up. X on the prompt leaves it.
- The bus, wagon and vault are easy to spot and open the same panels as before.
- The rift and campfire courtyard read as the centre of the camp. No frame drops on the phone.
- Islands look torn out of their Realms, with debris drifting around them. Nothing sinks into the ground.

## 7. Amendment (2026-12-07): five genres, five gateways, five islands

The owner approved five pure-genre maps (horror, western, post-apocalyptic, cartoon, fantasy; t70u and t71u), so the hub grows to **five gateways** (one per genre, fixed slots, sealed until the genre's map is registered) and **five torn-out genre islands** (the western island and the fantasy island are new). Full plan, budgets and the retirement of the Forest Cabin gateway: [`maps_genres.md`](maps_genres.md) section 7. Listings OT-131 to OT-136 are unchanged; the new hub listings are OT-146 (western island), OT-147 (five-slot gateway ring) and OT-149 (fantasy island). Section 3.5's note that the other islands "follow in a later batch" now means **western and fantasy first**, then sci-fi and cyberpunk.

## 8. Amendment (2026-12-07): the Homestead Isle (player base plots)

Owner direction t77u: a personal base plot for each player on the server. The plots go on a new **Homestead Isle** (terrain, radius 120, centre about (0, -4, 370)) south of the plaza, reached by a bridge behind the vault, with **14 plot slots** and a small commons. The **hub server size drops from 50 to 14** to match. Plots are drawn on the client with LOD; server-built hub parts rise from the 2,584 peak (hub_budget "Hub peak steady total" on 2026-12-07) to about 2,768 of 3,200. Budgets, LOD rules and the `plot_budget` tool: [`base_plots.md`](base_plots.md) section 2. The vault, bridges, gateways and islands in this document are unchanged; the bridge leaves the plaza behind the vault and must keep the vault's prompts and the spawn clear.

## 9. Amendment (2026-12-07): level bands on the gateways

Owner direction t80u. Each gateway billboard also shows the genre's recommended **level band** (for example "Lv 1 to 8") and a one-word status for the player's own level (*In range*, *Under-levelled* in amber, *Outgrown* in grey; never red). The billboard keeps its squad count and countdown; the extra line must fit inside the existing sight-line and `hub_clipping` gateway checks. Details: [`enemy_levels.md`](enemy_levels.md) section 2.

## 10. Amendment (2026-12-07): Drop Select after the gateway countdown

Owner direction t86u: the squad chooses its region and drop point. Gateways still queue by **map** (walk in or the prompt, up to 4, 10 s countdown). When the countdown ends the squad does not teleport at once: the leader (the first member) sees a **Drop Select** panel (regions with level bands, the rift points of the selected region, a 20 s timer, a "Drop in" button; members watch the pick; B leaves) and the squad launches at the confirmed rift point, or at the opening pick when the timer ends. The opening pick is the **leader's last drop** for that map if it is still valid (region unlocked, rift still there), otherwise the map's default region and rift (rev 10). While a squad is choosing it leaves the queue, so the gateway billboard shows "N squads choosing a drop" and a new squad can form. The gateway geometry, the sight lines and the `hub_clipping` checks do not change; the panel is a client UI docked inside the title-safe area. Full design: [`rift_points.md`](rift_points.md) section 4; hub server and remote: OT-205; screen: OT-206.

## 11. Amendment (2026-12-07, Game Bible rev 12): celestial bodies, the stitched land and the frontier camp

Owner direction t103u: *"In the hub please add celestial bodies to the starry void 'lighting up the hub'. Visual rehaul of the hub island needs done, needs the player plots to visually look and feel like a frontier camp on a 'land mass stitched together from different worlds'."* Owner addition (same day): the stitched world patches are the **seeds of themed districts** of a future, bigger hub.

The salvage camp at the rift (sections 1 to 10) stays: same gateways, vendors, Beacon, bridges and hooks. Rev 12 changes what the camp **stands on** (a patchwork of five Realms held together by glowing seams and stitches), how the plots **look** (frontier camp lots), and what **lights** it (bodies in the void). Every rule in section 1 still applies: 13+, **no alcohol anywhere** (campfires cook beans and boil water; no bottles, kegs, barrels of drink or bars), primitives only, no invented asset ids, every existing hook keeps working.

### 11.1 Celestial bodies in the void (built, lead)

Five bodies, one per Realm, built **on the client** from `Shared/HubCelestialSpec` by `places/hub/src/client/HubCelestialFx.luau`. Measured by `tools/hub_budget.luau` ("Celestial bodies"): **48 parts** (cap 50), **0 lights, 0 transparent parts** (everything is opaque or a fully invisible anchor), 1 emitter, 29 Neon. No server work, no per-frame code: motion is chained 120-degree CFrame tweens, nothing turns faster than once per 10 minutes, and placement re-runs only when `Lighting.ClockTime` changes.

| Body | Realm | Role | Look | Where |
|---|---|---|---|---|
| **The Crown of the Sundered Realm** | high fantasy | **key light** | A gold ringed planet: a 270-stud Neon globe with a pale equatorial belt and a deep-gold northern belt, an inner gold ring and an outer silver-violet ring (24 overlapping Neon segments), tilted 20 degrees open toward the island | 800 studs out, exactly on the moon's direction (`Lighting:GetMoonDirection()`); it covers the Roblox moon disc (19 degrees across, more than the evolved hub's 16.5-degree moon), so the moonlight reads as Crown-light |
| **The Shattered Moon** | slasher / horror | **rim** | A pale bone-white slate moon with three broken-off shards, a glowing teal **rift scar** where it cracked (the same rift glow as the island seams), and a trail of five debris rocks shedding slow dust (one emitter, off below graphics level 4) | 760 studs out, opposite the Crown's azimuth at 28 degrees elevation; turns once every 25 minutes |
| **The Candy Aurora** | cartoon | **fill** | A soft pink-to-cyan-to-lemon ribbon (two texture-free Beams, light emission 1) arching across the sky behind the Shattered Moon | 900 studs out, 20 to 52 degrees up |
| **The Dust Moon** | western | accent | A small sandy moon with a mesa-red band | orbits the hub at about 430 studs, one turn per 16 minutes |
| **The Scrap Moon** | post-apocalyptic | accent | A small corroded moon patched with steel plates | orbits at about 450 studs, one turn per 23 minutes |

**How they light the hub.** The hub stays at `ClockTime 0.5`, so the directional light is the moon, and the Crown is placed on the moon's direction, so the key light comes from the Crown by construction (if the moon is missing or below 15 degrees the bodies use a fixed fallback direction). Roblox has one directional light, so key, rim and fill map onto Lighting properties:

| | Source | Property | Before | Rev 12 |
|---|---|---|---|---|
| Key colour | the Crown's gold | `VisualPresets.hub_void.lighting.ColorShift_Top` | 130, 140, 230 | **255, 206, 150** |
| Rim / back | the Shattered Moon's rift teal | `ColorShift_Bottom` | 30, 20, 60 | **58, 96, 122** |
| Fill | the Candy Aurora (violet-pink lean, a touch brighter) | `LightingPresets.hub_void.Ambient` / `OutdoorAmbient` | 70, 78, 120 / 95, 110, 160 | **80, 80, 126 / 108, 110, 170** |
| Exposure | | `ExposureCompensation` | 0.25 | **0.3** |
| Diffuse | | `EnvironmentDiffuseScale` | 0.6 | **0.65** |

ClockTime (0.5), Brightness (1.6), fog and the `HubSky` atmosphere are unchanged. Tests: `tests/specs/lead-hub-celestial.spec.luau`; the old exact-value test "hub void: moonlit preset matches the design" was updated deliberately to the new fill values.

### 11.2 The stitched land: five Realm patches, each the seed of a district

The main island and the Homestead Isle become a **patchwork of five Realms** torn from their maps and stitched together around the rift. Each patch is the **seed of a named district**: today a themed patch of ground with a few landmarks; later (future work, OT-220) a district of a bigger hub with its own plots, vendors and streets. The core camp (plaza, rift and courtyard, gateways, vendors, vault, spawn) is **neutral ground** in the middle and never moves when a district grows.

| District (id) | Realm | Ground (terrain materials, 2 to 4 tints) | Seam colour | Landmark seed (OT-218) |
|---|---|---|---|---|
| **Sundown Flats** (`western`) | western (Dust Creek) | Sand, Sandstone, cracked Ground | rift teal | hitching rail, water trough, cattle skull on a post |
| **Lumenwild** (`fantasy`) | high fantasy | Grass, LeafyGrass, Slate path stones | rift teal | a rune stone and a lantern-lit arch of living branches |
| **Hollow Lane** (`horror`) | slasher | Mud, Ground, cracked Pavement | rift teal | a tilted streetlight and a picket fence (mood, no gore) |
| **Scrapline** (`postapoc`) | post-apocalyptic | Asphalt, Concrete, Rock | rift teal | a rusted car door windbreak and a rebar fence |
| **Toonfield** (`cartoon`) | cartoon | bright Grass, Sand in candy tints | rift teal | a giant mushroom and a springboard (slapstick only here) |

**Layout as data, not geometry.** District names, ids, colours and boundaries live in one pure module, `Shared/HubDistricts.luau` (OT-214): each district is an **angular sector** around the rift centre (`HubLayout.RingCentre`) with an inner radius (the edge of neutral ground, about 60 studs, outside the courtyard ring and the vendor footprints) and an **open outer edge** (the current island rim today; a bigger radius when the hub grows). The Homestead Isle is split into the same five sectors around its own centre. Terrain painting, seams, plot variants and district vendors all read this module, so growing a district means changing its outer radius in data, not rebuilding the camp.

- Suggested sectors (degrees, 0 = east, clockwise seen from above; OT-214 may adjust by up to 10 degrees to suit the gateways and bridges): Sundown Flats 330-42, Scrapline 42-114, Toonfield 114-186, Hollow Lane 186-258, Lumenwild 258-330. The western sector faces the western faction island (theta 0) and the gateways (north) sit on a sector seam so no single district owns the map select.
- Neutral ground: plaza disc, courtyard ring r 22 around (0, -8), the gateway apron, vendor footprints and the spawn pad stay on their current materials.

### 11.3 Seams: rift scars, stitches and bridges

Where two districts meet, the land shows the join:

- **Rift-scar fissures** along each sector boundary: a shallow terrain groove (1 to 3 studs deep, never deeper than a player can step out of) with thin Neon teal edge strips at intervals, broken into 6 to 12-stud runs. Same teal as the Shattered Moon's scar (rim colour, 120, 255, 228 for Neon).
- **Mismatched ground:** the two materials meet with a ragged edge (alternating 4 to 8-stud teeth), never a straight line.
- **Stitches:** big iron **staples** (3-part brackets, CorrodedMetal) across the fissures every 10 to 16 studs, and **rope or plank bridges** (2 to 6 parts each) where a path crosses a fissure. Paths always cross on a walkable plank or flat ground (slope under 9 degrees); a fissure never blocks a door, prompt, gateway apron or the spawn.
- Seams are generated **from `HubDistricts`** boundaries (a seam is "the line between sector A and sector B from radius r0 to r1"), so a district growing outward extends its seams by data.

### 11.4 Plots as frontier camp lots

Every plot slot on the Homestead Isle (base_plots.md section 2) is a **frontier camp lot** before and around whatever template the player builds. The lot kit is drawn by the client plot renderer (OT-187) as part of the plot, not by the server:

- **Palisade fence** around the 36 x 36 lot (sharpened log posts, WoodPlanks / Wood; a gate gap facing the isle's commons), a **canvas tent** (tier 0) that becomes a **cabin** frame at tier 2, a **campfire** (stone ring, logs, a cooking pot or kettle; no alcohol, ever), a **lantern post** (the one warm practical colour, 255, 200, 140; Neon glass, no new Light), **crates** and a sack pile, and a **signpost** with the owner's name.
- **District variants:** the lot takes the district of the patch its slot sits on (`HubDistricts.forPoint`), and the kit swaps materials and one or two landmark pieces: Sundown Flats (adobe-and-plank palisade, cattle skull, a **water trough**), Lumenwild (living-branch fence, rune-stone fire ring, banner), Hollow Lane (picket fence, porch lantern, crooked sign), Scrapline (sheet-metal fence, a steel-drum fire pit, tarp tent), Toonfield (candy-striped fence, oversized mallet sign, bouncy tent). The base template the player picks (Frontier Homestead and the others) still decides the buildings on top; the district decides the ground and the camp kit around them.
- **Budget:** the camp kit counts inside the plot's 300-part full-detail cap and its 24-part LOD shell (`plot_budget`, OT-186): kit 40 parts or fewer at full detail, 8 or fewer in the shell; 2 Neon or fewer (the lantern glass and the fire glow), 0 lights, 0 transparent.

### 11.5 Central camp landmarks

The neutral core keeps its pieces and hooks, restyled to tie the districts together: the **drop rift gate** (the gateway ring of section 3.1 / OT-147 gains a rift-scar teal frame trim where its sector seam runs under it), the **notice board** (OT-138's contract board, with pinned flyers from each district), and the **vendors** (bus store, wagon trader, vault) each get a small patch of district ground and a district pennant so it is clear the camp is shared by all five. Future district vendors (one per district) are reserved in `HubDistricts` as `vendorSlot` data only; they are not built in rev 12.

### 11.6 Budgets (rev 12)

| Piece | Parts | Lights | Transparent | Emitters | Where counted |
|---|---:|---:|---:|---:|---|
| Celestial bodies (built) | 48 (cap 50) | 0 | 0 | 1 | `hub_budget` "Celestial bodies" |
| District terrain patches (OT-214) | 0 (terrain only) | 0 | 0 | 0 | terrain write at boot, at most 1 s |
| Seams: fissure edges, staples, seam bridges (OT-215) | 120 or fewer | 0 | 0 | 0 | `hub_budget` new "Seams" group |
| Camp landmarks restyle and five district landmark seeds (OT-218) | 80 or fewer added (40 restyle, 8 per seed) | 0 | 0 | 0 | `hub_budget` new "District landmarks" group |
| Hub ambience (OT-219) | 0 to 3 | 0 | 0 | 2 or fewer more | `hub_budget`, `verify_audio` |
| Camp kit per plot (OT-216, OT-217) | 40 full / 8 shell | 0 | 0 | 0 | `plot_budget` (inside 300 / 24) |

Projected server-built peak with the Homestead Isle (about 184) and rev 12: **2,632 today + 184 + 120 + 80 = about 3,016 of 3,200**; transparency unchanged at 134 of 150. Any piece that comes in under budget leaves its headroom unspent. On phones: everything anchored, `CastShadow = false` under 4 studs, no new lights, emitters gated by graphics level, no per-frame loops.

### 11.7 Future work: districts of a bigger hub (not in rev 12)

For district growth staging, capacity planning, and expansion rules, see [`hub_districts.md`](hub_districts.md).

Expansion is **future work**, planned in OT-220 (design only): each district grows outward from its patch into a district with its own streets, district vendors, more plot slots in that district's style and district events. The rules that keep it possible start now: district data in `HubDistricts` (no district name or boundary hard-coded in geometry), seams generated from boundaries, open outer edges, and the neutral core never moved. Growing the hub will need the owner's decision on server size, streaming and budgets first.

### 11.8 Listings

OT-214 district data and terrain patches (High), OT-215 seams (High), OT-216 frontier camp kit (High), OT-217 district camp-kit variants (Normal), OT-218 central camp landmarks restyle (Normal), OT-219 hub ambience (Normal), OT-220 district expansion plan (Low, design only).
