# Rifters: design doc

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](DECISIONS.md). Building waits for signed-off specs.
>
> - **D291 Squad access before parties.** Until parties ship, **every squad member needs region access**. Once parties ship, only the leader does (D215). **Party visits to a Personal Realm (D207) begin when parties ship.** Replaces the lead interpretation in D220 that applied both rules to queued squads. *Design note:* until parties ship, Realms stay Private.
> - **D300 Bound items stay with their owner.** *Lead interpretation, pending owner change:* **bound items cannot be picked up by squadmates**, and neither can premium items (D181). Ordinary items and gear still pass under D221. *Design note:* crafted gear counts as bound today, so this covers it too.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D187 Co-op for launch.** Rifters launches as a **co-op PvE** game. PvP may be reconsidered later.
> - **D188 Escalation overtime.** Rift Escalation (D169) overtime lasts **6 minutes with 3 tiers**, adopted after testing. Replaces the 15 minutes and 5 tiers set in code.
> - **D200 Mixed character XP.** Character XP comes from a **mix of loot value and raid actions**, replacing XP equal to extracted value. The mix is set in the progression spec.
> - **D220 Invites and parties after launch.** **Friend invites and parties both come after launch.** Keeps D143 and defers D178's invites. *Lead interpretation, pending owner change:* until then co-op squads form only through the matchmaking queue, and D207 and D215 apply to queued squads. *(2026-12-29: see D291.)*
> - **D221 Dropped items.** **Any squadmate can pick up** items a player drops, as today. This is an exception, inside a raid, to the no-transfer rule; there is still no trading system. *(2026-12-29: see D300.)*
> - **D239 Storage and squad boosters later.** **Extra storage and squad boosters** may both be sold later. Replaces Bible 14's "selling stash space is not approved". *Lead interpretation, pending owner change:* keep paid storage modest so it is not pay-to-win; squad boosters cover XP and resources only, never FP.
> - **D279 Lore frame.** Lore uses a **short shared frame**; the origin of the rifts stays **unknown**.

> **Rev 50 update (2026-12-29):** this is the original long-form plan. Sections 1, 2, 5 and 14 are corrected below; other passages that describe the December 4 plan are historical. The [Game Bible](../../../docs/GAME_BIBLE.md) and [`DECISIONS.md`](DECISIONS.md) win where they differ, and [`status.md`](status.md) says what is built.


- **Game id:** `extract`
- **Title:** RIFTERS (owner, Dec 16, 2026, D112; formerly **EXTRACT**, owner decision 2026-12-04, and before that the working title "Hollow Extract"). Docs only for now: the folder `games/extract`, code ids and the Roblox experience titles stay unchanged until the restart.
- **Logo concept (owner):** the word **RIFTERS** (D122; formerly EXTRACT) on a **cracked mirror** background. How each letter is styled after a genre was open after the Rust Lands merge (D120). **Styling (D135):** six letter styles, one per world; the two R's share one style as a mirror pair. Lead mapping, tunable: R and R horror (Lantern's Rest), I Rust Lands, F fantasy (Sundered Realm), T cartoon (Wacky World), E sci-fi, S cyberpunk. *Rev 30 (D164):* restyled for five worlds: the cracked mirror stays; the outer framing letters R and S take the Rift / Convergence style (hub rift-energy slate and glow), and the inner I · F · T · E · R take one world each: I Rust Lands, F Sundered Realm, T Wacky World, E Neon Spire (the unified Sci-Fi / Cyberpunk world, sleek neon-orbital), R Horror. Originally each
  letter was styled after a different map genre (e.g. E fantasy, X sci-fi, T cartoon,
  R horror, A western, C post-apocalyptic, T mystery). The image is made separately; this
  doc only records the concept. Use it for the game icon, thumbnails and the hub sign.
- **Age rating:** 13+ (owner decision 2026-12-04).
- **Lead / owner of this doc:** ops_admin (lead agent). Owner: systematic-creator.
- **Created:** 2026-12-04 · **Status:** draft (draft -> agreed -> building -> ready -> live).
  The **Extract (Dev)** universe (`10781154263`) is the public one people play (ids in
  `PlaceIds.luau` and D27). Every merge to `main` publishes to it.
- **Places:** hub (start place) + one place per map. Variables:
  `RBX_EXTRACT_UNIVERSE_ID_DEV`, `RBX_EXTRACT_HUB_DEV_PLACE_ID`,
  `RBX_EXTRACT_MAP_<MAP_ID>_DEV_PLACE_ID` (and `_PROD_`).

> Living document, plan first. Keep it current. Reviewing agents add suggestions only in
> section 20 (Refinement); the lead agent answers there under "Lead agent's verdicts".
> Section 12 is the MAP CONTRACT that every map agent builds against.

## 1. Pitch

Rifters is a co-op action-loot extraction game (D169). Rift into a strange Realm with a
near-empty backpack, fight or sneak for loot with your class kit, and **choose when to
extract and bank the haul**. Make it to an extract and everything you carried goes to your
stash; die, disconnect or stay until the Rift collapses and it is gone. Back in the hub you
sell loot, buy supplies, upgrade your gear, pick a loadout and choose the next Realm.

Pillars: **tension from risk** (you choose when to leave), **readable danger** (bosses and
mobs you can hear, see and outsmart), **short sessions** (10-12 minute base raids that work
on a phone, D143, followed by Rift Escalation, D169), **fair** (no pay-to-win, losses come
from choices).

## 2. Audience and platforms

- **13+** (owner decision). Fill in the Roblox Maturity & Compliance questionnaire to match:
  fear/horror themes, unrealistic violence (melee weapons against monsters, no blood or
  gore). The horror maps rely on darkness, sound, masked killers and chases, not graphic
  content. Keep every map inside what the questionnaire answers allow.
- **Android phone and Xbox first**, then PC. Every feature needs touch and full gamepad
  support; keyboard support exists too (section 11, "Console and gamepad").
- **Console (Xbox / PlayStation):** built to the Roblox console guidelines (10-foot UI,
  controller navigation, glyph hints). **Owner to-do before a console release:** in Creator
  Hub (experience Settings > Access > Playable devices) tick **Console**, accept the Content
  Agreement, and make sure the content ratings questionnaire is answered (consoles require
  content ratings, and the PlayStation app is rated Teen, 13+, in line with D10). Test the
  Dev build on a real Xbox / PlayStation first (section 16). We disable the chat window on
  consoles, as the guidelines ask.
- Solo or squads of up to 4 (map `playerCap` may be lower).

## 3. Core loop

1. **Hub:** check stash, sell, buy, set a loadout (items you risk bringing).
2. **Deploy:** tap **Join squad** on a map's deploy board; others who join the same board
   share your squad. A 10 s countdown from the first join, then the whole squad teleports into a fresh reserved server of that map.
3. **Rift in and delve (D169):** arrive in the region and push deeper for better drops. Fight with your class kit, search loot spots, manage backpack slots and weight, and use supplies as needed. Staying quiet is optional, not a condition of a successful raid.
4. **Bank:** extract when the pack is full, the Rift escalates, or the risk is no longer worth the haul. Stand in an extract zone for its countdown (leaving resets it; it makes noise). Successful extraction banks carried items in the stash, awards XP from the value carried, and returns the squad to the hub.
5. **Risk:** the unbanked haul is still at risk on death, disconnect or leaving mid-raid, subject to the existing protections. D169 replaces the planned loop's instant timer wipe with escalating danger and better drop rarity; see the [current loop](../../../docs/bible/02-core-loop.md#2-the-core-loop) and `status.md` for rollout status.
6. Repeat with better gear and riskier regions.

**Optional stealth (D170):** a full build path, not a mandatory step or a minor Rogue bonus. Ambush from crouch or behind, slip past packs with quiet movement and cover, or disengage with vanish or smoke-step. The slow Stealth skill and gear affixes for reduced noise, ambush damage and crouch speed support the path.

## 4. Architecture: one universe, many places

| Place | Runs | Code |
|---|---|---|
| **Hub** (start place) | stash, trader (sell), shop (buy, backpack upgrades), social lobby, loadout prep, deploy board with squads | `places/hub/` + `shared/` (`HubServer`, `HubHud`) |
| **Map** (one place each) | one raid per reserved server | `places/maps/<map_id>/` (manifest + build) + `shared/` (`RaidManager`, `RaidHud`) |

- **Shared framework:** `shared/src/{shared,server,client}` is mapped into every place by
  each place's own Rojo project. Theme-neutral: no map assumptions in it.
- **Teleport:** hub -> map with `TeleportService:TeleportAsync` and
  `TeleportOptions.ReservedServerId` (a new GUID per squad: a private server just for them).
  Map -> hub with a plain `TeleportAsync` (public hub server). Retries, then a kick with a message.
- **Data:** one DataStore (`EX_Profiles_v1`) shared by all places of the universe, one record
  per player with a **session lock** (`{jobId, placeId, time}`, stale after 120 s).
  - Hub: loads the profile (waits up to ~24 s for a lock held by a map server that is still
    saving), autosaves, and on deploy writes `raid = {id, mapId, items = loadout}` and saves
    before teleporting. The lock is released when the player leaves the hub server.
  - Map: loads the profile, checks that `raid.mapId` matches this map (a raid for another
    map is recovered to the stash; a missing raid gives an empty ad-hoc raid: direct joins cannot
    duplicate loot). On extract it
    adds the carried items to the stash, clears `raid`, saves, then teleports. On death, MIA or
    disconnect it clears `raid` (items lost) and saves.
  - The map server checkpoints what each raider carries (every 30 s and after drops); on
    a shutdown it returns carried items to the stash. If any server loads a profile that
    still has a `raid` (a crash, or a teleport failure after deploy), the last checkpoint
    goes back to the stash (section 6, Checkpoints).
  - Saves only happen while the server owns the session lock.
  - **Teleport data is display-only.** Values come from the server-side inventory and the
    saved profile, never from teleport data or the client.
- **Studio fallback:** DataStore errors in Studio switch to an in-memory profile; teleports
  are disabled in Studio (and when a place id is 0) with a clear message.

## 5. Solo and squads

- Squads form at the deploy boards (up to `SquadMax` = 4 and the map's `playerCap`).
  Tapping the board again or pressing **Leave** removes you; you cannot change your loadout while in a squad. Friends/party invites: later (Q5).
- Each squad gets its own reserved raid server. Members do not share inventories. No friendly fire.
  Trading between players: not planned (prevents scams and duping).

## 6. Stash, progression and economy

- **Profile** (the current version and every block are in [`status.md`](status.md); today v10): Credits, xp, backpack level, stash (item counts, cap 9999 each, for stackables),
  `gear` (weapon instances: uid, id, rarity, level, prefixes, seed, remaining durability),
  loadout (counts + `loadoutGear` uids), current raid (with its last checkpoint, including `raid.gear`), last raid result, stats (raids,
  extracts, deaths), faction standing (FP, lifetime FP, quest progress) and anti-cheat flag
  counters, onboarding state (`tutorial`: step, skipped, starterKit, raidTips) and settings
  (`settings`: buttonScale, hudScale, leftHanded, haptics, showHints). Sanitized on every load (unknown items dropped unless `ItemDb.Aliases` maps them
  to a current id, numbers clamped; weapon instances never gain rarity, level or prefixes in sanitize). **Migration:** `Stash.sanitize` upgrades older records
  in place (v1 -> v2 adds `factions`, `flags` and `raid.checkpointAt` with defaults); v2 -> v3
  adds `tutorial` (`Tutorial.sanitize`: players who already raided start at `done`) and
  `settings` (`Settings.sanitize`), filled in by ProfileStore; v5 converts weapon counts into
  catalog-rarity level-1 instances (`docs/weapon-scaling.md`). It never drops a known field.
- **New player:** 100 Credits, 2 batteries, 2 bandages, then the hub tutorial (below), where
  Old Vesper gives a **starter kit once** (crowbar, 2 bandages, 1 battery; also on skip).

### Tutorial and onboarding (hub, first join)

Steps (`shared/Tutorial.luau`, saved as `profile.tutorial.step`):
welcome -> stash (open your stash) -> vesper (talk to Old Vesper: starter kit) ->
deploy_board (walk up to a board) -> extract_or_lose (loot only counts if you extract) ->
deploy (join a squad) -> done.

*Planned (owner, Dec 16, D65):* after the hub tour a new player plays a **guided, semi-scripted
tutorial raid**, then picks a class at the rift dais before any regular raid. Launch classes:
horror, western and fantasy. The tutorial raid uses a **small, dedicated tutorial map** (D83), **Rift Crossroads**, with one small corner per launch genre (D87), and teaches one elite fight (D76). It lasts about 5 minutes and is skippable from the start (D94); it cannot be failed, and the player keeps the loot found and the Camp Kit (D117); it is replayable from the hub. A card shows the step with Next (info steps) and
Skip tutorial; a client-only beam and a "HERE" marker point at the target part. Each step
finishes on one event; kit-granting and position events come only from server triggers
(prompts, a distance check), clients can only send next / open_stash / skip / restart /
raid_tips_seen. Resumable (step saved), restart from Settings. Deploying ends the tour.
The kit flag and the items are written to the same profile record, so it is granted at
most once (rejoin, restart and skip are tested). First raid on any map: a tips overlay
(find loot, watch the killer, find an extract, light vs noise) shown once (`raidTips`).
- **Backpack:** level 1 = 8 slots / 20 weight; +2 slots / +6 weight per level up to level 4
  (14 slots / 38 weight). Upgrade prices are in `Shop.luau` (2,000, then +1,950 a level: 2,000 / 3,950 / 5,900).
- **Level:** `floor(sqrt(xp / 100)) + 1`, XP = value extracted. Cosmetic for now; could gate
  harder maps later (Q6).
- **Trader:** sells any stash item for its `value`. **Shop:** battery 40, bandage 30,
  medkit 120 (always above sell value, so no buy/sell loop).
- **Factions** (section 8a): genre vendors in the hub. They buy their genre's items for the
  trader's price **plus faction points (FP)**, sell normal items and **weapons** (at
  least 2x the weapon's sell value; rarer weapons need a higher faction tier and some cost
  FP), and hand out daily/weekly quests.

### Checkpoints (shutdowns and crashes)

- The map server **checkpoints** each living raider: what they carry is copied into
  `profile.raid.items` (with `checkpointAt`) and saved every `RaidCheckpointSeconds` (30),
  and within `RaidDropCheckpointDelay` (5 s) after they drop something.
- **Server shutdown** (`BindToClose`: update, owner shutdown): every living raider's current
  items go back to the stash at once (`lastRaid.result = "server_closed"`).
- **Crash** (no BindToClose): the saved record still has the raid. The next server that
  loads the profile (the hub, or another map) returns the last checkpoint to the stash
  (`Stash.recover`, result `recovered`). A failed teleport after deploy is the same case:
  the checkpoint is the loadout, so the loadout comes back.
- **Death, timeout (MIA) and leaving mid-raid still lose everything** (leaving is not a free
  escape); they clear the raid before saving, so there is nothing to recover.
- **Planned softening (owner, Dec 16, D63; D78):** the Safe Pocket and free Camp Kit apply to **everyone, always**; only loadout protection ends at level 5. a **1-slot Safe Pocket** keeps
  one item through death; **every raid comes with a free Camp Kit**; **loadout protection lasts
  until level 5**. Full loss otherwise stays. **Safe Pocket (D88):** any item except legendaries and
  quest items; swappable mid-raid; kept on death and MIA, and on leaving mid-raid (D127). **Camp Kit (D89):** a crowbar, 2 bandages,
  a battery and a Zip Soda; worth 0, cannot be sold or salvaged; storable in the
  stash, never the vault (D107). **Loadout protection (D90):** ends on
  reaching level 5; loot found in the raid is still lost while protected.
- **No dupes:** the stash and the raid live in **one record**, and every change (extract,
  lose, recover) clears the raid in the same write, so a raid can be credited once only.
  A crash after an extraction but before its save leaves the pre-extraction checkpoint,
  which is credited once (no XP). Saves are refused once a server no longer owns the
  session lock (`ProfileStore.writeRecord`), so a stale server cannot write an old raid
  back after another server recovered it. Drops trigger a quick checkpoint so items handed
  to a squadmate are not also returned to the dropper after a crash (remaining window: up to
  5 s; judgment call, see HANDOFF).

### LitRPG feel, game-wide (D81, owner Dec 16)

The **whole game** has a LitRPG feel, not only fantasy, to raise the reward and dopamine feel for players. It is presentation and feedback; it does not change XP rates, stat caps or faction pacing.

- A **visible level-up moment** for every class and genre: a clear banner or flourish when the player levels up, showing the new level and the stat gains.
- **Visible stats and numbers feedback** in the LitRPG style: level-up stat gains, **damage popups** and **XP popups** where they fit (never so many that a phone screen gets crowded), and **boss tier and level labels** (for example "Elite", "Boss", "Region boss" with the level).
- **Rarity names stay plain (D95, superseding D93):** Common, Uncommon, Rare, Epic and Legendary, the same in every genre. Genre flavour can stay in item names only.
- **Level-up and popups (D96):** in a raid, a short top-centre banner of about 1.2 s; in the hub, a full stat card with the stat gains, the free point and any newly opened slot. Small damage and XP popups, capped for phones. A Popups setting: Full, Reduced or Off.
- The 13+ rules apply (no gore, no alcohol; slapstick only in cartoon, mythic fantasy). **Faction progression stays slow.**

## 7. Loot: rarity and value tiers

| Item | id | Rarity | Value | Weight | Stack | Use |
|---|---|---|---|---|---|---|
| Scrap Metal | `scrap_metal` | common | 8 | 2 | 10 |  |
| Cloth | `cloth` | common | 5 | 1 | 10 |  |
| Canned Food | `canned_food` | common | 12 | 1 | 5 |  |
| Battery | `battery` | common | 15 | 1 | 5 | flashlight +180 s |
| Bandage | `bandage` | common | 10 | 1 | 5 | heal 25 |
| Electronics | `electronics` | uncommon | 30 | 2 | 5 |  |
| Old Coin | `old_coin` | uncommon | 25 | 0.2 | 20 |  |
| Medkit | `medkit` | uncommon | 45 | 2 | 2 | heal 75 |
| Gold Watch | `gold_watch` | rare | 120 | 0.5 | 3 |  |
| Data Drive | `data_drive` | rare | 150 | 0.5 | 3 |  |
| Gemstone | `gemstone` | epic | 400 | 0.5 | 3 |  |
| Strange Idol | `strange_idol` | legendary | 1200 | 3 | 1 |  |
| Duct Tape | `duct_tape` | common | 9 | 0.5 | 5 |  |
| Gold Bar | `gold_bar` | epic | 500 | 2 | 2 |  |
| Cassette Tape | `cassette_tape` | common | 14 | 0.3 | 5 |  |
| Carnival Token | `carnival_token` | common | 6 | 0.1 | 20 |  |
| Porcelain Doll | `porcelain_doll` | uncommon | 40 | 1.5 | 2 |  |
| Old Polaroid | `polaroid_photo` | uncommon | 28 | 0.1 | 10 |  |
| Antique Locket | `antique_locket` | rare | 140 | 0.2 | 3 |  |
| Antique Music Box | `music_box` | rare | 150 | 1.5 | 1 |  |
| Cracked Mask | `cracked_mask` | epic | 480 | 1 | 1 |  |
| Cursed Film Reel | `cursed_film_reel` | legendary | 1300 | 2 | 1 |  |
| Carnival Ticket Stub | `carnival_ticket_stub` | common | 7 | 0.1 | 10 |  |
| Faded Playbill | `faded_playbill` | common | 9 | 0.2 | 5 |  |
| Porcelain Fragment | `porcelain_fragment` | common | 12 | 0.4 | 5 |  |
| Unmarked VHS Tape | `unmarked_vhs_tape` | uncommon | 34 | 0.5 | 3 |  |
| Cursed Charm | `cursed_charm` | rare | 125 | 0.3 | 2 |  |
| Mourning Mirror | `mourning_mirror` | epic | 400 | 2 | 1 |  |
| Midnight Grandfather Clock | `midnight_grandfather_clock` | legendary | 1200 | 4 | 1 |  |
| Weathered Horseshoe | `weathered_horseshoe` | common | 12 | 0.8 | 5 |  |
| Saloon Token | `saloon_token` | common | 7 | 0.1 | 20 |  |
| Prospector's Pan | `prospector_pan` | common | 15 | 1 | 4 |  |
| Trail Badge | `trail_badge` | uncommon | 38 | 0.3 | 5 |  |
| Mine Lantern | `mine_lantern` | uncommon | 42 | 1.3 | 2 |  |
| Engraved Spurs | `engraved_spurs` | rare | 135 | 0.9 | 2 |  |
| Railroad Pocket Watch | `railroad_pocket_watch` | rare | 160 | 0.5 | 2 |  |
| Sealed Assay Ledger | `sealed_assay_ledger` | epic | 440 | 1 | 1 |  |
| Fuel Can | `fuel_can` | common | 10 | 2 | 5 |  |
| Spare Tyre | `spare_tyre` | common | 14 | 3 | 3 |  |
| Tin Can | `tin_can` | common | 6 | 0.4 | 10 |  |
| Shortwave Radio | `shortwave_radio` | uncommon | 36 | 1.5 | 2 |  |
| Scrap Toolkit | `scrap_toolkit` | rare | 130 | 2 | 2 |  |
| Crowbar | `crowbar` | common | 35 | 3 | 1 | equip (weapon) |
| Bat with Nails | `nail_bat` | uncommon | 60 | 3 | 1 | equip (weapon) |
| Machete | `machete` | uncommon | 75 | 2 | 1 | equip (weapon) |
| Fire Axe | `fire_axe` | rare | 140 | 5 | 1 | equip (weapon) |
| Ritual Dagger | `ritual_dagger` | epic | 420 | 1 | 1 | equip (weapon) |

**Value bands** (a test enforces them; weapons are exempt, they carry a utility premium):
common 5-15, uncommon 25-45, rare 120-160, epic 400-500, legendary 1200-1500. The shop always
sells above the trader's price (battery 40 vs 15, bandage 30 vs 10, medkit 120 vs 45).
Item ids are never removed or renamed once a profile could hold them (unknown ids are dropped
when a profile loads).

- Rarity colors: common grey, uncommon green, rare blue, epic purple, legendary orange.
- Shared loot tables: `common_room` (25% empty, junk and supplies), `storage` (2 rolls,
  materials and medkits), `valuables` (Credits to idols), `rare_cache` (always rare+),
  `weapons` (melee weapons), `horror_room` (tapes, photos, dolls, small horror valuables),
  `horror_cache` (lockets, charms, music boxes, masks, mirrors, clocks, film reels).
  Rust Lands opt-in tables (OT-157): `postapoc_room` (tins, fuel cans, scrap, tyres, a few radios
  and toolkits) and `postapoc_cache` (radios, toolkits, data drives); no map rolls them yet.
  Maps choose tables per loot spot and may add their own tables (`lootTableOverrides`) using
  existing items only. Item values are global so maps cannot inflate the economy.
- General items are theme-neutral so any map can use them; horror items (category
  `horror`) are for horror maps. Theme-specific items are a framework request (lead agent
  adds them to `ItemDb`). Outside pack OT-006 (10 horror items by `out/OT-006-horror-loot`)
  was ported here with 3 duplicates merged into existing items (cracked mask, locket,
  music box).

## 8. Trader and crafting

- v1: trader (sell) and shop (buy) at hub stalls, opened by proximity prompts.
- Later (proposal, Q7): simple crafting at a workbench, e.g. `2 cloth -> bandage`,
  `scrap_metal + electronics -> battery`, so commons have a use beyond selling.

## 8a. Factions (hub NPC vendors by genre)

Full contract: [`factions.md`](factions.md) (FACTION CONTRACT). One data file per faction in
`shared/src/shared/Factions/<id>.luau`, validated by `FactionSchema`, rules in `Faction`.

- **Seven genres, one per logo letter:** Horror, Fantasy, Sci-Fi, Cartoon, Post-Apocalyptic,
  Western, Cyberpunk. Each faction has a booth with an NPC vendor in the hub, built in code
  from the data (`HubWorld`); stub factions show "SOON".
- **Implemented:** **Horror, The Lantern Wake** (vendor Old Vesper), tied to Slasher Town:
  buys 15 horror items, sells bandages, batteries, medkits (tier 2) and all five horror
  weapons (crowbar tier 1, bat and machete tiers 2-3, fire axe tier 3 + 40 FP, ritual dagger
  tier 5 + 200 FP), 10 quests (6 daily, 4 weekly). The six others are data shells
  (outsource listings on the internal board).
- **FP and tiers:** FP comes from quest rewards and from selling genre items to the
  faction (`cpPerCoin`, 0.2 for Horror). Lifetime FP (`cpTotal`) sets the tier (5 tiers,
  thresholds in the data); spending FP on offers never lowers a tier.
- **Quests:** kinds `extract_items` (extract with N of some items), `deliver_items` (hand
  in N items from the stash), `survive_raids` (extract N times from a map of the genre, or
  listed maps), `drive_off` (drive off N killers, counted when you extract). The day's and
  week's quests are a deterministic pick (same for everyone) of `rotation.daily` /
  `rotation.weekly` quests; a finished quest stays claimable for one more day/week.
  Raid progress is written by the map server in the same save as the extraction; claims
  happen at the booth (server-validated).
- **Remotes:** `FactionBuy`, `FactionSell`, `FactionClaim`, each validated on the server
  (faction, offer and quest from the data; tier, Credits, FP and stash from the profile).

## 9. Killers, weapons and hazards

> **Now bosses (D67 to D76, Dec 16, 2026).** The "killers" in this section are now **bosses** that can be killed, in tiers: elite, boss, quest boss and region boss (one per region). Knockdowns and revivals scale with tier, and only elites respawn after the final death (lead default). Design: [`bosses.md`](bosses.md). The text below describes the live D31 loop until the code follow-ups land.

### Killers (Dead by Daylight-style AI)

Killers are **data-driven archetypes**: one data file each in `shared/src/shared/Killers/`,
plus optional ability modules in `shared/src/server/KillerAbilities/`. The full contract
is [`killers.md`](killers.md). Every archetype defines:

- **movement:** walk / investigate / stalk / run / wind-up / recover speeds and a mode
  (`walk`, `crawl`, `blink`). Killers run **slower than a sprinting survivor** (20) and
  catch up with abilities, wind-ups and your stamina running out. An ability burst may be
  faster than a sprint only with `movement.burstTurnRate` (30-180 degrees/s): the burst
  turns slowly, so survivors can juke it.
- **senses:** sight in the dark vs. at a lit flashlight, a vision cone, a close-range
  "always senses you" radius, and a hearing multiplier on noise.
- **attacks:** telegraphed (wind-up, then a lunge or swipe, then a recovery window).
- **abilities:** extra powers through a small `ctx` API (bursts, traps, a laugh that
  reveals survivors, freezing while watched, blinking, stealth).
- **behavior:** states wander -> investigate -> stalk -> chase -> windup -> attack ->
  recover, plus stunned, knockout, death/respawn and return; stalk rules (distance band, freeze when
  watched, what breaks the stalk), how fast it gives up.
- **territory:** a wander radius around its `EX_KillerSpawn` and a leash; it returns home
  when dragged too far.
- **toughness:** see Weapons below. Under D31, a killer is knocked out three times and finished on the fourth deplete, then respawns at base power after 5 minutes (`docs/killer-knockout.md`). They are never gone for good. *(Superseded by D67 and D70: bosses can be killed; bosses, quest bosses and region bosses stay dead for the rest of the raid.)*

Implemented: **The Masked Slasher** (`masked_slasher`): stalks first (keeps 18-34 studs
away, freezes and stares while you look at it, then charges), chases with short speed
**bursts** (25 for 1.4 s every 7 s at 10-35 studs; it turns at most 90 degrees per second
while bursting, so a sharp turn or a corner shakes it off), and attacks with a **lunge** (0.45 s
wind-up, 40 damage, 1.2 s recovery: the survivor's window to escape). Silent footsteps
while stalking. Not implemented yet (outsource tasks OT-001..004, 007, 008): the clown (laugh
reveals players), the killer doll (freezes when watched), the Butcher, the Phantom Bride, the
Trapper and the Shade; see `killers.md` §5.

### Weapons (findable melee)

Survivors find horror-themed melee weapons in loot (`weapons` table; also diner kitchen,
carnival prizes). Use = equip (held in the right hand), the **Hit** button swings it.
Weapons **stun killers, knock them out, and can finish them** (D31; they still respawn). The full loop is [`killer-knockout.md`](killer-knockout.md):

| Weapon | Rarity | Damage | Stun | Swing (s) | Range | Durability |
|---|---|---|---|---|---|---|
| Crowbar | common | 18 (22 after D33) | 30 | 0.8 | 6 | 14 hits |
| Bat with Nails | uncommon | 24 | 40 | 1.0 | 6.5 | 10 |
| Machete | uncommon | 30 | 26 | 0.7 | 6 | 12 |
| Fire Axe | rare | 40 (48 after D33) | 60 | 1.4 (1.15 after D33) | 7 | 8 |
| Ritual Dagger (rare find) | epic | 22 | 100 (stuns in one hit) | 0.9 | 5 | 4 |

- A hit fills the killer's stun meter; a full meter (100 for the Slasher) **stuns** it for
  2.5 s, then it is immune to stuns for 8 s (no stun-locking). The meter decays over time.
- Health (900 for the Slasher, regenerating 12/s) at 0 is a **knockout** (20 s downed and
  harmless), then the killer gets up with +15% speed and damage and +25% max HP. The
  **fourth** deplete is a final death: high-rarity loot, and a 5-minute respawn at base
  power. Only that finish counts as a **drive-off** for quests. A lone survivor still
  needs 15+ fire-axe hits to empty one bar, so fighting is a last resort or a team play;
  running is the default.
- Each landed hit costs 1 durability; a weapon at 0 breaks and is used up. Swinging makes
  noise (30 studs). Under D33, each weapon is an **instance** (rarity, level 1-50, prefixes)
  and remaining durability is saved on it; see [`weapon-scaling.md`](weapon-scaling.md).
  A rare L1 Fire Axe is about 19 hits to empty a Slasher bar (it was 39 at the old 40 dmg / 1.4 s stats).

### Stamina and hazards

- **Stamina:** 6 s of sprint, refills at 0.75/s after 1 s of rest; an empty bar must
  refill to 1.5 s before you can sprint again. Abilities and traps can slow survivors.
- **Hazards:** box zones that damage per second (bog, fire, gas, live wire), `EX_Hazard`.
- **Doors:** `EX_Door` parts open/close with a prompt (creak + noise); killers push
  closed doors open.

## 10. Atmosphere

- Lighting presets per map: `night_fog`, `overcast`, `dusk`, `daylight` (the hub uses `hub_void`). Each has a visual layer in `VisualPresets` (Atmosphere, grade, bloom); see `studio/docs/visual-direction.md`.
- **Flashlight:** visible handheld flashlight (or a head-strap headlamp when the hands are
  visibly full) with a real forward spotlight and cone beam from the lamp, not a floating
  light disc (D176, rev 43; was "spotlight on the head"); battery 180 s of on-time, batteries
  recharge it fully, with a low-battery flicker / warning cue. Light helps you see but makes you visible to killers from much further.
- Darkness is a resource, not a blindfold: every map must stay playable on a phone screen
  with the flashlight off near light sources (lamps, fires, moonlight).
- **Sound:** every sound is named in `shared/src/shared/Sounds.luau` (maps and killers
  refer to names, never raw ids). All current ids are free Creator Store sounds from the
  **Pro Sound Effects** library that Roblox licensed for use in any experience (uploader:
  verified `ProSoundEffects` account), each verified through public Roblox endpoints
  (asset type Audio, public, creator, description). Maps pick ambience beds with
  `ambience = { "town_ambience", "wind" }`. The chase stinger, extract beeps and UI sounds
  play only for the player concerned. `studio/tools/verify_audio.py` re-checks every id.
  **Never invent an id**: an unverified sound stays `nil` with a TODO (silent).

## 11. Controls and UI (phone first)

- Move/camera: Roblox default touch controls. Raid touch buttons (ContextActionService):
  Hit, Run (hold), Light, Use (holds the nearest prompt), Drop (the selected item), Bag.
  Keyboard: `E` / `LeftShift` / `F` / prompt key (`E`) / `G` / `B`; skills `Q` / `R` / `Z` / `X` (planned, D62, `docs/controls.md` 2.4);
  controller: see below. Touch skills: one Skills button, tap for slot 1, hold to fan out
  slots 2 to 4; touch Use shows only while a prompt is near (planned, D62, `docs/controls.md` 2.5).
- Touch buttons are placed by `InputMode.layout` (pure, tested on 6 screen sizes x 4 sizes x
  both hands): a staircase left of and above Roblox's jump button, never over the jump
  button or the move-stick start zone (left 40 %, bottom two thirds); left-handed mode puts
  a 2-column grid at the left edge and keeps an 80 px strip of the stick zone free (Roblox
  keeps its stick on the left). Buttons shrink to fit, never below 44 px.
- Buttons show only while the player is on touch (`UserInputService.PreferredInput`, then
  `LastInputType` changes; mouse movement after a tap does not count as leaving touch).
- Both HUDs build inside a `Root` frame that carries the `UIScale` (made 1/scale larger, so
  scale positions still reach the screen edges; a UIScale placed straight in a ScreenGui would
  shrink everything toward the corner: that was a t15u bug, fixed in t16u) and a `Safe` frame
  (TV-safe margin on consoles). Both HUDs use `ScreenInsets = CoreUISafeInsets` below the top bar and a `UIScale` from the
  screen size (designed at ~1000x560, 0.8x on phones) times the player's HUD size.
- Pick up: proximity prompts (tap). Backpack: tap an item for a popup (Equip/Use, Drop 1,
  Drop all); on touch the backpack is hidden until Bag is tapped. Hub prompts are
  clickable, instant and 12 studs; tapping a booth prompt again closes its panel.
- Glanceable: big extract countdown number, stamina bar (TIRED when low), battery % (red
  when low), a red chase banner with a pulsing red screen edge.
- Haptics (optional, Settings): a short rumble when hurt and when a chase starts, only
  where `HapticService` reports support.
- Settings (gear, top right, hub and raid): button size, HUD size, left-handed, vibration,
  controller button hints, restart tutorial (hub). Saved in the profile (`SaveSettings`,
  one table argument, sanitized server-side).

### Console and gamepad (t16u)

Map in `shared/Controls.luau` (one table drives the bindings, the hints and the tests):

| Button | Raid | Hub |
|---|---|---|
| RT (`ButtonR2`) | Hit | |
| LT (`ButtonL2`), hold | Run (planned, D58: LT alone; L3 is no longer a Run alternative) | |
| L3 (`ButtonL3`), planned (D58) | Light (moves from LB; today still on LB in code) | |
| LB (`ButtonL1`), planned (D45) | Hold for the skill menu (A / X / B / Y = skill slots 1 to 4) | |
| X (`ButtonX`) | Use / pick up (every ProximityPrompt sets `GamepadKeyCode = ButtonX`; native prompt UI) | Use (talk, open stash, join squad) |
| RS click (`ButtonR3`) | Drop (the highlighted/last item, else opens the bag; OT-151 moved it off D-pad Down) | |
| Y (`ButtonY`) | Bag (opens with the selection in it) | Menu (the tab column) |
| (no pad key) | Settings opens from the bag's gear | Settings is the last tab of the Y menu |
| D-pad Left (hold) | expand the quest tracker; LB / RB page it | |
| Hold LB (planned, D45) | A / X / B / Y cast skill slots 1 to 4 ([`controls.md`](controls.md)) | |
| A / B | select (and jump) / back: close the top panel | same; B with no panel: skip tutorial (confirm) or leave squad |
| LB / RB | | switch hub tab while a panel is open |
| Start, Select | **never bound** (Roblox menu) | |

- **Navigation:** every panel is reachable with the D-pad / stick, A and B (`client/Nav.luau`
  over the pure `shared/Focus.luau` stack): opening a panel selects its first button
  (`GuiService.SelectedObject`), modal popups trap the selection (`SelectionGroup` with
  `SelectionBehavior = Stop`), buttons have a green `SelectionImageObject` outline, B closes
  the top panel, and the selection goes back to what it was before (or the same row if the
  list was rebuilt). Lists keep the cursor on the same row when they refresh. Covers the
  backpack and item popup, the stash/trader/shop/faction panels, settings, the tutorial card
  (A = Next, B = Skip then Yes/No) and the first-raid tips.
- While a controller user is inside a panel the gameplay buttons step aside (Pass), so D-pad
  and triggers navigate the menu instead of swinging or toggling the flashlight.
- **Hints** (`client/Hints.luau`, setting "Button hints", on by default): a column at the
  bottom right with the button glyphs for the current screen (Roblox's own icon from
  `UserInputService:GetImageForKeyCode` when it has one, else a text chip: Xbox names A/B/X/Y/
  LB/RT/LS, PlayStation names Cross/Circle/Square/Triangle/L1/R2/L3). The tutorial adds one
  input-specific line under its (input-neutral) copy: `shared/TutorialHints.luau`.
- **10-foot UI** (`GuiService:IsTenFootInterface()`): 5 % TV-safe margin on every side, HUD
  scale 1.25-1.5x by resolution (1.9x cap with the player's setting), text-size floor 18,
  no chat window.
- **Haptics:** controller rumble (both motors) on a chase start, when hurt, and a light tick
  on a swing; same Vibration setting as phones; nothing where `HapticService` says
  unsupported.
- Raid HUD: timer, backpack slots/weight/value, battery and stamina bars, equipped weapon
  and hits left, "X is chasing you!" warning, extract progress, toasts, a
  result screen (extracted / died / MIA, value). Hub HUD: Credits, level, squad + Leave,
  Stash / Trader / Shop panels with tabs.
- UI stays inside the safe area; 44 px touch targets; hub tabs are a column at the top left
  (away from the stick); works in portrait and landscape.

## 12. MAP CONTRACT

The full contract (files, every field, every marker, limits, review checks) is
[`places/maps/README.md`](../places/maps/README.md). In brief:

1. **One map = one Roblox place** = one folder `places/maps/<map_id>/` with its own
   `default.project.json` (shared framework mapped from `../../../shared`), unchanged
   `Main.server.luau` / `Main.client.luau`, and `src/map/Manifest.luau` + `src/map/Build.luau`.
2. **Manifest** (data, validated by `ManifestSchema`): `id` (= folder), `name`, `theme`
   (horror | survival | mystery | adventure | scifi | fantasy | other), `description`, `author`,
   `version`, `size {x,z}` 64-2048, `playerCap` 1-8, `raidSeconds` 120-3600, `extractSeconds`
   3-60, `lighting` preset, `ambience` (list of `Sounds` names, optional), `defaultLootTable`,
   `lootTableOverrides` (existing items only), `killers` (list of `{archetype, count}`,
   may be empty; at most 4 per archetype and 6 in total).
3. **Build:** `return function(root: Folder, manifest)` creating parts under `root` with only
   Instance/Vector3/CFrame/Color3/Enum/math/table/string, deterministic, anchored, < ~5000 parts,
   inside the size, nothing below y = -50.
4. **Markers** (CollectionService tags on BaseParts): `EX_RaidSpawn` >= 1, `EX_LootSpawn` >= 4
   (`LootTable` attribute), `EX_Extract` >= 1 (`ExtractName`, optional `ExtractSeconds`),
   `EX_KillerSpawn` when killers exist (`Killer` = archetype id, optional `TerritoryRadius`),
   optional `EX_PatrolPoint` (killer wander points inside a territory), `EX_Hazard`
   (`Damage`, `HazardName`), `EX_Door` (hinged doors, optional `HingeSide`).
5. **Process:** branch `map/<map_id>`, only that folder changes, one map per PR, no invented
   asset ids, framework needs are requests. The lead agent reviews
   (the internal process docs), registers the map in `MapList`/`PlaceIds`,
   the owner creates its place, CI publishes it.

Maps:
- **Slasher Town** (`slasher_town`, horror, 400x400, 4 players, 12 min, night fog): streets,
  8 houses, the Starlite Diner, a toy shop, hardware store, sheriff's office, a closed
  carnival with the Funhouse, the cornfield edge; 36 loot spots, 3 extracts, 11 doors, the
  Masked Slasher. See [`places/maps/slasher_town/README.md`](../places/maps/slasher_town/README.md).
- **Forest Cabin** (`forest_cabin`, horror, 320x320, 4 players, 10 min, night fog, the
  Masked Slasher, a cabin with a cellar cache, a shed, a campsite, a bog, two extracts):
  the small reference example for map agents.

## 13. Systems and data

| Module (`shared/src/`) | State |
|---|---|
| `shared/Config`, `ItemDb`, `LootTables`, `Weighted`, `Inventory`, `Stash`, `Shop`, `ManifestSchema`, `Markers`, `LightingPresets`, `MapList`, `PlaceIds`, `Net`, `Sounds`, `Weapons` | pure, unit-tested in Lune |
| `shared/Combat`, `KillerSchema`, `KillerBrain`, `Killers/*` | pure killer rules, state machine and archetype data, unit-tested in Lune |
| `server/ProfileStore` | DataStore profile with session lock, autosave, BindToClose, Studio memory fallback |
| `server/RaidManager` | raid phases (waiting -> deploying -> raid -> ended), spawning, results, saving, return teleport |
| `server/MapLoader` | runs Build, checks marker counts, hides point markers, labels extracts |
| `server/LootSpawner` | weighted rolls per LootSpawn, pickup prompts |
| `server/Extraction` | zone countdowns, reset on leaving, noise |
| `server/KillerAI` | killer runtime: model, senses, pathfinding, attacks, chase music, abilities via `ctx` |
| `server/KillerAbilities/*` | one module per ability (`burst` so far) |
| `server/Melee`, `Movement`, `Doors`, `SoundFx` | weapons (equip/swing/durability), sprint + stamina + slows, doors, named sounds |
| `server/Flashlight`, `Hazards`, `Noise`, `Atmosphere`, `Zones`, `Teleport`, `Remotes` | supporting systems |
| `server/HubServer` | profile view, sell, buy, loadout, squads, deploy board, faction shop/sell/quests, raid recovery |
| `shared/Faction`, `FactionSchema`, `Factions/*`, `AntiCheatRules` | pure faction rules, schema and data; anti-cheat maths (Lune-tested) |
| `shared/FactionRegistry` | loads and validates `Factions/*` at runtime |
| `server/AntiCheat` | speed and noclip checks with teleport-back, flag counters, interaction cooldowns |
| `client/RaidHud`, `HubHud`, `FactionPanel`, `Ui` | HUDs and panels (FactionPanel: faction shop, sell, quest board) |
| `shared/Tutorial`, `Settings`, `InputMode` | pure onboarding steps + starter kit, settings defaults, input mode and touch layout (Lune-tested) |
| `server/Onboarding` | tutorial state + targets, TutorialAction, SaveSettings, deploy-board distance step |
| `shared/Controls`, `Focus`, `TutorialHints` | pure controller map + glyph names + hint lists, focus stack for panels, per-input tutorial lines (Lune-tested) |
| `client/Nav`, `Hints` | gamepad navigation (selection, B = back, restore) and the controller hint column |
| `client/Device`, `MobileControls`, `SettingsPanel`, `Guide` | input mode, settings, HUD scale + safe insets, haptics; touch button placement; settings panel; tutorial card, beam and raid tips |
| hub `HubWorld`, `FactionBooths`, `HubSocial` | hub built in code: stalls and deploy boards, faction booths with NPCs, social area |

**Remotes** (folder `EX_Remotes`). Server -> client: `RaidState`, `Inventory`,
`ExtractProgress`, `Message`, `RaidResult`, `HubState`, `SquadState`, `OpenPanel`,
`KillerChase`, `TutorialState`, `Settings`. Client -> server (each rate-limited and type/range-checked on the server):
`ToggleFlashlight(bool)`, `Sprint(bool)`, `UseItem(itemId)`, `Swing()`, `DropItem(itemId, count)`,
`Sell(itemId, count)`, `Buy(offerId, count)`, `SetLoadout(itemId, count)`, `LeaveSquad()`,
`FactionBuy(factionId, offerId, count)`, `FactionSell(factionId, itemId, count)`,
`FactionClaim(factionId, questKey)`, `TutorialAction(event)`,
`SaveSettings(settings)` (one table, so the 4-argument cap holds). Requests with more than 4 arguments are dropped.
Pickups use server-side ProximityPrompts (range checked again on the server).

**Security rules:** the server owns every inventory and the stash; the client only asks.
Walk speed and stamina are owned by the server (sprint is a request); swings are checked
on the server (equipped item still carried, swing time, range, facing and line of sight).

**Anti-cheat v1** (`server/AntiCheat`, owner answer Q9: basic checks, no bans). Cheap,
generous checks with few false positives; every detection adds to `profile.flags[kind]`
(saved), a Player attribute `EX_Flags`, and a rate-limited server warning:
- **speed:** horizontal speed over 1 s above the server-set WalkSpeed x 1.35 + 6 studs/s
  (the highest WalkSpeed of the last second counts, so sprint toggles are fine; falling
  is ignored). Two bad windows in a row: teleport back to the last good position.
- **noclip:** the root moved through a tall (9+ studs, higher than a jump), anchored,
  collidable wall between two samples (0.25 s apart): teleport back. Open doors, fences,
  counters and floors never count.
- **remote flood:** more than 30 dropped (too fast) calls per second flags once per burst.
- **pickups:** 0.2 s cooldown; triggering one from far away is ignored and flagged.
- **interactions:** cooldowns on doors (0.4 s), deploy boards and faction booths (0.5 s).
- Right after a spawn or a server move (`AntiCheat.allowTeleport`) checks pause for 3 s.

## 14. Monetization guardrails

- **D181 and [Bible 14](../../../docs/bible/14-premium-purchases.md) govern premium purchases**
  (replacing the earlier "none in v1, later only cosmetics"). Cosmetics first, premium kits
  later, XP and resource boosters only, no FP boosters. Every product stays disabled until
  **the owner approves it**. No selling loot, Credits, FP, backpack levels, stash space,
  revives or anything else that changes raid outcomes outside Bible 14. No loot boxes / paid random rewards. Follow Roblox monetization and
  age guidelines.

## 15. Safety and content

- Roblox text chat with default filtering; no custom chat or UGC text.
- Fear content is mild: no gore, jump scares used sparingly, a calm hub to return to.
- Maps must pass the content items in the map review checklist.

## 16. Tests

- `tests/run.luau` (Lune, in CI): inventory rules, loot rolls, stash and raid lifecycle,
  profile sanitizing, shop data, sounds, weapons vs. items and loot, weapon damage / stun /
  immunity / drive-off / durability, every killer archetype against `KillerSchema`, the
  killer brain's state transitions, the burst ability, balance rules (weapons vs killers, schema rejections), item aliases, item value bands, burst turning (schema rule, turn maths, a juke simulation), checkpoints and recovery (idempotent, no double credit, v1 -> v2 migration), anti-cheat maths, every faction against `FactionSchema`, faction tiers, shop, sell, quest rotation, progress and claims, the tutorial step machine (order, server-only events, skip/resume/restart), starter kit once, v2 -> v3 migration, settings clamps, input-mode switching, touch layout on 6 screens, the controller map (no clashes, no reserved Start/Select, owner's buttons), glyph names, the focus stack, console startup/scale/safe margin, tutorial hint lines, and a source scan that every ProximityPrompt sets `GamepadKeyCode` and nothing binds Start/Select, every map manifest,
  `MapList`/`PlaceIds` registration, and every map's Build (markers, bounds, loot table
  names, killer spawns; Slasher Town landmarks).
- `studio/tools/typecheck.sh` (luau-lsp with Roblox definitions) on every place.
- **Not testable offline** (needs a Dev publish and a phone playtest): DataStore lock handoff
  timing, teleports and reserved servers, PathfindingService and killer movement, physics,
  humanoid behavior, killer feel (speeds, lunge reach, stalk distances), HUD layout on real screens,
  and everything controller-side on a real console (selection, glyph images, rumble, TV-safe margin). See `studio/docs/testing.md`.

## 17. Milestones

- [x] M0 framework + hub + Forest Cabin built and passing offline checks (not played yet)
- [ ] M1 owner creates the Dev experience (hub = start place) + map places; CI active; Dev publish
- [ ] M2 first phone playtest of the full loop; fix what breaks
- [ ] M3 two more maps from map agents (one non-horror); balance loot and timers
- [x] M1a Slasher Town, killer framework + the Masked Slasher, melee weapons, verified audio (offline checks pass; not played yet)
- [x] M1b factions framework + Horror faction, raid checkpoints, anti-cheat v1, burst turning (offline checks pass; not played yet)
- [x] M1c mobile controls + HUD scaling, settings, hub tutorial + starter kit, first-raid tips (offline checks pass; not on a device yet)
- [x] M1d console / gamepad controls: controller map, panel navigation, glyph hints, 10-foot UI, rumble (offline checks pass; not on a console yet)
- [ ] M4 more killers and factions (outsource), polish, crafting decision
- [ ] M5 Prod experience and first public release (owner approval)

## 18. Owner questions and answers

Answered (2026-12-04, recorded in [`DECISIONS.md`](DECISIONS.md)):

1. **Name:** **Extract** (`extract`). Logo: the word EXTRACT on a cracked mirror, each
   letter styled after a different map genre (fantasy, sci-fi, cartoon, horror, ...). (D8, D9)
3. **Age rating:** **13+**. (D10)
4. **Audio:** the owner asked whether the lead agent can source it: yes. Ids come only from
   free Roblox-licensed Creator Store audio (Pro Sound Effects library), each verified via
   public endpoints and listed with its source in `Sounds.luau`. (D13)
10. **Map themes:** first map **Slasher Town**: crazy killers in masks, clowns, killer dolls
    and similar as the enemies, each with its own movement, attacks, abilities, behavior
    and wander range (like Dead by Daylight AI killers), findable horror-themed weapons and
    loot plus basic and rare universal loot. (D11, D12)
9. **Anti-cheat:** a few basic server-side checks, flags only, no bans in v1. (D19)
12. **Factions** (t10u): genre NPC factions in the hub with genre shops (normal items plus
    FP- and tier-gated ones), faction quests, and buyable weapons. (D20)
13. **Bursts:** the Masked Slasher keeps burst speed 25 but turns slowly while bursting. (D17)
14. **Checkpoints:** shutdowns and crashes return carried loot. (D18)

Confirmed by the owner (D143, Dec 16): level gates come from region tiers (6; *replaced by D167:* access comes from personal questline unlocks and levels are recommendations); friend parties come after launch (5); raids stay 10 to 12 minutes (8). Crafting (7) and weapon durability (11) were already settled.

Still open:

2. **Places:** OK to make one Dev experience now, with the hub as start place, and a short
   desktop session to add ~6 spare map places at once? (Phones cannot add blank places.)
5. **Squads:** deploy boards only for v1, or also friend invites / party teleport from the start? *Confirmed (D143):* friend parties after launch.
6. **Progression:** should player level gate harder maps, or stay cosmetic? *Confirmed (D143):* level gates come from region tiers. *Replaced (D167):* personal questline unlocks gate regions; level bands are recommendations.
7. **Crafting:** add the simple workbench (section 8) in v1.x, or keep trader-only?
8. **Raid length:** 10-12 minutes on the current maps; shorter (5-8) for phone sessions? *Confirmed (D143):* 10 to 12 minutes.
11. **Weapon durability:** keep durability resetting between raids (simple), or save it?

## 19. Decisions

See [`DECISIONS.md`](DECISIONS.md) for binding decisions (multi-place architecture, value
never from teleport data, framework owned by the lead agent, cosmetics-only monetization).

## 20. Refinement suggestions (reviewing agents add here)

Format: `R<n> (<agent>, <date>): suggestion`. Do not edit other sections.

The persistent Convergence quest and its profile-v4 `hub.evolution` state are defined in [`convergence.md`](convergence.md). Its chapters, ritual gating, tribute sink and one-time rewards are pure shared rules so hub presentation and server wiring can evolve independently.

### Lead agent's verdicts
