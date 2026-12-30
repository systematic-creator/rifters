# Rifters visual direction

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](../../docs/research/24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](../../games/extract/docs/DECISIONS.md). Building waits for signed-off specs.
>
> - **D295 Neon fallback.** *Lead interpretation, pending owner change:* the per-group Neon limit (D252) is **verified in phone tests**. If it is over budget, the hub **falls back to the whole-hub limit**.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D251 Per-region part limits.** Map part limits become **per region, set after phone tests**. Current whole-map limits hold until then.
> - **D252 Hub Neon per group.** The hub's **40-Neon limit applies per group**, as `hub_budget` counts it, replacing the whole-hub reading. *Design note:* watch phone performance. *(2026-12-29: see D295.)*
> - **D253 Interior part limit.** The Personal Realm interior part limit is **set after phone tests**.
> - **D254 Phone graphics default.** Phones default to **Medium** graphics, lowered if tests fail.
> - **D278 Shared motif.** **Stepped rift shards** are the visual motif shared by all Realms.

Owner request (2026-12-06, t54u): "Game still needs a large visual overhaul... at least on par with
other Roblox games like 'untitled rpg game' and 'Dungeon Quest'". This page is the art direction every
visual PR follows. The owner plays on an **Android phone only**, so every rule below is phone first.

Foundation code (PR "Visual foundation"): `shared/src/shared/VisualPresets.luau` (data),
`shared/src/shared/VisualQuality.luau` (tiers, checker), `shared/src/server/Atmosphere.luau` (applies
it at boot), `shared/src/client/WorldFx.luau` (local post effects), and the `Lighting` node in every
place's `default.project.json`. Paths below are under `games/extract/` unless they start with `studio/`.

## 1. What the reference games do (research, Dec 2026)

References: **Dungeon Quest** (Voldex), **UNTITLED RPG GAME** (Lunar's Studio, place 118582391303761,
64M visits; the owner's "untitled rpg game": an open-world anime action RPG with custom meshes "linked
to Voxq Studio"), **Doors** and **Pressure** (horror), **Pet Simulator 99** and **Grow a Garden**
(simulators), **Blox Fruits** (action).

1. **Lighting technology first.** Polished games run Future/Realistic lighting (Roblox now calls it
   `LightingStyle = Realistic`, Unified Lighting, July 2025) and let the engine scale it down on weak
   phones. Dungeon Quest's 2019 "graphics overhaul" was dynamic shadows everywhere. Doors and Pressure
   rely on near-black ambient plus many small coloured lights with shadows. Rifters shipped with **no
   Lighting settings at all** (engine defaults: flat, soft, classic look).
2. **A grade and a glow.** Every reference uses an Atmosphere (depth haze and horizon colour), a
   ColorCorrection (contrast up, saturation tuned per mood) and a modest Bloom so neon and lanterns
   glow. Horror desaturates and tints cool; RPGs and simulators push saturation and warm light.
3. **Materials and density, not part count.** Polished maps use textured materials (WoodPlanks, Brick,
   Rock, Sand, CorrodedMetal) or meshes, and dense small props: crates, fences, lamps, plants, debris.
   Doors' builder even re-colours Sand for upholstery. A map of large SmoothPlastic boxes reads as a
   greybox no matter how it is lit.
4. **Particles carry the mood.** Fireflies, dust motes, embers, fog wisps and magic sparkles are cheap
   (a few emitters, low rate) and make a still scene feel alive.
5. **Feedback on every action.** RPGs flash, spark and pop numbers on each hit; loot drops get a
   rarity-coloured beam or glow, and a pickup gets a sound and a toast. Pet Simulator 99's buttons
   bounce on press; panels tween in. This is where "feels polished" comes from on a small screen.
6. **Phones are the default.** Roblox auto-scales lighting and turns shadows off on low quality, but
   post effects and particles are the game's job: gate them by graphics level, keep emitters and lights
   few, and never use depth of field on a phone.

## 2. Art direction per place

| Place | Mood | Key read | Preset |
|---|---|---|---|
| Hub (night void) | Vibrant, magical, safe | Starry void, neon faction colours, glowing bridges, warm booth lights | `hub_void` |
| Slasher Town | Moody, dangerous, readable | Moonlit small-town street, cool blue fill, warm porch lights, fog in the distance | `night_fog` |
| Forest Cabin | Isolated, eerie, readable | Moonlit pines, blue haze between trees, one warm cabin window | `night_fog` |
| Dust Creek | Hot, dusty, uneasy | Golden-hour western town, long shadows, orange haze, sun rays over the bluffs | `dusk` |

Readable means: on a phone at default brightness, a player can see the path, doors and loot at
20-30 studs without the flashlight, and the flashlight still clearly lifts the scene. Night ambient
stays below `FlashlightRules.AmbientLift` (tested).

**Brightness pass (2026-12-07, owner t99u: "maps all appear pretty dark").** `night_fog`, `dusk`
and the unused `overcast` were lifted toward a readable moonlit / overcast look (fill, exposure,
moonlight brightness up; atmosphere density, haze and grade contrast down), keeping each hue and
mood. Shadows stay on. `hub_void` and `daylight` are unchanged. Players can also nudge their own
screen with the **Brightness** setting (-0.3 to +0.6 exposure stops, client only), capped so
darkness stays a gameplay element. Per-raid time of day is a separate board job.

## 3. Palette

UI tokens stay in `docs/ui-style.md` / `UiTheme.luau`. World palette (RGB):

| Role | Hub | Raid night | Dust Creek |
|---|---|---|---|
| Sky / fog | 6, 8, 20 (void) | 62, 70, 100 haze; 22, 24, 40 decay | 199, 150, 112 haze; 124, 72, 62 decay |
| Fill (ambient) | 70, 78, 120 | 36, 38, 45 | 88, 70, 62 |
| Warm practical light | 255, 200, 140 | 252, 201, 124 (lanterns, porches) | 252, 201, 124 |
| Accent | faction colours (`FactionRegistry`) | danger red 255, 90, 90 (killer tells only) | rust 135, 81, 61 |
| Loot | rarity colours from `ItemDb.Rarities` | same | same |

Rules: one warm light colour per map for practical lights; cool colours for moonlight and fog; red is
reserved for danger (killer, damage); rarity colours only on loot and loot UI.

## 4. Lighting presets (data in `LightingPresets` + `VisualPresets`)

| Preset | Base (LightingPresets) | Atmosphere | Grade (contrast / saturation / tint) | Bloom | Extra |
|---|---|---|---|---|---|
| `night_fog` | 00:30, brightness 1.2, exposure +0.2 | density 0.3, haze 1.1, cool blue | 0.10 / -0.15 / 218, 226, 255 | 0.6, threshold 0.95 | OT-109 skybox; Roblox moon; no Roblox stars; DOF on high only |
| `dusk` | 17:54, brightness 2.2, exposure +0.15 | density 0.26, glare 0.5, haze 1.3, orange | 0.08 / +0.06 / 255, 238, 220 | 0.45 | OT-109 skybox, yaw 180 so the painted sun matches Lighting at 17.9; clouds, sun rays 0.08, DOF on high |
| `hub_void` | 00:30, brightness 1.6, exposure +0.3; rev 12 fill 80, 80, 126 / 108, 110, 170 | owned by `HubSky.luau` | 0.10 / +0.22 / 238, 238, 255 | 0.45, threshold 1.0 | OT-109 skybox via Atmosphere; `HubSky` keeps `StarCount = 5000`; rev 12 celestial bodies (`HubCelestialFx`): key `ColorShift_Top` 255, 206, 150 from the Crown, rim `ColorShift_Bottom` 58, 96, 122 from the Shattered Moon (`games/extract/docs/hub_redesign.md` 11.1) |
| `overcast`, `daylight` | unchanged | yes | yes | yes | for future maps |

- Every place sets `Lighting.Technology = Future`, `LightingStyle = Realistic` and `GlobalShadows` in
  its project file (scripts cannot set these). Raid maps set `PrioritizeLightingQuality = true`
  (shadows matter for horror); the hub sets it `false` (keeps draw distance for the far islands).
- While an Atmosphere exists, `Lighting.Fog*` values are ignored; they remain the fallback.
- A new map picks an existing preset name in its manifest. A new preset needs an entry in **both**
  `LightingPresets` and `VisualPresets` (the test fails otherwise).

### Raid time of day (OT-213, data in `TimeOfDay`)

Each raid gets one time of day, picked once on the server (`RaidManager`, seeded from the JobId
and the start time) with weights **dawn 25 %, day 35 %, dusk 25 %, night 15 %**. `Atmosphere.applyTimeOfDay`
applies it on top of the map preset, keeps `GlobalShadows` on, republishes `EX_BaseExposure` as the
exposure actually applied (the Brightness setting still offsets on top) and sets `EX_TimeOfDay`,
which the raid loading screen shows as a word plus a shape. A look lists only what it changes;
the rest is the preset's value. Rules: night ambient stays below `FlashlightRules.AmbientLift`
(72, 74, 90), and night exposure is never below the map's baseline.

| Preset (maps) | Dawn | Day | Dusk | Night |
|---|---|---|---|---|
| `night_fog` (Slasher Town, Forest Cabin) | 05:30 | 12:00 | 18:00 | 00:30 (the preset) |
| | the pick only sets the start of the horror day cycle (OT-222); the moonlit night_fog values stay at every hour | | | |
| `dusk` (Dust Creek) | 06:24, brightness 2.0, fill 84, 74, 78 / 128, 108, 104, haze 1.5 | 13:00, brightness 2.6, fill 110, 96, 84 / 160, 140, 120, exposure +0.1, density 0.22, haze 1.0 | the preset (17:54 golden hour) | 00:18 moonlit, brightness 1.3, fill 44, 44, 56 / 56, 56, 70, exposure +0.25, density 0.24, haze 0.8 |
| `overcast` (future Rust Lands maps) | 06:30, brightness 1.4, fill 96, 94, 100 / 116, 112, 118 | the preset (15:00 grey day) | 18:00, brightness 1.4, fill 104, 92, 86 / 124, 108, 100 | 00:30, brightness 1.0, fill 46, 48, 54 / 56, 58, 66, exposure +0.25, haze 1.0 |
| `daylight` (future cartoon maps) | 07:00, brightness 1.8, fill 124, 114, 126 / 146, 132, 146 | the preset (13:00) | 18:00, brightness 1.8, fill 130, 108, 110 / 150, 124, 124 | 00:00 soft blue, brightness 1.4, fill 60, 62, 80 / 68, 70, 88, exposure +0.3 |

`hub_void` has no looks: the hub never changes.

## 5. Material rules

1. No new SmoothPlastic surfaces larger than 4 x 4 studs. SmoothPlastic stays for paint, signs, UI
   surfaces, invisible markers and small trims.
2. Use: ground `Sand` / `Ground` / `Grass` / `LeafyGrass` / `Mud` / `Asphalt`; walls `WoodPlanks`
   (clapboard), `Brick`, `Concrete`, `Plaster`; rock `Rock` / `Slate` / `Sandstone` / `Basalt`; metal
   `Metal` / `CorrodedMetal` / `DiamondPlate`; cloth `Fabric`.
3. Neon only where something emits light (lamps, windows, runes, loot glow), and within the map
   budget (29 Neon per raid map, 40 in the hub; *amended 2026-12-29, D252: per group*). Glass only where you can see through it.
4. No `MaterialVariant` or `SurfaceAppearance` until the owner approves uploaded texture assets
   (no invented asset ids, `AGENTS.md`).
5. Colour variety: the same material in 2-4 slightly different tints (like the Dust Creek sand tiles)
   breaks up repetition for free.

## 6. VFX language

| Event | Effect | Limits |
|---|---|---|
| Hit on a killer or mob | white-orange spark burst (8-12 particles, 0.25 s), short hit-stop feel via a 0.08 s camera nudge | client only, 1 emitter reused |
| Player takes damage | red edge vignette 0.3 s, small camera shake | no full-screen flash; off on minimal |
| Loot in the world | rarity-coloured glow (uncommon and up); epic and legendary add a short vertical beam | at most 12 beams shown, nearest first; no PointLights |
| Loot picked up | pop (scale tween) + rarity toast + existing pickup sound | UI only |
| Extraction | green column at the extract, rising particles while extracting | 1 emitter per active extract |
| Killer presence | eye glow, faint dark motes; red only when chasing | existing killer tells stay the primary cue |
| Ambient | fog wisps (night), fireflies (forest), dust motes (Dust Creek), void dust (hub, exists) | at most 4 ambient emitters per map, rate <= 15, client-created |

Default particle sprite only until owner-approved textures exist. Every client effect checks
`VisualQuality` (or the graphics level) and does less on low.

## 7. Mobile performance rules

- Budgets in `tools/map_budget.luau` (raid maps: under 5,000 parts, 21 lights, 132 transparent,
  29 Neon) and `tools/hub_budget.luau` (hub: 3,200 parts, 19-light core reserve, evolved set 320) are
  hard limits; a visual PR never raises them.
- Decorative props: `Anchored`, `CanTouch = false`, `CanQuery = false`, `CastShadow = false` for
  anything smaller than a player.
- New lights: `PointLight` / `SpotLight` with `Shadows = false` (only the flashlight casts shadows),
  range at most 16 for props.
- Post effects are client-only and tiered (`VisualQuality.tier`): minimal (levels 1-2) none; low
  (3-4) colour grade; medium (5-7, and every phone on Automatic) + bloom and sun rays; high (8-10 on
  a non-phone, or Automatic on desktop) + depth of field.
- No per-frame loops for decoration (no `Heartbeat`/`RenderStepped` per prop); one tween per model.
- Particles: rate at most 15, lifetime at most 4 s, total live particles near a player under ~150.

## 8. Phased plan

| Phase | Work | Who |
|---|---|---|
| 0 | This doc; Future/Realistic lighting in all places; per-place presets with Atmosphere, grade, bloom, sun rays, clouds; tiered client post effects; Dust Creek textured materials | Lead (this PR) |
| 1 | Set dressing per map: OT-100 Slasher Town, OT-101 Forest Cabin, OT-102 Dust Creek; hub dressing OT-103 | Outside agents |
| 2 | Feedback VFX: OT-104 hit and damage, OT-105 loot glow and pickup, OT-106 killer presence, OT-107 ambient particles | Outside agents |
| 3 | UI polish OT-108; original skybox art OT-109 (uploaded and wired into VisualPresets) | Outside agents, lead |
| 4 | Studio screenshot review OT-110 with the OT-089 tools, then tune presets from the screenshots and the owner's phone | Desktop agent, lead |

Do not touch faction progression pacing (owner decision, Dec 6).
