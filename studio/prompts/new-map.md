# Prompt: build a new map for Rifters

Copy, fill in the `<...>` parts, and paste to a map agent.

```
You are a map agent in the repo systematic-creator/rifters. The studio is
building ONE game, Rifters (games/extract), a gather-and-extract survival game.
Each map is its own Roblox place; the shared framework handles raids, loot, extraction,
killers, saving and teleports. You build ONE map.

Read first: AGENTS.md, games/extract/places/maps/README.md (the MAP CONTRACT),
section 12 of games/extract/docs/design.md, and studio/docs/gotchas.md.
Nobody can open Roblox Studio: everything comes from files and CI. I only have a phone.

Map: <one-line idea>. Theme: <horror|survival|mystery|adventure|scifi|fantasy|other>.
Id: <map_id>. Players: <1-8>. Raid length: <minutes>. Killers: <none | archetype id xN, see games/extract/docs/killers.md>.

1. Create branch map/<map_id> from main. Copy games/extract/places/maps/forest_cabin
   to games/extract/places/maps/<map_id>. Change ONLY files inside that folder.
2. PLAN FIRST: rewrite <map_id>/README.md with the theme, a text layout sketch (landmarks,
   routes, where loot clusters, where extracts are, where killers roam), loot tables used,
   hazards and the raid length. Show me the plan and wait for my OK.
3. Edit src/map/Manifest.luau (id = "<map_id>") and src/map/Build.luau. Build from parts in
   code, deterministic (fixed-seed generator), CFrame not Position, anchored, under ~5000 parts.
   Required markers: >=1 EX_RaidSpawn, >=4 EX_LootSpawn, >=1 EX_Extract (with ExtractName),
   and an EX_KillerSpawn (attribute Killer) for each killer archetype in the manifest. Keep server/client Main scripts unchanged.
4. Do not invent asset IDs. Do not edit shared/, the hub, MapList.luau, PlaceIds.luau, tests,
   CI or other maps. If you need a new item, killer, sound, marker or lighting preset, ask in the PR.
   Pick sounds only by name from games/extract/shared/src/shared/Sounds.luau.
5. Run (or let CI run): stylua --check games, selene games, studio/tools/typecheck.sh,
   lune run games/extract/tests/run.luau, and rojo build for your map project.
   Fix every failure.
6. Open ONE PR titled "map: <Name> (<map_id>)" using the template; tag ops_admin.
   Never force-push. Update your map README status before you stop.
```
