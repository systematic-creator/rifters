# Anti-cheat: remote arguments

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](DECISIONS.md). Building waits for signed-off specs.
>
> - **D302 Conversion keeps saved stats.** *Lead interpretation, pending owner change:* weapon conversion (D224) **never lowers saved stats**. The D49 level clamp **applies only to new upgrades**, not to existing weapons on load. Converted items also stay wieldable by their current owners despite the D199 Combat gate.

Every client → server remote in [`Net.luau`](../shared/src/shared/Net.luau) and how its handler checks the arguments (OT-028). Movement checks (speed, noclip, fly) are separate: see `AntiCheat.luau` and OT-029. Policy is D19: log and correct, never ban.

## How a request is checked

1. **`Remotes.on`** (every request in `Net.luau`; exceptions below):
   - a per-player, per-remote rate limit; a burst of dropped calls flags `remote_flood`;
   - calls with more than 4 arguments are dropped;
   - the handler runs inside `pcall`.
2. **`RemoteArgs`** ([`RemoteArgs.luau`](../shared/src/shared/RemoteArgs.luau), pure and Lune-tested):
   - The first statement of each handler cleans every argument.
   - A malformed call (wrong type, NaN or infinity, a fraction, out of range, bad characters, too long, or any argument to a no-argument remote) is dropped silently.
   - It is counted with `AntiCheat.flag(player, "bad_args", remoteName)`. That increments `profile.flags.bad_args` and the `EX_Flags` attribute, and logs a warning at most once per 10 s per player. *Known gap (rev 50):* `bad_args` is missing from `Stash.FlagKinds`, so the count is dropped on load until that is fixed.
3. **The handler itself** checks meaning: the item, offer or faction exists, the player owns it, can afford it, is alive, the raid is running.
   - These failures are **not** flagged. A stale client (an offer removed in an update) or a race (dying while the request is in flight) is normal play.

**Drop Select (OT-205):** `DropPick` is the one hub request for the rift points pick (row below). The map server re-validates the resulting `TeleportData` (`resolveRegion`, `resolveRift`). See [`rift_points.md`](rift_points.md) section 7.

| Validator | Accepts |
|---|---|
| `boolean(v)` | `true` or `false` (returns `false` for false: test with `== nil`) |
| `integer(v, min, max)` | a finite whole number in `[min, max]`, below 2^53 |
| `count(v, max)` | `integer(v, 1, max)` |
| `id(v, maxLen?)` | a string of 1..maxLen (default 64) characters from `a-z 0-9 _` |
| `questKey(v)` | `<questId>@<d\|w><period>`, as `Faction.questKey` builds it, at most 64 characters |
| `enum(v, list)` | a string in `list` (an array or a `{ [name] = true }` set) |
| `none(...)` | no arguments at all |
| `shallowTable(v, schema)` | a table with no metatable, only string keys named in `schema`, no nested tables, values of the schema's type (finite numbers, strings of at most 64); returns a copy |

The test `every client -> server remote is handled, and every handler validates first` scans the server sources. It checks:
- every request in `Net.luau` has a `Remotes.on` handler;
- every handler's first statement calls `RemoteArgs`;
- no file binds `OnServerEvent` itself;
- every request has a row below.

**Exceptions (rev 50):** three newer hub systems bind their own rate-limited handlers outside `Remotes.on`: the Blacksmith (`HubBlacksmith.luau`), the party queue (`HubRiftPortalBoot.server.luau`) and class selection (`HubClassDais.luau`). They should move to the shared wrapper; new remotes use `Remotes.on`.

## Remotes

"Before" is what the handler checked before OT-028. "Missing" is what is still not checked, and why that is acceptable or who should fix it.

| Remote | Arguments | Before | Now (first statement) | Then checked by the handler | Missing |
|---|---|---|---|---|---|
| `ToggleFlashlight` | `on: boolean` | `type(on) == "boolean"`; dropped silently | `RemoteArgs.boolean` + `bad_args` | raider alive (raid place only) | none |
| `Sprint` | `on: boolean` | `type(on) == "boolean"`; dropped silently | `RemoteArgs.boolean` + `bad_args` | raider alive. `Movement` applies stamina and the speed itself | Sprinting without stamina is OT-029 |
| `UseItem` | `itemId: string` | 1..64 characters, any charset | `RemoteArgs.id` + `bad_args` | alive, humanoid, item exists, has a `use`, player holds one | none |
| `Swing` | none | none (extra arguments ignored) | `RemoteArgs.none` + `bad_args` | alive, raid active, equipped weapon still in the bag | none |
| `DropItem` | `itemId: string, count: number` | 1..64 characters; integer 1..999 | `RemoteArgs.id`, `RemoteArgs.count(_, 999)` + `bad_args` | alive, character root, item exists; drops `min(held, count)` | none |
| `Sell` | `itemId: string, count: number` | 1..64 characters; integer 1..`StashItemCap` | `RemoteArgs.id`, `RemoteArgs.count(_, StashItemCap)` + `bad_args` | profile loaded, item exists, stash holds `count` | none |
| `Buy` | `offerId: string, count: number` | 1..64 characters; integer 1..20 | `RemoteArgs.id`, `RemoteArgs.count(_, 20)` + `bad_args` | offer exists, Credits; backpack level cap | A backpack offer ignores `count` (always buys 1). This is harmless, so it is not flagged |
| `SetLoadout` | `itemId: string, count: number` | 1..64 characters; integer 0..999 | `RemoteArgs.id`, `RemoteArgs.integer(_, 0, 999)` + `bad_args` | profile, item exists, not in a squad, stash holds `count`, fits the backpack | none |
| `LeaveSquad` | none | none (extra arguments ignored) | `RemoteArgs.none` + `bad_args` | leaving when not in a squad is a no-op | none |
| `FactionBuy` | `factionId: string, offerId: string, count: number` | `FactionRegistry.get` ran on the raw `factionId` *before* its type check; 1..64 characters; integer 1..20 | `RemoteArgs.id` ×2, `RemoteArgs.count(_, 20)` + `bad_args`, then the registry lookup | faction exists; `Faction.buy`: offer, tier, Credits, FP, stash cap | none |
| `FactionSell` | `factionId: string, itemId: string, count: number` | as `FactionBuy`; integer 1..`StashItemCap` | `RemoteArgs.id` ×2, `RemoteArgs.count(_, StashItemCap)` + `bad_args` | faction exists; `Faction.sell`: the faction buys it, stash holds it | none |
| `CosmeticEquip` | `cosmeticId: string` (empty clears) | New; client wiring follows in OT-081 | Empty string or `RemoteArgs.id`, one argument; malformed input is ignored | Hub only; a known owned beam id or empty; 0.25 s per player | none |
| `FactionClaim` | `factionId: string, questKey: string` | 1..64 characters, any charset | `RemoteArgs.id`, `RemoteArgs.questKey` + `bad_args` | faction exists; `Faction.claim`: quest offered this period, finished, not claimed | none |
| `TutorialAction` | `event: string` | 1..64 characters, in `Tutorial.ClientEvents`; outside the hub only `raid_tips_seen` | `RemoteArgs.enum(event, Tutorial.ClientEvents)` + `bad_args` | outside the hub only `raid_tips_seen`; `Onboarding.event`: the step machine ignores events that do not fit the step | none |
| `EvolutionAction` | `action: string` (`"start"` or `"tribute"`) | New (OT-044) | `RemoteArgs.evolutionAction` + `bad_args`; 0.5 s per player | Hub only (`HubEvolution`); profile loaded; `Evolution.start` needs `ConvergenceReady`, `Evolution.tribute` checks Credits and rare items; the profile is saved at once. Completion and rewards come only from the server ritual loop | none |
| `SaveSettings` | `settings: table` | `type(raw) == "table"`, then `Settings.sanitize` reads only the known fields, type-checks them and clamps the scales (NaN and ±infinity fall back or clamp) | `RemoteArgs.shallowTable` (`buttonScale`/`hudScale`/`brightness` number, `leftHanded`/`haptics`/`showHints` boolean) + `bad_args`, then `Settings.sanitize` on the copy (clamps scales, fills defaults) | profile loaded | none. Extra keys, nested tables, metatables, NaN and ±infinity are rejected and flagged. (Roblox already strips metatables from remote arguments; the check is defence in depth.) |
| `QuestAction` | `request: table` (`{ action, id }`) | New (OT-137) | `RemoteArgs.questAction` (a flat table: `action` in accept, abandon, claim, share; `id` an offer key `<contractId>@<d\|w\|l><n>`; extra keys, nested tables, metatables and numbers rejected) + `bad_args`; `Config.Quests.ActionInterval` (0.5 s) per player | Hub only (`QuestService`); profile loaded; the offer is current for the player's faction rank, at most 3 held; claim: the contract is `ready` (completed at extraction) and every cap in `Config.Quests` holds, paid in the same save | none |
| `DropPick` | `request: table` (`{ kind, id? }`) | New (OT-205) | `RemoteArgs.shallowTable` (only `kind` and `id`, strings, no metatable or nesting) + `RemoteArgs.enum` (`region`, `rift`, `confirm`) + `RemoteArgs.id` (1-32 of `a-z 0-9 _`; required except for `confirm`); no other argument; `bad_args`; 0.2 s rate limit. Meaning (`DropSelect.pick`): the sender leads a squad in Drop Select, the region is one of its map's regions and open now, the rift belongs to that region; otherwise ignored, not flagged | none: the map server re-checks the pick |
| `BaseAction` | `request: table` (`{ action, id, count? }`) | New (OT-178) | `RemoteArgs.baseAction`: `RemoteArgs.shallowTable` (only `action`, `id`, `count`; no metatable or nesting) + `RemoteArgs.enum` (today only `salvage`; the other base actions of `base_plots.md` section 9 are rejected until they ship) + `RemoteArgs.id` + `RemoteArgs.count` (1 to `StashItemCap`, default 1); a malformed gear uid; no other argument; `bad_args`; 0.2 s rate limit (as `Sell`). Meaning (`HubServer.salvage`): the item has a `Salvage` yield and can be salvaged (no component, bound, crafted or `exclusiveTo` stock), the player owns that many, pairs break down in pairs; otherwise a message and nothing changes | the stash change and one save; hub only (no handler on map servers) |
| `Dodge` | none | New (OT-286) | `RemoteArgs.none` + `bad_args` | `Movement.dodge`: raider alive in the raid (the movement loop saw them), moving, off the 3 s cooldown, stamina left after paying (`DodgeRules`). The burst is a server-set WalkSpeed, so the speed check sees it | the i-frame mark (`Dodging`) is not read by damage code yet |
| `UseSkill` | `slot: number` | New (OT-286) | `RemoteArgs.integer(1..4)` + `bad_args` | raider alive in the raid, slot open at their level and filled by their kit, off cooldown (`ClassKits`). Effects use fixed numbers; strikes hit mobs only | the raid phase (deploying counts as alive); `ClassSkills` cannot see `RaidManager`'s phase |
| `Crouch` | `on: boolean` | New (OT-293) | `RemoteArgs.boolean` + `bad_args` | `Stealth.setCrouch`: raider alive in the raid (`Movement.active`). Crouch only lowers the server-set WalkSpeed (`Movement.setCrouch`, sprint off), so the speed check sees it; noise and sight factors are fixed (`StealthRules`) | the raid phase (deploying counts as alive), as for `Dodge` |
| `Vanish` | none | New (OT-293) | `RemoteArgs.none` + `bad_args` | `Stealth.vanish`: raider alive in the raid, off the 30 s cooldown (`StealthRules`). No movement: vanish only hides the raider from enemy sight for 2.5 s and breaks chases briefly | the raid phase, as for `Dodge` |
| `SetVanishSlot` | `slot: number` | New (OT-486) | `RemoteArgs.integer(0..3)` + `bad_args`, 0.5 s rate limit | `ClassSkills.setVanishSlot`: 1 to 3 places Vanish in that active slot in place of the signature skill, 0 swaps it back out. No effect and no cooldown change: each slot's running cooldown is republished as it is | none (a placement, not an action; works in any phase) |

## Wrong place or phase

- Hub requests (`Sell`, `Buy`, `SetLoadout`, `LeaveSquad`, `Faction*`) are only bound by `HubServer` (and `EvolutionAction` by `HubEvolution`, started only in the hub), and raid requests only by `RaidManager`. A request sent to the wrong place has no handler and goes nowhere.
- `TutorialAction` is bound in both, and outside the hub it accepts only `raid_tips_seen`.
- Inside a raid, every handler checks that the raider is alive. `Swing` also checks that the raid is active.

## Not covered here

- Speed, noclip and fly: `AntiCheat.luau`, rules in `AntiCheatRules.luau` (OT-029).
- Pickup range and prompt cooldowns: `AntiCheat.cooldown` and `pickup_range` in `RaidManager`.
- Mob loot (OT-050): more than 25 mob kills (`Config.Mobs.FarmFlagKills`) by one player in one raid raises one log-only `mob_farm` flag, on the 26th kill (`MobLoot`; a warning and a counter, never a kick or ban, D19). A player pressing Take on another player's mob drop inside its 10 s reserve is ignored without a flag.
- Killer knockout and finish rewards (D31, `docs/killer-knockout.md`): computed only on the server from damage books. Spawn-camping (damage within 15 s of spawn/respawn, or all of a bar's damage inside 20 studs of home with no chase) pays nothing. Per-player raid caps: 6 knockout payouts, 2 final-loot grants, 144 Credits and 24 FP. A log-only `killer_farm` flag is raised once if a player last-hits 3 valid finishes in one raid. Reserved killer drops follow the same 10 s ignore-without-flag rule as mob loot. Leave/rejoin does not reset a killer's stage or replay payouts.

## Movement rules (OT-029)

These are pure rules in [`AntiCheatRules.luau`](../shared/src/shared/AntiCheatRules.luau), called from the sampling loop in `AntiCheat.luau` every `SampleSeconds` (0.25 s). Thresholds live in `Config.AntiCheat`.

All of them follow D19 (log and correct, never ban), and all are tuned for **no false positives**: a missed cheat is better than punishing a lagging player.
- Every rule is skipped during the spawn grace (`SpawnGraceSeconds`, set by `AntiCheat.allowTeleport` after every server teleport) and while seated.
- A correction teleports the player back and starts a 0.5 s grace, like the existing speed correction.

| Rule | Flag | Response | Detects |
|---|---|---|---|
| `airborneTooLong` (with `hoverStep`) | `fly` | Teleports back to the last position where the player stood on something | Airborne (`FloorMaterial` Air, not climbing, swimming or seated) with \|vertical speed\| < `HoverVerticalSpeed` for longer than `MaxJumpAirSeconds + FlySlack`, with nothing under the root (rays down from the centre and four corners) |
| `verticalTooFast` | `fly` | Teleports back to the last position where the player stood on something | Rising more over the speed window than one jump plus a ledge (`MaxJumpRise`) plus `VerticalSlack` studs per second |
| `teleportJump` (with `jumpDistance`) | `teleport` | Teleports back to the previous sample | Horizontal distance plus any rise from one sample to the next, divided by the time since the root **last moved**, above `TeleportMaxSpeed` |
| `sprintWithoutStamina` | `sprint_no_stamina` | Flag only, once per run of `SprintStrikesBeforeFlag` windows | Raid only (`Movement` sets the `Stamina` attribute). Horizontal speed over the window above the highest server-set `WalkSpeed` in that window × `SprintStaminaTolerance`, while `Stamina` < `StaminaMinToSprint` |

### Thresholds and why

| Key | Value | Reasoning |
|---|---|---|
| `HoverVerticalSpeed` | 4 studs/s | A default jump (`JumpHeight` 7.2, gravity 196.2) starts at about 53 studs/s and passes through ±4 studs/s in about 0.04 s at its apex. A fall leaves the band within 0.02 s. Only hovering or level flight stays in it. |
| `MaxJumpAirSeconds` | 0.8 s | A whole default jump is in the air for about 0.55 s. The listing estimate is about 0.7 s; 0.8 s covers both. |
| `FlySlack` | 2.2 s | Brings the total to 3 s of continuous hover before a correction. This covers a lagging client that the server sees frozen mid-air, and the ledge-edge hang that the raycasts might miss. |
| `MaxJumpRise` | 10 studs | One jump (7.2) plus a step or ledge (about 2.8). |
| `VerticalSlack` | 24 studs/s | Steady climbing on top of that: stairs at sprint speed (20 at 45° ≈ 14 studs/s up) and ladders (about 0.7 × walk speed), with margin. Falling never counts. |
| `TeleportMaxSpeed` | 100 studs/s | 5× sprint speed. Drops are left out of the distance, so falling from a roof (over 100 studs/s at impact) is never a teleport.<br>The time is measured from the last sample where the root moved, so a client that freezes for 2 s and then catches up is measured over 2.25 s, not 0.25 s. |
| `SprintStaminaTolerance` | 1.4 | Walk speed 12 × 1.4 = 16.8 studs/s against a sprint of 20. The comparison is to the highest server speed in the window, so the first second after a sprint ends (the sprint toggle boundary) never counts. |
| `SprintStrikesBeforeFlag` | 3 | Three consecutive bad windows (about 3 s) before one flag. A single physics push or a short desync never flags. |

**Not cheating, and tested as normal play** (`movement rules: a normal raid never raises a flag` replays a whole sequence through a simulator that mirrors `step()`):
- spawning and respawning inside the grace;
- walking, sprinting until the bar empties, the sprint-toggle sample, walking on an empty bar;
- three jumps;
- climbing stairs to a 30+ stud roof and falling off it;
- a 1 s lag spike and its catch-up;
- a 4 s ledge hang (supported);
- 12 s standing in an extract.

Each rule also has 8 or more single-rule cases.

**Known limit (existing rule, unchanged):** the existing `speed` rule averages over `SpeedWindow` (1 s). A lag catch-up of more than about 22 studs inside one window can trip it twice and correct the player. The new rules do not add to that; the test checks that a 2 s spike trips none of them. Moving platforms and knockback do not exist in Rifters today. If they are added, the fly and teleport rules need them added to their exclusions (velocity from a platform, a server-applied impulse plus a grace).

## Gear uids (OT-068)

Weapons are instances in profile v5 (`gear`, `loadoutGear`, `raid.gear`; `docs/weapon-scaling.md` section 3). No new remote and no extra argument: the existing item-id argument of `Sell`, `FactionSell` and `SetLoadout` may now carry a **gear uid** instead of a catalog id.

- A uid starts with `g_` (no catalog id does) and is 4-24 characters of `a-z 0-9 _` (`Stash.isUid`). It passes `RemoteArgs.id` first. A string that starts with `g_` but is not a valid uid is `bad_args`, and so is a `SetLoadout` uid with a count other than 0 (unpack) or 1 (pack).
- A well-formed uid the player does not own is a **silent no-op**, not a flag: a stale grid after a sale, a break or a raid is normal play.
- `Sell` / `FactionSell` with a uid sell that one instance at `WeaponAffix.instanceValue` (`count` is ignored). With a weapon catalog id they sell the cheapest unpacked instances (compat until the grid sends uids).
- The client never sends rarity, level, prefixes, seed or durability. Shop and faction buys create the instance on the server (catalog rarity, the offer tier's shop level, no prefixes, full durability) and charge `WeaponAffix.shopPrice`.
- **Sanitize never upgrades a weapon:** every load runs `WeaponAffix.sanitizeInstance` on each instance. It clamps rarity to at most two steps over the catalog rarity (bound items, which include all crafted gear, skip this clamp), clamps level to 1-50 today (planned, D49: to the rarity and quality cap, existing weapons above it clamped down, [`gear.md`](gear.md) section 3.1; new fields in gear.md section 6) and durability to the instance maximum, and drops unknown or duplicate prefixes. It drops instances with a bad uid, a non-weapon id, zero durability or a duplicate uid. It never raises a field.
- `UseItem` and `DropItem` (raid place) still take catalog ids. The raid backpack is still counts until OT-069 / OT-070, and `raid.items` mirrors `raid.gear` by catalog id meanwhile.
