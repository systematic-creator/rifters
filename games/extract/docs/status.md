# Status: what is built, in flight, or design only

> **Snapshot:** main at e21d7b7 (Dec 8, 2026), written by hand in the Dec 16 docs pass. **This page is meant to be generated** from the code and test list by a tool (a later code task, open). Until then, update it only from the code, never from memory. The Bible and topic docs point here instead of writing "built" or "design only" themselves (S4).

## Publishing and tests

- A merge to `main` publishes the four Dev places through `.github/workflows/studio-ci.yml` (Extract (Dev), universe `10781154263`). **Production is not set up.**
- 97 spec files under `games/extract/tests/specs/` (686 tests passed on main at the audit). Spec names: see [`tests/README.md`](../tests/README.md).
- The repo and the board are **paused** since Dec 10, 2026 at the owner's request. Process round 1 closed on Dec 17 (D148 to D162, the internal process docs); the pause ends when the owner says "resume" after the setup and board cleanup. The OT-050 cleanup listing is in [`restart_listings.md`](restart_listings.md).

## Built (in code on main)

Raids, hub, stash and profile (v10), trader, General Store, faction shops (D34), killers and the knockout loop (D31), mobs (D30, D35), weapon instances with rarity, level, prefixes and persistent durability (D33), the flashlight on LB, the Controls map (rev 13), rift points (`RiftRules`, `rifts` in `MapList`: Slasher Town 3, Forest Cabin 2, Dust Creek 4), `LastDrop`, `LevelBands`, `EnemyLevel`, `RewardTaper`, `Salvage`, the contract board and quest objectives (eliminate, capture, defend, escort), the celestial bodies, the island hub (3 gateways, 7 booths, 7 islands and bridges, torn-island dressing, stages, the Beacon).

## Design only (no code)

Base plots and Homestead Isle (OT-184 to OT-187), levels to 100 and stats (`StatRules`), classes, research, crafting, repair, Fusion, the hub overhaul (`HubDistricts`, rift gate ring, `hubLayoutV2`), loot layers module (`LootLayers`), region tiers 2 and up (every map is tier 1), the Safe Pocket, Camp Kit and loadout protection (D63).

**Owner direction (Dec 16, D63 to D66):** soften death for new players; taper off on the highest live tier until tier 2 maps exist; class pick after a guided, semi-scripted tutorial raid, with horror, western and fantasy launch classes; **build the full scope** (the slice-first M1 to M4 plan was not adopted), so bases, the full hub camp, skill slots 3 and 4 and levels above 50 stay in scope.

**Boss redesign (Dec 16, D67 to D76, docs only):** the former "killers" are now bosses that can be killed, in tiers elite, boss, quest boss and region boss; mobs stay a separate weaker group, and elites can sometimes lead matching mobs. **In code today:** the flat D31 loop for every killer (3 knockouts, final death, 5-minute respawn), no tiers, no squad-size scaling, and player-facing strings that still say "killer". Design: [`bosses.md`](bosses.md).

**Code follow-ups for the boss redesign (later, after the pause):**
1. Player-facing strings: "{name} is down! It isn't finished.", "{name} is finished. Take what it dropped.", "{name} cut you. Run!", "Knockout reward…", the "Drive off a killer…" faction quest texts, `Tutorial.luau`, `LoadingTips.luau`. Optionally alias internal ids; saved fields stay.
2. A tier per archetype; knockdown counts per tier (elites 1 or 2 with no revival; bosses 1 revival, quest bosses 2, region bosses 3), with phase revivals.
3. Respawn by tier: elites after 5 minutes; bosses, quest bosses and region bosses stay dead for the raid.
4. Squad-size health for bosses, quest bosses and region bosses.
5. Loot by tier, region-boss legendaries, and the western legendary, the Golden Railroad Spike (D101).
6. The quest boss contract type and its spawning.
7. Defeat credit wording for faction quests and Convergence Chapter 2.
8. Elite leaders and their mob groups.
9. Tutorial raid: one elite fight.
10. Death effects without gore; slapstick breaks for cartoon bosses.
11. Re-run `killer_balance.luau`, `encounter_sim.luau` and `economy_sim.luau` once the numbers are set, including the D105 loot shares by tier.

**Genre, onboarding and LitRPG answers (Dec 16, D77 to D85, docs only):** elites are mainly advanced variants of mob types, and only some lead groups (D77); the Safe Pocket and free Camp Kit are for everyone, always (D78); Sundered Realm is built for launch, with the Hollow Knight as its region boss (D79); the whole game gets a LitRPG feel (D81); the Runebound Sorcerer's bolt damages and marks (D82); the tutorial raid uses a small, dedicated tutorial map (D83); post-apoc and cartoon classes open only when their maps exist (D84); boss squad-size health is +25 % per extra player (D85). None of this is in code yet.

**Refinement round 1, batch 1 (Dec 16, D86 to D93, docs only):** fantasy launches with the Knight and the Runecaller, and the Herbwarden comes in the first update (D86); the tutorial map is Rift Crossroads, with one small corner per launch genre (D87); Safe Pocket eligibility (D88), Camp Kit contents (D89) and the loadout protection edge case (D90) are settled; elite knockdowns follow base health, 700 or less on the 1st and 800 or more on the 2nd (D91); two new launch elites, the Husk Foreman (western) and the Oathbound Guardian (fantasy), are designed with tunable numbers (D92); rarity display names follow the item's genre, and generic items use the player's class genre (D93). None of this is in code yet.

**Refinement round 1, batch 2 (Dec 16, D94 to D101, docs only):** the Rift Crossroads tutorial raid lasts about 5 minutes and is skippable from the start (D94); rarity names stay plain Common, Uncommon, Rare, Epic and Legendary in every genre (D95, superseding D93); level-up banner, hub stat card, small popups and a Full / Reduced / Off setting (D96); elite leaders and solo elites (D97), and followers scatter for 10 s when the leader falls (D98); Sorcerer bolt 24 damage and an 8 s revealing mark with +15 % on the next bolt (D99); a quest boss spawns anywhere in the region and replaces the region boss for that raid (D100); the western legendary is the Golden Railroad Spike (D101). None of this is in code yet.

**Refinement round 1, batch 3 (Dec 16, D102 to D109, docs only):** existing players pick a class at the dais on their next hub visit, with the tutorial optional and one free class change (D102); class change costs 500 x level, capped at 25,000, first change free within 7 days (D103); base-template skills join the general pool for free (D104); loot shares by tier (D105); squads can cross into neighbouring regions (D106); Camp Kit items storable in the stash, never the vault (D107); elite knockdowns: 750 or less on the 1st, 751 or more on the 2nd (D108); quest boss reward: normal contract reward plus 1 Rift Shard (D109). None of this is in code yet.

**Added to batch 3 (Dec 16, D110 to D112, docs only):** semi-random rewards shown as a range line, with pools keyed by quest type x genre x rarity (D110); the currency is renamed Credits, symbol C, in docs (D111); the game is renamed Rifters in docs (D112). None of this is in code yet.

**Refinement round 1, batch 4 (Dec 16, D113 to D118, docs only):** regions unlock by community goals with owner-approved targets (D113); each reachable region keeps its own region boss, and a quest boss replaces only its own region's (D114); extract in any reachable unlocked region, neighbours stream in near borders (D115); the Thornmother is Forest Cabin's region boss for launch (D116); the tutorial cannot be failed, keeps loot and the Camp Kit, and is replayable (D117); the drafted reward format is the template for all quest types (D118). None of this is in code yet.

**Restart items (when work resumes):**
1. Review and merge the unmerged `out/OT-174-fantasy-loot` branch (D80).
2. Build Sundered Realm for launch (D79, OT-148 and OT-149); its region boss is the Hollow Knight. Its launch elite is the Oathbound Guardian (D92).
3. The boss redesign code follow-ups above.
4. A small, dedicated tutorial map for the guided tutorial raid (D83): Rift Crossroads, one small corner per launch genre (D87), about 5 minutes and skippable from the start (D94).
5. Game-wide LitRPG feedback: level-up banner, hub stat card, small popups and the Popups setting (D81, D96). Rarity names stay plain (D95).
6. Rename the currency to Credits (C) in player-facing strings and `localization-en.csv` (D111).
7. Rename the game to Rifters (D112): the live Roblox place and experience titles ("Extract (Dev)", and Prod later), publishing, and player-facing strings. The owner keeps the name Rifters (D121); the final decision is made before the title changes. Logo: cracked mirror, word RIFTERS (D122).
8. Semi-random reward pools (D110), using the confirmed template for all quest types (D118), checked by the economy sim.
9. Build the Thornmother, Forest Cabin's region boss, for launch (D116): a new creature related to the Thornling, about 1400 health (tunable), root slam, eerie forest tone (D124).
10. Community-goal region unlocks (D113): a server-wide counter of extractions (D125) with a hub progress banner; its storage and targets are approved by the owner.
11. Map display names (D119): Lantern's Rest, Rust Lands, Wacky World and Sundered Realm in player-facing text; ids unchanged.
12. Rust Lands merge (D120): one genre, world and faction for western and post-apoc, the Ashfall Union (final name, D136); one faction ledger with existing western and post-apoc progress added together (D132); all four classes at launch (D129); one merged hub wedge, gate and vendor (D131). The faction name is final: Ashfall Union (D136). The vendor is Sheriff Hale, with Mara Dusk beside him (D137).
13. Elite art for the new related creature concepts (D133, D134).

**Refinement round 1, batch 5 (Dec 16, D119 to D127, docs only):** map names Lantern's Rest, Rust Lands, Wacky World and Sundered Realm (D119); the post-apocalyptic and western genres merge into the Rust Lands (D120, choices open); keep Rifters (D121); logo cracked mirror with RIFTERS (D122); Scrap means Scrap Metal (D123); higher-tier enemies are related new creatures, not copies, and the Thornmother is reworked (D124); community goals count server-wide extractions with a hub banner (D125); Golden Railroad Spike 1,250 Credits (D126); Safe Pocket survives leaving mid-raid (D127).

**Refinement round 1, batch 6 (Dec 16, D128 to D135, docs only):** Rust Riders as the provisional new Rust Lands faction name (D128; final name Ashfall Union, D136); all four Rust Lands classes launch (D129); each region keeps its own region boss (D130); one merged hub wedge, gate and vendor (D131); existing progress added together (D132); elite concepts as new related creatures (D133, D134); logo styling with six letter styles (D135). Cleanup of bulk-rename wording and restored historical decision-log titles.

**Refinement round 1, batch 7 (Dec 16, D136 to D143, docs only):** the Rust Lands faction is the Ashfall Union (D136); the vendor is Sheriff Hale, with Mara Dusk beside him (D137); Rust Lands region tiers (D138) and remaining region bosses (D139); community-goal targets (D140); faction shop lists side by side (D141); D70 and D64 confirmed (D142); mob and design defaults confirmed (D143).

**Refinement round 1, batch 8 (Dec 16, D144 to D147, docs only):** the merged Rust Lands hub district is Rustline (D144); averaged Rust Lands genre matrix (D145); existing players who skip the tutorial count as having done it (D146). **Round 1 closed (D147);** see the close-out in `docs/GAME_BIBLE.md`.

## Profile versions (the one table, C10)

| Version | Block | State |
|---|---|---|
| v1, v2 | the first record (Credits, XP, backpack, stash counts) | built |
| v3 | `tutorial`, `settings` | built |
| v4 | `hub.evolution` (Convergence) | built |
| v5 | weapon instances (`gear`, `loadoutGear`, `raid.gear`, `gearSerial`) | built |
| v6 | beam colours and optional bound gear (cosmetics) | built |
| v7 | contracts (`quests`) | built |
| v8 | (was reserved for the base) | **skipped**, never used (D56) |
| v9 | (was reserved for stats and skills) | **skipped**, never used (D56) |
| v10 | `lastDrop` | built (current `Stash.Version`) |
| v11 | gear `quality`, `broken`, `crafted`, `parts`, `suffix`, `blueprint`; the level clamp by rarity ([`gear.md`](gear.md)); `research` and `fusion` blocks | planned |
| v12 | `progress`: class, raw stat points, tree ranks, Rift Shards, skill slots, class-change timer | planned |
| v13 | `base` (plots) | planned |

The order of v11 to v13 follows the build order; whichever block lands first takes the next number. A migration adds its block when missing and never lowers the version.
