# Glossary

> **Status:** reference. One line per term that means something specific in Rifters. **Checked against:** Bible rev 51.

| Term | Meaning | Not to be confused with |
|---|---|---|
| **Realm** | A genre's domain in docs and player-facing copy (D167): Lantern's Rest (horror), the Rust Lands, Sundered Realm, Wacky World and Neon Spire. Replaces "world" for this meaning, so a Realm can hold several worlds later. Proper names and internal ids are unchanged. | the hub (the camp between Realms); a map or region |
| **Rifters** | The game's name (D112), formerly Extract. Docs and player-facing text only; the folder `games/extract`, code ids and the Roblox experience titles stay unchanged until the restart. | the verb extract, extract zones |
| **Credits (C)** | The game currency (D111), formerly coins. Docs and player-facing text only; internal ids such as `coins` stay. | the Old Coin item |
| **Semi-random reward** | A reward shown as a range line: a Credits range, a material range and an item roll with a rarity band, from a pool keyed by quest type x genre x rarity (D110). | boss loot by tier (D105) |
| **Rift points** | Map drop and exit zones (`EX_RiftPoint`, `RiftRules`, [`rift_points.md`](rift_points.md), D37). | Rift Shards |
| **Rift Shards** | The class-tree upgrade currency (D42, [`classes.md`](classes.md)). | rift points |
| **Central Rift Portal** | The single hub departure point at the rift pillar, which opens the Ready-Up panel (D178). Replaces the ring of rift gates and the older gateways. | rift points and field exits on maps |
| **The rift / rift pillar** | The violet crystal pillar in the centre of the hub camp; hosts the Convergence ritual (hub D4). | Rift Outpost (a template name) |
| **Quality** | The 7-step item and affinity scale: terrible, bad, poor, average, decent, good, great. | **graphics level** (the old "graphics quality" setting, `VisualQuality`) |
| **Graphics level** | The visual detail setting (`VisualQuality` in code). Docs say "graphics level". | quality |
| **Blueprint** | A permanent pattern for gear, discovered through the Researcher by turning in salvaged gear, schematics or rare drops (D174, widening D47). | recipe |
| **Recipe** | What a station crafts: gear recipes at the Hub Blacksmith (D174), or consumables and decor at other stations. Since D197 the hub crafts tier 1 only; higher recipes need the Personal Realm Craft station. | blueprint |
| **Fusion (faction)** | The first hidden faction; the Researcher works for it (D52). | the **fusion** map variant in maps_genres.md |
| **Hidden faction** | One of 3 factions outside the genre factions, with its own ledger; never counts for ranks, stages or the Convergence. | genre faction |
| **Wedge / district** | One of the 5 Realm areas of the hub: Toonfield, Hollow Lane, Rustline (the merged Rust Lands district, D144), Lumenwild and the locked Neon Spire wedge (D164). | the old faction islands (retired) |
| **Seam** | A rift-scar fissure where two wedges meet. | - |
| **Bound** | Not sellable and not tradeable (FP-bought, crafted, questline items). | broken |
| **Broken** | Durability 0: cannot be used, can be repaired or (crafted) salvaged for 50 %. A failed quality enhancement can also break gear (D229). | destroyed (only by a failed too-worn research) |
| **Affinity** | A class's step on the 7-step scale for a category or genre. | affiliation (the FP multiplier from the genre matrix) |
| **FP** | Faction points for a faction. Lifetime FP sets rank. The internal field is still `cp` (`cpTotal` for lifetime). | Fusion FP (separate ledger, 60 a day) |
| **Level band** | A region's enemy level range by tier ([`enemy_levels.md`](enemy_levels.md)); a recommendation for players, not an access gate. | the player level cap |
| **Boss** | A former "killer" (D67): a killable, data-driven enemy. Tiers: elite, boss, quest boss, region boss ([`bosses.md`](bosses.md)). | mobs; "killer" stays only as lore flavour and in names like the Killer Doll |
| **Elite** | A weaker boss, usually tied to a small area or building, and a distinct creature related to a lesser enemy, not a copy (D124). Only some elites lead matching mobs (D67, D97). | a player rank |
| **Quest boss** | A boss that spawns while its quest contract is active (D74). Arrives later as an optional side finale (D259). | hunted contracts |
| **Region boss** | A powerful boss, one per region; guards its genre's legendary (D67, D71). | a region's level band |
| **Defeat** | The player-facing word for a final death of a boss, counted for faction quests (D75). | drive-off (the old word and the internal kind `drive_off`) |
| **Safe Pocket** | A planned 1-slot pocket that keeps its item through death and MIA, for everyone, always (D63, D78). Any item except legendaries and quest items; swappable mid-raid (D88). Also kept on leaving mid-raid (D127). | the stash |
| **Camp Kit** | A planned free kit for every raid, for everyone, always (D63, D78): a crowbar, 2 bandages, a battery and a Zip Soda; worth 0, cannot be sold or salvaged (D89). Storable in the stash, never the vault (D107). | the plot camp kit (hub decor) |
| **Loadout protection** | Planned: until the player reaches level 5, the loadout brought into a raid comes back after death; loot found in the raid is still lost (D63, D90). Also after disconnects and collapse (D190). | the Safe Pocket |
| **Rift Crossroads** | The planned small, dedicated tutorial map, with one small corner per launch genre (D83, D87). The tutorial raid there lasts about 5 minutes and is skippable from the start (D94). | rift points |
| **Golden Railroad Spike** | The planned Rust Lands legendary (formerly western; D120), worth 1,250 Credits (D126), guarded by the Trapper (D101). | the Strange Idol (generic legendary) |
| **Leader elite** | An elite that leads 2 to 3 matching mobs (D92, D97). When it falls, its followers scatter for 10 s, then behave as normal mobs (D98). | a region boss |
| **LitRPG feel** | Game-wide visible progression feedback (D81): a visible level-up moment, stat gains, damage and XP popups where they fit, boss tier and level labels, with the plain rarity names Common, Uncommon, Rare, Epic and Legendary in every genre (D95). | a change to XP rates or faction pacing |
| **Region** | An area within a Realm, with its own tier, level band and region boss. | Realm |
| **Main questline** | The personal questline whose completion unlocks the next region in a Realm (D167). | side questlines and contracts |
| **Mob** | A lesser enemy below elites (D67). | elite |
| **XP** | Generic character experience. Skill-specific progress is skill XP. | FP |
| **Rarity** | Common, Uncommon, Rare, Epic, Legendary in every Realm (D95). | quality |
| **Scrap Metal** | The existing component `scrap_metal`; "Scrap" in reward lines means this (D123). | - |
| **Rift Escalation** | The phase after the base raid timer in which enemies grow stronger and loot rarer (D169). | Rift Challenge |
| **Personal Realm** | The player's private home island (D179), replacing the older base plot. | a Realm |
| **Rift Anchor** | The entrance to a Personal Realm on Homestead Isle (D179). | the Central Rift Portal |
| **Rift storm** | The lore reason for map variants that mix Realms. | Rift Challenge |

| **Prestige** | The one general reset of character level and Personal Realm upgrades for a chosen bonus (D203). | prestige classes (D171); Blueprint Prestige (D51) |
| **Tag registry** | The single list of tags shared by materials, creatures, items and quests (D212). | genre tags in `maps_genres.md` |
| **Codex** | The bestiary, glossary and lore journal in the Character Menu (D213, D285). | this glossary file |
| **Stone** | A common material found in every region (D191). | - |
| **Hub exchange** | The fixed game-run 2:1 material exchange (D194). | player trading |
| **Quality enhancement** | A Blacksmith attempt to raise gear one quality tier, which can fail (D229). | item-level upgrades |
| **Guide quest** | A short optional quest that teaches an advanced hint or refresher (D271). | main questline |
| **Extraction readout** | The summary of XP, loot, quests, FP and skills after extraction (D208). | level-up card |
