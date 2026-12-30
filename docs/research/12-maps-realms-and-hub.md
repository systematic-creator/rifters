# 12 — Maps, Realms, world and hub: regions, unlocks, layout and the hub

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](../../games/extract/docs/DECISIONS.md). Building waits for signed-off specs.
>
> - **D291 Squad access before parties.** Until parties ship, **every squad member needs region access**. Once parties ship, only the leader does (D215). **Party visits to a Personal Realm (D207) begin when parties ship.** Replaces the lead interpretation in D220 that applied both rules to queued squads. *Design note:* until parties ship, Realms stay Private.
> - **D301 Carried squadmates' progress.** *Lead interpretation, pending owner change:* a squadmate carried into a locked region **earns quest progress but no region unlock**. They unlock that region only through their own main questline (D167). If the leader leaves, carried members finish the raid. The quests spec makes sure carried progress cannot by itself grant an unlock.

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D185 New places approved.** New Roblox places are approved for **Sundered Realm** and the **Rift Crossroads** tutorial, keeping D79 and D83. The owner creates them in Roblox; APIs cannot create places. No other new place is approved.
> - **D191 Stone.** Add **Stone** as a common material in every region. A narrow exception to D123's "no new material".
> - **D214 Region locks apply to everyone.** When quest-based region locks (D167) turn on, they apply to **everyone, existing players included**. *Lead interpretation, pending owner change:* show a one-time notice explaining why.
> - **D215 Leader access for squads.** **Only the squad leader** needs region access for the squad to enter. Narrows D167's per-player Drop Select for squads. *(2026-12-29: see D291.)* *(2026-12-29: see D301.)*

**Target file:** `docs/research/12-maps-realms-and-hub.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `0926c82`, Game Bible rev 49, and reports 01–11 of this research pass. This report responds to sys_owner's request for a full research pass and follows sys_owner's 2026-12-29 direction on matching materials and regional resources. New features remain on hold until the pass ends and sys_owner signs off. All new numbers, names and tier assignments below are proposals.

## Summary

- Launch with **Lantern's Rest and Rust Lands** as the immediately available pair. D79 calls for **Sundered Realm at launch**, which needs sys_owner to approve a new place. Keep Wacky World and Neon Spire for later.
- Keep existing regions open for players who already use them. Then unlock each next region by completing the previous region's main questline, as D167 says.
- Start and cross only where **every squad member** has access. Show level bands as warnings.
- Give every region its own favored materials, with some of every common material everywhere.
- Switch to Hub V2 after fixing overlapping prompts, clearing the central portal in the budget tool, and completing the owner's phone and Xbox check.

## 1. What ships today versus what the docs say

| Area | Current code | Documents |
| --- | --- | --- |
| Registered maps | `MapList` registers `slasher_town` as Lantern's Rest and `dust_creek` as Rust Lands. Each has two tier 1 regions | Bible 4 still opens with a table of Slasher Town, Forest Cabin and Dust Creek as separate maps |
| Other content | Sundered Realm and Wacky World have builds but no place IDs. Whisperwood is built in Sundered Realm as **tier 2**, with a date unlock of **2027-01-15** | D79: Sundered Realm for launch. Current priority holds Wacky World until Rust Lands is live |
| Unlocks | `RegionUnlocks.MainLines` is empty; all four registered regions are open | D167: personal main questlines unlock the next region |
| Hub | Hub V2, central portal and party queue are built; `Config.Hub.LayoutV2 = false`. Offline budget still labels its portal group **Gate ring (H7): not built**, because it looks for the old `HubGateways` module | D178 replaces gates with one central portal. D180 says switch when the central portal and vendors land |
| Tiers | Config defines tiers 1–7 and extends the formula beyond them | No regions are planned for tiers 5–11 in the main region table |

## 2. Reference comparison — verified facts

| Game | Verified fact | Use for Rifters (proposal) |
| --- | --- | --- |
| Diablo IV | Regions of the open world differ in landscape, such as snowy mountains and forested coast, and players travel between regions without loading screens. [1] | Give each region a distinct landscape and connect neighbors with trails |
| Elden Ring | The open world has six main areas with contrasting settings. Rest points also serve as recognizable travel points. [2] | Use one dominant landmark per region and keep rifts easy to recognize |
| Monster Hunter: World | A central hub gathers selling, crafting, inventory and quests. Hunting areas were designed around the creatures living there. [3] | Keep major services together in the hub; place bosses in fitting parts of each region |
| Deep Rock Galactic | Biomes contain different amounts of certain minerals, helping players find specific crafting materials. [4] | Show favored materials on each region card |
| Destiny 2 | The Tower is the main social space after the opening campaign, associated with the leaders who direct players. [5] | Keep social matchmaking and major faction contacts in the shared hub |

## 3. Region roadmap — proposal

Bands for tiers 1–7 are the configured bands. Later formulas give tier 8 **64–75**, tier 9 **74–85**, tier 10 **84–95** and tier 11 **94–105**. "Proposed" marks a tier assigned here because no tier was set.

| Realm | Region | Tier | Level band | Status |
| --- | --- | ---: | --- | --- |
| Lantern's Rest | Slasher Town | 1 | 1–8 | Registered |
| Lantern's Rest | Forest Cabin | 1 | 1–8 | Registered as a region; old separate place also exists |
| Lantern's Rest | Hollow Asylum | 2, proposed | 7–16 | Planned |
| Lantern's Rest | Lakeside Camp | 3, proposed | 15–25 | Planned |
| Lantern's Rest | Unnamed late region | 6, proposed | 44–55 | Proposed slot |
| Rust Lands | Dust Creek | 1 | 1–8 | Registered |
| Rust Lands | Rust Junction | 1 | 1–8 | Registered; the "Rust Lands region 1" of D138 |
| Rust Lands | Rimrock Canyon | 2 | 7–16 | Planned, D138 |
| Rust Lands | Drowned Underpass | 2 | 7–16 | Planned, D138 |
| Rust Lands | Deep Mine | 3 | 15–25 | Planned, D138 |
| Rust Lands | Radio Mast Hill | 3 | 15–25 | Planned, D138 |
| Rust Lands | Rail Junction | 4 | 24–35 | Planned, D138 |
| Rust Lands | Unnamed late region | 5, proposed | 34–45 | Proposed slot |
| Sundered Realm | Ashgrove Keep | 1 | 1–8 | Built, no place ID |
| Sundered Realm | Whisperwood | 2 | 7–16 | Built, no place ID; date lock 2027-01-15 |
| Sundered Realm | Emberfall | 3, proposed | 15–25 | Planned |
| Sundered Realm | Unnamed late region | 7, proposed | 54–65 | Proposed slot |
| Wacky World | Sprinkle Square | 1 | 1–8 | Built, no place ID; held |
| Wacky World | Toy Factory Floor | 2, proposed | 7–16 | Planned |
| Wacky World | Cloud Docks | 4, proposed | 24–35 | Planned |
| Neon Spire | Lower streets, unnamed | 1, proposed | 1–8 | Direction only; post-launch |
| Neon Spire | Undercity, unnamed | 4, proposed | 24–35 | Direction only; post-launch |
| Neon Spire | Corporate towers, unnamed | 6, proposed | 44–55 | Direction only; post-launch |
| Neon Spire | Spaceport or orbital elevator, unnamed | 8, proposed | 64–75 | Direction only; post-launch |
| Neon Spire | Derelict station and mech bay, combined, unnamed | 9, proposed | 74–85 | Direction only; post-launch |
| Neon Spire | Off-world lab, unnamed | 10, proposed | 84–95 | Direction only; post-launch |
| Sundered Realm | Unnamed final region | 11, proposed | 94–105 | Proposed slot |
| Tutorial | Rift Crossroads | Not applicable | Not applicable | Planned separate tutorial; needs a place |

The late slots are only a sequence for discussion, not a commitment to build every one. Open **one tier 2 region first**, test it, then add others, as report 04 proposes. Rimrock Canyon is a suitable first test because Dust Creek's map has more room under its current part cap than Lantern's Rest.

Keep the reward taper permanently off on the **highest live tier**, including after tier 2 opens (D142). Apply it only to lower tiers.

## 4. Layout rules — proposal

| Rule | Existing basis | Proposed rule for new regions |
| --- | --- | --- |
| Size | Built regions range from 400 × 400 to 600 × 450 studs | Start at about **400 × 400** studs. At 12 studs per second, crossing 400 studs takes about 33 seconds |
| Time | Raids last 10–12 minutes | Make a full loop through one region possible within half a raid, leaving time to cross and return |
| Density | Map contract: at least 4 loot spots, 10–20 recommended | Use **16–24 loot spots per region**, grouped into 4–6 clusters with quieter paths between them, without increasing total loot beyond the economy target |
| Connections | Each region must work if neighbors are unloaded | Build a loop route plus one or two shortcuts. Connect neighbors with a trail at least **12 studs** wide. Use at most two neighbors for a new region |
| Landmarks | Identity should be recognizable from a screenshot | One tall main landmark visible from most of the region, plus two smaller landmarks. Keep landmark parts within the map budget |
| Cover and combat | Bosses telegraph attacks; enemies stop chasing beyond a leash (D168) | Give buildings two usable exits where possible. Put interiors near quieter paths, and keep boss areas wide enough to dodge |
| Budget | Whole map under 5,000 parts, 21 lights, 132 transparent parts, 29 Neon | Keep whole-map caps unless sys_owner decides otherwise after report 11's streaming tests |

**Landmarks.** Reuse existing ones: the Starlite Diner and carnival in Slasher Town, the cabin in Forest Cabin, the water tower in Dust Creek, the interchange in Rust Junction and the keep in Ashgrove Keep. For a new region, place the main landmark near the center or a major route so players can use it to orient themselves without opening the map.

**Lighting.** Keep each Realm's main lighting: Lantern's Rest cool moonlight and fog; Rust Lands warm dusk or dusty haze; Sundered Realm twilight and runes; Wacky World bright daylight; Neon Spire cool city light. Outdoor paths, doors and loot must remain readable at 20–30 studs. Use darker interiors under D176, with a safe minimum brightness, and keep the 180-second flashlight. Prop lights cast no shadows and have a range of at most 16 studs. Red marks danger only.

**Rifts.** Keep the existing placement rules: at least **2** rifts per region, **3 or 4** for larger regions; footprints of 14–24 studs; at least 20 studs from edges, 60 from other rifts and boss spawns, 40 from patrol and mob spawns, 30 from quest markers and 12 from loot. Give each rift two foot exits. Keep the 60-second settling time, 150-second home lock and 8-second default extraction. The offline rift check found no problems in current builds. Spread rifts so one is not always directly beside the next region's trail.

**Time stages.** Use existing dawn, day, dusk and night settings only where they fit the Realm. Keep the leader's time-specific quest priority under D166.

## 5. Regional materials — proposal

Carry forward report 06. The lead guidance refers to 19 existing components and 5 essences. The current inventory has **14 ordinary components plus 5 essences, 19 in total**. Reuse all 19 before adding anything; add **Stone** only with owner approval, because stone builds need it. Preserve existing IDs.

Every construction, craft station, upgrade and decoration costs only the materials visible in that object. A wooden item costs Lumber, not Cloth or Scrap Metal. Show those costs and the best regions before the player leaves the hub.

| Realm / region | Proposed favorite materials, main first | Rare Realm or regional material |
| --- | --- | --- |
| Lantern's Rest / Slasher Town | Lumber, Cloth, Paper | Lantern Ash; Carnival Ticket Stub |
| Lantern's Rest / Forest Cabin | Lumber, Stone, Leather | Lantern Ash; Wisp Glass |
| Lantern's Rest / Hollow Asylum | Cloth, Glass, Paper | Lantern Ash |
| Lantern's Rest / Lakeside Camp | Lumber, Leather, Cloth | Lantern Ash |
| Rust Lands / Dust Creek | Stone, Scrap Metal, Leather | Prospector's Brass; Prospector Pan |
| Rust Lands / Rust Junction | Scrap Metal, Mechanical Parts, Wire | Charged Cell |
| Rust Lands / Rimrock Canyon | Stone, Precious Metal, Leather | Prospector's Brass |
| Rust Lands / Drowned Underpass | Rubber, Scrap Metal, Glass | Charged Cell |
| Rust Lands / Deep Mine | Stone, Mechanical Parts, Precious Metal | Prospector's Brass |
| Rust Lands / Radio Mast Hill | Electronics, Wire, Scrap Metal | Charged Cell |
| Rust Lands / Rail Junction | Scrap Metal, Mechanical Parts, Precious Metal | Charged Cell |
| Sundered Realm / Ashgrove Keep | Stone, Mechanical Parts, Lumber | Rune Dust; Wayfarer Runestone |
| Sundered Realm / Whisperwood | Lumber, Chemicals, Leather | Rune Dust; Moonleaf Resin |
| Sundered Realm / Emberfall | Stone, Cloth, Glass | Rune Dust |
| Wacky World / Sprinkle Square | Plastic, Rubber, Cloth | Toon Putty |
| Wacky World / Toy Factory Floor and Cloud Docks | Plastic, Duct Tape, Rubber; then Cloth, Plastic, Rubber | Toon Putty |
| Neon Spire | Wire, Glass, Plastic; later regions favor Electronics | Proposed Prism Filament, only when Neon Spire opens |

- Use report 06's shares: favorites **25% / 15% / 12%**, and mostly **4%** for every other common material. Precious Metal and Electronics are initially 2–6%. Where a proposed region favors Precious Metal or Electronics, give that material its favorite share and lower the others only enough to total 100%, keeping every common material above zero.
- **Rarity order:** favored common materials, then Realm essences, then regional materials, then mob materials, then boss rewards. Reuse existing mob drops before adding mob-specific items.
- Restore essence availability through the actual boss payout and existing salvage, as report 06 describes; current killer-drop essence rows have weight 0.
- Boss-only rewards are trophies or cosmetic materials. They never gate regions, stations, expansions or required gear.
- **While Lantern's Rest and Rust Lands are the available Realms:** every region supplies some of each common material. Salvage found items into matching components. Add report 06's fixed hub exchange at the salvage bench, where the items given are worth at least twice the items received. Do not allow trading between players.
- Show the three favorite materials, the level band and the unlock requirement on each region card. Keep faction income rules unchanged and run the economy simulation before changing drops.

## 6. Unlocks and mixed squads — proposal

**Personal unlocks.** The first region of each released Realm is open to everyone. Finishing and claiming a region's main questline unlocks the next region in that Realm for that player (D167). Follow the top-to-bottom order within each Realm in the roadmap. Region access never depends on community goals or faction rank. Quest design itself belongs to report 13.

**Existing players.** Before enabling gates, preserve access to Forest Cabin and Rust Junction for existing players who have already played raids. Record that grant once. New players then follow the quest chain. Without this, enabling gates would take away regions that are open today.

**Levels.** D143 says level gates come from region tiers. Bible 3.16 and the rift-point rules say level bands are guidance and do not block entry. Reconcile these by deriving the tier's recommended level, enemy levels and warning from that tier, while D167 alone controls access. Show **Recommended level 7–16**, or **Below recommended level**, with a word and an icon, never color alone. If sys_owner intended a hard level gate, use the clearly marked option in question 2.

**Release controls.** Keep a release switch for unreleased content. Replace Whisperwood's date unlock with D167 after release, or keep the date only as the content release date.

**Mixed squads.**

1. The leader selects a starting region. Every member must have unlocked that region before the squad can launch. The Ready-Up panel shows which card is unavailable and how many members still need to unlock it.
2. Always offer the first region of a released Realm as a fallback. Never silently move the squad; let the leader confirm the fallback.
3. During a raid, allow crossing only if **every member** has unlocked the destination. This keeps the squad together and respects D106. Show the same requirement at the border, on the minimap and on the full map.
4. If a member disconnects, keep checking the players still in the raid only after the disconnected player has left according to existing raid rules.
5. No temporary carry unlock: visiting does not permanently unlock a region. Players still complete their own main questlines.
6. Quests shared by a squad count for each eligible player under existing rules. A locked player can complete the prerequisite questline in the first region while a more advanced friend helps there.
7. Each reachable region keeps its own boss; a quest boss replaces only its own region's boss (D114). Extract from any reachable unlocked region (D115).
8. Check access on the server at launch and at the border. Extend the saved quest-line limit, currently **20**, before the number of regions and other questlines approaches it.

## 7. Hub flow and switching — proposal

**Return flow:** arrive at the plaza → store loot at the stash → sell to the trader or faction → salvage or exchange materials → Blacksmith or Researcher → claim contracts → prepare a loadout → Central Rift. Keep all major vendors and faction turn-ins in the plaza.

| Service | Proposed location and behavior |
| --- | --- |
| Stash, contract board | Near spawn, preserving the short route on return |
| General Store and neutral trader | Opposite sides of the camp, as planned |
| Salvage bench and Blacksmith | Together. Resolve the Blacksmith position: D180 pins it at `(58, 15)`, while `HubBlacksmith.Position` is `(65, 15)` |
| Alchemy and regional services | Add the proposed Alchemy table to an existing crafting area later, within the hub budget |
| Faction vendors | Five Realm wedges. Keep Rustline as the approved name of the Rust Lands district (D144). Keep Neon Spire's two factions separate |
| Researcher | Rustline–Lumenwild seam, as planned |
| Central Rift | One departure panel. Quick-Delve boards open the same panel and party |
| Homestead Isle | 14 Rift Anchors; return to the plaza with a clear route |

The older hub review reported Homestead Isle at z 370; current `HubLayout` places it at **z 315**, with slots on a ring of radius 102. Keep that built arrangement.

**Before switching V2:**

1. Central portal and vendors are present in code. Correct the budget tool's outdated entry and measure the actual V2 total, including the portal. Current projected V2 is **2,204 parts** and **130 transparent parts**; current hub is **2,759** and **133**.
2. Separate or hide overlapping class, departure and Convergence prompts. Hide the class prompt from players who already chose a class.
3. Check every existing service in V2: stash, store, trader, salvage, contracts, Blacksmith, Researcher, factions, class selection and Convergence.
4. Resolve the Blacksmith position by moving it to D180's pinned point.
5. Run hub budget and clipping checks. Keep D180's brightness values and client-only anchors.
6. Use the server-side Home movement from report 11 if the Home button is available. D180 allows the V2 switch before Personal Realms Phase 1, so do not make Personal Realms a new blocker.
7. Get sys_owner's phone and Xbox check, as the original hub decision requires. Keep the old layout available for rollback until that check passes.
8. Set the hub server size to **14** when plots ship; this is a lead setting.

## 8. Launch set — proposal

| Stage | Realms | Places |
| --- | --- | --- |
| Available foundation | Lantern's Rest and Rust Lands | Existing places only. Clear the Rust Lands blocker named in the Bible's current priority |
| Full initial launch, following D79 | Lantern's Rest, Rust Lands and Sundered Realm | **Owner decision required:** one new place for Sundered Realm, Ashgrove Keep first. Approval is required before creating it. |

If sys_owner does not approve that place, formally defer Sundered Realm and launch the two existing Realms. Fantasy classes would still play, but their own Realm would be missing. This is a clearly marked change from D79.

Do not combine Sundered Realm into an existing place as a workaround without testing: Lantern's Rest already uses **4,940** parts. D2 also makes each map its own place.

Wacky World follows after Rust Lands is confirmed live and sys_owner approves its place. Neon Spire remains post-launch. D83 approved a dedicated Rift Crossroads tutorial. That also needs owner approval for a place. If sys_owner does not approve it, a clearly marked alternative is to run the skippable tutorial in an existing map or the hub. Put later rift-storm variants inside existing maps unless the owner approves another place.

## 9. Conflicts found

1. Bible 4 and several parts of `maps_genres.md` still describe older separate maps; current code has merged Lantern's Rest and Rust Lands.
2. Bible 4 and `hub.md` still mention ring gates in their opening sections; D178 replaces them with one Central Rift Portal.
3. D143 refers to level gates from region tiers, while Bible 3.16, `LevelBands.luau` and rift-point rule R5 make levels guidance only.
4. Whisperwood, an unreleased tier 2 region, uses a date unlock and no main questline; D167 requires personal main-questline unlocks.
5. Enabling D167 on the currently open Forest Cabin and Rust Junction would remove existing access unless existing players are granted it.
6. The Dust Creek region's display name in its manifest is **Rust Lands**, the same as the Realm name.
7. D79 requires Sundered Realm for launch, but it has no place ID and creating a place needs owner approval.
8. The hub budget tool still reports the old gate-ring group as not built, although the central portal exists.
9. D180 pins the Blacksmith at (58, 15); code builds it at (65, 15).
10. Older hub rule D1 keeps locked-wedge vendors available at the fog line; newer D180 hides Neon Spire's vendors until that Realm unlocks.
11. The lead's material guidance calls the existing set 19 components and 5 essences; the inventory contains 14 ordinary components and 5 essences, 19 in total.
12. Region unlocks depend on completed questlines, but saved profiles retain at most 20 quest lines.
13. Bible 4 documents smaller sizes for the original maps than the current manifests: Slasher Town 400 × 400 versus a 500 × 500 region, and Dust Creek 480 × 360 versus a 600 × 450 region.

## 10. Recommendations

| Change | Timing |
| --- | --- |
| Refresh Bible 4 and hub descriptions after sign-off | First |
| Show favorite materials and unlock requirements on region cards; add regional materials, salvage and fixed exchange | First |
| Fix hub prompts, Blacksmith position and outdated budget entry; run owner check and switch V2 | First |
| Decide whether to approve the Sundered Realm place | Before formal launch |
| Write main questlines, preserve existing players' access, then enable D167 gates | Before adding the next region |
| Enable streaming and test one tier 2 region | Next |
| Release Wacky World after Rust Lands is live, if its place is approved | Later |
| Fill tiers 5–11 and release Neon Spire | Later |
| Add rotating variants inside existing maps | Later |

## 11. Open questions for the owner

1. **Launch set:** A. Approve one new place for Sundered Realm and launch three Realms under D79 (recommended under current decisions). B. Launch Lantern's Rest and Rust Lands only and defer Sundered Realm. C. Approve places for Sundered Realm and Wacky World together. D. Delay launch until all four non-Neon Realms are ready.
2. **Level gates:** A. D167 quest unlock controls access; levels are recommendations (recommended). B. Require both the quest unlock and the tier's minimum level. C. Require the quest unlock and allow entry two levels below the tier. D. Require only level, which would change D167.
3. **Mixed squads:** A. Every member must have access (recommended). B. Each member may cross individually. C. The leader's access lets the whole squad visit without permanent unlocks. D. Friends can visit; players added by party fill cannot.
4. **Existing players:** A. Preserve both already-open second regions for existing players (recommended). B. Preserve only regions each player has visited. C. Apply the new gates to everyone. D. Leave the second regions permanently open and gate only later regions.
5. **Stone:** A. Add Stone as proposed in report 06 (recommended). B. Keep existing materials and redesign stone builds. C. Use an existing material and change its appearance. D. Delay the decision and restrict new builds to wood and metal.

## Sources

1. Diablo IV — Wikipedia contributors. <https://en.wikipedia.org/wiki/Diablo_IV> (checked 2026-12-29).
2. Elden Ring — Wikipedia contributors. <https://en.wikipedia.org/wiki/Elden_Ring> (checked 2026-12-29).
3. Monster Hunter: World — Wikipedia contributors. <https://en.wikipedia.org/wiki/Monster_Hunter:_World> (checked 2026-12-29).
4. Hoxxes IV biomes — Deep Rock Galactic Wiki contributors. <https://deeprockgalactic.wiki.gg/wiki/Biomes> (checked 2026-12-29). Community wiki.
5. Destiny 2 — Wikipedia contributors. <https://en.wikipedia.org/wiki/Destiny_2> (checked 2026-12-29).

Checks skipped: phone and Xbox walkthroughs of maps and Hub V2; live measurement of travel times; economy simulation of proposed regional distributions; current state of the Rust Lands blocking change.
