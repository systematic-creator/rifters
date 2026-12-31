# Rifters spec 06: Combat, raids and loss protection

**Status:** Approved by the owner on 2026-12-30 (D393, Game Bible rev 63)
**Provisional approval:** 2026-12-29 evening AKST, under the owner's overnight authority (D327). The lead's recommended answer is applied to each open question in [§19](#19-open-questions-with-the-answers-applied). The owner can overturn any of them in the morning. Build listings follow the split in §21.
**Date:** 2026-12-29 · **Checked against:** Game Bible rev 58, decisions D1 to D342 · **Updated:** 2026-12-30, owner decisions D380 to D381 (Game Bible rev 62); **Updated:** 2026-12-30, approved by the owner with D384 and D389 (Game Bible rev 63, D393)
**Scope:** Rift Escalation overtime and collapse, extraction at collapse, the loss rules and loss protection (Safe Pocket, free Camp Kit, beginner loadout protection), damage and ambush limits, class strikes against elites, Vanish, dodge, boss tiers and knockdowns, boss difficulty judged by playtests, forced boss lures and the hunted objective, the shared mob limit, the first new enemies (the Warden and the Rust Junction mobs), Rift Challenges beside rare events, personal container loot, region tier enemy scaling, the later free squad revive, and container search noise, Quick Search and lures (§22).

*Sources: D18, D30, D35, D63, D67, D69, D70, D72, D78, D85, D86, D88, D89, D90, D98, D107, D108, D127, D130, D142, D143, D166, D168, D169, D170, D171, D175, D186, D187, D188, D189, D190, D221, D232, D233, D234, D235, D242, D243, D244, D245, D246, D247, D259, D264, D300, D303, D309, D318, D319, D323, D324, D325, D326, D327, D330, D332, D335, D336; [spec 03](03-personal-realm-and-prestige.md) (approved); [spec 04](04-progression.md) (approved); [spec 05](05-loot-gear-and-economy.md) (provisional); [research 02](../research/02-core-loop-and-raid-pacing.md); [research 03](../research/03-combat-classes-and-stealth.md); [research 04](../research/04-mobs-bosses-and-threats.md); [research 15](../research/15-social-party-and-pvp.md); [research 24](../research/24-owner-decisions-consistency-check.md).*

## Reading guide

- **What changes for players:** overtime after the raid timer is a short 6-minute gamble, a player already extracting still gets out when the Rift collapses, the approved Safe Pocket, free Camp Kit and beginner loadout protection are built, fighting mobs and ambushing pay a little more, class strikes can hurt elites, bosses find players by exploration instead of forced lures, and Rust Junction gets its own region boss.
- **Numbers:** every amount below is a proposal unless marked **[fixed]**. Amounts marked **[sim]** must be checked by the economy or encounter simulation before release (D297).
- **Lead decision under owner authority** marks an answer the lead applied under D327. It stands until the owner changes it.
- Code paths are relative to `games/extract/`. `shared/` means `shared/src/shared/`.
- No asset IDs are introduced.

## 1. Goals and scope

**In scope:** the items in the scope line above.

**Out of scope:** mixed character XP, skill curves, the Combat gear gate, class resources and the Vanish slot placement (spec 04, approved; Vanish is built by its G8 listing), gear drops, personal container roll rules and region tier reward tables (spec 05, provisional), rare event content and quest bosses (spec 8), the extraction readout (spec 9), control bindings and layouts (spec 10), and paid items of any kind (spec 11). Rifters launches as **co-op PvE** [fixed, D187]; nothing here adds player-versus-player damage.

## 2. Raid clock, Rift Escalation and collapse

- The standard raid stays **10 to 12 minutes** per map (D143). When the standard timer ends, the raid does not end: the Rift **escalates** (D169).
- **Escalation overtime lasts 6 minutes with 3 tiers** [fixed, D188], adopted after testing. It replaces the 15 minutes and 5 tiers in code (`shared/RiftEscalation.luau`: `MaxTier = 5`, `CollapseSeconds = 900`).
- Tier timing (research 02): tier 1 when the standard timer ends, tier 2 after 2 minutes, tier 3 after 4 minutes, collapse after 6 minutes. Each tier still adds **2 enemy levels** to newly spawned enemies and shifts drops toward rarer items. Speed, telegraphs and the knockdown loop never change.
- The longest raid is about **18 minutes** on Lantern's Rest and **17 minutes** on Rust Lands, down from about 27 and 26.
- **Warnings:** at 2 minutes and 1 minute before the standard timer ends; a countdown to collapse stays on screen through overtime, with warnings at 60 s and 30 s before collapse.
- The deploy screen says: "Standard raid: 12 minutes. Optional Rift Escalation: up to 6 more minutes." (the map's own standard length is used).
- Escalation loot stays inside the economy caps **[sim]**. Rift Challenges keep their current timing and still stop appearing before the end of the standard timer.
- One raid timer per map: the Forest Cabin region's `raidSeconds` of 600 s follows the map's 720 s, and the 900 s fallback in `Config.luau` becomes 720 s (research 02, quick fix 36).

## 3. Extraction at collapse

- **An extraction countdown that has already started still finishes when the Rift collapses** [fixed, D189]. The player extracts normally and banks everything carried.
- A countdown that has not started by collapse does not start. Players still inside who are not extracting are lost to collapse, subject to the loss rules in §4.
- Exits keep their current locks: 60 s for all exits, 150 s for the home rift, 15 s after use, and all locks lift in the last 120 s. The extraction countdown stays 10 s on registered maps.

## 4. Loss rules and loss protection

Full loss stays the default outside the approved protections (D63). No paid insurance and no paid revives.

| Event | Levels 1 to 4 (current level) | Level 5 and up |
| --- | --- | --- |
| Successful extraction | Everything carried is banked | Everything carried is banked |
| Death | Loadout brought in and the Safe Pocket item return; found loot is lost (D90) | Safe Pocket item only (D88) |
| Disconnect or Rift collapse | Loadout brought in and the Safe Pocket item return; found loot is lost [fixed, D190] | Safe Pocket item only |
| Leaving mid-raid | Safe Pocket item only (D127); see below | Safe Pocket item only |
| Server shutdown | Current items returned (D18) | Current items returned (D18) |
| Server crash | Last checkpoint, saved every 30 s (D18) | Last checkpoint (D18) |
| Failed teleport | Loadout returned (D18) | Loadout returned (D18) |

- **Beginner loadout protection** covers **levels 1 to 4** and ends at level 5 (D90). It also covers **disconnects and Rift collapse** [fixed, D190]. Loot found in the raid is still lost.
- **Current level [fixed, D309]:** protection is judged by the **current character level**, so a prestiged player **regains beginner loadout protection at levels 1 to 4**. The owner accepted this.
- An item that is both in the loadout and in the Safe Pocket returns once, never twice.
- *Lead decision under owner authority (D337):* voluntary leaving mid-raid is **not** covered by beginner loadout protection, because D190 names disconnects and collapse only. Disconnect and voluntary leaving otherwise share one loss rule, and there is no safe quit and no reconnect window.
- The deploy screen shows a small **Protected** badge while protection applies, and a toast says when it ends (D90). The deploy screen shows which items are protected; the loss screen shows what was lost and what was kept.
- Each loss outcome is saved in the same profile write as the protected items and is idempotent, so a retry cannot duplicate items.

### 4.1 Safe Pocket

- A **1-slot Safe Pocket** keeps **one item** through death, MIA and leaving mid-raid [fixed, D63, D88, D127], for **everyone, always** (D78).
- It takes **any item except legendaries and quest items** (D88). The player can **swap its item mid-raid**.
- *Lead decision under owner authority (D338), approved by the owner (D389):* the pocket holds **one stack that occupies one inventory slot**, with the quantity shown. It is checkpointed after every swap.
- The Safe Pocket is free and stays free (Bible 14).

### 4.2 Free Camp Kit

- **Every raid comes with a free Camp Kit** [fixed, D63], for everyone, always (D78). It holds a **crowbar, 2 bandages, 1 battery and 1 Zip Soda** (D89).
- The player claims one free kit at the stash whenever there is **no weapon in the loadout** (D89). Kit items are worth 0 and cannot be sold or salvaged; they can be stored in the stash but never in the vault (D107).
- Camp Kit items never count toward quest deliveries or loot-value XP, and give no Credits or FP.
- The tutorial raid keeps the loot found and the Camp Kit (D117).

## 5. Damage, ambush and power caps

- **Combined damage cap [fixed, D380, owner 2026-12-30]:** **+25% against regular enemies (mobs and elites)**; bosses, quest bosses and region bosses stay at **+15%**, and the damage-taken cap (−10% from bosses) is unchanged. This confirms D232's lead interpretation as an owner decision. *(Superseded by D380: D232's "mobs only" wording and the earlier line that elites keep +15% because they are a boss tier under D67; elites remain a boss tier for knockdown and respawn rules only.)*
- **Ambush damage has a separate limit of up to 1.75x**, outside the combined damage cap [fixed, D233]. Current values stay: mob ×1.5 (Wayfarer ×1.75), boss ×1.2 (Wayfarer ×1.3), never above 1.75.
- Order of operations: weapon damage, combined bonuses (with the mob or boss cap), then crit or ambush, then the final weapon ceiling (110 a hit, under 899 per weapon, D51). If a crit and an ambush both apply, only the ambush multiplier is used (research 03).
- Other combined caps stay: max health +15, stamina +25%, sprint speed +0, search time −25%, cooldowns −20%. Prestige combat bonuses (+1% per pick, 2% total, D313) count inside the caps.
- Small combat bonuses never change boss speed, telegraphs or the knockdown loop.

## 6. Class strikes, spells and elites

- **Class strikes can hit elites, but not higher bosses** [fixed, D242]. **Class strikes, including spells, can hit elites** [fixed, D303].
- D86's ban on damage spells against bosses still applies to **bosses, quest bosses and region bosses** (D303).
- Today class strikes hit mobs only (`shared/ClassKits.luau`). Strikes on elites deal their normal strike damage and stun, count inside the caps in §5, and never skip a knockdown.
- Basic hits build class resources as spec 04 §8 sets (D318).

## 7. Vanish, dodge and stealth

- **Vanish becomes a replaceable skill** that takes a skill slot, instead of a separate control [fixed, D243]. It sits in **active slot 3 by default**, replacing the third signature skill, can be swapped back, and can go in slots 1 to 3, not the Movement slot 4 [fixed, D319]. Spec 04 §10 holds the details, and its G8 listing builds it.
- Vanish keeps its current rules: 2.5 s, 30 s cooldown; mobs forget the player for 4 s; a boss chase breaks for 2 s. Vanish ends when the player attacks or uses a damaging skill.
- Dodge invulnerability is built (dodge i-frames block boss and mob hits); hazards still hurt.
- Stealth stays optional for every class (D170). Stealth XP follows spec 04 §7.

## 8. Boss tiers, knockdowns and squad health

- Code still runs the flat loop for every boss: 3 knockouts of 20 s, final death on the fourth, respawn after 300 s (`shared/KillerKnockout.luau`). The approved tier rules replace it:
  - **Elites** fall on the 1st knockdown at 750 base health or less, on the 2nd at 751 or more, and never revive (D69, D108). Elites come back after 5 minutes (D70, D142).
  - **Bosses** revive once, **quest bosses** twice, **region bosses** three times (D69). They stay dead for the rest of the raid (D70, D142).
  - **Bosses, quest bosses and region bosses** gain **+10% health per extra squad member** [fixed, D381, owner 2026-12-30]: 1.00 / 1.10 / 1.20 / 1.30. *(Superseded: D85, +25%, 1.00 / 1.25 / 1.50 / 1.75.)* Elites and mobs do not. Squad size is counted at deployment and never shrinks when a player leaves.
- Knockout payouts in Credits and FP change with knockdown counts, so the economy simulation runs before release **[sim]**, and payout caps stay.
- Quest bosses come later, as optional side-line finales (D259).

## 9. Boss difficulty

- **The numeric boss-difficulty target is dropped** [fixed, D234]: a maxed player no longer has to lose at least 90% of straight fights.
- *Lead interpretation in D234:* boss difficulty is judged by **playtests on phone and Xbox**. Bosses still stay dangerous.
- Research 03's time-to-kill ranges (elite 15 to 25 s, boss 30 to 45 s, region boss 80 to 120 s) are playtest guides only, not pass or fail targets.

## 10. Forced boss lures and the hunted objective

- **Forced boss lures are removed** and encounters rely on exploration [fixed, D244]. This replaces D35's timed lure.
- *Lead decision under owner authority (D339):* the opt-in **"survive while hunted"** objective stays. It starts only for a squad that holds that contract, keeps its current limits (at most 3 windows of 45 s, at least 60 s apart, none in the last 90 s, at most 35% of the raid), and draws the boss to the contract holder only. It is not a forced lure, because the player chose the contract.
- Bosses still hear noise and see players as today, so exploration encounters stay tense.
- Blood Moon's rule that makes boss lures about 20% more often has no forced lures to act on; see §14.

## 11. Mobs and the shared mob limit

- **Each map has one shared mob limit** for ambient and challenge mobs [fixed, D235]. Ambient, leader followers and challenge mobs all count against the map's current alive cap (Lantern's Rest 14, Rust Lands 10). Challenge mobs no longer use a separate limit of 6.
- Mobs stay weak by rule (D30): at most 3 attack one player. ~~Mobs never take a player below 15 health.~~ *(Superseded by D384.)*
- ~~*Lead decision under owner authority (D340):* the **15-health floor stays for all mobs**, including during escalation and in higher region tiers. Bosses remain the lethal threat.~~ *(Superseded by D384.)*
- **Owner decision (D384, 2026-12-30):** regular enemies (**mobs and elites**) **can kill players everywhere**, including during escalation and in higher region tiers. Beginner loss protection rules otherwise stay (§4). *Lead note:* merged code still clamps mob damage at 15 health (`Config.Mobs.PlayerHealthFloor` in `RaidManager.damagePlayerByMob`); a fix listing removes that floor.
- When a leader elite falls, its followers scatter for 10 s, then behave as normal mobs (D98). Followers count against the shared limit.
- Challenge elites that are copied mobs get distinct temporary names, then are replaced by related creatures (D124).

## 12. First new enemies: the Warden and the Rust Junction mobs

- **Build the Warden and the Rust Junction mobs first** [fixed, D245].
- The **Warden** (`warden`) is the region boss of Rust Lands region 1, formerly Rust Junction (D130). The live map does not place it yet.
- The Rust Junction mobs are the planned Rust Lands mobs **Scrapper, Rustback and Scrap Hound** (`mobs.md`), which are not in code. Each is a new creature related to existing ones where it applies (D124), built from primitives, with no gore.
- The Warden follows the region boss rules in §8 and guards no new legendary beyond D71 and D105.

## 13. Rift Challenges and rare events

- **One Rift Challenge may appear alongside a rare event** [fixed, D246]. This replaces research 13's proposal that rare events replace that raid's Rift Challenges.
- At most one Rift Challenge runs at a time, and challenge mobs count against the shared mob limit (§11).
- Rare events and hidden quests otherwise belong to spec 8.

## 14. Blood Moon and Rift Surge

- The pure Blood Moon and Rift Surge rules are merged (PR #59, `shared/RaidEvents.luau`), but **they are not yet live in raids**: no raid, loot, spawn or HUD wiring calls them.
- When they are wired later (spec 8), they follow D246 (§13), the shared mob limit (§11) and the removal of forced boss lures (§10). The tutorial has no rare events or challenges.
- Blood Moon and Rift Surge show no blood or gore and stay 13+.

## 15. Squads, personal loot and revives

- **Each squad member gets personal loot** from containers [fixed, D247]: their own roll, searched separately (D330). Spec 05 §7 and its L4 listing build it.
- Any squadmate can pick up items a player drops (D221), except bound and premium items (D300).
- **One free squad revive will be tested later** [fixed, D264]. **Revives are never sold.**
- *Lead decision under owner authority (D341):* the later test uses research 15's free **Help Up**: a downed player becomes a small light marker for 15 s; a teammate holds Use within 8 studs for 3 s; the helped player returns with 40% health; once per player per raid; solo players and the last standing player follow current death rules; mobs ignore downed players; no XP, Credits or FP for helping. Nothing is built for revives now.

## 16. Region tiers and enemy scaling

- Future higher-tier regions have **higher spawn level caps** and **higher-tier enemies** [fixed, D323]. Region tier is an extra layer of level scaling on top of level.
- **Gating [fixed, D324]:** a soft warning with a recommended level and prestige rank; no hard locks.
- **Mixed squads [fixed, D325]:** mobs and elites are **fixed by the region tier, with no squad scaling**. The only exception is boss, quest boss and region boss health: **+10% per extra squad member** [fixed, D381, replacing D85's +25%], which counts players, not their level or prestige.
- Spec 05 §11 (D332) sets the tier table: enemy levels roll inside the tier's band, and from tier 5 enemies gain +5% health and +3% damage per tier above 4. Spec 05's L8 listing builds it; this spec adds no new tier numbers.
- Prestige keeps skills (D326).

## 17. Saves

- Safe Pocket contents, Camp Kit claims and protection state add small optional profile fields. Any migration is versioned and reviewed by the lead.
- Escalation, collapse, mob limits and boss tiers are raid state and need no save change.

## 18. Phone and Xbox

- Escalation tier, collapse countdown and warnings use text and shape, not color alone, and respect large text and reduced motion (D262).
- The phone raid layout keeps its eight action buttons (D222). Removing the separate Vanish control frees its input only after the slot version ships (spec 04 §10).
- Boss difficulty is judged on phone and Xbox (§9).

## 19. Open questions, with the answers applied

Under D327 the lead applied the recommended option (A) to each question. The owner can overturn any answer in the morning.

### Q1. Should beginner loadout protection cover voluntary leaving mid-raid?

- A. No: it covers death, disconnects and Rift collapse only, as D90 and D190 say; leaving keeps only the Safe Pocket item (recommended, applied, D337).
- B. Yes: levels 1 to 4 also get their loadout back after leaving mid-raid.
- C. Yes, but only once per day.

### Q2. How should the Safe Pocket treat stacks?

- A. One stack that occupies one inventory slot, with the quantity shown (recommended, applied, D338; approved by the owner, D389).
- B. One single item only; stacks are not allowed.
- C. One stack of at most 5.

### Q3. How does "survive while hunted" work after forced boss lures are removed?

- A. Keep the opt-in hunted contract, with its current window limits, drawing the boss to the contract holder only (recommended, applied, D339).
- B. Remove hunted contracts too.
- C. Keep hunted contracts, but the boss only wanders toward the holder's area without targeting them.

### Q4. Can mobs kill players?

- ~~A. Keep the 15-health floor for all mobs, including escalation and higher region tiers (recommended, applied, D340).~~ *(Superseded by the owner, D384: mobs and elites can kill players everywhere.)*
- B. Allow mobs to kill during escalation only.
- C. Allow mobs to kill in higher region tiers.

### Q5. What should the later free squad revive test use?

- A. Research 15's free Help Up: 15 s downed, a 3 s hold by a teammate, return with 40% health, once per player per raid, never sold (recommended, applied, D341).
- B. A revive item found in raids, used by a teammate.
- C. Design the test later, with no draft now.

## 20. Cross-check

| Decision | Where handled |
| --- | --- |
| D186 loss protection and clearer raids built in parallel | Status, §21 |
| D187 co-op PvE | §1 |
| D188 escalation 6 minutes, 3 tiers | §2 |
| D189 extraction countdown finishes on collapse | §3 |
| D190, D90, D309 beginner protection, current level | §4 |
| D63, D78, D88, D107, D127 Safe Pocket and Camp Kit | §4.1, §4.2 |
| D18 checkpoints | §4 |
| D232, confirmed by D380: damage cap +25% against mobs and elites, +15% against bosses | §5 |
| D233 separate ambush limit up to 1.75x | §5 |
| D242, D303 class strikes, including spells, hit elites only | §6 |
| D243, D319 Vanish replaceable, slot 3 by default | §7 |
| D69, D70, D381 (supersedes D85), D108, D142 boss tiers | §8 |
| D234 no numeric boss target | §9 |
| D244 no forced boss lures; hunted objective | §10 |
| D235 shared mob limit; D30 mob rules | §11 |
| D245 Warden and Rust Junction mobs first | §12 |
| D246 one challenge alongside a rare event | §13 |
| D247, D330 personal container loot; D221, D300 drops | §15 |
| D264 one free revive tested later | §15 |
| D323, D324, D325, D332 region tiers | §16 |
| D335 skill curve flattened; D336 numbers (replaced by the smooth curve, D343) | Not combat; recorded with this PR in spec 04 |

No conflict with D1 to D336 was found. Research 02's proposal to keep current loss on disconnects for levels 1 to 4 gives way to D190. Research 03's proposal to keep the 90% boss target gives way to D234. Research 13's rule that rare events replace Rift Challenges gives way to D246.

## 21. Build listings

Each is Size S or M. Posted after this spec under D327, staged by dependency. The held listings OT-402 (boss tiers part 1), OT-403 (Safe Pocket part 1) and OT-404 (Camp Kit part 1) are reopened as the pure-rule parts.

| # | Listing | Size | Scope | Depends on | Auto-merge |
| --- | --- | --- | --- | --- | --- |
| R1 | Boss tiers, part 1: pure tier rules (OT-402, reopened) | M | §8. | Spec 6 approved (D393) | yes (pure module) |
| R2 | Safe Pocket, part 1: pure rules (OT-403, reopened) | S | §4.1. | Spec 6 approved (D393) | yes (pure module) |
| R3 | Camp Kit, part 1: pure rules (OT-404, reopened) | S | §4.2. | Spec 6 approved (D393) | yes (pure module) |
| R4 | Escalation overtime 6 minutes, 3 tiers, and extraction at collapse | M | §2, §3. | Spec 6 approved (D393) | no (raids) |
| R5 | Safe Pocket, part 2: raid and save wiring | M | §4.1. | R2 | no (saves) |
| R6 | Camp Kit, part 2: stash claim and camp-item rules | M | §4.2. | R3 | no (saves, economy) |
| R7 | Beginner loadout protection for levels 1 to 4 | M | §4. | R5 | no (saves) |
| R8 | Damage cap against mobs and separate ambush limit | M | §5. | Spec 6 approved (D393) | no (combat) |
| R9 | Class strikes, including spells, hit elites | S | §6. | R8 | no (combat) |
| R10 | Boss tiers, part 2: live knockdowns, respawns and squad health | M | §8. | R1 | no (combat, economy) |
| R11 | Remove forced boss lures, keep opt-in hunted contracts | M | §10. | Spec 6 approved (D393) | no (combat) |
| R12 | One shared mob limit per map, and one challenge beside a rare event | M | §11, §13. | Spec 6 approved (D393) | no (combat) |
| R13 | Warden and Rust Junction mobs | M | §12. | R10 | no (combat, maps) |

Checks skipped: economy and encounter simulation; phone and Xbox playtests.

## 22. Container search, noise and lures

**Status:** owner-requested feature (2026-12-30, 3:51 AM AKST), added to this spec, which the owner approved on 2026-12-30 (D393). The owner approved the direction and both lure roles (D374 to D376). Every number and unspecified detail below is a **lead default** (D377 to D379) that the owner can change in the morning review. Decisions D374 to D379; Bible rev 64. **Updated:** the owner decided that bosses and elites do react to search and lure noise, but only nearby (D394, 2026-12-30 5:00 AM AKST; Bible rev 65).

**What changes for players:** searching a container takes a short hold that depends on the container, and finishing a search makes a noise whose reach depends on the container. A **Quick Search** finishes faster but is louder. Nearby mobs that hear a loud search go to look: they walk to the noise, look around, then go back to their post. Players can throw a **Noise Lure** to pull those mobs away, and some lures and raid events make searches louder.

### 22.1 Search time and noise by container type

- The current server-timed hold stays: **1.5 to 4 s by type** [fixed, current code], timed by the server as today (`Containers.luau`, `ContainerRules.mayFinish`).
- *Lead default (D377):* each type keeps its current search time and gets its own normal-search noise radius. Today every search makes the same 14-stud noise (`Config.Containers.SearchNoise`).

| Container | Search time (s) | Normal noise radius (studs) |
| --- | --- | --- |
| Drawer | 1.5 | 10 |
| Toolbox | 1.5 | 10 |
| Cabinet | 2 | 14 |
| Fridge | 2 | 14 |
| Cash Box | 2 | 14 |
| Crate | 2.5 | 18 |
| Locker | 2.5 | 22 |
| Reliquary Chest | 3 | 26 |
| Safe | 4 | 32 |

- Noise is made once, when the search finishes, as today. A cancelled hold makes no noise.
- Loot rolls, loot amounts and container placement do not change, so the economy is unchanged by search noise itself.

### 22.2 Quick Search

- *Lead default (D377):* Quick Search takes **half the normal time** and makes **2.5 times the normal noise radius**. Existing search-time bonuses (Wits, Quick Hands; combined cap −25%) apply first, then the half. A Quick Search never takes less than **0.6 s**.
- Quick Search gives the same loot roll as a normal search. It changes only time and noise.
- The server decides the mode and the timing. The client only says which prompt was held; a Quick Search finish is checked against the Quick Search time, with the same lag margin, stale-hold and distance rules as today.
- Controls, *lead default (D379):* a second **"Quick Search"** prompt sits on the same container, under the normal Search prompt.
  - Keyboard: hold **E** for Search, hold **C** for Quick Search.
  - Gamepad: hold **X** for Search, hold **D-pad Down** for Quick Search.
  - Touch: tap and hold the Quick Search prompt, the same way Search works today.
  - No new phone action button is added, so the eight-button raid layout stays (D222). Spec 10 may rebind these later.
  - *(Superseded 2026-12-30, D399, rev 69:)* Quick Search is hold **F** on PC and hold **D-pad Left** on controller, and phone gets a **separate Quick Search touch button**. F is already the PC flashlight and D-pad Left held already expands the quest tracker; both clashes are open for spec 10 sign-off.
  - *(Final 2026-12-30, D408, rev 70:)* the owner keeps F as the flashlight and D-pad Left as the quest tracker. *Lead defaults:* Quick Search is hold **Left Alt** on PC and **hold RB + X** on controller (after skills move to hold LB, D45, D58). On phone the separate Quick Search touch button shows only next to a searchable container, in the Use button's place. All stay rebindable in Settings (D403).

### 22.3 Noise radius modifiers

The final radius is computed on the server, in this order, *lead default (D378)*:

1. The type's normal radius (§22.1), times 2.5 for Quick Search.
2. Times the stealth factor for the searcher's own search: crouching ×0.6, vanished ×0.4 (current `StealthRules`), or 1 otherwise.
3. Times (1 − the searcher's total noise reduction): the **-Noise** gear affix, Wits' search noise −2% per point, and the Stealth skill. The total reduction is capped at **40%**.
4. Times the lure and event amplifiers (§22.5).
5. Clamped to **6 to 60 studs**.

- Stealth's "faster silent container searches" (D170) shortens search time and lowers noise through step 3. It never makes a search silent.
- Stealth stays optional for every class (D170). Quiet builds can search normally while crouched; loud Quick Searches are a choice.

### 22.4 Searching enemies

- *Lead default (D378):* a **mob** within the final radius of a finished search, or of a thrown lure, that is not already fighting a player enters **Searching**: it walks to the noise at walk speed, looks around for **8 s**, then returns to its post or wander route.
- A Searching mob attacks only if it **sees** a player, using its normal sight rules. Noise alone never makes a mob attack.
- A Searching mob counts as **unaware** for ambush until it sees a player, so stealth builds can ambush it (D170, D233).
- **Bosses, quest bosses, region bosses and elites do react to container search noise and lure noise, but only nearby** (owner, D394, reversing the earlier lead default in D378 and D379).
- *Lead default (D394):* **Elites** react only when the noise source is within **50% of that noise's normal radius**; they then search like regular mobs (**8 s**, attacking only on sight) and count toward the existing **3-searcher cap**.
- *Lead default (D394):* **Bosses** (including quest bosses and region bosses) react only within **50% of that noise's normal radius** and **inside their arena/leash**; they turn and investigate but **never leave their arena**, and they **do not count toward the 3-searcher cap**. Forced boss lures remain removed (D244).
- Bosses and elites keep hearing footsteps, swings, doors and extraction as today (spec 06 §10). The opt-in hunted contract is unchanged (D339).
- Limits, *lead default (D378):* at most **3 mobs** react to one noise, nearest first (elites count toward this cap; bosses do not, D394), matching the rule that at most 3 mobs attack one player (D30). A mob ignores new search noises for **6 s** after it starts Searching. Searching never spawns mobs, and every mob still counts against the shared mob limit (D235). A mob does not follow a noise beyond its leash (D168).
- Today a mob that hears a noise treats it like a last-seen position and chases it (`MobBrain`). Searching replaces that chase for search and lure noise only; other noises keep today's behaviour.
- The Searching state is a small addition to the existing 5 Hz mob director and pure brain, with no pathfinding, to stay light on phones.

### 22.5 Lures: thrown lures and louder searches

The owner chose both roles (D376).

**A. Thrown lures pull enemies away.** *Lead default (D379):*
- The **Noise Lure** is a consumable item. Using it throws it up to **30 studs** ahead of the player, in the direction the player faces.
- Where it lands it makes a **40-stud** noise every **1.5 s** for **6 s**. Mobs that hear it enter Searching toward the lure (§22.4). Bosses and elites react only when nearby (owner, D394). *Lead default (D394):* **Thrown Noise Lures** pull elites only within that same 50% radius and never pull bosses out of their arena. A thrown Noise Lure makes a 40-stud noise, so elites react within 20 studs. Bosses react within that same distance only inside their arena/leash (§22.4).
- A player carries at most **3** Noise Lures into a raid. Throwing uses the bag: select the lure and use it. No new button.

**B. Lure items or events make search noise louder.** *Lead default (D379):*
- A carried **Resonator** multiplies the carrier's search noise radius by **1.3**. It is not consumed. At most one Resonator counts.
- During **Blood Moon** or **Rift Surge**, once those events are live in raids (spec 06 §14, spec 8), search noise is multiplied by **1.25**.
- Amplifiers multiply together, and the 60-stud clamp in §22.3 still applies.

**Sources.** *Lead default (D379):* Noise Lures and Resonators are found in containers and crafted from materials. They are **never sold for Robux**, because they give gameplay power. Adding them to loot tables or recipes is a later listing that runs the economy simulation **[sim]**.

### 22.6 Squads, personal loot and stacking

- *Lead default (D379):* each squad member's finished search makes its own noise. With personal container loot (D247, D330), each member searches a container separately, so one container can make several noises.
- Noises stack only a little: search noises within **2 s** and **8 studs** of each other combine to the largest radius plus **25%** of each other radius, at most **1.5 times** the largest, and never above 60 studs.
- Noise is heard by enemies only. Squadmates see the visual noise ring (§22.7) but are not otherwise affected.

### 22.7 Feedback and accessibility

- *Lead default (D379):* when a search finishes, the searching player sees a **visual noise ring** on the ground around the container, sized to the final radius. A short text label says **Quiet**, **Loud** or **Very loud**, with a different ring shape for each, so it does not rely on colour. Squadmates within 60 studs see the ring too.
- A Searching mob shows a small **?** marker above it, so players can read its state without sound.
- Reduced motion shows the ring without pulsing. Large text applies to the labels. Sound captions name the noise ("Search", "Quick Search", "Lure").
- No asset IDs are introduced; the ring and marker are primitives.

### 22.8 Server authority

- Search mode, hold timing, noise radius, lure throws, lure counts and mob reactions are all decided on the server. The client sends only the prompt choice and shows feedback.

### 22.9 Consistency check

| Decision or doc | Result |
| --- | --- |
| D168 chase leash | Searching respects the mob's leash (§22.4). |
| D169 Delve & Bank pacing; stealth optional | Search times stay 1.5 to 4 s, and Quick Search is optional. Concern: loud searches must not make raids drag; tune radii in playtests. |
| D170 viable stealth | -Noise, crouch, vanish and Stealth shrink the radius; Searching mobs are unaware for ambush. |
| D233 ambush limit | Unchanged; only decides when ambush applies. |
| D244 no forced boss lures; D339 hunted contract; D394 nearby boss and elite reactions | Bosses and elites react to search and lure noise only nearby (D394). Forced boss lures remain removed, and bosses never leave their arena for these noises. |
| D235 shared mob limit; D30 mob rules | No spawns; at most 3 mobs react. |
| D247, D330 personal container loot | Each member's search makes its own noise; stacking cap applies. |
| Spec 04 skills and stats | Search-time cap −25% applies before Quick Search halves the time. |
| Bible 3.5 and 2 | Updated in rev 64; Bible 3.5 and Current priority updated for D394 in rev 65. |
| Code note | The Jury-Rig skill in `progression.md` "finishes one container search instantly", but in code `jury_rig` is a heal. If an instant search is built later, it uses normal noise unless the player chose Quick Search. |

### 22.10 Build listings

Pure modules first, then wiring. Listings that depend on this docs change or on an earlier module are staged.

| # | Listing | Size | Depends on | Auto-merge |
| --- | --- | --- | --- | --- |
| N1 | Pure search time and noise radius rules | S | This docs change | yes (pure module) |
| N2 | Pure Searching reaction rules for mobs | S | This docs change | yes (pure module) |
| N3 | Pure lure rules: thrown lure and amplifiers | S | N1 | yes (pure module) |
| N4 | Server wiring: per-type noise and Quick Search prompt | M | N1 | no (live raid) |
| N5 | Mob wiring: Searching state | M | N2, N4 | no (AI, combat) |
| N6 | Client feedback: Quick Search prompt, noise ring, Searching marker | M | N4 | no (live raid UI, lead review) |
| N7 | Thrown Noise Lure in raids | M | N3, N5 | no (live raid, items) |
