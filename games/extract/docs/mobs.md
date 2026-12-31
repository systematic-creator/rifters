# Mobs: thematic lesser enemies

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](DECISIONS.md). Building waits for signed-off specs.
>
> - **D293 Reach of the 0.1% Legendary roll.** The 0.1% random Legendary roll (D227) covers **containers and elite or boss gear drops, not common mobs**. *Lead interpretation, pending owner change:* it rolls once per container and once per elite or boss gear drop, draws from a chosen pool of Legendary gear set in the loot spec, leaves named genre legendaries with region bosses (D71, D226), and excludes the tutorial.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D227 0.1% Legendary chance.** Some Legendary loot also has a **0.1% chance on loot generation or gear drops**. Which items and sources qualify is an open item (research 24). *(2026-12-29: see D293.)*
> - **D235 Shared mob limit.** Each map has **one shared mob limit** for ambient and challenge mobs.
> - **D245 First enemies.** Build the **Warden and the Rust Junction mobs** first.
> - **D284 Mob kills in tagged quests.** Mob kills **count toward tagged quests after the quest rework**. Until then D143 holds.

Design for mobs (owner request t28u, decision D30): weaker enemies that spawn in a map, can be killed with a few swings, and drop loot. Examples from the owner: "gremlins" and "wandering insane" for Slasher Town. Built by outside-agent tasks OT-047 to OT-055 (section 12); section 6 was checked against the code in OT-230 (Dec 20, 2026).

## 0. Summary

| Topic | Decision |
|---|---|
| What a mob is | Data (`shared/src/shared/Mobs/<id>.luau`) plus a behavior type module. A shared server framework does the rest. Adding a mob is a data PR, like a faction. |
| Strength | Clearly below killers: 20-90 health (a crowbar kills the toughest in 5 hits, killers have 900+), at most 10 damage a hit, chase speed below the player's walk speed or just under 17, telegraphed attacks. |
| Spawning | Spawn markers (`EX_MobSpawn`) plus a manifest `mobs` block. Alive cap per map, a hard total cap per raid, respawn timers, no spawning in sight or near players, despawn when far. |
| Drops | Server-created pickups through the existing `LootSpawner.createPickup` and `onPickup` flow. Mostly common items, a little uncommon, rare only at about 1 per cent, **never epic or legendary**. |
| Anti-farm | Per-player loot-kill cap per raid, diminishing drop chance, a value cap, no drops for a kill within 10 s of spawning, a finite spawn budget, weapon wear on every hit, one drop roll per mob. |
| Kill credit | The server credits damage from `Melee.swing`; the top damage dealer still alive in the raid owns the kill, and its drop for 10 s. Mob kills do not count for faction `drive_off` quests. |
| Killers | Killers ignore mobs and mobs ignore killers. Mobs are quiet by default; only a mob's data-defined alert noise (rare, capped) is heard. The player's own swings already make noise, which is the natural cost of fighting. |
| Players | ~~Mobs can never reduce a player below 15 health: only killers and hazards kill.~~ *(Superseded by D384, rev 63: mobs and elites can kill players everywhere.)* |
| Slasher Town | **Gremlins** (small fast pack that snatches an item and runs) and the **Hollowed Townsfolk** (slow, muttering, grab and stagger). |
| Forest Cabin | **Thornlings** (stump-still ambushers that dart in and out) and **Glimmers** (drifting lights that drain flashlight battery). |
| Dust Creek | **Prospector Husks** (mine guards with a slow, heavy swing and knockback) and **Dust Coyotes** (a pair that circles, then darts in). |
| Tone | 13+: creepy and strange, never gory; no blood, no self-harm, no mocking of real conditions (see the naming note in section 8). |
| Models | Primitive parts built from the mob's `look` data. Sounds are new generated placeholders (section 10). |
| Mobile | At most 14 alive mobs per map, one 5 Hz director loop, at most 3 path computations a second raid-wide, dormant when far, about 18 parts per mob. |

## 1. How the game works today (what mobs plug into)

| Area | Today | What mobs reuse or add |
|---|---|---|
| Killers (`KillerAI`, `KillerBrain`, `Combat`) | Data archetypes, Humanoid rigs, pure state machine `KillerBrain.step(percept) -> Intent`, `takeHit(weapon, player)`, never killed for good (retreat), health 900+. | Same pattern for mobs: pure `MobBrain` plus a thin runtime. Mobs **can** die for good (that is their point). |
| Melee (`Melee.swing`) | Server picks the nearest present killer within weapon range and a 60-degree cone, no hit through walls (raycast), swing time enforced, one durability point per hit that lands, `SoundFx` and a swing `Noise` of 30 studs. | Same function also considers mobs (nearest of killers and mobs). No new remote: `Swing` stays a no-argument request. |
| Damage to players | `RaidManager` has `damagePlayer(player, amount, killerName)` using `Humanoid:TakeDamage`. Players have 100 health. | A mob version with the 15-health floor and a per-target attacker cap. |
| Loot (`LootSpawner`, `LootTables`, `Weighted`) | Markers roll tables into pickups with a `ProximityPrompt`. `RaidManager.onPickup` validates range (12 studs), cooldown (0.2 s), alive state and weight, then `Inventory.add`. | Mob drops are created with `LootSpawner.createPickup` and picked up through the same `onPickup`. Nothing new to validate on the client. |
| Markers and manifests (`Markers`, `MapLoader`, `ManifestSchema`) | Tags like `EX_KillerSpawn`; `MapLoader.load` collects and hides them; manifest `killers = { { archetype, count } }`, at most 6 killers. | New tag `EX_MobSpawn` and an optional manifest block `mobs`. Old maps without it are valid and unchanged. |
| Noise (`Noise.emit/heardAt`) | Footsteps, looting (20), swings (30) are heard by killers (scaled by `senses.hearing`). | Mobs emit nothing unless their data says so (section 7). |
| Anti-cheat (`AntiCheat`, `RemoteArgs`, `Remotes.on`) | Speed/noclip/fly checks, remote rate limits and argument validation, `AntiCheat.cooldown` and `flag`. Policy D19: log and correct, never ban. | No new client-to-server remote at all, so no new attack surface. Server-side hit rules are the existing `Melee` ones. A log-only `mob_farm` flag. |
| Economy (`docs/economy.md`) | Credits inflate (about 109k to 126k left after 30 days). Raids pay about 580, 950 and 1,080 Credits for cautious, steady and greedy players (economy.md section 3, Dec 19). Tiers (FP) gate the faction shops. | Mob loot is capped to a small fraction of a raid (section 6). |
| Audio | Verified Pro Sound Effects ids, plus the 30 generated placeholders from `studio/tools/gen_sfx.py` (`docs/audio-assets.md`). | New generated placeholder sounds; the lead uploads them (section 10). |

## 2. Modules (who owns what)

| Piece | File | Pure (Lune-tested) |
|---|---|---|
| Mob data, one per mob | `shared/src/shared/Mobs/<id>.luau` | yes |
| Schema (what is allowed) | `shared/src/shared/MobSchema.luau` | yes |
| Registry (loads and validates the folder, like `FactionRegistry`) | `shared/src/shared/MobRegistry.luau` | no |
| Rules (damage clamp, attacker cap, drop and anti-farm maths, balance numbers) | `shared/src/shared/MobRules.luau` | yes |
| Brain (state machine and `Intent`) | `shared/src/shared/MobBrain.luau` | yes |
| Behavior types, one module per type | `shared/src/shared/MobBehaviors/<type>.luau` | yes (pure `think` functions) |
| Runtime (model from `look`, Humanoid, steering, `takeHit`, `list`) | `shared/src/server/MobRuntime.luau` | no |
| Director (spawning, caps, respawn, despawn, dormancy) | `shared/src/server/MobDirector.luau` | no (its decisions are in `MobRules`) |
| Loot and credit (drops, anti-farm bookkeeping) | `shared/src/server/MobLoot.luau` | no (maths in `MobRules`) |
| Config | `shared/src/shared/Config.luau`, new `Mobs` table | yes |

Wiring (small, named edits in lead-owned files, each only in the task that needs it): `Markers.luau` (tag), `MapLoader.luau` (collect `markers.mobs`), `ManifestSchema.luau` (the `mobs` block, an optional 7th `mobIds` argument), `Melee.luau` (hit mobs), `RaidManager.luau` (start the director, mob damage, cleanup), `AnalyticsEvents.luau` (two events).

## 3. Mob data

```lua
-- shared/src/shared/Mobs/gremlin.luau (--!nonstrict, data only)
return {
	id = "gremlin",                  -- lowercase a-z0-9_, equals the file name
	name = "Gremlin",                -- 1-30 chars, shown in messages
	description = "...",             -- 1-160 chars, 13+
	look = {
		shape = "biped" | "crawler" | "quadruped" | "orb",
		height = 2.6,                -- 1-8 studs (mobs are small or human-sized, never larger than a player)
		body = { r, g, b }, accent = { r, g, b }, eyes = { r, g, b } | nil,
		extras = { ... } | nil,      -- optional named parts from a short allowed list (ears, hat, lantern, sack, ...)
		light = { color = { r, g, b }, brightness = 1, range = 12, kind = "point" } | nil,  -- OT-091, see below
	},
	stats = {
		health = 30,                 -- 15-90
		walkSpeed = 9, chaseSpeed = 16, fleeSpeed = 17,   -- chaseSpeed <= 17 and below Config.SprintSpeed
	},
	senses = { aggro = 35, aggroLit = 35, hearing = 1, leash = 70 },  -- studs; aggroLit applies against a lit flashlight
	behavior = { type = "pack_thief", params = { ... } },  -- a module in MobBehaviors; params are free-form
	attacks = {                      -- at least one
		{ id = "bite", kind = "bite" | "grab" | "slam" | "steal" | "drain", damage = 3, range = 3, windup = 0.4,
		  recovery = 0.5, cooldown = 1.6, effect = { kind = "slow", factor = 0.4, seconds = 1.2 } | nil },
	},
	pack = { min = 3, max = 5, tether = 25 } | nil,         -- spawned and moving as a group
	spawn = { weight = 6, respawn = { 70, 120 }, perMarkerMax = 3 },
	loot = {                         -- a table in the LootTables shape, owned by the mob
		chance = 0.6,                -- base chance that a kill drops anything (before anti-farm)
		table = { rolls = 1, entries = { { item = "scrap_metal", weight = 30, min = 1, max = 2 }, ... } },
	},
	noise = { alert = { radius = 14, cooldown = 20 } } | nil,   -- section 7
	sounds = { idle = "mob_gremlin_chitter", alert = ..., attack = ..., hurt = ..., death = ..., step = ... },
}
```

**Balance rules, enforced by `MobSchema` and tests (reviewed by the lead):**
- `health` 15-90, and `health <= 5 x Weapons.crowbar.damage` (the weakest weapon kills any mob in 5 hits). Every killer has at least 900 health, so a mob is at most one tenth of a killer.
- Per hit `damage <= 10` (killers go up to 60). Every attack has `windup >= 0.4` (a visible tell) and `cooldown >= 1.2`.
- `chaseSpeed` and `fleeSpeed` at most 17 (below `Config.SprintSpeed`); mobs with `health >= 60` have `chaseSpeed <= 9` (slower than a walking player, so they can only catch the cornered or careless).
- `effect` kinds are limited: `slow` (walk speed factor 0.3-0.8 for at most 2 s), `knockback` (at most 14 studs), `steal`, `drain_battery` (at most 30 flashlight seconds). A new kind is lead work.
- `loot.table` items exist in `ItemDb`; entries are common or uncommon, except one optional rare entry with a weight share of at most 2 per cent; **no epic or legendary** entry. The tests also compute the expected value per drop and fail above 30 Credits.
- Sounds are `Sounds.luau` names only (never raw ids).
- **`look.light` (OT-091):** one shadowless `PointLight` named `MobLight`, held by the `lantern` extra or, on an orb, by its `Core`; a mob with neither cannot have one. `color` is RGB and required; `brightness` is 0 to `Config.Mobs.MaxLightBrightness` (1.5) and `range` 1 to `Config.Mobs.MaxLightRange` (16) studs; an orb glow is fainter, at most 0.6 brightness and 8 studs. `kind` may only be `"point"` (no SpotLight or SurfaceLight); any other key is rejected. Today the Prospector Husk's lantern (warm 255,186,104, brightness 1, range 12) and the Glimmer's glow (pale 186,255,214, brightness 0.5, range 7) have one; every other mob has none. The light is built off; `MobRuntime.syncLights` turns it on (below and section 11).

## 4. States and behavior types

```
            see/hear a player within aggro               attack ready and in range
 idle ----> wander ----------------------> chase ----------------------------> attack
   ^           ^   ^                          | |  hit hard / carrying loot        | recovery
   |           |   +-- lost target 6 s -------+ +--------> flee ---> despawn      v
   +-----------+-- home again <-- dragged beyond leash --------------------------+
 stagger: a hit that staggers it (any state) -> brief stop -> chase again
 dormant: no player within 120 studs -> no AI step (frozen); despawn after 20 s beyond 150 studs
```

`MobBrain.step(brain, percept) -> Intent` is pure, like `KillerBrain`: the runtime passes what the mob senses (`visible` targets with distance, `lit`, `heard`, `hurt`, `carrying`, `staggered`, `leashDistance`, pack mates) and receives an `Intent` (`state`, `moveTo`, `speed`, `faceTo`, `targetId`, `attack`). The six **behavior types** change the decisions through `MobBehaviors/<type>.luau` (a pure `think(brain, percept, intent, params)`), so adding a mob that fits an existing type is data only.

| Type | Used by | One line |
|---|---|---|
| `pack_thief` | Gremlin | Scurries in a pack around the loot, rushes a player, snatches one item and runs; killing it returns the item. |
| `shambler` | Hollowed Townsfolk | Slow, muttering walk; drawn to light; grabs and staggers rather than hurts. |
| `ambusher` | Thornling | Stands still disguised until a player passes close, darts in, strikes once, retreats into the fog, repeats. |
| `drifter` | Glimmer | Floats slowly towards players with the light off or low, drains battery on contact, then pops away. |
| `guard` | Prospector Husk | Bound to a post (small leash); a slow, heavy, telegraphed swing with knockback. |
| `circler` | Dust Coyote | Circles at a distance in a pair, then one darts in while the other keeps circling. |

**Movement and cost:**
- A mob is a small Humanoid rig built from primitive parts (about 18), `SetNetworkOwner(nil)` so the server simulates it, unneeded Humanoid states disabled, `RequiresNeck = false`.
- Steering is simple: `Humanoid:MoveTo` towards the target plus a short forward raycast to slide around walls. **PathfindingService only when line of sight is blocked and the target is within 60 studs**, at most one path per mob per 1.5 s and at most **3 path computations a second for the whole raid** (a shared budget in the director; a mob that misses its turn keeps steering).
- One **director loop at 5 Hz** steps every mob (`STEP = 0.2`); there is no per-mob thread or `Heartbeat` connection. Animation is a few `CFrame` offsets from the same loop (leg swing, bob) or none; no animation assets.

## 5. Spawning (the director)

- **Spawn points:** `EX_MobSpawn` markers (hidden by `MapLoader` like the killer markers) with attributes `Mob` (a mob id, or absent for any mob the manifest lists), `Radius` (wander radius, default 25) and optional `PackSize`.
- **Manifest block** (optional; `ManifestSchema` validates it when the registry's ids are passed):

  ```lua
  mobs = {
  	cap = 14,                  -- alive at once (1-20)
  	raidTotalCap = 36,         -- spawned in the whole raid, then no more (1-80)
  	respawnSeconds = { 70, 120 },
  	spawns = { { mob = "gremlin", weight = 5 }, { mob = "hollowed", weight = 3 } },
  }
  ```
- **Rules** (pure decisions in `MobRules`, executed by `MobDirector`):
  - **Ring spawning (t57u):** spawns are continuous and local to the squad. A marker is eligible only when the nearest living player is between 40 studs (`SpawnClearRadius`) and `Config.MobSpawning.RingMax` (110) studs from it, so a new mob is always inside the 120-stud dormant radius and well inside the 150-stud despawn radius. At most one spawn event (a mob or a pack) per `Config.MobSpawning.GapSeconds` (5 s), and the round-robin checks at most 4 markers a tick. Nothing is spawned at raid start for markers far from every player, so there is no one-shot first wave to be culled.
  - A spawn is allowed only when the alive count is under the cap, the raid total is under `raidTotalCap`, the marker is at least 40 studs from every player and not in line of sight of any player, the marker has been used at most `perMarkerMax` times in this raid and its own cooldown (90 s) is over.
  - A killed mob (or one that was culled) leaves a respawn debt due after a random respawn time; a debt reserves one alive slot until a replacement spawns, from the same pool, only while the budget lasts. A marker whose sight check keeps failing is retried with a back-off of up to 4 s.
  - A tick that throws is caught (`safeStep`): it is counted in `stats().errors` and warned at most once every 10 s, and the loop goes on. Before t57u one error in the 5 Hz loop could end it for the rest of the raid. **The total cap is the farming limit**: a map cannot produce more mobs than `raidTotalCap` per raid, shared by the whole squad.
  - A pack spawns together (its size counts against the caps) and keeps its mates within `tether` studs.
  - **Despawn:** a mob farther than 150 studs from every living player for 20 s is removed (it does not refund the budget and its loot is not dropped; the ring spawner then fills the area the squad moved to). Mobs are also removed when the raid ends or a player extracts (nothing carries over; no mob state is saved).
  - **Dormant:** a mob with no player within 120 studs does not step its AI.
- **Per-map numbers** (starting values; the lead tunes after a phone playtest): Slasher Town cap 14, total 36; Forest Cabin cap 8, total 20; Dust Creek cap 10, total 26. These are far below the loot-spot counts, so mobs flavour a map without crowding it.

## 6. Loot, kill credit and anti-farm

### Kill credit and damage validation (consistent with anti-cheat)

- The only way a mob takes damage is `Melee.swing`, which already enforces: an equipped weapon the player really owns, the swing time (`Weapons.swingTime`), the weapon's range plus 1 stud, a 60-degree cone, no hit through walls or closed doors (raycast), the `Swing` remote rate limit, and a no-argument remote (`RemoteArgs.none`). Mobs add no remote and trust nothing from the client: the target is chosen by the server from positions the server knows.
- `mob.takeHit(hit, player)` (`MobRuntime`) removes the weapon's `mobDamage` health (`WeaponAffix` stats: the killer damage without Hexed; stun is ignored; a hit may `stagger` a mob for 0.4 s), records the damage per player, and returns `{ damage, killed, staggered, ignored }`. Every hit that lands costs the weapon 1 durability (`Combat.wear` in `Melee.swing`), exactly as a killer hit does (so a crowbar's 14 hits kill about 7 gremlins before it breaks: **killing mobs costs durability and weapons**).
- A mob's attack range is checked on the server against the target's real root position at the moment of the hit (like killer attacks).
- Mob kills **do not** count as `driveOffs` and do not feed faction quests or contracts (D143; a later quest kind `kill_mobs` would be a separate decision). In `RaidManager`'s `Swing` handler only a killer that retreats adds a drive-off; a mob kill goes to `MobLoot.onKill`.

### Drops

- When a swing kills a mob, `RaidManager`'s `Swing` handler calls `MobLoot.onKill(mob)`. The kill goes to the top damage dealer among the players still alive in the raid (`MobCredit.topDamager`; a tie goes to the lowest user id); with nobody eligible nothing drops except a thief's stolen item. One drop roll per mob (not per player): `MobCredit.resolveKill` with that player's book. If it drops, items are rolled from `mob.loot.table` with `Weighted.roll` and created at the mob's last position with `LootSpawner.createPickup(item, count, position, onPickup, { ownerUserId, lifetime })`; the existing `onPickup` does the range, cooldown, alive and weight checks.
- The pickup carries `OwnerUserId` of the credited player. For 10 s (`OwnerReserveSeconds`) only that player can take it (`MobCredit.mayTake` in `onPickup`; a refusal is silent, never a flag); after that anyone can, so a squad is never locked out. Mob pickups despawn after 60 s (`PickupLifetime`).
- A thief mob that dies while carrying a stolen item drops that exact item, reserved for the victim for the same 10 s (the item was removed from the player's inventory when stolen, so nothing is ever duplicated). If it escapes, the item is gone (a risk to take seriously: it can only be a common or uncommon, non-weapon, non-equipped item).

### Anti-farm rules (`MobRules`, all numbers in `Config.Mobs`)

| Rule | Value |
|---|---|
| Loot-bearing kills per player per raid | at most 10 (`LootKillCap`); later kills drop nothing ("It has nothing left on it.") |
| Diminishing chance | drop chance x `max(0.25, 0.9 ^ n)`, where `n` is that player's loot-bearing kills so far this raid |
| Value cap | at most 150 Credits of `ItemDb` value from mob drops per player per raid; a roll that would pass the cap is trimmed or dropped |
| Spawn-camp guard | a mob killed within 10 s of spawning drops nothing |
| Finite budget | `raidTotalCap` spawns per raid for the whole squad (section 5); no respawn after it |
| Weapon wear | every landed hit costs 1 durability (a crowbar has 14), so grinding runs out of weapons |
| Rarity | common and uncommon plus at most about 1 per cent of rare; never epic or legendary |
| Noise cost | each swing already emits a 30-stud noise that killers hear; fighting is loud |
| Soft flag | more than 25 mob kills (`FarmFlagKills`) by one player in one raid raises a log-only `mob_farm` flag once, on the 26th kill (`AntiCheat.flag`; never a kick or ban, D19) |
| No persistence | nothing about mobs is saved in the profile, so there is no way to farm across raids except by raiding |

### Economy impact (checked against `docs/economy.md`)

- The economy sim shows raids paying 580 (cautious), 947 (steady) and 1,077 (greedy) Credits, with about 109k to 126k Credits left after 30 days, and FP gating tiers (economy.md section 3, Dec 19). Mobs must not make that worse.
- **Expected value per kill** (base chance x average roll value; before the diminishing factor): Gremlin about 4 Credits (60 per cent x about 7), Hollowed about 15 (70 per cent x about 22), Thornling about 8, Glimmer about 5, Prospector Husk about 25, Dust Coyote about 7.
- **Cap:** 150 Credits a raid per player is the hard ceiling (D143; about 16 per cent of a steady raid and 26 per cent of a cautious one); in the sim, 2-8 mob kills add 11-21 Credits of loot, 2 to 3 per cent of raid loot (economy.md section 8).
- **FP and tiers:** drops are common and uncommon genre-flavoured items; a faction may buy some of them, so they add a little FP at the existing `cpPerCoin` rates. The effect on tier pacing is below 2 per cent; the sim must show it.
- **New items** are limited to a few common collectibles (value 5 to 15) per map, listed per map task. No new rare, epic or legendary item.
- OT-050 extends `tools/economy_sim.luau` with a mob-kill assumption (steady player: 6 kills a raid, cautious 2, greedy 8) and the test checks that mob income stays at or under 15 per cent of raid income and that the tier-pacing change is under 1 day.

## 7. Mobs, killers and players

- **Mobs are a separate, weaker group below elites** (D67, bosses formerly "killers").
- **Elites are advanced mobs (D77, amending D67; design):** an elite is mainly an advanced variant of a mob type, a tougher, upgraded version of that mob. **Related, not copied (D124, refines D77):** a higher-tier enemy is a **new creature related to, or based on, the mob it represents**, not a copy or reskin of it; and the other way round where it applies, a mob can derive from a boss. The D97 copy-style source-mob pairings are replaced by new related creature concepts (D133, D134): elites are new creatures related to their mobs, not copies. Only some elites also lead a group of matching mobs, for example a group of thematically matching mobs at a building, a camp or an event. Higher-rank bosses can likewise be advanced versions of a lesser mob or an elite. **New launch elites (D92):** the Husk Foreman (western) is an advanced Prospector Husk and leads 2 Prospector Husks at the Dust Creek mine; the Oathbound Guardian (fantasy) is an advanced Animated Guardian and fights solo. **Elite pairings (D97):** the Killer Doll (from the Gremlin), the Clown (from the Hollowed), the Phantom Bride (from the Glimmer) and Jack-in-the-Box (from the Clockwork Chick) each lead 2 to 3 of their matching mobs; the Butcher and the Shade fight solo. **When a leader elite falls (D98):** its followers scatter for 10 s, then behave as normal mobs. See [`bosses.md`](bosses.md) section 9.
- **Killers and mobs ignore each other.** A killer never targets, hears or attacks a mob, and a mob never aggroes on a killer. (No mob infighting, no killer distraction mechanic in v1.)
- **Noise:** mobs make no footstep noise (`Noise.emit` is not called for their steps). A mob may declare `noise.alert = { radius <= 25, cooldown >= 15 }`: when it first notices a player it emits one `"mob_alert"` noise (a screech) of that radius, **at most one mob-alert noise per 15 s in the whole raid** (shared limiter in the director). Killers hear it through their normal `senses.hearing`. The decision: mobs may attract killers, but only through that rare, data-declared alert (Gremlins and Hollowed have one; the others have none), and fighting is already loud. A test fails any mob with an alert radius above 25.
- **Players:** mob damage is applied through a server function that never lowers a player below `Config.Mobs.PlayerHealthFloor = 15`. Only killers and hazards can kill. There is no downed state in this game today; if one is added, mobs must not finish a downed player (the floor and the rule stay, and the new state is excluded from mob targets).
- **Attackers per target:** at most 3 mobs attack the same player at once (`maxAttackersPerTarget`); others circle or wait. This keeps the worst case at about 8 damage a second and never above the floor.
- **Mob effects on the player:** `slow` lowers the server-set `WalkSpeed` for the stated seconds and restores it (the anti-cheat speed check uses the server `WalkSpeed`, so it stays consistent); `knockback` moves the character with a short server `PivotTo` after `AntiCheat.allowTeleport(player)`; `drain_battery` removes flashlight seconds through the `Flashlight` module; `steal` removes one item from the raider's inventory (`Inventory.remove`) and sends the inventory to the player.
- **Steal limits:** at most 2 steals per player per raid, one item each; never a weapon, the equipped item or anything of rare or better rarity.

## 8. Tone and naming (13+)

- Creepy and strange, not gory: no blood, no wounds, no self-harm, no jump-scare scripting; defeated mobs **collapse and fade with a puff** (a short shrink and a coloured mote burst), they do not gib.
- **The "wandering insane":** the owner's idea is shambling, muttering townsfolk. To stay clear of stigmatising real mental illness and Roblox's content rules, the design presents them as **townsfolk hollowed out by the town's curse**: vacant, lantern-pale, murmuring half-remembered town chatter ("Closing time... closing time...", "Did you hear the bell?"). They grab and stagger, they do not hurt themselves, and the word "insane" does not appear in game text. **Owner decision needed** (section 13): the in-game name "Hollowed Townsfolk" (recommended) or another.
- Gremlins are mischievous, not cruel: they snatch and cackle. Wildlife-like mobs are never real animals harmed on screen.

## 9. The mobs

| Map | Mob | Health | Speed (walk / chase) | Attack | Behavior (one line) | Drops (examples) |
|---|---|---|---|---|---|---|
| Slasher Town | **Gremlin** (pack of 3-5, 2.6 studs tall) | 30 (2 crowbar hits) | 9 / 16 | Snatch: 3 damage and steals one item, then flees at 17 | Scurries around the toy shop, diner and carnival; steals; killing it before it is 60 studs away or 25 s later returns the item | `scrap_metal`, `cloth`, `battery`, `carnival_token`, `porcelain_fragment`, new `gnawed_button` |
| Slasher Town | **Hollowed Townsfolk** (human-sized) | 90 (5 crowbar hits) | 4 / 8 | Grab: 6 damage and a 1.2 s slow (x0.4), 3 s cooldown | Shambles the streets and church yard muttering; hears light from far (aggro x1.5 against a lit flashlight); 2 are enough to box a player in | `cloth`, `cassette_tape`, `polaroid_photo`, `canned_food`, `old_coin`, `unmarked_vhs_tape` (rare 1%: `antique_locket`) |
| Forest Cabin | **Thornling** (a root-and-twig imp, low and crouched) | 40 | 6 / 15 | Dart: 7 damage, then retreats 20 studs and waits 6 s | Stands still among the trees looking like a stump; springs at anyone passing within 8 studs; hit and run | `cloth`, `scrap_metal`, `canned_food`, new `bramble_knot` |
| Forest Cabin | **Glimmer** (a drifting lantern-light) | 20 (one hit pops it) | 3 / 7 (floats) | Drain: no damage; takes 12 s of flashlight battery on contact, then pops away | Drifts towards players with the light off or low; stays away from a bright light until it blinks; easy to kill, annoying to ignore | `battery` (low chance), `cloth`, new `wisp_glass` |
| Dust Creek | **Prospector Husk** (a dust-caked miner) | 80 | 4 / 8 | Pickaxe swing: 9 damage, 1.0 s windup, knockback 10 studs, 3.5 s cooldown | Guards the mine and assay area (leash 40 studs); the heavy swing is dodged sideways; will not leave its post | `prospector_pan`, `mine_lantern`, `old_coin`, `saloon_token`, `weathered_horseshoe` |
| Dust Creek | **Dust Coyote** (a pair, dust-grey and glow-eyed) | 35 each | 10 / 16 | Pounce: 5 damage, 0.5 s windup, 2 s cooldown | Circles at 14 studs, then one darts in while the other keeps circling; give up after 12 s of no sight | `cloth`, `canned_food`, `saloon_token`, new `coyote_charm` |

Wacky World: [Jelly Heckler and Clockwork Chick](rosters/cartoon.md) are **in data, not placed** (OT-161).
`Mobs/jelly_heckler.luau` (a `guard` with a 24-stud post leash: 22 health, walk 4 / chase 7 / flee 8, one
in-place `slam` bounce for 3) and `Mobs/clockwork_chick.luau` (an `ambusher` in a pair, tether 18: 25 health,
walk 7 / chase 13 / flee 14, one blunt `bite` peck for 4, trigger 7, retreat 10, rearm 6) use the roster
brief's first-playtest numbers with no effects. Their `MobRigs` are 14 primitive parts each (a 2-stud lime
gumdrop on wide flat feet; a 1.6-stud lemon tin egg on pin legs with blue flank plates and a blunt orange
beak), with no lights. Loot: small genre tables (expected value 2.62 and 5.70 Credits a kill). Sound slots are
empty until verified cartoon audio exists. No map manifest lists them; OT-145 (Sprinkle Square) places them.

Rust Lands: [Scrapper, Rustback and Scrap Hound](rosters/postapoc.md) are planned, not in code (OT-152).

Sundered Realm: Spectral Sentinels and Animated Guardians are planned high-fantasy designs in the [OT-154 roster brief](rosters/fantasy.md), not in code.

**Forest Cabin custom rigs (OT-125):** Thornling has a low, asymmetric root
fan, an exposed heartwood cut, a mossy leaf fan and bark thorns (17 parts).
Glimmer reads as one pale core with a curled vapor tail and translucent veil
fins, not a lantern or a creature with legs (11 parts). Their collision roots,
shape-specific HipHeights and attack tells are unchanged. Neither adds lights,
meshes or assets. Unregistered mobs keep the existing shape-family builders.

Per-map manifest and marker plans: Slasher Town gremlins around the toy shop, diner back lot and carnival, Hollowed on Main Street, the church yard and the cornfield edge; Forest Cabin Thornlings along the tree line and Glimmers over the marsh and cabin yard; Dust Creek Husks at the mine and assay, Coyotes on South Track and the ore road. Each map task fills in the exact counts.

The new item ids above are proposals; the map tasks add them (common band, value 5 to 15, weight under 1, stack 10) with the `ItemDb` test bands kept green.

### Detailed models (OT-124 to OT-126)

`MobRuntime.buildRig` first asks `MobRigs.build(data)` (`shared/MobRigs/init.luau`, added by OT-125) for an
authored rig; an id without a recipe keeps the shape-family rig. `MobRigs` owns the root, the Motor6Ds and
the `Humanoid`; a recipe only paints parts. The OT-124 and OT-126 recipes are required on the first build of
their id (the `lazy` list), so a harness that stubs `require` for the ids it builds needs no others. Every
rig keeps the contract: `HumanoidRootPart` (the only colliding part), parts named `Body` and `Head`, eye
parts named `Eye-1` and `Eye1` (the windup tell flashes them Neon), at most `Config.Mobs.MaxPartsPerMob`
parts including the root, the stock `HipHeight` formula for its shape (biped `height * 0.35`, crawler and
quadruped `height * 0.19`, orb `height * 0.42`), and no lights, meshes, decals, unions or asset ids.

The Gremlin (OT-124) uses `MobRigs/gremlin`: 18 parts. A small hunched pest with a pot belly and a paler
`Belly`, a big `Head` with wide pointed `EarL`/`EarR`, bright eyes and a snub `Nose`, long thin arms,
stubby legs, and a lumpy `sack` of stolen trinkets on its back (`SackTie`, a gold `Trinket` poking out).
The ears and the sack are its landmarks at 15 to 20 studs.

The Hollowed Townsfolk (OT-124) uses `MobRigs/hollowed`: 18 parts. A tall, slumped local in a worn coat
over a `Waistcoat`, trousers and work shoes, arms hanging, a pale drooping face with vacant pale eyes under
a flat `Cap`, and a `lantern` held low in the left hand on a `LanternHandle` (glass, unlit: OT-091 attaches
the light to the part named `lantern`). It reads as a person at 20 to 30 studs, never as a zombie or a
medical portrayal: no wounds and no decay.

The Dust Coyote (OT-126) uses `MobRigs/dust_coyote`: 17 parts. A lean dust-grey canid: a long `Body`
with a paler `Chest`, a forward-leaning `Neck`, a narrow `Head` with a long `Muzzle` and dark `Nose`, tall
pointed `EarL`/`EarR`, bright amber eyes, four thin legs (`LegFL`, `LegFR`, `LegBL`, `LegBR`) and a bushy
drooping `tail` with a pale `TailTip`. It reads as a coyote at 15 studs.

The Prospector Husk (OT-126) uses `MobRigs/prospector_husk`: 18 parts. A stocky, hunched, dust-caked old
miner: work trousers, a wide `Belt`, a grey `Beard` under a wide `HatBrim` and `Hat`, small amber eyes, a
`pickaxe` with a `PickaxeHead` in the right hand and a glass `lantern` hanging from the left (unlit:
OT-091 attaches the light to the part named `lantern`). Shorter, broader and hatted, it never reads as a
Hollowed. No alcohol props and no gore.

`tools/mob_budget.luau` has no real `Shared` tree and so still measures the shape-family rigs; the Lune
tests `OT-124` and `OT-126` build the authored rigs through `MobRuntime.buildRig` and hold them to the same
18-part, 0-light, 0-union budget.

## 10. Sounds

- **Approach:** same as the OT-027 placeholders: original sounds generated in code by `studio/tools/gen_sfx.py` (numpy, ffmpeg to Ogg, CC0), files in `art/sfx/`, a `Sounds.luau` entry per sound. The sixteen OT-054 files were uploaded and wired on 2026-12-06 (`docs/audio-assets.md`); a future sound stays `id = nil` with a TODO until the lead uploads it.
- **Shared:** `mob_hit` (a dull thump), `mob_death` (a soft poof), `mob_step_light`, `mob_step_heavy`.
- **Per mob:** `mob_gremlin_chitter` (idle, looped murmur), `mob_gremlin_squeal` (alert), `mob_hollowed_mutter` (idle, looped low murmur), `mob_hollowed_groan` (attack), `mob_thorn_creak` (idle creak), `mob_thorn_dart` (attack whoosh), `mob_wisp_hum` (looped), `mob_wisp_pop`, `mob_husk_clank` (pickaxe), `mob_husk_grunt`, `mob_coyote_yip`, `mob_coyote_growl`.
- **As built (OT-093, `server/MobSounds.luau`):**
  - **Slots:** a mob's data names one sound per slot in `mob.data.sounds` (`idle`, `alert`, `attack`, `hurt`, `death`, `step`), looked up in `Sounds.luau`.
  - **Silent until uploaded:** a sound whose id is nil creates **no Instance**. The sixteen OT-054 mob sounds now have approved ids, so they play; a future sound without an id stays silent.
  - **Positional:** each sound plays on the mob's root with `RollOffMaxDistance` 60 and `RollOffMode` `InverseTapered` (inverse near the mob, tapering to silence at 60 studs), at the entry's volume.
  - **Cap:** at most **12** mob sounds play at once, raid-wide. When one more starts, `MobRules.soundsToMute` mutes the sound whose mob is farthest from every player; that can be the new sound, which then never starts. A muted idle loop waits 1 s before it tries again.
  - **Idle:** a loop, playing only while a player is within 60 studs; it stops beyond that and when the mob dies.
  - **One-shots:** `hurt` and `death` (from `takeHit`), `attack` (at the windup start) and `alert` (where `MobRuntime.notice` emits the alert noise). Each is removed when it finishes: its length, or 3 s at most.
  - **Step:** a quiet one-shot at half volume, only while the mob moves faster than its walk speed, at most once per mob per 0.5 s.
  - **Dormant and gone:** a dormant mob (no player within 120 studs) plays nothing, and the director's sweep stops every sound of a dormant, despawned or pooled mob.
  - **Cost:** the director calls `MobSounds.step` once per tick, plus `idle` and `footstep` for each awake mob. There is no thread, connection or `Debris`; `MobSounds.reset()` at raid end destroys every sound.

## 11. Performance budget (mobile first)

| Budget | Limit |
|---|---|
| Alive mobs | at most 14 on a map (8 on Forest Cabin), at most 3 aggroed on one player |
| Parts per mob | at most 18 (a Humanoid rig of primitives, no meshes, no unions, no decals) |
| Directed AI | one 5 Hz loop for all mobs; no per-mob `Heartbeat` or thread; dormant mobs (no player within 120 studs) do no work |
| Pathfinding | at most 3 `ComputeAsync` calls a second raid-wide; each only when line of sight is blocked and the target is within 60 studs; paths cached for 1.5 s |
| Raycasts | at most 2 steering rays per active mob per tick; line-of-sight checks only for mobs within aggro range |
| Despawn | farther than 150 studs from every player for 20 s |
| Spawning | at most one spawn event per 5 s (`Config.MobSpawning.GapSeconds`), at most 4 marker checks per tick, only inside the 110-stud ring |
| Sounds | at most 12 mob sounds at once; looped mob sounds only within 60 studs |
| Replication | mobs replicate like any Model; no per-frame remotes; the model is created once per mob and reused from a small pool |
| Mob lights | at most 1 shadowless PointLight per mob; at most `Config.Mobs.MaxLitMobs` (6) lit raid-wide, the nearest live, awake mobs within 60 studs of a player (`MobRuntime.syncLights`, once per director tick); every other mob light is off |
| Server time | the director tick at most 1 ms with 14 mobs and 4 players (measured by the budget tool) |

OT-055 adds a Lune budget test (parts per mob, alive cap, the numbers in this table) and a tool that prints them.

**Measured (OT-055, `lune run games/extract/tools/mob_budget.luau`, Lune 0.11.2):**
- Registered mobs: `training_dummy` **10 parts**, `gremlin` **11**, `hollowed` **10**, `thornling` **11**, `glimmer` **6**; all **0 lights** and **0 unions**, 5-6 sound slots. No budget changed.
- **Slasher Town** (OT-051, re-measured by the lead after #73 merged): alive cap 14, raid total 36, heaviest `gremlin` (11 parts), **154 mob parts at cap**, **0 lights at cap**, largest pack 5, path budget 3/s, 14 steering rays per tick. Within budget.
- **Forest Cabin** (OT-052, after #74): alive cap 8, raid total 20, heaviest `thornling` (11 parts), **88 mob parts at cap**, **0 lights at cap**, largest pack 1, path budget 3/s, 8 steering rays per tick. Within budget.
- Dust Creek has no `mobs` block yet (OT-053 adds it); the tool reports that instead of failing and starts checking it when the block lands.
**Measured after OT-091 (mob lights; `lune run games/extract/tools/mob_budget.luau`).** `prospector_husk` and `glimmer` each have **1 light** and no extra part; the other mobs have none. Lights at cap are now `min(alive cap, MaxLitMobs) × lights per mob`, because `syncLights` lights at most 6 at once:
- **Dust Creek:** alive cap 10, heaviest `prospector_husk` (11 parts), 110 mob parts at cap, **6 lights at cap** (10 Husks could carry lanterns; 6 are lit). Within budget.
- **Forest Cabin:** alive cap 8, heaviest `thornling` (11 parts), 88 mob parts at cap, **6 lights at cap** (Glimmer glows). Within budget.
- **Slasher Town:** unchanged, **0 lights at cap**.
- A map that could light 7 at once fails the tool (tested with a fixture that sets `MaxLitMobs = 7`).

- **Director tick (pure decisions, 14 mobs, 4 players): 0.14–0.29 ms/tick** over eight runs on this machine, against the 1 ms target. That is a lower bound: it covers the nearest-player loop and one `MobBrain.step` per mob, and excludes Instance work, raycasts, `Humanoid:MoveTo` and replication, which Lune cannot measure. The real server tick will be higher; re-measure on a device once mobs run in a place.
- Spawn sight rays are bounded by the director's limit of 4 marker checks per tick. One pack spawn costs at most 60 rays (4 players × 15 for a full pack). So a tick spends at most 240 in the worst case of four packs respawning at once, and 60 when one pack spawns.

**Measured after OT-090 (the director wired to MobBrain, the behaviors, `MobRuntime.act`, `MobSteering` and `MobEffects`; the "OT-090: 14 mobs" test in `tests/run.luau`, Lune 0.11.2).** The test uses 14 awake mobs and 4 players 20 studs away, inside aggro, with every line blocked:
- **Director tick: 0.97–1.86 ms per tick** over seven runs on a shared machine (most runs 0.97–1.10 ms), against the 1 ms target. This is Lune with fake Instances, attributes and rays, and it covers the whole wired tick: percepts, brain, behavior hook, `act` and steering. It is not a server measurement; re-measure on a device.
- **Percept line-of-sight rays:** one per player inside the mob's aggro range (`aggroLit` for a lit flashlight), and none beyond it, so 56 per tick in this worst case (14 × 4). Mobs out of aggro range of every player cast none.
- **Steering rays: 2.00 per active mob per tick**, within the budget of 2. Lead decision on #101: the budget was raised from 1 to 2 because `MobSteering.step` casts the short forward slide ray and a separate line-of-sight ray to the goal on every call. Mob counts are small, so this is low risk; `MobSteering` is left unchanged.
- **Paths: 18 in 5 s, never more than 3 in one second** (`Config.Mobs.PathBudgetPerSecond`).
- Dormant mobs cast no rays, compute no paths and get no `act` call; `MobRuntime.stepEffects` runs once per tick.

### Pacing and the t57u fix

**Why mobs and killers were rarely seen (owner, t57u).** (1) The director spawned one first wave at raid start, at markers anywhere on the map, while players spawn at the map edge. Mobs more than 150 studs from every player were culled after 20 s, and a cull never refunds the budget and (before the fix) never made a replacement. Within about a minute a typical raid had no mobs left and the raid total was spent: the mean alive count was 0.7-1.7 in the baseline sim. (2) One error in the 5 Hz loop ended it silently. (3) A killer only meets a squad that walks into its territory: Dust Creek's roaming Trapper had a 62-stud territory in a 400-stud town, so the median raid never met a killer. StreamingEnabled is not used on the maps (only the hub), so it was not a cause.

**Fix.** The ring spawner and respawn debts above; `safeStep` and a guarded killer tick; killer pressure (`docs/killers.md`); Dust Creek's Trapper territory 62 → 125 and mob markers moved onto the loot routes.

**Lead decisions (small tuning, within the budgets above):** `Config.MobSpawning.RingMax` 110 and `GapSeconds` 5 (new constants, `Config.Mobs` is unchanged); `Config.Pressure` values; Dust Creek Trapper radius 125 and its mob marker positions. No cap, `raidTotalCap`, ray budget, sound cap or tick budget changed: alive mobs stay at the manifest cap, and the spawn gap limits ray cost to one pack spawn per 5 s.

**Targets** (`lune run games/extract/tools/encounter_sim.luau`, also run by a test): unlit, median first killer sighting at most 150 s and p90 at most 220 s; median first mob sighting at most 60 s; at least 3 mobs passed in the first 3 minutes. A sighting is a threat within 40 studs with a clear line. The sim plays a squad that loots the nearest 8 spots (6 s each) with the real director, brains, behaviors and steering on a fake world.

| Map (unlit, 12 raids) | Killer seen, median / p90 | Mob seen, median | Mobs seen by 3 min | Mobs alive (mean) | Baseline mobs alive (mean) |
|---|---|---|---:|---:|---:|
| Slasher Town | 32 s / 70 s | 21 s | 6 | 6.4 | 1.7 |
| Forest Cabin | 18 s / 43 s | 45 s | 4 | 3.3 | 2.6 |
| Dust Creek | 87 s / 111 s | 24 s | 5 | 6.5 | 0.7 |

The baseline never saw a mob on Slasher Town (20 of 30 raids) or Dust Creek (26 of 30), and met no killer in 17 of 30 Dust Creek raids. **Limits:** movement is straight-line, with line of sight from tall parts only, no real pathfinding, doors or physics, and simple route and noise models, so real raids may be slower; the first phone or Xbox playtest is the check.

## 12. Task breakdown (internal board)

| OT | Title | Depends on |
|---|---|---|
| OT-047 | Mob framework: registry, schema, pure rules, brain and Config | none |
| OT-048 | Mob director and runtime: spawning, caps, respawn, despawn | OT-047 |
| OT-049 | Mob behaviors: the six behavior types, steering and attacks | OT-047, OT-048 |
| OT-050 | Mob loot, kill credit and anti-farm | OT-047, OT-048 |
| OT-051 | Slasher Town mobs: Gremlins and Hollowed Townsfolk | OT-047, OT-048, OT-054 (OT-049 and OT-050 for the final check) |
| OT-052 | Forest Cabin mobs: Thornlings and Glimmers | OT-047, OT-048, OT-054 (OT-049 and OT-050 for the final check) |
| OT-053 | Dust Creek mobs: Prospector Husks and Dust Coyotes | OT-047, OT-048, OT-054 (OT-049 and OT-050 for the final check) |
| OT-054 | Mob sounds: generated placeholders and entries | none |
| OT-055 | Mob mobile performance pass and budget tests | after OT-047 to OT-054 |

## 13. Owner decisions needed

**Confirmed by the owner (D143, Dec 16):** mobs do not count for quests at launch (no FP from mob kills); only Gremlins and Hollowed attract killers, rarely; ~~mobs never take a player below 15 health~~ (floor superseded by D384); mob loot is capped at 150 Credits a raid per player.

1. **Name of the "wandering insane":** this document recommends "Hollowed Townsfolk" (cursed, vacant townsfolk), so the game never calls anyone "insane". Confirm or give another name.
2. **Do mobs count for quests?** Design says no (no FP from mob kills). A later `kill_mobs` faction quest kind is possible, with the anti-farm caps.
3. **Mob alert noise:** the design lets only Gremlins and Hollowed attract killers, rarely. Confirm, or make mobs fully silent.
4. **Player health floor:** mobs never take a player below 15 health. Confirm that is wanted (it makes mobs a nuisance and a loot source, never a cause of death).
5. **Loot ceiling:** 150 Credits of mob loot a raid per player (about 15 per cent of a steady raid). Heavier or lighter?

## 14. Levels (t80u, design only)

Mobs get a level per raid, rolled on the server from the band of the region they spawn in ([`enemy_levels.md`](enemy_levels.md) sections 2 and 3). The numbers in `Mobs/<id>.luau` are defined at **level 5**.

| Stat | Per level | Range |
|---|---|---|
| Health | +3 % | ×0.85 to ×1.60 (base 15 to 90 is the level-5 rule; scaled at most 144) |
| Attack damage per hit | +2 % | ×0.90 to ×1.50 (base at most 10; **scaled hard cap 15**) |
| `aggro`, `aggroLit`, `hearing` | +0.5 % | ×0.97 to ×1.20 (`leash` unchanged) |
| Ability cooldowns | -0.5 % | ×0.85 to ×1.02 |

**Never scaled:** speed, `windup` (at least 0.4 s), cooldown floor (at least 1.2 s), the 15-health floor for players, spawn rates and caps. The loot pool tier follows the level (`enemy_levels.md` section 5), with a value factor of `1 + 0.08 * (tier - 1)` (at most 1.40), so the 150-Credit mob loot ceiling in section 13 becomes at most 210 only in tier 6 and 7 regions; tier 1 is unchanged. `mob_budget` checks the scaled maximums.

