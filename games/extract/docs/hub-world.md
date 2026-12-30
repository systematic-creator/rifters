# Hub world: the floating island

> **Archived (Dec 16, 2026, D54).** The approved hub is [`hub.md`](hub.md). The islands and bridges described here are live until the `hubLayoutV2` switch (H14), then removed. The Convergence rules formerly in sections 8 and 9 now live in [`convergence.md`](convergence.md) (rev 50); the copies below are historical.

Design for the hub's visual rebuild (owner request t27u, decision D29). (Built in revisions 2 to 12: terrain, void, islands, bridges, stages, evolution.) The work is split into outside-agent tasks OT-035 to OT-046 (section 11).

The owner's words: the hub starts as grassy plains, a large chunk of terrain floating through a starry void. Each faction first appears at a frontier level of land development (a freshly arriving, developing void chunk) and grows visually at contribution thresholds. Progress follows the highest contribution on the server. Each faction has its own offshoot island as its HQ. When every faction meets a threshold, the island goes through an "evolution", maybe after a big quest with epic or legendary loot.

## 0. Summary

| Topic | Decision |
|---|---|
| Main island | Procedural terrain, radius about 150 studs, grass plains, rock and roots underneath, floating debris around it. Built in code at server start. |
| Sky | Black skybox with 5000 procedural stars (`Sky.StarCount`), moon, violet/teal ambient, a little atmosphere haze. No uploaded assets. |
| Faction islands | 7 offshoot islands (radius 50) on a ring about 300 studs out, one per faction `order`, each joined to the main island by a bridge about 100 studs long. |
| Stage | `stage = Faction.tierOf(faction, cpTotal)` (1-5) of the **highest contributor among players present**. Stage 1 Frontier, 2 Outpost, 3 Settlement, 4 Stronghold, 5 HQ. |
| Live rule | Re-evaluated every 2 s. Growth is immediate (animated). Shrinking waits 15 s after the top contributor leaves. A stage nobody present has reached is never shown. |
| Evolution unlock | *(Superseded by D211 and D382, 2026-12-30: each player needs their own FP at rank 4 in any three visible factions.)* Old rule: every **open** faction at stage 4 (800 FP, the same FP as tier 4) on this server, by the same "highest present" rule, with at least 5 open factions. Stubs (Fantasy, Sci-Fi today) do not count until they open. |
| Evolution quest | "The Convergence": 3 persistent chapters per player, then a co-op ritual at the Beacon in the hub. |
| Rewards | Per participant: 1 legendary + 2 epic items from existing loot, and +150 FP in every open faction. |
| Evolved island | Crystal bloom, aurora sky, a larger main island with a living-light tree at the Beacon, light bridges, a glowing crown on every faction HQ. One-way for the server once it happens. |
| Persistence | `profile.hub.evolution` (profile v4). The island is evolved on a server while any present player has finished the quest, and stays evolved for the server's life. |
| Budgets | At most about 3000 added parts, 12 lights, 6 particle emitters per island (gated by distance), Terrain at 4-stud voxels, StreamingEnabled. |

## 1. Terrain (procedural, code only)

**Why code:** Rojo cannot carry terrain from the repo, and the owner has no Studio. Terrain is generated on the server at start from a **pure, seeded shape module**, so it is deterministic (every server builds the same island) and testable in Lune. Terrain never lives in the published place file.

### Modules

| File | Kind | Role |
|---|---|---|
| `shared/src/shared/HubLayout.luau` | pure data | Every coordinate in this document (islands, bridges, Beacon, spawn, `VoidY`). |
| `shared/src/shared/HubTerrainShape.luau` | pure | `topY(island, x, z)`, `bottomY(island, x, z)`, `materialAt(island, x, y, z)`, `inside(island, x, z)`. Uses `math.noise` with a fixed seed. Plain numbers only, no Roblox types. |
| `places/hub/src/server/HubTerrain.luau` | server | Applies the shape with `Terrain:WriteVoxels` (and `FillBall`/`FillBlock` for debris cores). |

### Main island

- **Centre** `(0, 0, 15)` (x, top y, z). The existing hub content must stay exactly where it is: booths at x = +-88, trader and stash stalls at z = -21, the **General Store** storefront at `(0, -21)` with an 8-by-4-stud footprint, deploy pads z = -60 to -67.5, courtyard around z = 78, `SpawnLocation` at (0, 0.5, 30). All of it sits within 100 studs of the centre.
- **Outline:** `r(theta) = 150 + 8 * noise(theta * 1.7)`; roughly circular with soft lobes. The outer 6 studs roll down into a rounded lip (no vertical drop at the edge, so phones do not fall off by accident).
- **Top surface (the grassy plains):**
  - `d` = distance from the centre. Flat at `y = 0` for `d <= 115` (the hub's booths and pads assume a flat floor).
  - From 115 to 140 it blends (smoothstep) into gentle rolling hills up to +2 studs: `hills * (0.55 + 0.45 * noise(x / 45, z / 45))` (it was +7; the crest hid the faction islands' plates from the plaza, see `docs/hub-clipping.md`).
  - Material from the top: 3 studs `Grass`, 4 studs `Ground` (dirt), then `Slate`/`Rock`.
- **Underside (rock and roots):**
  - A tapered cone down to about `y = -75` at the centre: `bottomY = -75 * (1 - (d / r)^2)^0.8 + 14 * noise(x / 20, z / 20)`. The noise makes stalactite spikes.
  - Last 12 studs `Basalt`.
  - **Roots:** 40 to 60 thin tapered `Wood`/`Mud` parts (cylinders in 3 segments each) hanging from the rim and underside, in `Folder "Roots"`, `CanCollide = false`.
- **The existing `Plaza` Part** (240 x 2 x 240 concrete in `places/hub/default.project.json`) is removed. A thin `Concrete` **paved disc** (Part, cylinder, radius 100, 0.4 thick) at y = 0.2 marks the plaza instead, so the hub keeps its stone floor in the middle and grass outside it.
- **Walkable edge:** `Terrain` collides, so the whole top is walkable. Add a low visual rim of rocks and bushes (parts) at the lip; they are scenery, not walls.

### Faction islands

- Radius 50, thickness about 30, a shallow bowl: top flat at its own `y` for `d <= 45`, rounded lip. Underside is a cone down to about -30 below the top.
- Top material at **all stages is `Ground`/`Rock`** (bare land: a freshly arrived chunk). The growing "turf" is a stage visual (section 6), not terrain, because terrain writes at runtime are expensive and cannot be undone cheaply when a stage drops.
- Layout and heights are in section 3.

### Floating debris

- 12 to 16 rock chunks around the main island at radius 190 to 260 and heights -60 to +90: each one `FillBall` terrain core (radius 4 to 12) plus 2 to 4 `Slate` parts on it. They bob very slowly (client-side tween, 1 per chunk, off beyond 300 studs).
- 6 "far chunks" (no terrain, 4 to 8 `Slate` wedges each) at radius 450 to 700, y -200 to +150. They only give depth against the stars.
- Debris is static scenery: `CanCollide = false` except the terrain cores.

### Build time and order

- Voxel grid 4 studs. Write in 128-stud chunks (`WriteVoxels` with `Region3int16` and 3D arrays) and `task.wait()` between chunks so the server does not time out. Whole terrain in at most 4 seconds on the server.
- **Order:** the central chunk (spawn and plaza) first; then the rest of the main island; then faction islands; then debris.
- `Main.server.luau` builds terrain **before** `HubServer.start`. It sets the attribute `workspace.EX_HubReady = true` when done. The loading screen (`LoadingScreen.luau`) already closes within 8 seconds; it may also wait for `EX_HubReady` within that limit.
- A player who falls during startup is caught by the void plane (section 2).

## 2. Starry void, lighting and fall safety

No uploaded assets anywhere. Roblox built-in `rbxasset://` textures (for example the default particle sprite) are allowed.

- **Sky** (`HubSky.luau` plus `VisualPresets.hub_void.sky`, server): a `Sky` instance in `Lighting` with the OT-109 `hub_void` faces, `StarCount = 5000`, `CelestialBodiesShown = true` (the moon only, `SunAngularSize = 0`). Roblox stars stay visible over the uploaded void. `HubSky` still creates the atmosphere; `Atmosphere.applyVisual` applies the faces.
- **Lighting preset** `hub_void` added to `LightingPresets.luau` (and applied instead of `daylight` in `HubServer.start`):

  | Property | Value |
  |---|---|
  | ClockTime | 0.5 (the moon high) |
  | Brightness | 1.6 |
  | Ambient | { 80, 80, 126 } (rev 12; was { 70, 78, 120 }) |
  | OutdoorAmbient | { 108, 110, 170 } (rev 12; was { 95, 110, 160 }) |
  | FogColor | { 6, 8, 20 } |
  | FogStart / FogEnd | 600 / 3500 (far islands fade into the void) |
  | ExposureCompensation | 0.3 (rev 12; was 0.25) |

  The island must read as "moonlit plains" and stay bright enough to see on a phone outdoors. Keep the existing hub lanterns and booth lights.
- **Celestial bodies (rev 12):** five client-built bodies light the void; the Crown sits on the moon's direction so the key light comes from it. Spec, colours and budgets: [`hub_redesign.md`](hub_redesign.md) section 11.1.
- **Atmosphere** instance: `Density 0.18`, `Offset 0`, `Color` { 120, 110, 190 }, `Decay` { 20, 30, 70 }, `Glare 0`, `Haze 0`. Keep haze at 0 so stars stay visible.
- **Post effects (client, one `ColorCorrectionEffect` plus one cheap `BloomEffect`):** now data in `Shared.VisualPresets.hub_void`, created by `FrameworkClient.WorldFx` and switched by graphics tier (`Shared.VisualQuality`; see `studio/docs/visual-direction.md`): ColorCorrection contrast 0.1, saturation +0.22; Bloom `Intensity 0.45, Size 22, Threshold 1.0`. Off on the lowest graphics levels (1-2); bloom from level 5 and on every phone left on Automatic.
- **Procedural extras (client):**
  - **Void dust:** one `ParticleEmitter` on an invisible part that follows the camera: 20 slow motes, the default sprite, tinted. Off beyond quality level 3.
  - **Shooting stars:** every 15 to 25 s one star part with a `Trail` crosses the sky high above (a single reused part).
- **Void kill and respawn:**
  - `HubSafety.luau` (server) checks every 0.25 s: a player whose root is below `HubLayout.VoidY = -140`, or outside `|x|,|z| > 900`, is moved to the spawn point with `PivotTo`, and `AntiCheat.allowTeleport(player)` is called first so the teleport is not flagged. They see the message "The void gave you back." and lose nothing (the hub has no loss).
  - The check also catches players who fall while the terrain is still being built.
  - Do not write `workspace.FallenPartsDestroyHeight`: scripts lack the capability and the write throws (it broke the hub on Dec 4). The engine default (-500) is far below the -140 safety line, which is the real net.
- **Falling off:** low terrain lip, bridge rails (section 4), and the safety net above.

## 3. Layout: faction islands around the main island

Coordinates are `(x, top y, z)` in studs. The hub's world origin does not move. Each faction's island index is its `order` field in `Factions/<id>.luau` (do not change those). West islands (orders 1-4) are on the same side as the west booths, east islands (5-7) on the east, so each island is on the side of its booth.

Ring centre `(0, 15)`, ring radius 300. Angle `theta` is measured in the x-z plane from +x toward +z.

| Order | Faction (name) | Genre | theta | Island centre (x, y, z) | Radius | Bridge: main-island end | Bridge: island end |
|---|---|---|---|---|---|---|---|
| 1 | Horror (The Lantern Wake) | horror | -125 | (-172, 6, -231) | 50 | (-86, 0, -108) | (-142, 6, -188) |
| 2 | Fantasy (The Gilded Oath, stub) | fantasy | -165 | (-290, 12, -63) | 50 | (-145, 0, -24) | (-240, 12, -49) |
| 3 | Sci-Fi (Orbital Salvage Union, stub) | scifi | 165 | (-290, 12, 93) | 50 | (-145, 0, 54) | (-240, 12, 79) |
| 4 | Cartoon (Toon Brigade) | cartoon | 125 | (-172, 6, 261) | 50 | (-86, 0, 138) | (-142, 6, 218) |
| 5 | Post-Apocalyptic (Rust Caravan) | postapoc | -40 | (230, 8, -178) | 50 | (115, 0, -81) | (190, 8, -144) |
| 6 | Western (Dust Creek Outfit) | western | 0 | (300, 14, 15) | 50 | (150, 0, 15) | (248, 14, 15) |
| 7 | Cyberpunk (Neon Syndicate) | cyberpunk | 40 | (230, 8, 208) | 50 | (115, 0, 111) | (190, 8, 174) |

- Adjacent islands are 200 studs or more apart. Every bridge is 95 to 110 studs long with a slope under 9 degrees.
- **Convergence Beacon:** on the main island at `(0, 0, -105)`, north of the deploy boards, a 14-stud ring plinth with 7 pillars, one per faction (section 8). Do not put anything else within 20 studs of it.
- **Spawn** stays at `(0, 0.5, 30)`. A "hub compass" is not needed: each bridge starts next to the booth of the same faction, and each island's beacon pillar (section 6) is visible from the plaza.
- **Launch pads:** not used. Pads fling players through the anti-cheat speed checks, are hard to control on touch, and fail on a lag spike. Bridges only. (A later optional shortcut: a pad that teleports to the island's landing with `PivotTo` and `allowTeleport`.)
- **A faction island is a destination, not a necessity:** vendors, stash, shop and deploy boards stay on the main island, so a player never has to cross a bridge to play. The island holds the HQ show-piece, a lookout, a plaque with the contributor's name and a small "Faction Archive" prop (cosmetic for now).

## 4. Bridges

- Built by `HubBridges.luau` (server) from `HubLayout`. Each bridge follows a gentle arch: 10 segments of about 10 studs, each a deck Part (10 x 0.6 x 8) tilted to follow the line, with posts every other segment and two rails (1.2 studs high, `CanCollide = true`), plus 2 `PointLight`-free glow strips (Neon, 0.2 thick) in the faction accent colour.
- About 36 parts per bridge, 252 for all. Material by stage of the island (client tint): Wood at stages 1-2, Metal rope-and-plank at 3-4, faction accent at 5. After evolution: Glass/Neon "light bridge" (section 9).
- A bridge is **always present** and walkable, even at stage 1 (the island exists, it is just undeveloped), but a frontier island's bridge is a rough plank-and-rope bridge.

## 5. The stage system

### Contribution to stage

- A faction's **contribution** is `profile.factions[id].cpTotal` (lifetime FP; it never goes down; spending FP does not lower it). This is the same value that sets the shop tier.
- **Stage = `Faction.tierOf(faction, cpTotal)`**, 1 to 5. With today's data the thresholds are 0, 100, 300, 800, 2000 FP in every faction (they come from each faction's own `tiers`, so a faction may change them later and the island follows).
- This ties directly to `docs/economy.md`: a steady player reaches tier 2 on day 1, tier 3 on day 2, tier 4 on day 3 to 9 and tier 5 on day 7 to 19 (Cartoon 19 to 26), depending on the faction. Stage 4 (800 FP) is therefore a "first week" goal and stage 5 (2000 FP) is the long-term goal.

| Stage | Name | FP (default) | Typical day (steady player, economy.md) | Look |
|---|---|---|---|---|
| 1 | Frontier | 0 | day 0 | A freshly landed chunk: a camp, a flag, crates, bare ground |
| 2 | Outpost | 100 | day 1 | First timber buildings, a cleared turf patch |
| 3 | Settlement | 300 | day 2-3 | Several buildings, paths, lighting |
| 4 | Stronghold | 800 | day 3-9 | Defences, landmark tower, busy yard |
| 5 | HQ | 2000 | day 7-26 | The finished headquarters, crowned |

### Highest on the server (the rule the owner chose)

1. Every `RefreshSeconds = 2`, the server reads each present player's profile (`ProfileStore.get(player)`), skipping players whose profile has not loaded yet.
2. For each open faction it finds the **maximum cpTotal** among present players, and the stage that gives. Ties show the player who got there first. The island plaque shows that player's display name ("Raised by <name>") and the stage name. If nobody present has any FP, the stage is 1.
3. A **stub** faction (`status = "stub"`) stays at stage 1 and its plaque says "SOON". It is never counted in the evolution check.
4. **Growth:** a higher stage is applied immediately (animated, section 6).
5. **Shrink:** a lower stage is applied only after it has stayed lower for `StageDownDelay = 15` seconds (the top contributor left). A rejoin inside the window cancels it. The island never shows a stage that nobody present has reached, apart from this 15-second grace; this is the one deliberate exception, so that a lag spike or a quick teleport does not tear a city down and rebuild it.
6. Players in a squad countdown still count until they leave the server.

### Server system (`HubStages` + `HubStageService`)

| File | Kind | Role |
|---|---|---|
| `shared/src/shared/HubStages.luau` | pure | `compute(factions, standings, now)` -> per-faction `{ stage, topCp, topUserId, topName }`; `settle(previous, target, now, downDelay)` -> applied stage with the grace rule; `evolutionReady(stages, factions, config)` -> bool and missing list. |
| `places/hub/src/server/HubStageService.luau` | server | The 2-second loop, `PlayerAdded`/`PlayerRemoving` hooks, calls `HubStages`, writes the result. Also exposes `HubStageService.refresh()` which `HubServer` calls after a sale or quest claim so the island reacts in the same second. |

**Replication: attributes, no new remote.** The server writes attributes; Roblox replicates them for free, and a client cannot spoof them for anyone else.

- On each `workspace.HubWorld.Islands.<factionId>` Model: `Stage` (1-5), `TopName` (string, `""` if none), `Open` (bool).
- On `workspace.HubWorld`: `Evolved` (bool), `ConvergenceReady` (bool), and `RitualState` (string, section 8).
- Configuration lives in a new `Config.Hub` table: `RefreshSeconds = 2, StageDownDelay = 15, EvolutionStage = 4, MinOpenFactions = 5, VoidY = -140` and the evolution numbers of section 8.

### Clients build or tween

- The **server builds the geometry of the current stage** (so collisions and streaming are authoritative). Stage content is cumulative: stage n adds the groups listed for stage n and removes the groups its `remove` list names.
- A client script (`HubVisuals.luau`, section 6) listens to `AttributeChanged("Stage")` and `ChildAdded` on each island. New groups **grow in** (scale from 0 with an elastic tween over 1.5 to 4 s, parts popping in a wave from the island centre). Removed groups are first marked `Dismantle = true` by the server; clients shrink them, then the server destroys them 2 s later.
- Client-only extras (not collidable, not replicated): lights flicker, flag cloth sway, smoke and ember emitters, floating motes, billboard signs. They exist only within 250 studs of the camera (LOD, section 10).

## 6. Stage visuals: the faction islands

### Shared rules

- **Primitive parts only** (Block, Ball, Cylinder, Wedge), Roblox materials, no meshes, no decals, no unions, no uploaded assets.
- **Island-local coordinates:** the island centre is the origin, +Y up, local -Z faces the main island (towards the bridge). Stage content is defined as a **pure part-spec list** in `shared/src/shared/HubStages/<factionId>.luau` (data, `--!nonstrict`, validated by `HubStageSchema`), not as Roblox calls, so it is testable in Lune: counts, bounds (inside radius 46 for stage content, no part below the turf plane) and colours.
- Spec fields per part: `{ name, shape, size, cf = { x, y, z, rotY }, color, material, collide, glow? }`, and per group `{ id, stage, parts, remove? }`.
- **Turf discs:** each stage adds one thin `Grass` cylinder (0.1 thick, top 0.04 above the terrain at **every** stage, radius 14 / 24 / 33 / 41 / 48 but never past the island's `flatRadius`) so the green literally spreads as the faction grows. It is flush with the ground the specs were written for (island-local y = 0): a raised turf buries the stage parts, the pillar and the players' feet (`docs/hub-clipping.md`). `HubStageSchema.settle` lowers each ground group so its lowest part rests on y = 0. (Fantasy and Cartoon use their own tint at stage 5.) One part each.
- **Beacon pillar (always loaded):** a tall thin Neon pillar in the faction accent colour at each island's centre, height `20 + 12 * stage` studs. Each pillar is the only part in its own `Persistent` model under `HubWorld.Islands.Beacons`; faction island bodies keep their default streaming mode. It is the faction's far LOD: from the plaza you see seven coloured lights, taller for more developed islands.
- **Plaque:** a small sign by the landing: faction name, "Stage name (n of 5)", "Raised by <TopName>". Text comes from `Strings.luau` keys `hub.stage.*`.
- **Part budget per island, cumulative:** stage 1 at most 25, stage 2 at most 60, stage 3 at most 110, stage 4 at most 180, stage 5 at most 280. Lights: at most 12 `PointLight`/`SpotLight` per island at stage 5, `Range <= 14`, `Shadows = false`.
- Colours and materials come from the faction's own `booth`/`npc` data, so a faction that changes its look changes its island.
- A stub faction shows only stage 1 plus a "SOON" banner. Its stage 2 to 5 specs may be written later when the faction opens.

### Stage list per faction

Frontier is the freshly landed camp. Stage 5 is the HQ. Everything is fictional and 13+ (spooky, never gory).

| Faction | 1 Frontier | 2 Outpost | 3 Settlement | 4 Stronghold | 5 HQ |
|---|---|---|---|---|---|
| **Horror**, The Lantern Wake (accent amber, wood and iron) | A leaning tarp tent, one lantern post, a signal fire, supply crates, thin fog | Timber vigil hut, four lantern posts in a ring, a plank walkway, a well | Small chapel with a bell frame, graveyard fence with leaning markers, lantern lines | Watchtower with a lit lantern at the top, cemetery gate with iron arch, walled yard, hanging lantern chains | **The Lantern Wake hall:** gothic hall, a spire with a giant lantern that sweeps a soft cone of light, buttresses, lit stained-colour windows (coloured Neon panes), bell tower |
| **Fantasy**, The Gilded Oath (gold and royal blue; stub: stage 1 only for now) | Pavilion tent with a banner pole, a campfire, a sword in a stone | Timber lodge with a banner, archery targets, a round table | Stone great hall with a thatch roof, stable, market stalls, a fountain | Keep tower with battlements, a curtain wall with a gate, banners on every post | **The Gilded Hall:** castle with four gilded spires, a drawbridge-style gate, a golden crest sphere floating over the keep |
| **Sci-Fi**, Orbital Salvage Union (steel and cyan; stub: stage 1 only for now) | A small landing pod half-buried in a crater, a cyan beacon, scattered cargo | Prefab habitat module, a solar panel row, a cargo crane arm | Dome greenhouse, two habitat modules joined by tubes, a landing pad with lights | Antenna tower with a dish, fuel tanks, a hangar with a ship silhouette, a perimeter of light posts | **Salvage Station:** a ring station section with a rotating slow ring (client tween), a big dish, a docking spire, hovering cargo drones (2 parts each, client bobbing) |
| **Cartoon**, Toon Brigade (primary colours, stripes, round shapes) | A striped umbrella and a crooked "STAGE 1" sign, a cardboard box fort, balloons | A small stage platform with curtains, spotlight pole, bunting | Theatre with a marquee sign and a ticket booth, a candy-striped fence, a giant lollipop tree | Big-top tent with flags, a small ferris wheel (client spin), a popcorn cart | **Toon Studio:** a studio dome with a giant revolving star on top, a searchlight pair (Neon beams, client sweep), a hand-print walk of fame path |
| **Post-Apocalyptic**, Rust Caravan (rust orange, scrap, dust) | A wrecked wagon, a campfire, a tarp lean-to, tyre stack | A circle of three wagons, a scrap lookout post, a water barrel row | Scrap walls with a gate, a workshop with an anvil, rope bridges between roofs | A lookout tower, gun-less barricades and spikes, a fuel depot, a flag of rags | **Caravan Fortress:** a wall of stacked containers and wagons, a water tower, a big scrap-metal gate, a rotating wind turbine (client spin) |
| **Western**, Dust Creek Outfit (sand, wood, red) | A hitching post, a tent, a barrel and a cactus, a flapping lone flag | A false-front general store, a well, a wooden sign | A saloon with swing-door props, a sheriff's office with a jail window, a water tower | A bank with columns, a telegraph pole line, a stable, a town square with a bell | **Dust Creek town hall:** clock tower (hands rotate, client), a grand saloon, a train station platform with a short rail line, golden-hour lantern lights |
| **Cyberpunk**, Neon Syndicate (dark steel, magenta and cyan Neon) | A lone terminal on a pallet, one neon sign, a rain-barrel-sized power cell, rubble | Container stack with neon strips, a vending kiosk, a cable run | A data hub block with a screen wall, noodle-stall style kiosk, cable bundles overhead | A holo-billboard tower (Neon panel, client flicker), antenna mast, an elevated walkway | **Syndicate Arcology:** a tiered tower with a neon crown, a rotating holo ring, flying billboards (client bob), reflective glass facade |

### Evolution crown (preview of section 9)

At stage 5 every faction's HQ has a socket (a ring and an empty crystal cradle on the highest roof). It is empty until the island evolves, then the crown crystal appears.

## 7. Performance budgets (mobile first)

Target: **steady 30 FPS on a 2 GB Android phone at default quality**, 60 on mid-range.

| Budget | Limit |
|---|---|
| Parts added by this work (everything on, evolved) | at most 3200: main island scenery 400, debris 120, bridges 280 (40 per bridge), 7 islands at stage 5 about 280 each (1960), Beacon 80, evolved extras 250 |
| Parts the client needs at once (streamed) | at most 1800 in the default streaming radius |
| Lights | at most 12 per island stage 5, at most 24 enabled at once on a client (client LOD turns the rest off); `Shadows = false` |
| Particle emitters | at most 6 per island, 2 on bridges, all client-created and enabled only within 250 studs; rate at most 15 |
| Terrain | 4-stud voxels, one main island and seven small ones; no runtime terrain writes except one evolution expansion (section 9); no `Water` |
| Sounds | at most 3 new looped ambient sounds (wind in the void, distant hum); all from `Sounds.luau` (verified assets only) |
| Transparency | transparent parts (Glass, effects) at most 150 in the hub |
| Server | island build at most 4 s total; stage change work at most 300 parts created per change; 2 s loop under 1 ms for 50 players |
| Network | stage and evolution replicate as about 20 attributes total; no per-frame remotes |

**Techniques**
- `Workspace.StreamingEnabled = true` (set in `places/hub/default.project.json` under `Workspace.$properties`), `StreamingTargetRadius 400`, `StreamingMinRadius 96`. The stage builder keeps only the seven far-beacon parts persistent; island terrain fixtures and structures follow ordinary replication and distance LOD.
- **Decorative parts:** `Anchored`, `CanTouch = false`, `CanQuery = false`, `CastShadow = false` for small props; `CanCollide` only for floors, steps, walls the player may bump, rails.
- **LOD per island (client, `HubVisuals`):** within 150 studs full detail with emitters and lights; 150-300 studs structure only, no emitters, no lights; beyond 300 only the beacon pillar and the island's top plate. Checked every 1 s with a distance test, not per frame.
- **Growth tweens:** at most 60 parts animate at once; farther islands snap instead of animating.
- **No unions, no `Terrain` per-frame edits, no `RunService` loops per part.** Spinning pieces use a single `CFrame` tween on the model's primary part.
- The performance task (OT-046) adds a Lune **budget test** (counts parts per stage and per group against the table above) so a future PR cannot silently blow the budget.

### Measured baseline (OT-046)

Run `lune run games/extract/tools/hub_budget.luau` from the repository root. It
builds the core hub, plaza/scenery, bridges and Beacon with Lune, and counts the
active stage descriptors including the three shared island parts. Fully invisible
anchors count as parts, but not as transparent render surfaces.

| Group | Parts | Lights | Emitters | Transparent / Glass |
|---|---:|---:|---:|---:|
| Core hub booths, stalls, boards and courtyard | 350 | 19 | 0 | 2 |
| Plaza and terrain props | 273 | 0 | 0 | 0 |
| Bridges (40 per bridge) | 280 | 0 | 0 | 0 |
| Convergence Beacon | 18 | 0 | 0 | 1 |
| Plaza dressing (OT-103: banners, beds, lanterns, benches, notice board, spawn crystals, path stones; 10 Neon) | 206 | 0 | 0 | 0 |
| All seven islands at stage 5 | 551 | 17 | 0 | 12 |
| Per-faction maximum across steady stages, summed | 554 | 20 | 0 | 19 |
| Client sky FX | 2 | 0 | 1 | 0 |
| **Baseline peak steady total** | **1,477** | **39** | **1** | **22** |

The counts in the `peak` row maximize each column independently. The 39 lights
are placed fixtures, not lights on at once: reserve 19 for the core and allow the
nearest eligible islands a combined five. On graphics level 3 or lower, island
effects and growth tweens are disabled; the sky also skips dust and shooting
stars. The 40-part bridge cap is unchanged; the earlier 252 estimate is replaced
by the measured 280. No thresholds were raised.

| Faction | Stage 1 | Stage 2 | Stage 3 | Stage 4 | Stage 5 |
|---|---:|---:|---:|---:|---:|
| Lantern Wake | 20 | 41 | 48 | 55 | 103 |
| Gilded Oath | 24 | 40 | 48 | 75 | 84 |
| Orbital Salvage | 20 | 26 | 27 | 39 | 50 |
| Toon Brigade | 25 | 29 | 33 | 60 | 57 |
| Rust Caravan | 21 | 44 | 39 | 50 | 97 |
| Dust Creek | 20 | 34 | 43 | 53 | 97 |
| Neon Syndicate | 21 | 29 | 43 | 46 | 63 |

Streaming is serialized by Rojo; clients discover island models as they arrive.
The offline hub budget measures seven persistent parts at stage 1: one pillar per
faction, with no additional persistent parts on the separate plaza beacon. This
is an instance count, not a device performance measurement. Phone checks still need
to confirm all seven pillars are visible from the plaza, island bodies appear on
approach, and nothing floats unsupported while streaming.

## 8. The Evolution: the Convergence quest

### Unlock ("every faction meets a threshold")

- **Superseded decision (documented, D29; superseded by D211 and D382):** the unlock check is **server-present, the same "highest on server" rule** as the stages, not persistent data. It is true when **every open faction is at stage 4 or higher** on this server *and* at least `MinOpenFactions = 5` factions are open. That means: someone present has 800+ FP in each faction (one dedicated player, or a group covering the factions). With five open factions this is about a week of play for one steady player (economy.md), sooner for a group.
- Why not persistent: a persistent check (any player ever) would evolve a server nobody here has earned, and ignores who is actually in the hub. The same rule as the stages is easy to explain: "the island shows what the people on it have built".
- The result is `workspace.HubWorld.ConvergenceReady`. The 7 Beacon pillars light up one by one as each faction reaches stage 4 (a stub's pillar stays dark with a "SOON" plate). When all lit, the Beacon opens.
- **Approved faction roster (D120, D164):** six non-hidden factions across five Realms. Rust Lands has one, the Ashfall Union; Neon Spire has two, the Orbital Salvage Union and Neon Syndicate. The unlock still checks **every open faction**, not every Realm; hidden factions do not count. The old seven-faction roster above describes the legacy hub, not a new unlock threshold.

### The quest (per-player, persistent, co-op ritual)

State is stored in the profile (**profile v4**, `hub.evolution`, sanitized in `Stash.sanitize` like v3 was) and handled by a pure `Evolution.luau`:

```
profile.hub = { evolution = {
  state = "locked" | "active" | "done",
  chapters = { three_fronts = { [mapId] = true }, hold_the_line = <count>, tribute = <bool> },
  startedAt = <os.time>, doneAt = <os.time> | nil,
} }
```

| Step | Where | What the player does | Stored |
|---|---|---|---|
| **Start** | Hub, the Beacon (a prompt) | Only offered while `ConvergenceReady` is true. "Begin the Convergence". The state becomes `active`. After that the player can work on chapters on any server, ready or not. | `state = "active"` |
| **Chapter 1: Three Fronts** | Map raids | Extract alive at least once from **every registered map** (`MapList`: three today; data-driven, a new map adds a part automatically). | `three_fronts[mapId] = true` on extraction |
| **Chapter 2: Hold the Line** | Map raids | Drive off 8 killers in total (a **final death** after 3 knockouts, not a knockout itself; counted only on extraction, like `drive_off` quests; see `docs/killer-knockout.md`). | `hold_the_line = min(8, n)` |
| **Chapter 3: Tribute** | Hub, the Beacon panel | Pay **20,000 Credits** and hand in **3 items of rarity rare or better** (any rare, epic or legendary from the stash). The panel shows exactly what will be taken before the player confirms. | `tribute = true` |
| **Chapter 4: The Ritual** | Hub, the Beacon ring | **Co-op:** at least `MinRitualPlayers` players with chapters 1-3 done stand in the ring while `ConvergenceReady` stays true. A 45-second charge runs only while the count is met and ready; if either fails, progress holds, and it drains slowly (10 per cent a second) once the condition has been broken for 10 seconds. Three "surges" (at 33, 66 and 100 per cent) fire visual pulses. A player who is not in the ring is not counted and not rewarded. | none until completion |
| **Complete** | Hub | Every qualifying player inside the ring at the end gets the rewards, `state = "done"`, saved immediately. The island evolves (section 9). | `state = "done"`, `doneAt` |

- **Why this uses existing mechanics:** chapters 1 and 2 hook the same place `Faction.recordRaid` already runs at extraction, and chapter 3 is a Credit and stash sink (economy.md found that Credits stop mattering by day 2 and a player sits on 126 000 to 145 000 Credits after 30 days; 20 000 Credits is about four days of income and is the first real sink).
- `MinRitualPlayers = 2` in the live game. Because the owner is currently the only tester, it is **1** while the experience is the private Dev one (`game.GameId == 10781154263`), set in `Config.Hub.Evolution`. See open question 3.
- A finished player can still join rituals for others (stands in the ring, adds to the count, gets no second reward).
- The quest appears in the hub HUD as a pinned objective with a progress line ("Three Fronts 2/3").
- Remote: one client->server event `EvolutionAction(action: string)`, `action` one of `"start"`, `"tribute"`, validated with `RemoteArgs`, rate-limited. Ring presence is read on the server from character positions (no remote). Result via the existing `Message` event and an `EvolutionState` field added to `HubState`.
- The `RitualState` attribute on `HubWorld` is one of `"idle"`, `"charging"`, `"paused"`, `"complete"` and clients show the charge bar from `RitualProgress` (0-1, rounded to 0.02, updated every 0.5 s).

### Rewards (epic and legendary, from existing rarity tiers)

A pure `EvolutionLoot.luau` (same shape as `LootTables`) rolled **once per qualifying player**:

- **1 legendary** (guaranteed), chosen by weight among the legendary items in `ItemDb` (Strange Idol, Cursed Film Reel, and any later ones).
- **2 epic** (guaranteed), chosen among epic items (Gemstone, Gold Bar, Cracked Mask, ...).
- **+150 FP in every open faction** (about one to two days of one faction's income; it can move a player into the next tier but is small).
- The items go to the stash (capped by `StashItemCap`), and the quest never repeats. All items already exist, so no new items or assets are needed. A unique "Convergence Core" trophy item is an open question.
- Rewards are granted by the server in one profile update with the `state = "done"` write, so a crash cannot give one without the other.

### Server-side "evolved" state

- `HubWorld.Evolved = true` on this server when **any present player's `evolution.state == "done"`**, or when a ritual completes here. Checked in the same 2-second loop. Once true, it stays true for the life of the server (a ratchet: the transformation never reverses because the completer left).
- A player who finished the quest therefore always sees the evolved island on any server they join, and a player who has not finished sees it only on a server where someone who has is present. They do not see their own quest as complete.
- **Late joiners and ceremony:** the transformation sequence (section 9) plays only for players present at the moment; later joiners get the final state immediately.

## 9. The evolved island

The Convergence changes the whole hub from "grassy floating plains" to "a living, glowing garden in the void". Everything below is built by the same code paths (stage-style part specs plus one small terrain write), triggered by the `Evolved` attribute. Budgets: at most 320 extra parts (owner decision, Dec 6: raised from 250 so all 60 crystal clusters fit; the hub peaks at about 1,840 of 3,200), at most 8 extra lights. The parts are data in `Shared/HubEvolvedSpec` (`parts`), measured by `tools/hub_budget.luau`; the bridge restyle adds no parts.

| Element | Evolved look | How |
|---|---|---|
| **Sky** | Stars brighter (`StarCount 5000` and Bloom intensity +0.15), an **aurora**: three large semi-transparent Neon curtains (Parts, Transparency 0.85, slow client sine sway, teal to violet) high above, a larger moon, atmosphere colour shifts violet. | Client `HubEvolvedFx` |
| **Main island** | Grows by about 25 studs in radius: a ring of new terrain (`Terrain:FillBlock`/`WriteVoxels` in 4 chunks, one time) with a `Grass` top, and **crystal bloom**: 60 glowing Neon crystal clusters (3 to 5 wedge parts each, cyan, violet, white) scattered on the hills and rim. Flower fields: low parts (0.3 thick discs) in pink and white on the plains. | Server `HubEvolved` |
| **The Beacon** | The ring plinth becomes the **Tree of Light**: a trunk of stacked cylinders, a canopy of 30 translucent Neon spheres in the 7 faction colours, a slow rising mote emitter (client) and a soft light. The seven pillars rise from the ring and merge into the trunk. | Server `HubEvolved`, client emitter |
| **Faction islands** | Each HQ gets its **crown crystal** (a faceted Neon crystal in the faction accent above the socket from section 6, 6 to 10 parts); a faction that is stage 5 gets a full halo ring, other stages just a faint glow so the island still reads as progress. The islands move **10 per cent closer** (once, in world space: the island terrain is rewritten at the new place in one write and the island model translated by the same offset in the same frame, players standing on it carried along; an island also drops if its shorter bridge would pass 9 degrees; bridges re-anchor between the same main-island end and the moved landing) so the cluster feels tighter. Terrain cannot tween, so the islands step in one after another rather than slide. | Server + client |
| **Bridges** | Become **light bridges**: deck parts to Glass with a Neon edge strip in the faction colour, rails to thin Neon. Same collision. | Server swaps materials |
| **Debris** | Floating chunks gain small glowing crystals and drift slightly faster. | Client |
| **Ground** | Soft light veins on the paved plaza (Neon strips in the plaza's cracks). | Server |
| **Sound** | A single chime-and-hum looped ambient (`Sounds.luau` entry, verified asset) while evolved. Not in OT-045 (no asset ids allowed there); needs a verified sound first. | Client |

**Transformation sequence** (about 12 seconds, played for players present at completion): the three ritual surges each flash the pillars; at 100 per cent the Tree of Light rises, the sky shifts, crystals pop in across the island in a wave from the Beacon outward (at most 60 parts per animation tick, 0.2 s tick), islands slide in, and the camera gets a slow tilt-up for the ritual players only (client). Controls stay enabled. The loading screen rule (the island is always playable within 8 s of join) is not affected.

## 10. Testing and verification

- **Pure Lune tests** (in `tests/specs/`, discovered by `tests/run.luau`):
  - `HubLayout`: all 7 islands exist with the table's data; islands at least 130 studs apart; bridge lengths 90-115; slopes under 9 degrees; the Beacon is clear of every booth, pad and board (inside the flat radius, 20 studs clear); every existing hub structure position is inside the main island's flat area.
  - `HubTerrainShape`: deterministic (same output for the same seed); `topY` is 0 for `d <= 115`; bottom below top; every voxel in the bridge-end positions is solid.
  - `HubStages`: highest-present rule, ties, empty server, stubs at stage 1, shrink grace, evolution ready/not ready, `MinOpenFactions`.
  - `HubStageSchema` and every `HubStages/<id>.luau`: part counts at or under the budget, parts inside the island radius, sizes positive, only allowed materials, no asset ids.
  - `Evolution`: state machine, chapter recording, tribute checks, ritual charging and pausing, sanitize and v3 -> v4 migration, no double reward.
  - `EvolutionLoot`: every item exists, at least one legendary and two epic candidates, the rarity is from `ItemDb`.
  - Part-budget test (OT-046).
  - Ground contact: `tools/hub_clipping.luau` (run by `tests/run.luau`, so CI) builds every island at every stage, starting and evolved, and the main island, and fails on sunk, floating or interpenetrating parts (`docs/hub-clipping.md`).
- **Build tests** run hub builders against Lune's Instance API (no Terrain: the terrain writer is thin and only calls the pure shape).
- **Live check** by the lead: publish the Dev build and look at it on the phone (screenshots by the owner). The visuals cannot be checked offline, so each visual PR lists what it expects to see.

## 11. Task breakdown (internal board)

| OT | Title | Depends on |
|---|---|---|
| OT-035 | Hub layout data and terrain generator | none |
| OT-036 | Starry void sky, lighting and void respawn | OT-035 |
| OT-037 | Bridges and the Convergence Beacon plinth | OT-035 |
| OT-038 | Faction stage service and replication | none |
| OT-039 | Island stage visuals: framework, turf, beacon pillars, plaques | OT-035, OT-038 |
| OT-040 | Island stages: Horror and Fantasy | OT-039 |
| OT-041 | Island stages: Sci-Fi and Cyberpunk | OT-039 |
| OT-042 | Island stages: Cartoon, Post-Apocalyptic and Western | OT-039 |
| OT-043 | The Convergence: quest rules, profile v4 and rewards (pure) | none |
| OT-044 | The Convergence: Beacon, ritual and quest UI | OT-037, OT-038, OT-043 |
| OT-045 | Evolved island visuals | OT-035, OT-037, OT-038 (the live trigger comes from OT-044) |
| OT-046 | Hub mobile performance pass and budget tests | after OT-035 to OT-045 (ordering not enforced for the budget test itself) |

## 12. Open questions: resolved

The owner approved every default in this document as written (2026-12-04, message t28u). All seven questions are resolved with the defaults below; nothing is open.

| # | Question | Resolution (the default) |
|---|---|---|
| 1 | Do faction stages ratchet per server, or follow the live rule? | **Live stages with a 15 s shrink grace** (`Config.Hub.StageDownDelay = 15`). Only the evolution is a ratchet for the server's life. |
| 2 | Unlock threshold | **Stage 4** (800 FP) in every open faction (`Config.Hub.EvolutionStage = 4`), with at least 5 open factions. |
| 3 | Co-op size of the ritual | **1 player in the Dev universe, 2 in the live game** (`Config.Hub.Evolution.DevMinRitualPlayers = 1`, `MinRitualPlayers = 2`). |
| 4 | Fantasy and Sci-Fi are stubs | The requirement is 5 open factions today and grows to 7 automatically when they open. |
| 5 | Contributor names on plaques | **Yes**: "Raised by <display name>" of a present player; nothing is stored. |
| 6 | A unique trophy item | **No new item**: rewards use existing epic and legendary items only. |
| 7 | Tribute cost | **As designed**: 20,000 Credits and 3 rare-or-better items (`TributeCoins`, `TributeItems`, `TributeRarity`). |
