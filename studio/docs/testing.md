# Testing

## What CI checks today

1. `stylua --check games packages studio`: formatting (config: `stylua.toml`).
2. `selene games packages`: lint with the Roblox standard library (config: `selene.toml`).
3. `studio/tools/typecheck.sh`: luau-lsp type analysis of every place project with the
   Roblox API definitions (catches wrong property names, deprecated APIs, nil misuse).
4. `lune run games/extract/tests/run.luau`: offline tests with [Lune](https://lune-org.github.io/docs).
   The runner discovers `games/extract/tests/specs/*.spec.luau` (add a new spec file per job;
   do not edit `run.luau`). The suite covers pure shared modules (inventory, loot rolls,
   stash/raid lifecycle, profile sanitizing), every map manifest against the schema,
   `MapList`/`PlaceIds` registration, and every map's `Build` run against Lune's Roblox
   `Instance` API (marker counts, bounds, loot table names).
5. `rojo build` per place: the project file and every mapped path are valid, and a place file is produced.

A green PR means every place assembles and the rules behave. It does not mean the game plays
well: services such as DataStores, Pathfinding, Teleport and physics only run on Roblox.

## Headless smoke tests after a Dev publish

[Roblox Luau Execution](https://create.roblox.com/docs/cloud/reference/features/luau-execution.md)
can load and inspect the published DataModel in a temporary task. The Extract
runner is restricted to the private Dev universe and its four existing places.
It uses the API's create, poll and log endpoints; it never publishes a place.

```sh
python3 studio/tools/smoke_places.py --dry-run
python3 -m unittest discover -s studio/tools -p test_smoke_places.py
# The lead runs this after granting the Dev-only read and write scopes:
python3 studio/tools/smoke_places.py --place hub
# Omit --place to check the hub and all three raids.
```

- **Feasibility:** The December 4 Dev hub probe recorded HTTP 403, scope not
  authorized. This work did not repeat the live probe because no key was
  provisioned to its runner. The lead grants
  `universe.place.luau-execution-session:write` and
  `universe.place.luau-execution-session:read` on **Dev only** and provisions
  `ROBLOX_API_KEY` as a secret. Neither the CLI nor its fixtures log keys or raw
  server error bodies.
- **What it checks:** Modules load, `Remotes.init()` creates `EX_Remotes`, the
  world has a registered deployment board or the expected registered raid
  manifest, and each spawn has terrain or a collidable floor within 24 studs.
  The smoke sets and checks `EX_HubReady` last in its own safe hub bootstrap.
- **What it deliberately skips:** Scripts and LocalScripts do not auto-run,
  physics does not advance, and there is no viewport. The runner uses the
  read-only geometry subset of hub boot and the raid's `MapLoader` call.
  It does not start `HubServer`, `RaidManager`, player or stage lifecycle
  handlers, write DataStores, or call `SavePlaceAsync`. It cannot test the
  client HUD, player spawning, actual teleports or phone visuals.
- **Limits:** Open Cloud tasks allow scripts up to 4 MB, up to five minutes
  per task, and at most ten concurrent tasks per place. This runner submits
  sequentially and applies its own bounded task and polling deadlines.

### Enable in CI

Have the lead copy `studio/ci/studio-ci.yml` to
`.github/workflows/studio-ci.yml`. It includes a job after a successful Dev
publish. It reports a visible skip until `RBX_EXTRACT_SMOKE_ENABLED=1` is set
in the GitHub `dev` environment. Once enabled, a missing key, denied scope,
wrong Dev ID, failed assertion or incomplete task fails the smoke job.
It checks all four latest Dev versions, including any unchanged places;
it never runs after a Prod publish.

## Visual evidence: spawn and island-stage screenshots

Open Cloud Luau Execution cannot take screenshots: it has no viewport and
does not start client scripts. A green Dev smoke check is not visual evidence.
Use [Roblox Studio](https://create.roblox.com/docs/studio/setup) on a Windows or
Mac workstation, or a real approved Dev player session for client-only effects.

1. From the exact review checkout, build disposable local places and a shot
   list outside Git. For example, on macOS:

   ```sh
   python3 studio/tools/prepare_visual_review.py --out /tmp/extract-visual-review
   ```

   On Windows use a new folder under your temporary directory. To review
   only one place, add `--place hub`, `slasher_town`, `forest_cabin`, or
   `dust_creek`. The helper does not take a screenshot or publish anything.
2. Open the generated `.rbxlx` in Studio **Edit** mode. In the Command Bar,
   paste [the local view helper](../tools/visual_review_command.luau). Its
   default view is the hub spawn or the first consistently ordered
   `EX_RaidSpawn` in a raid map. It uses the production geometry modules
   without starting gameplay, profile handlers or the stage service.
3. For the hub stage set, change `mode` to `"stage"`, set `factionId` and
   `stage`, and paste again in the same unpublished hub copy. Capture stages
   1 through 5 in ascending order for each affected faction, waiting for
   geometry to settle before taking each shot. The screenshot list lists
   all seven factions for full hub review. Keep the same camera across a
   before/after pair; this helper gives each faction a consistent view.
4. Use the OS capture tool on the Studio viewport; save landscape PNGs at
   one consistent resolution (1280 × 720 or better if available). Keep
   filenames from `shot-list.txt`, e.g.
   `extract-<revision>-hub-horror-stage-03.png` or
   `extract-<revision>-forest_cabin-spawn-01.png`. For a spawn-layout change
   include an elevated angle that shows the floor and route out, not just
   the character's view.
5. Edit-mode frames show server geometry, not client effects. To review
   evolution, an aurora or other client overlays, use an actual Play or
   Dev session on a build where the feature exists. Capture the normal and
   evolved overview from the same view after the implemented trigger;
   mark the evolved shot unavailable if the feature or session is missing.
6. Under the PR's **Results → Visual evidence**, attach the relevant
   screenshots to the PR (not to source control). State the revision,
   Studio Edit/Play or Dev client, resolution, place and stage. If you
   could not capture them, say exactly why. Discard the local review copies
   without saving or publishing the temporary scene changes.

## Playtest checklist (the owner on a phone, after a Dev publish)

- [ ] Hub: joins without errors; stash, trader and shop panels open from the stalls and fit the screen.
- [ ] Loadout: pick items, tap Join squad on a map's deploy board, countdown runs, squad of 2+ teleports together.
- [ ] Map: spawn is sane; touch controls (move, sprint, flashlight, pick up, use/drop) work in portrait and landscape.
- [ ] Extraction: standing in a zone counts down, leaving resets it, finishing returns to the hub
      and the loot is in the stash.
- [ ] Death and timeout: carried loot is gone; the loadout taken in is gone; the hub shows the result.
- [ ] Killer: the Masked Slasher wanders, hears noise, sees lit flashlights from afar, stalks
      (keeps its distance, freezes when watched), chases with bursts, telegraphs its lunge,
      and can be escaped (stamina, doors, corn rows) or stunned / driven off with weapons.
- [ ] Weapons: equip, swing (Hit), stun after enough hits, durability counts down and breaks.
- [ ] Audio: ambience, door creaks, chase stinger, swing/hit, pickup and extract beeps play.
- [ ] Leaving mid-raid and rejoining the hub: the raid counts as lost and nothing is duplicated.
- [ ] UI fits under the phone safe area; buttons are large enough.
- [ ] Extract touch buttons (Hit, Run, Light, Use, Drop, Bag) sit left of / above jump, never over it or the move stick; they vanish when a keyboard or controller is used and come back on a tap; Settings button size + left-handed move them.
- [ ] Hub tutorial: card, beam and marker for each step; Skip and Settings > Restart tutorial work; Old Vesper gives the starter kit once (rejoin and restart do not give another); first-raid tips show once.
- [ ] Xbox on a TV with overscan (t62u): Stash, Trader, Store, Factions and a faction booth panel sit fully inside the picture (nothing cut off at the right edge, third column of cards visible), clear of the gear button and the hint bar; Y opens the tab row, A opens a tab, B goes back one step; LB / RB switch tabs inside a panel; the highlight is a thick white outline with a green ring and is always on a visible button; the D-pad and stick cannot leave the open menu; the character and camera stand still while a menu is open and move again after B; X does not pick anything up while a menu is open; Settings (D-pad Right) scrolls if it does not fit; in a raid the flashlight toggles on its button (LB today; L3 once D58 ships; hint "LB Light", later "LS Light"), a second press turns it off, and an empty battery shows "Flashlight battery is empty."
- [ ] Console / controller (Xbox, PlayStation, or a pad on PC): RT hits, LT runs (L3 also runs today; once D58 ships L3 toggles the light and LB held opens the skill menu), LB toggles the light (today), X picks up / opens doors and booths, D-pad Down drops, Y opens the bag (selection lands on the first item), D-pad Right opens settings; Start still opens the Roblox menu; B closes panels and the cursor returns to where it was; the cursor never gets stuck behind a popup; every hub panel (stash, trader, shop, factions, quest board), the item popup, settings, the tutorial card (A Next, B Skip then confirm) and the raid tips can be used with the D-pad + A/B alone.
- [ ] Console look: the HUD is inside the TV-safe margin and readable from the couch (sizes, text), button hints show the right glyphs for the pad (Xbox vs PlayStation) and hide with Settings > Button hints off, no chat window.
- [ ] Vibration on hit and chase start (if the phone supports it); off when Vibration is off.

Report results in the PR, the map README or `games/extract/HANDOFF.md`. The Roblox app
can join a private experience owned by the same account.
