# Loot world models and lootable containers

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](DECISIONS.md). Building waits for signed-off specs.
>
> - **D293 Reach of the 0.1% Legendary roll.** The 0.1% random Legendary roll (D227) covers **containers and elite or boss gear drops, not common mobs**. *Lead interpretation, pending owner change:* it rolls once per container and once per elite or boss gear drop, draws from a chosen pool of Legendary gear set in the loot spec, leaves named genre legendaries with region bosses (D71, D226), and excludes the tutorial.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D227 0.1% Legendary chance.** Some Legendary loot also has a **0.1% chance on loot generation or gear drops**. Which items and sources qualify is an open item (research 24). *(2026-12-29: see D293.)*
> - **D247 Personal container loot.** **Each squad member gets personal loot** from containers. *Design note:* squad loot totals rise, so this needs an economy simulation.

Owner playtest (t57u): "Raid loot needs models instead of being glowing cubes, houses and
other shelters need to be more detailed with lootable containers."

## Loot world models

- `shared/src/shared/LootModels.luau` (data) gives every `ItemDb` item a small part-built model:
  a hand-built override (`Overrides`, or `like` another item's override), else the template for
  its kind (`Items[id].kind`, else its category's kind). The old 1.2-stud cube is only a fallback
  for an item with neither (a test keeps every item off the fallback).
- Templates: `weapon` (blade), `weapon_blunt`, `weapon_axe`, `weapon_bar`, `tool`, `consumable`
  (bottle), `valuable` (lockbox with a gem), `trinket` (charm), `trinket_card`, `trinket_tape`,
  `trinket_figure`, `trinket_box`, `material` (strapped stack), `bag` (sack).
- Theme categories (horror, western, ...) are trinkets, or bottles when the item has a use.
- Each item sets `main` and `accent` colours; specs also use `PropBuilder.Palette` names.
- Budget: at most `LootModels.MaxParts` (6) model parts. LootSpawner adds the invisible root (the
  pickup part that keeps its name, prompt and attributes) and, for uncommon and better, a flat
  ring in the rarity colour: at most 8 parts per pickup. No Neon, lights, meshes or asset ids.
  Model parts never collide, query or cast shadows.
- The root rests on the first anchored surface under the drop point and is sized to the model,
  so the OT-105 glows and beams (LootFx) sit on top of the model. Facing is random.
- Spec format: `PropBuilder.luau` (positions from the ground under the centre; front is -Z).
- The 15 horror keepsakes use individual icon-matched overrides. From above, the blue
  cassette and wider VHS have separate labels and reels; the token, ticket and playbill
  each carry a distinct stamped emblem. The locket lies face-up, the music-box lid sits
  open on its hinge, and the vigil tonic is a capped squat medical vial with a pale cross.
  The props remain opaque and sit on the ground, with no more than six parts each.
- Eight western and faction pickups have their own grounded overrides. The saloon's
  crescent-stamped brass token is a trade token, not a drink marker. The trail canteen
  is flat and strapped, the Moonwell flask carries a crescent label, and Zip Soda is an
  aluminum can with a lightning mark. The road ration tin has a paper label and rolled lid.
- Twelve stylized raid weapon pickups have their own overrides: crowbar, nail bat,
  machete, fire axe, ritual dagger, sexton spade, oath blade, arc cutter, squeak mallet,
  road hook, prospector's pick and neon baton. The red axe head, lavender baton stripe,
  and bright cartoon mallet are colored surfaces, not added light sources.

## Lootable containers

- Types (`shared/src/shared/ContainerTypes.luau`): drawer 1.5 s, cabinet 2 s, crate 2.5 s,
  locker 2.5 s, toolbox 1.5 s, fridge 2 s, safe 4 s, cash box 2 s, reliquary chest 3 s (opt-in
  `fantasy` container type). At most 7 parts each, opaque, no Neon, no lights. Each has an
  opened look (doors swing, drawer slides, lid lifts).
- Placement is map data: `containers = { { type, at = { x, z }, yaw?, lootTable? } }` in the
  manifest. Each placement must sit on its own `EX_LootSpawn` (within 3 studs). That spot's loot
  waits in the container instead of lying in the open, so containers add no loot (economy sim
  unchanged, `docs/economy.md` section 11). Without `yaw` the server turns the container away from
  the nearest wall and nudges it off that wall.
- Opt-in fantasy loot tables (`shared/src/shared/LootTables.luau`, OT-174): `fantasy_room`,
  `fantasy_cache`, and `fantasy_reliquary` are available for maps/containers that opt in, without
  changing existing live map drop tables.
- Placements in the manifests (rev 50): Lantern's Rest 37 (Slasher Town 27, Forest Cabin 10),
  Rust Lands 18; unregistered maps: Sundered Realm 6, Wacky World 5.
- Search (`shared/src/server/Containers.luau`): a "Search" ProximityPrompt with a hold of the
  type's search time (keyboard E, gamepad X, touch tap-and-hold, no line of sight needed).
  The server times the hold itself (`PromptButtonHoldBegan` / `Ended`) and refuses a finish that
  was not held for 85% of the time, a stale hold, a player more than 10 studs away, a dead or
  extracted player, and a second search of the same container (`ContainerRules.mayFinish`).
  A 0.75 s per-player cooldown applies. Far or short holds are flagged as `interaction`.
- A finished search rolls the loot table on the server, opens the model (the `Opened` attribute
  replicates), makes a little noise killers can hear, and drops normal pickups in front of the
  container, reserved for the searcher for `Mobs.OwnerReserveSeconds`. Taking them goes through
  RaidManager's pickup checks, the backpack and the stash. An empty roll says so.
- Analytics: `container_search` (map, container type, pickups found).
- Budgets: `tools/map_budget.luau` builds the containers from each manifest and counts them.

## Client search feedback

- Holding Search starts a small shake and low-rate dust. The shake moves only local
  copies of the moving pieces, so releasing, hiding the prompt, or opening the
  container returns the original appearance without writing its server transforms.
- When a nearby container opens, it emits a small puff. New pickups appearing in front
  within one second can scale up over 0.14 s. Only their visible art parts are animated;
  the invisible pickup, prompt, rarity ring, loot and reservation behavior stay intact.
- Minimal has no effects. Low uses dust only; medium and high enable the shake and
  scale-in as well. Each active container has at most one particle emitter. Sound
  hooks are listed in [the audio plan](audio-plan.md#container-search-hooks-ot-118).
- Device review: hold and cancel a drawer, open a locker, and watch the drops from
  a raised till. Confirm the original lid stays open and only the local hold shakes.

## Board follow-ups

Per-item loot model packs, interior furniture and container placement passes per map, shelters
in open areas, and the search animation, VFX and sound are listed on the internal board.

