# 20 — Cross-document consistency audit: conflicts across decisions, docs, code and research

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](../../games/extract/docs/DECISIONS.md). Building waits for signed-off specs.
>
> - **D289 Level cap 100 with prestige.** The character level cap **rises from 50 to 100 with the prestige update**, so the D203 gates at 70 and 100 can be reached. From that update this supersedes D60's tier-stepped cap; until then D60 holds. *Design note:* region tiers 8 to 11 still have no maps, so the progression and prestige specs must show how levels 51 to 100 are earned and paced.
> - **D290 Prestige resets all Realm upgrades.** Prestige resets **all Personal Realm upgrades, the Craft and Stash stations included**, and **refunds half their cost**. Higher recipes (D197) and storage upgrades (D231) wait until those stations are rebuilt. *Lead interpretation, pending owner change:* items stored in the Stash are **never lost**; while the Stash is unbuilt they are **withdraw-only** until it is rebuilt. Decorations and themes still stay (D203). *Design note:* the prestige spec must handle beginner protection (D190), the class-change price (D103), stat points and level-gated passive slots (D175) explicitly, say whether skills, trees and region unlocks survive, and define how the half refund is counted and rounded.
> - **D291 Squad access before parties.** Until parties ship, **every squad member needs region access**. Once parties ship, only the leader does (D215). **Party visits to a Personal Realm (D207) begin when parties ship.** Replaces the lead interpretation in D220 that applied both rules to queued squads. *Design note:* until parties ship, Realms stay Private.
> - **D292 Convergence reward outside the FP cap.** The Convergence's one-time FP reward is a **one-time milestone outside the 600 FP weekly cap** (D209). *Lead interpretation, pending owner change:* the D211 check keeps D29's existing "highest FP present on the server" rule, and the weekly cap applies before the genre multiplier, as D41 does for daily caps.
> - **D293 Reach of the 0.1% Legendary roll.** The 0.1% random Legendary roll (D227) covers **containers and elite or boss gear drops, not common mobs**. *Lead interpretation, pending owner change:* it rolls once per container and once per elite or boss gear drop, draws from a chosen pool of Legendary gear set in the loot spec, leaves named genre legendaries with region bosses (D71, D226), and excludes the tutorial.
> - **D295 Neon fallback.** *Lead interpretation, pending owner change:* the per-group Neon limit (D252) is **verified in phone tests**. If it is over budget, the hub **falls back to the whole-hub limit**.
> - **D296 Purchase recovery scope.** *Lead interpretation, pending owner change:* D276 means **keeping receipt IDs, preventing duplicate grants and restoring purchases** paid for but not received. Roblox does send a refund webhook, which corrects D276's note that games are not told; using it **needs an external endpoint later** and separate owner approval. Until then the owner reviews refunds. Rifters still cannot issue Robux refunds.
> - **D298 Hub crafting services.** *Lead interpretation, pending owner change:* which recipes are **"tier 1" is defined in the crafting spec**. **Salvage and repair stay at the hub.** The crafting spec also settles where Alchemy, level upgrades and quality enhancement happen; until then they stay where they are today.
> - **D300 Bound items stay with their owner.** *Lead interpretation, pending owner change:* **bound items cannot be picked up by squadmates**, and neither can premium items (D181). Ordinary items and gear still pass under D221. *Design note:* crafted gear counts as bound today, so this covers it too.
> - **D301 Carried squadmates' progress.** *Lead interpretation, pending owner change:* a squadmate carried into a locked region **earns quest progress but no region unlock**. They unlock that region only through their own main questline (D167). If the leader leaves, carried members finish the raid. The quests spec makes sure carried progress cannot by itself grant an unlock.
> - **D302 Conversion keeps saved stats.** *Lead interpretation, pending owner change:* weapon conversion (D224) **never lowers saved stats**. The D49 level clamp **applies only to new upgrades**, not to existing weapons on load. Converted items also stay wieldable by their current owners despite the D199 Combat gate.

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D185 New places approved.** New Roblox places are approved for **Sundered Realm** and the **Rift Crossroads** tutorial, keeping D79 and D83. The owner creates them in Roblox; APIs cannot create places. No other new place is approved.
> - **D188 Escalation overtime.** Rift Escalation (D169) overtime lasts **6 minutes with 3 tiers**, adopted after testing. Replaces the 15 minutes and 5 tiers set in code.
> - **D189 Extraction at collapse.** An extraction countdown that has **already started** still finishes when the Rift collapses.
> - **D190 Beginner protection extended.** Loadout protection for **levels 1 to 4** also covers **disconnects and Rift collapse**. Extends D90; loot found in the raid is still lost.
> - **D191 Stone.** Add **Stone** as a common material in every region. A narrow exception to D123's "no new material".
> - **D192 Phase 1 material total.** Personal Realm Phase 1 costs **285 material units** in total, with the same supply (the regional distribution proposed in research 06). This sets the total under D183 and replaces D182's 570 Scrap Metal; D182's Credit prices stay. The split per purchase is set in the crafting spec. *Design note:* 285 is about twice the 127 units the proposed supply was sized for, so pacing will be slower or drop rates need tuning.
> - **D193 Legendary essences.** Legendary crafting still needs an essence but accepts **any available essence**, so an unreleased Realm's essence (such as Rune Dust) cannot block it.
> - **D194 Hub material exchange.** A fixed, game-run **hub exchange at 2:1 value** is the fallback for missing materials: the player gives twice the value received. This is not player trading. *Design note:* bound booster Cloth, premium items and quest items stay excluded, as research 06 proposed and Bible 14 requires.
> - **D195 Chosen Blacksmith piece.** The player **chooses the Blacksmith piece before paying**, replacing random pieces.
> - **D196 Skill cap 100.** The skill cap is **100**, replacing 50. Epic stays at 60 and Legendary at 85 (D174).
> - **D197 Hub crafting is for beginners.** Hub crafting is limited to **beginner / tier 1 recipes**. Higher recipes need the **Personal Realm Craft station**. This replaces the card answer (hub recipes plus small perks later) and narrows D61 and D174's Hub Blacksmith as the station for all gear crafting. Which recipes count as tier 1 is set in the crafting spec. *(2026-12-29: see D298.)*
> - **D199 Combat skill gates gear.** **Combat skill limits which gear a player can wield**, up to Legendary at 85.
> - **D201 Resource generators only.** Of the old base generators, keep **capped resource generators only**. Credit generators are dropped. The cap and placement are set in the Personal Realm spec.
> - **D202 Class change resets the theme only.** A class change resets **only the Personal Realm theme**. Replaces the full base reset and 50% refund in D43 and D103; the rest of those rules stays.
> - **D203 One general prestige.** **One general prestige**, tied to the character, replaces Realm (base) prestige and its base tier 5 plus level 20 rule. Prestiges 1 to 5 open at character levels **15, 35, 50, 70 and 100**. Prestige **resets character level and Personal Realm upgrades**. *Lead interpretation, pending owner change:* decorations and themes stay. *Design note:* the live level cap is 50 under D60, so the level 70 and 100 gates wait until that cap rises; see the open items in research 24. *(2026-12-29: see D289.)* *(2026-12-29: see D290.)*
> - **D204 Prestige bonuses.** Each of the first five prestiges offers a **choice of bonuses that stack**. After the fifth, a player may prestige again **any time after level 15** to **swap one earlier bonus**, with no further stacking. Bonuses may raise **XP, skill XP, material yield and Credits**, plus **small combat stats capped at a few percent in total**. Bonuses **never** give FP. *Design note:* small combat bonuses count inside the combined caps (D232) unless the owner says otherwise; exact values come from the spec and simulation.
> - **D205 Theme unlocks.** A Personal Realm theme unlocks **after the player's first extraction in that Realm**. Defines D179's theme unlock.
> - **D206 Free theme switching.** Switching among unlocked themes is **free**.
> - **D207 Default visit privacy.** By default, **party members can visit** a Personal Realm (the Party setting of D179's Phase 2 privacy). *(2026-12-29: see D291.)*
> - **D209 Weekly FP cap.** FP is capped at **600 per faction per week**. Rank thresholds stay. *Design note:* under D41 caps apply before the genre multiplier unless the spec and owner settle otherwise. *(2026-12-29: see D292.)*
> - **D210 Genre FP multipliers.** The D41 genre FP multipliers go live **after the FP cap and a simulation**.
> - **D211 Convergence faction requirement.** The Convergence requires **any three factions at rank 4**, replacing every open faction. Hidden factions still never count (D52). *(2026-12-29: see D292.)*
> - **D214 Region locks apply to everyone.** When quest-based region locks (D167) turn on, they apply to **everyone, existing players included**. *Lead interpretation, pending owner change:* show a one-time notice explaining why.
> - **D215 Leader access for squads.** **Only the squad leader** needs region access for the squad to enter. Narrows D167's per-player Drop Select for squads. *(2026-12-29: see D291.)* *(2026-12-29: see D301.)*
> - **D218 Contract rewards.** Offer **more contracts with smaller rewards** inside the income caps, rather than one consolidated daily and weekly payout per faction.
> - **D219 Class pick waits for the new hub.** The required class pick (D65) **waits for the new hub** (Hub V2).
> - **D220 Invites and parties after launch.** **Friend invites and parties both come after launch.** Keeps D143 and defers D178's invites. *Lead interpretation, pending owner change:* until then co-op squads form only through the matchmaking queue, and D207 and D215 apply to queued squads. *(2026-12-29: see D291.)*
> - **D221 Dropped items.** **Any squadmate can pick up** items a player drops, as today. This is an exception, inside a raid, to the no-transfer rule; there is still no trading system. *(2026-12-29: see D300.)*
> - **D222 Phone layout.** The phone raid layout has **eight action buttons**, with **Character and View at the top right**.
> - **D223 Controller utility layer.** Extra controller actions go on **hold RB**; the camera toggle **stays on the D-pad** (D-pad Down). This is an exception to Bible 9's rule against world actions on the D-pad. Skills stay on hold LB (D45).
> - **D224 One gear system.** **Convert all weapons** to the new gear system. Replaces Bible 3.6's note that existing weapon instances stay as they are. Item ids stay permanent (D15). *Lead interpretation, pending owner change:* the migration must not lose or weaken saved items. *(2026-12-29: see D302.)*
> - **D225 Gear drops on top.** Gear drops are **added on top of current loot**. *Design note:* needs an economy simulation.
> - **D226 Legendary gear sources.** Legendary gear drops from **region bosses and Legendary Rift Challenges**. Named genre legendaries stay with region bosses (D71).
> - **D227 0.1% Legendary chance.** Some Legendary loot also has a **0.1% chance on loot generation or gear drops**. Which items and sources qualify is an open item (research 24). *(2026-12-29: see D293.)*
> - **D228 Blacksmith level upgrade cost.** Each Blacksmith item-level upgrade costs **10% of the crafting price**.
> - **D229 Quality enhancement.** The Blacksmith can **enhance gear to the next quality tier**. Cost depends on the current quality. An attempt **can fail**, and failure can **degrade or break** the item; those chances rise with quality. *Lead interpretation, pending owner change:* "break" means broken but repairable (D46), not deleted, and failure protection is never sold for Robux.
> - **D232 Higher damage cap against mobs.** The combined damage cap is **raised against mobs only**, an exception to the caps kept by D169. *Lead interpretation, pending owner change:* +25% against mobs; bosses stay at +15% and the damage-taken cap is unchanged.
> - **D233 Ambush limit.** Ambush damage has a **separate limit of up to 1.75x**, outside the combined damage cap. Replaces Bible 3.2's placement of ambush inside the combined caps.
> - **D235 Shared mob limit.** Each map has **one shared mob limit** for ambient and challenge mobs.
> - **D236 First paid set.** The first paid set is **cosmetics and emotes**. Every product stays off until sys_owner approves it (D181).
> - **D237 Prices.** Boosters cost **49 / 99 / 149 Robux** by tier. Cosmetics keep the proposed **49 to 99 Robux**.
> - **D238 Later boosters.** Later boosters are **Tier I only, with daily caps**. The cap values are set in the Robux spec.
> - **D239 Storage and squad boosters later.** **Extra storage and squad boosters** may both be sold later. Replaces Bible 14's "selling stash space is not approved". *Lead interpretation, pending owner change:* keep paid storage modest so it is not pay-to-win; squad boosters cover XP and resources only, never FP.
> - **D240 Free boosters and cosmetics.** Every player gets **one free tier I XP booster and one free tier I resource booster each week**, plus **one free cosmetic each month**.
> - **D246 Events and challenges.** **One Rift Challenge** may appear alongside a rare event.
> - **D251 Per-region part limits.** Map part limits become **per region, set after phone tests**. Current whole-map limits hold until then.
> - **D252 Hub Neon per group.** The hub's **40-Neon limit applies per group**, as `hub_budget` counts it, replacing the whole-hub reading. *Design note:* watch phone performance. *(2026-12-29: see D295.)*
> - **D253 Interior part limit.** The Personal Realm interior part limit is **set after phone tests**.
> - **D256 Faction rank cosmetics.** Faction ranks give the **cosmetic rewards proposed in research 09**, especially at rank 4.
> - **D257 Faction rank gear and Credits.** Faction ranks also give **access to better faction loot and gear**, **faction-tied gear rewards** and **Credits on rank up**. *Lead interpretation, pending owner change:* rank-up Credits stay inside the income caps, and these rewards give no FP. *Design note:* D179's cosmetic-only limit still covers Personal Realm rank rewards.
> - **D258 New maps mid-Convergence.** If maps are added while a player is in Convergence chapter 1, **any maps count, up to the same number** required when they started.
> - **D260 PC controls.** On PC, **left click hits**, **right-drag turns the camera** and **E is Use**. Replaces E as Hit and the earlier rule that mouse buttons stay free. The owner's first idea of right click to hit (t417u) is superseded by this answer.
> - **D262 Accessibility settings.** Add **text size** and **reduced motion** settings.
> - **D272 Community goals.** Community goals use a **global counter with cosmetic rewards**. This needs cross-server storage; targets still need owner approval (D125).
> - **D276 Automated purchase recovery.** The owner chose to **automate refunds first**. *Lead interpretation, pending owner change:* Roblox handles Robux refunds and does not tell games, so this means keeping receipt IDs, automatically preventing duplicate grants, and letting players restore purchases they paid for but did not receive. *Design note:* Rifters cannot issue Robux refunds itself, but `monetization-tech.md` records that Roblox sends a Transaction Refunded webhook, which would need an external endpoint and separate approval. Whether that counts as the automation wanted is an open item (research 24). *(2026-12-29: see D296.)*
> - **D277 Audio sources.** Allowed audio is **Pro Sound Effects plus original sounds**, widening D13.

**Target file:** `docs/research/20-cross-document-consistency-audit.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `485486c`, Game Bible rev 49, decisions D1–D181 and research reports 01–19. This report responds to sys_owner's request for a full research pass. New features remain on hold until sys_owner signs off.

## Summary

- **124 distinct entries:** merging duplicates reduced 197 collected findings to 122, and checking the lead notes added 2 more.
- **36 entries need sys_owner**, grouped into **18 distinct questions**. The lead can resolve the other **88** using existing decisions or by correcting documentation.

- Specs can be written now for loss protection, save preservation and other work already settled by owner decisions. Specs for new places, materials, region gating and Personal Realm progression should wait for the marked owner answers.
- Personal Realm purchases are now built on current main, but all ten purchases still charge Scrap Metal. This makes the material-matching correction more urgent.

## 1. Scope and precedence

Read [1, 2, 3]: the Game Bible and its current sections, the decision log and relevant decisions, the topic documents cited below, current code at the cited locations, and all 19 reports. Reports 01–18 are published in the repository; report 19 was read as a submitted draft. Each entry in the running conflict collection, RC-01 through RC-197, was checked against these sources. No entry was fully resolved by the latest main; two related entries changed: Personal Realm purchases shipped, and the economy simulation added a limited Personal Realm scenario.

Proposed precedence:
1. **Owner decisions determine intended design.** A later owner decision replaces an earlier one only where it changes it. The owner's 2026-12-29 rulings apply even where they still need to be copied into the decision log.
2. **Code establishes what is currently built.** A mismatch between code and an owner decision is a defect or unfinished feature, not a new design approval.
3. The Bible summarizes current approved design; topic documents provide detail.
4. Research reports are proposals and do not change canon until approved.

Keep decision records with a status and a pointer to the decision that replaced them; the MADR template uses exactly this kind of status and supersession field [4]. RFC 8174 retains the distinction in RFC 2119 between required, recommended and optional requirements [5]; use the same distinction for levels, which are recommended ranges, and quest completion, which gates regions under D167.

## 2. What ships today versus what the docs say

| Area | Current main | Authority and documentation |
| --- | --- | --- |
| Raids | Two registered maps; escalation continues after the base timer | D143 and D169; Bible 2 still shows immediate timeout loss |
| Player safety and saves | Profile v10; approved loss-protection features not found as working raid systems | D63, D88–D90, D127; Bible 3.11 |
| Combat and progression | Older active-slot gates and a skill cap of 50 | Later D174 and D175 |
| Personal Realms | Ten server-handled purchases now exist, all using Scrap Metal | D179 and owner rulings of 2026-12-29 |
| Quests and regions | Quest data exists, but no main lines are assigned to unlock regions | D167; Bible 3.13 |
| Premium | Catalog remains disabled | D181; Bible 14 |

## 3. Reference comparison: verified facts

| Source | Verified fact | Use for Rifters (opinion) |
| --- | --- | --- |
| MADR decision template | Records include a status, date, decision-makers and a way to mark a record as superseded by another [4] | Mark replaced decisions and point each revised Bible section to its governing decision |
| RFC 2119 and RFC 8174 | Define distinct meanings for mandatory, recommended and optional terms in requirements [5] | Separate hard access rules from recommendations in build specs |

## 4. Conflicts found

Bare document filenames are in `games/extract/docs/`; research report numbers refer to `docs/research/`. Code references name the file and, where useful, its function or data. "Lead" means the existing owner decision or a straightforward documentation correction settles the fix. "sys_owner" links to a question in section 5. RC numbers preserve traceability to the earlier findings.

| ID | Topic | Documents and discrepancy | Proposed resolution | Decides |
| --- | --- | --- | --- | --- |
| CA-01 (RC-01) | Pitch | Bible 1 still opens with "horror-leaning"; D169 makes active combat central | Rewrite Bible 1 as co-op action-loot extraction; keep horror in Lantern's Rest | Lead |
| CA-02 (RC-02, RC-04) | Older design | `design.md` §1 tells players to avoid hunters and gives 5–15 minute raids; §2 and opening describe Dev as private and prioritize PC; Bible 1 and 2 differ | Update current guidance to D169, 10–12 minute base raids, public Dev and Android/Xbox first; mark historical text | Lead |
| CA-03 (RC-03, RC-66, RC-117) | Map layout and availability | Bible 4 and `maps_genres.md` §1 and §6 retain separate-map plans; `MapList.luau` joins Forest Cabin and supports merged regions. Bible Current priority says Rust Lands is blocked, while its map is registered | Document registered merged maps; clarify with the lead whether "blocked" means a release condition rather than absence from Dev | Lead |
| CA-04 (RC-05, RC-11, RC-174) | Loss protection | Bible 2 and 3.11 and D63, D88–D90, D117 require Safe Pocket, Camp Kit and loadout protection; none was found as a working raid system | Build all three before the tutorial depends on them; keep them free | Lead |
| CA-05 (RC-06, RC-08, RC-15) | Raid timeout description | Bible 2 diagram and `places/maps/README.md` "Manifest" describe immediate loss at timeout; Bible 3.1, D169 and `RaidManager.luau` escalation continue the raid | Document escalation and the later collapse consistently | Lead |
| CA-06 (RC-07) | Priority and status | `status.md` opening is a Dec 8 snapshot; Bible Current priority puts purchase work next, while sys_owner's Dec 29 research direction holds new features | Refresh status from code; record the hold and release it only after owner sign-off | Lead |
| CA-07 (RC-09) | Escalation length | D143 sets 10–12 minute raids; `RiftEscalation.luau` adds escalation before collapse, allowing up to 26–27 minutes on registered maps | Treat 10–12 minutes as the base phase and ask owner to approve escalation and its limits | sys_owner — Q02 |
| CA-08 (RC-10) | Backpack prices | Bible 3.1 gives 500 Credits × current level; `economy.md` §6 and `Shop.luau` use the owner-approved 2,000 / 3,950 / 5,900 Credits | Correct Bible 3.1 to the approved live prices | Lead |
| CA-09 (RC-12, RC-13) | Raid timer source | `rift_points.md` opening says no gameplay code exists and §5 uses the entry region for the timer; `RaidManager.luau` uses the map value. Forest Cabin lists 600 s versus 720 s for its map; fallback is 900 s | Use one map-level timer, correct region data and docs, and set the fallback within D143's range | Lead |
| CA-10 (RC-14) | Landing | Bible 2 says players currently land at a random spawn; Bible 3.17 and rift-point code allow a chosen point | Correct Bible 2 to describe chosen rift points | Lead |
| CA-11 (RC-16) | Protection on disconnect | D90 returns protected loadouts after death; Bible 3.11 also describes loss on disconnect and later collapse | Ask owner to confirm the same protection for disconnect and collapse for levels 1–4 | sys_owner — Q02 |
| CA-12 (RC-17, RC-165) | Combat versus hiding | Bible 3.2 calls weapons escape tools; `TutorialHints.luau` and parts of D117 emphasize hiding; D169 makes combat central | Update weapon wording and tutorial beats toward combat, dodging and banking; retain optional stealth | Lead |
| CA-13 (RC-18, RC-72, RC-152, RC-172) | Active skill slots | D62, Bible 3.15, `classes.md` §4 and `ClassKits.luau` open slots at 1, 5, 15 and 25. D175 starts three signature skills and a Movement slot at level 1 | Apply later D175 to code and docs; keep passive gates from D175 | Lead |
| CA-14 (RC-19) | Ambush and damage cap | Bible 3.1 and 3.15 place damage inside combined caps; report 03 records ambush multipliers up to ×1.75. The interaction is unspecified | Keep the existing caps unless owner approves a written exception; specify calculation order | sys_owner — Q03 |
| CA-15 (RC-20) | Class resource gain | D171 and Bible 3.1 build resources from landing hits, dodging or parrying; report 03 finds Build & Spend pools gain from skill strikes and dodges only | Make basic landed hits also build resources, within existing limits | Lead |
| CA-16 (RC-21, RC-167) | Launch classes | Bible 3.12 and 3.19 retain D86's six-class summary; D129 adds two Rust Lands classes for eight | List all eight launch classes in both sections | Lead |
| CA-17 (RC-22) | Classes status | `classes.md` opening says no class code exists; class kits and storage exist | Replace the stale status sentence | Lead |
| CA-18 (RC-23, RC-123) | Sundered Realm at launch | D79 requires fantasy classes and Sundered Realm for launch; `MapList.luau` registers only two maps and Sundered Realm has no place ID | Ask owner to approve creating its place before launch registration | sys_owner — Q01 |
| CA-19 (RC-24) | Cooldowns | `progression.md` §4 describes 60–150 s active-skill cooldowns; `ClassKits.luau` uses 10–40 s under the newer class direction | Document current class-kit cooldowns as the baseline | Lead |
| CA-20 (RC-25) | Dodge protection | D169 gives dodge invulnerability; `Movement.luau` sets a Dodging attribute for that window, but no corresponding damage prevention was found | Implement server-side protection during the existing dodge window and add a test | Lead |
| CA-21 (RC-26, RC-47, RC-48) | Stealth and gear affixes | Bible 3.1, 3.6 and 3.15 specify Stealth XP, stealth affixes and shared Resource affixes; report 03 and report 05 found these awards or combat effects missing or incomplete | Implement Stealth XP and the approved affixes before enabling dependent gear drops | Lead |
| CA-22 (RC-27) | Combined caps | Bible 3.15 says caps cover all sources; `progression.md` §4 counts wards separately; additional gear caps exist only in code | Keep combined caps as written by D169 and record any proposed exception before shipping it | sys_owner — Q03 |
| CA-23 (RC-28, RC-168) | Class picker | Bible 3.12 and D65 require a class pick; `HubClassDais.luau` depends on Hub V2, and no server caller binding it or its deployment check was found | Bind the dais and enforce the check; provide the picker in the current hub only if owner agrees | sys_owner — Q18 |
| CA-24 (RC-29) | Boss knockdown loop | D69, D70 and D108 replace the old D31 knockdown and death rules; report 04 found the built loop still follows D31 | Bring boss knockdowns, revivals and respawns into line with the later decisions | Lead |
| CA-25 (RC-30) | Squad scaling and leaders | D85 sets squad boss-health scaling; D97 and D98 set elite leaders and followers; Bible 3.16 still calls the multiplier open; report 04 found behavior missing | Record +25% per additional member in Bible 3.16 and implement scaling and leaders | Lead |
| CA-26 (RC-31, RC-190) | Elite creatures | Bible 3.3, D77 and `glossary.md` "Elite" describe advanced variants; D124 requires new related creatures. Challenge elites still copy mobs | Use D124 in docs and glossary; give temporary copies distinct names and replace them with related creatures | Lead |
| CA-27 (RC-32, RC-33, RC-34, RC-35, RC-171) | Roster and known gaps | Bible 5 and 15 retain outdated Thornmother, elite appearance, Wacky World data, Rust Lands boss and tutorial entries; later D117, D124, D133, D134 and D139 and current roster data supersede them | Refresh those sections to the current decisions and distinguish built data from released content | Lead |
| CA-28 (RC-36) | Warden | D114 and D130 require a region boss for Rust Junction, the Warden; `dust_creek/src/map/regions/rust_junction.luau` has only a stand-in | Build and place the Warden before treating Rust Junction as complete | Lead |
| CA-29 (RC-37) | Enemy level bands | Bible 3.16 says enemies never leave their region's band; `EnemyLevelService.luau` allows escalation above it under D169 | Document escalation as the explicit exception and keep normal rolls inside the band | Lead |
| CA-30 (RC-38, RC-40, RC-138) | Mob caps and events | Bible 3.4 sets mobile mob caps; `MobDirector.luau` and challenge spawning use separate limits, and regional manifest caps are not the top-level values read by the director; `quests.md` §7 differs on event overlap | Use one shared mob cap, respecting the lower regional cap where present; define event overlap | sys_owner — Q04 |
| CA-31 (RC-39) | Boss damage | Bible 3.3 and 3.16 cap boss damage at 60 per hit; D69 allows revived bosses up to 80 | State the base cap and the D69 revival exception together | Lead |
| CA-32 (RC-41) | Boss loot shares | Bible 3.6 and D105 set boss loot by tier; `KillerLoot.luau` gives loot to the top damage dealer for every boss | Implement D105 and rerun the economy simulation | Lead |
| CA-33 (RC-42) | Legendary gear | D71 and Bible 3.6 reserve genre legendaries for region bosses; report 05 found generic gear rolls can produce Legendary gear from ordinary containers | Restrict Legendary gear to region bosses | Lead |
| CA-34 (RC-43) | Weapon durability | D46 and Bible 3.2 keep broken weapons repairable; report 05 found catalog weapons deleted when broken. `gear.md` §1 says every swing costs durability; `Melee.luau` applies wear after a hit | Preserve broken catalog weapons as repairable; document the actual wear trigger unless owner changes it | Lead |
| CA-35 (RC-44, RC-45, RC-46) | Parallel gear systems | Bible 3.2, 3.6 and D49 define weapon caps by rarity; report 05 found both gear systems capped at 50, three newer bases without melee definitions, saved newer gear described as unsaved, and gear drops disabled | Unify inventory and enforce D49 without losing items; fix comments; complete melee definitions and migration before enabling drops | Lead |
| CA-36 (RC-49) | Golden Railroad Spike | D101, D126 and Bible 3.6 assign the Golden Railroad Spike to the Trapper; no such item was found in current shared code | Add the item with the approved value of 1,250 Credits and Trapper source | Lead |
| CA-37 (RC-50, RC-61) | Loot documentation | `loot_layers.md` opening and `gear.md` §6 retain unbuilt-status text; `loot_layers.md` §2 differs from `ItemDb.luau` on several component values and rarities | Update implementation status and reconcile values against current items, recording any intentional balance change | Lead |
| CA-38 (RC-51, RC-52) | Loot and container models | Bible 3.6 requires recognizable loot models; report 05 found gear drops using a Neon cube. Bible 3.5 lists eight containers; `containers.md` "Lootable containers" adds the fantasy reliquary chest and has older counts | Replace gear cubes with primitive models; list all container types and current counts | Lead |
| CA-39 (RC-53) | Additional gear loot | Bible 3.5–3.6 limit added loot and keep economy caps; report 05 found gear drops would be added on top of normal rolls | Enable gear only with replacement of existing rewards, after simulation | sys_owner — Q05 |
| CA-40 (RC-54, RC-57) | Personal Realm materials | Current `BaseRules.luau` now implements ten Personal Realm purchases, all charging Scrap Metal. Both earlier Trophy Pedestal options also mismatch marble. The owner's 2026-12-29 rule requires costs to match visible materials | Record the owner's material and price rulings in the decision log; change recipes to matching materials and preserve or compensate existing purchases | sys_owner — Q06 |
| CA-41 (RC-55) | Blacksmith materials | Bible 3.18–3.19 describe Blacksmith crafting; report 06 found rarity-only costs, random base pieces and Rune Dust requirements for Legendary gear while no fantasy map is registered | Let players choose the base piece and use matching materials; make Legendary crafting depend on available materials | sys_owner — Q06 |
| CA-42 (RC-56) | Stone | D123 previously said no new material would be added; report 06 and report 12 propose Stone because marble, slate and foundations need it under the newer material rule | Ask owner to approve a narrowly defined Stone material in every region | sys_owner — Q06 |
| CA-43 (RC-58, RC-59, RC-60) | Regional material drops | Bible 3.6 defines loot layers; report 06 found little direct Lumber, reduced components after layer composition, and essence weights of zero beside separate boss finish loot | Tune the composed result, give every region some of each common material, and document actual essence sources | Lead |
| CA-44 (RC-62) | Salvage | D50 and Bible 3.18 allow salvaging broken crafted gear; report 06 found a Blacksmith salvage path that accepts unbroken pieces | Enforce D50 on that path | Lead |
| CA-45 (RC-63) | Research and crafting stations | D47 and D48 describe research-only blueprints and a temporary workbench; Bible 3.18 and D174 broaden blueprint discovery and make the Blacksmith the gear station | Update older passages to D174, citing it as the replacement | Lead |
| CA-46 (RC-64, RC-70) | Skill cap | `SkillLevels.luau` caps skills at 50, and Bible 3.14 cites cap 50; D174 and Bible 3.15 set Epic at 60 and Legendary at 85 | Raise the skill cap to 100 while preserving the long, slow curve and existing levels | sys_owner — Q07 |
| CA-47 (RC-65, RC-103) | Personal crafting stations | D174 makes the Hub Blacksmith and later Base Forge the gear station; D179 lets upgraded personal stations unlock higher-tier recipes; report 10 recommends avoiding home-only requirements | Keep every essential recipe available at the hub and define personal-station benefits within D174 | sys_owner — Q07 |
| CA-48 (RC-67) | Material exchange | Bible 3.7 and 14 prohibit player trading; report 06 records lead guidance mentioning trading for fallback materials | Use only a fixed, server-operated hub exchange; record its separate approval | sys_owner — Q06 |
| CA-49 (RC-68, RC-183) | Cloth booster | D181 and Bible 14 allow fixed bound Cloth; report 06 and report 18 note that material-matched costs make Cloth useful for fewer builds | Keep D181 and show compatible recipes before purchase | Lead |
| CA-50 (RC-69, RC-77, RC-84) | Reward taper | D142 permanently disables taper on the highest live tier; Bible 3.16, `enemy_levels.md` §6 and `progression.md` retain temporary D64 wording; report 07 found raid and contract code still applying taper | Apply D142 to code and all three documents without changing other taper rules | Lead |
| CA-51 (RC-71) | Combat skill requirements | D174 assigns the rarity ladder to Smithing and Alchemy; `SkillLevels.luau` also puts Combat on that ladder and uses it for wielding | Remove the unsupported Combat wielding requirement without removing existing player levels | Lead |
| CA-52 (RC-73) | Foraging and skill XP | `SkillLevels.luau` limits Foraging to fridges; Bible 3.15 makes skills broad and slow; report 08 found skill XP assumptions and herb unlocks inconsistent | Add equivalent foraging sources for each Realm and align XP documentation and simulation | Lead |
| CA-53 (RC-74) | Wits |  Bible 3.16 and 3.3 keep telegraphs unchanged; report 08 found `progression.md` §3.1 both saying this and describing earlier tells from Wits | Remove the Wits telegraph change; keep Wits for searching and minimap detection | Lead |
| CA-54 (RC-75) | Character level cap | D60 and Bible 3.15 define when the character cap rises; `enemy_levels.md` still calls a later rise a separate decision; `progression.md` §2 retains old curve wording | Align both documents with D38 and D60 | Lead |
| CA-55 (RC-76) | Stat points | D39 and Bible 3.15 allow 2 or 3 stat points per level by class; report 08 found differences in implemented grants | Implement D39 as documented and verify combined caps; this is recorded as a balance check, not a new rule | Lead |
| CA-56 (RC-78) | Economy simulation | Bible 3.7 says `economy_sim.luau` models all sinks. Current main adds an end-of-run Personal Realm purchase scenario, but Blacksmith and several other systems remain missing | Extend the simulation and list uncovered systems in Bible 3.7 until then; partially improved, still open | Lead |
| CA-57 (RC-79, RC-102) | Overflow storage | `base_plots.md` §6 and `economy.md` §12 describe automatic sale after 72 hours; Bible 3.11 and report 07 preserve overflow in a crate | Preserve overflow until the player chooses, following Bible 3.11 | Lead |
| CA-58 (RC-80, RC-85, RC-136) | Item loss at limits | Bible 3.11 protects extracted items; report 07 and report 13 found clamping on load, General Store purchases charged before checking limits, and quest rewards discarded when full; weekly gear cap checks only weapons | Check capacity before charging, preserve excess in overflow, and apply weekly limits to all gear types | Lead |
| CA-59 (RC-81, RC-94) | Old base design | Bible 3.7 and 3.14 and `base_plots.md` §1–12 retain tycoon bases, generators and a 45,000-Credit template; D179 and current Personal Realm prices define a different system | Rewrite current base sections around D179 and move tycoon rules to a marked historical section | sys_owner — Q08 |
| CA-60 (RC-82) | Blacksmith upgrade cost | Bible 3.18 describes upgrades; report 07 found higher-level upgrades much more expensive than crafting new gear | Adopt report 07's proposed upgrade price only after owner approval and simulation | sys_owner — Q05 |
| CA-61 (RC-83) | Experience formula | Bible 3.7 still gives the square-root formula as current; D38 and current progression use the approved per-level curve | Describe D38 as current and remove the old formula | Lead |
| CA-62 (RC-86, RC-91) | FP pacing | Bible 3.8 requires slow faction progression; report 09 simulation reached Gilded Oath rank 5 on median day 7, and report 06's extra components could add FP through sales | Simulate component changes and propose a cap; do not add FP sources without owner approval | sys_owner — Q09 |
| CA-63 (RC-87, RC-88, RC-176) | Ashfall Union | Bible 3.8 and D120, D132, D136 merge two factions into Ashfall Union; quests, hubs and the Convergence in `Evolution.luau` still count old records separately, paying 300 FP instead of 150 | Treat Ashfall Union as one visible faction for unlocks, rotations and rewards; preserve internal IDs and earned FP | Lead |
| CA-64 (RC-89) | Genre matrix | D41 and Bible 3.19 define a genre multiplier; report 09 found `GenreMatrix.luau` used by simulation but not live rewards | Enable only after capped simulation and owner sign-off on any FP effect | sys_owner — Q09 |
| CA-65 (RC-90) | Faction documentation | `factions.md` opening and §4 describe one implemented faction and six stubs and retain old logo wording; Bible 3.8 lists seven faction records | Update faction documentation to six visible factions in five Realms and the D164 logo | Lead |
| CA-66 (RC-92) | Faction rank rewards | D34 and Bible 3.7 allow existing faction shops to sell gear; D179 makes new Personal Realm rank rewards cosmetic; report 09 found rank 4 unlocks no shop offer | Retain existing D34 shops and add new Personal Realm rewards only as cosmetics | sys_owner — Q09 |
| CA-67 (RC-93, RC-159, RC-187) | Transfers through dropped items | Bible 3.7 and 14 forbid trading; `faction-shops.md` §4 allows squadmates to pick up dropped bound weapons, and live dropped items can be collected by teammates | Let only the original owner retrieve discarded items; always protect bound and premium items | sys_owner — Q10 |
| CA-68 (RC-95, RC-96) | Class change and prestige | D43 and D103 reset the base on class change; D179 ties themes to Realms. Bible 3.15 requires base tier 5 for prestige, while Personal Realms have three clearing tiers | Keep current class-change rules with a clear confirmation; ask owner whether to preserve Personal Realms and defer prestige | sys_owner — Q08 |
| CA-69 (RC-97, RC-104) | Personal Realm themes | D179 ties themes to unlocked Realms; new `BaseRules.luau` accepts any known theme for free, and the cited Realm-unlock decisions do not define that unlock. Earlier reviews differ on switching fees | Define Realm unlocks, enforce them on the server, and allow free switching among unlocked themes | sys_owner — Q08 |
| CA-70 (RC-98, RC-122, RC-173) | Display names | `PlotState.luau` uses hub district names as Realm names; `dust_creek/src/map/Manifest.luau` names its region Rust Lands; class cards retain old base templates | Show approved Realm and region names and Personal Realm descriptions; preserve internal IDs | Lead |
| CA-71 (RC-99) | Displayed trophies | D179 limits the exterior diorama to one or two featured trophies; players can buy six pedestals, but report 10 found only the featured trophies displayed | Show all purchased pedestals inside the Personal Realm; keep the exterior diorama to featured trophies | Lead |
| CA-72 (RC-100, RC-112) | Personal Realm movement | D179 describes a client-rendered island and D180 client-only anchors; Bible 11 requires server authority. Report 10 and report 11 found client-controlled entry and return | Server validates and performs entry and return and provides a safe server-side floor, while retaining client rendering | Lead |
| CA-73 (RC-101, RC-110, RC-111) | Saving unknown and base data | Bible 3.11 and D56 require safe profile migrations; `Stash.luau` does not fully validate base and progress data, and report 11 found newer-version and unknown data could be lost | Preserve unknown and newer fields, validate limits without deleting items, and add migration tests before premium saves | Lead |
| CA-74 (RC-105, RC-107, RC-108, RC-116) | Art and part budgets | Bible 3.14, 6 and 7 list hub budgets and measurements; `hub_budget.luau` uses separate group limits and retains an old gate check. Bible 7 sets whole-map caps; report 11 found differing regional proposals and no Personal Realm interior budget | Keep current whole-map caps; ask owner how the hub Neon cap applies and define an interior budget within existing constraints | sys_owner — Q11 |
| CA-75 (RC-106) | Streaming | D115 and Bible 4 require neighboring regions to stream; the hub project enables streaming, but raid map project files do not specify it | Add and test streaming settings in existing raid map projects | Lead |
| CA-76 (RC-109) | Profile version plan | Bible 3.11 plans v11–v13; current `Stash.luau` remains v10 and stores newer gear, progress and base fields as optional data | Use one documented combined migration that preserves all current fields | Lead |
| CA-77 (RC-113, RC-114) | Anti-cheat records | `anticheat.md` "How a request is checked" says all server events use the central wrapper; several services bind their own. Its opening says bad-argument flags persist, but `Stash.luau` flag list omits them | Route handlers through the shared wrapper or document exceptions; persist the documented flag | Lead |
| CA-78 (RC-115, RC-197) | Phone rendering | Bible 1 and 7 require readable Android play; raid lighting uses high-quality settings, and `LootFx.luau` disables loot effects on minimal graphics | Measure on Android and Xbox before changing defaults; make loot models readable without effects | Lead |
| CA-79 (RC-118, RC-124, RC-162, RC-164, RC-189) | Central portal and obsolete gates | Bible 2, 4 and 6, `hub.md` §3, hub tour text and `glossary.md` retain gateway rings; D178 uses one Central Rift Portal. `hub_budget.luau` still checks the old gate ring | Update docs, glossary, tour and budget checks to the central portal; retain five Realm districts | Lead |
| CA-80 (RC-119) | Level gates | D143 says level gates come from region tiers; Bible 3.16 says levels are guidance; later D167 sets personal questline unlocks | Use D167 for access and treat level bands as recommended ranges | Lead |
| CA-81 (RC-120, RC-131) | Main questline unlocks | D167 and Bible 3.13 require main questlines; `RegionUnlocks.luau` assigns none, and `sundered_realm/src/map/Manifest.luau` gives Whisperwood a date unlock | Assign and build main questlines before enabling gates; replace Whisperwood's date unlock | Lead |
| CA-82 (RC-121, RC-128, RC-158) | Existing access and parties | D167 unlocks regions personally; Forest Cabin and Rust Junction are currently open. Report 12 found a saved-quest limit, and report 15 found party selection does not check each member's unlocks | Preserve completed unlocks permanently and require every party member to have access; ask owner about existing players | sys_owner — Q12 |
| CA-83 (RC-125) | Blacksmith position | D180 pins the Hub Blacksmith at (58, 15); report 12 found it built at (65, 15) | Move it to D180's approved position unless the owner approves another | Lead |
| CA-84 (RC-126) | Locked Neon Spire vendors | D40, Bible 3.8 and older hub rules keep fog-line vendors available; D180 hides Neon Spire vendors until unlock | Apply later D180 and update older text | Lead |
| CA-85 (RC-127, RC-141) | Material terminology | D123 defines Scrap as Scrap Metal; `quests.md` §4 both states this and asks for confirmation. Report 12 records a count treating 14 components plus 5 essences as 19 components | Record Scrap = Scrap Metal as settled; describe the set as 14 components and 5 essences | Lead |
| CA-86 (RC-129) | Map dimensions | Bible 4 lists original map sizes; current manifests contain larger regions, such as Slasher Town at 500 × 500 | Update Bible 4 to current region dimensions, or mark the old values as historical | Lead |
| CA-87 (RC-130, RC-135) | Quest runtime and docs | Bible 3.13 defines quest objectives; report 13 found no raid runtime starting objectives or committing progress, while parts of `quests.md` still describe systems as absent | Connect objective start and extraction commits; update quest documentation to actual state | Lead |
| CA-88 (RC-132) | Main-line faction requirement | D167 makes region access personal through main questlines; report 13 found the intended Lantern Wake finale requires faction rank 2 | Remove the faction-rank gate from the main line or move that condition to optional rewards | Lead |
| CA-89 (RC-133, RC-134, RC-142) | Contract rewards | D110, D118 and Bible 3.13 define replacement rewards within caps; report 13 found old faction quests still offered, smaller fixed contract rewards, and mismatched finale item values | Replace old slots through the approved contract system and simulate consolidated rewards | sys_owner — Q13 |
| CA-90 (RC-137) | Squad leader time quest | D166 and Bible 3.1 give priority to the squad leader; report 13 found the raid server uses join order | Pass the server-verified leader to the raid and apply D166 | Lead |
| CA-91 (RC-139) | Region-specific quests | Bible 4 and 3.13 distinguish regions; report 13 found Forest Cabin quest steps count anywhere on the merged map | Record the region for each objective event and check it on the server | Lead |
| CA-92 (RC-140, RC-185) | Mid-raid joining | `quests.md` §7 lets late joiners see events, while §6 and report 15 close raids after launch; `monetization-tech.md` §2 describes mid-raid squad boosters | Keep raids closed after launch and align event and premium documentation | Lead |
| CA-93 (RC-143, RC-154, RC-169) | Controller bindings | D45, D58 and Bible 3.15 put skills on hold-LB and flashlight on L3; `Controls.luau` and tutorial hints retain LB as flashlight and L3 as an additional Run button | Implement approved bindings and generate all hints from one table | Lead |
| CA-94 (RC-144, RC-147) | Touch and keyboard actions | Bible 3.2 and 3.5 assign keyboard E to both Hit and Use; Bible 9 defines phone layouts. Report 14 found 11 registered touch actions against an 8-action layout | Make E contextual and use the proposed phone layout | sys_owner — Q14 |
| CA-95 (RC-145) | Camera control | Bible 3.1 and D168 allow a spare controller input for camera; Bible 9 says D-pad has no world action; report 14 found camera on D-pad Down | Move camera to the proposed utility layer and align the documents | sys_owner — Q14 |
| CA-96 (RC-146) | Control authority | Bible 9 names `Controls.luau` as the single binding table; report 14 found Crouch, Vanish, map and camera bindings in separate client files | Move all bindings into `Controls.luau` | Lead |
| CA-97 (RC-148) | Leaving a squad | Bible 9 covers controller navigation; report 14 found hub B immediately leaves a squad, unlike the confirmation for skipping the tutorial | Ask for confirmation before B leaves a squad | Lead |
| CA-98 (RC-149, RC-150) | Touch skills and settings | D62 specifies a 0.25-second hold and slide, contextual Use and button opacity; report 14 found a 0.3-second tap fan and missing opacity and Use behavior | Align touch behavior with D62 and save the opacity setting | Lead |
| CA-99 (RC-151) | Raid inventory menu | D177 unifies inventory into one Character Menu; report 14 found raids still open a separate Bag | Use the unified Character Menu in raids | Lead |
| CA-100 (RC-153) | Text and motion | Bible 9 and report 14 cover accessibility; report 14 found phone text as small as 10 px and reduced motion tied to graphics quality | Add independent text-size and reduced-motion settings | sys_owner — Q14 |
| CA-101 (RC-155) | Mob-kill quest credit | D143 gives no quest credit for mob kills at launch; `Quests/contracts/horror.luau` and other pools still contain elimination objectives | Replace launch objectives with capture, scavenging or other approved steps; keep boss objectives separate | Lead |
| CA-102 (RC-156) | Squad servers | `design.md` §5 says squads share a raid server; Bible 2 and current teleport code reserve a server per squad | Correct `design.md` §5 | Lead |
| CA-103 (RC-157) | Friend parties | D143 defers friend parties until after launch; D178 adds friend invites to Ready-Up, and the panel exposes a friend-invite button | Allow hub invites only; keep friend-party raid entry disabled until after launch | sys_owner — Q10 |
| CA-104 (RC-160) | Pings and mute | D178 defines Mute for pings and callouts; report 15 found local mute storage but no raid player-ping system | Build fixed callouts that respect mute, or hide the unused control until then | Lead |
| CA-105 (RC-161) | Partial party deployment | Bible 2 and 3.11 describe squad deployment and saved state; report 15 found a party can deploy without members whose saves failed | Cancel deployment for that party if any required save fails, and preserve all saves | Lead |
| CA-106 (RC-163) | Personal Realm visits | D179 defines Open, Party and Private visits for Phase 2 but no default; Bible 10 sets content rules | Default to Private and review shared spaces for the 13+ rating before enabling visits | sys_owner — Q08 |
| CA-107 (RC-166) | Tutorial place | D83, D87 and Bible 4 require dedicated Rift Crossroads; it is not built, and new places need owner approval | Ask owner to approve its place; use the marked Slasher Town fallback only if approved as an alternative | sys_owner — Q01 |
| CA-108 (RC-170, RC-181) | Analytics gaps | `analytics.md` onboarding funnel excludes skipped tours from first extraction; `AnalyticsEvents.luau` defines Convergence events, but report 17 found chapters 1 and 2 not recorded | Add an all-player onboarding measure and record each Convergence chapter completion | Lead |
| CA-109 (RC-175) | Convergence source document | Bible 3.9 points to `hub-world.md` §8–9, which are archived | Move current Convergence rules into a maintained document and update references | Lead |
| CA-110 (RC-177) | Convergence faction requirements | Bible 3.9 requires every open non-hidden faction; seven records are open, including factions for unreleased Realms | Ask owner whether unlocked-Realm factions are the only requirements | sys_owner — Q09 |
| CA-111 (RC-178) | Convergence and new maps | Bible 3.9 requires extraction from every registered map; report 17 found an active player's requirement grows when a map is added | Freeze the required map set when a player begins the chapter | sys_owner — Q09 |
| CA-112 (RC-179) | Convergence ritual size | Bible 3.9 requires two players for the live ritual; report 17 notes this can block completion with few players | Keep the existing two-player rule and add a waiting notice | Lead |
| CA-113 (RC-180) | Community goals | D125 describes server-wide extraction counts; D167 repurposes community goals as optional bonuses or cosmetics and leaves targets and storage open | Keep them optional under D167 and ask owner to choose targets and storage | sys_owner — Q15 |
| CA-114 (RC-182, RC-184) | Premium offer proposals | Bible 14 "Still open" leaves names, prices, tiers, emotes and storage undecided; `PremiumCatalog.luau` uses generic booster names, while `monetization.md` §10 uses different names and includes early emotes and paid storage | Use existing catalog keys; approve a first cosmetic set separately; do not sell storage; keep all products disabled | sys_owner — Q16 |
| CA-115 (RC-186) | Older premium bans | `design.md` §14 and `progression.md` §1 retain broader Robux bans; D181 and Bible 14 supersede them only within stated limits | Add or shorten older passages to point to Bible 14; retain all bans that still apply | Lead |
| CA-116 (RC-188) | Premium rollback | `release.md` "Rollback" republishes the last complete release; `monetization-tech.md` §1 requires rollback versions to preserve premium data | Before sales, require every rollback target to preserve premium data and disable sales during rollback | Lead |
| CA-117 (RC-191) | Boss terminology | D67 renamed killers to bosses; Bible 1, 7 and 8 still use "killer" in several descriptive passages | Change descriptive wording to boss or enemy; keep internal IDs and established proper names | Lead |
| CA-118 (RC-192) | Thornmother audio | Bible 8 requires distinct boss sounds; `audio-plan.md` §2 still lists the Shade as sharing an attack, although `Killers/shade.luau` now uses its own. `Killers/thornmother.luau` still shares the Masked Slasher's chase and attack | Correct the audio plan and give Thornmother distinct verified sounds | Lead |
| CA-119 (RC-193) | Audio sources | D13 allows only free Roblox-licensed Pro Sound Effects; Bible 8 also allows original CC0 procedural sounds, which are already in use | Ask owner to confirm the existing Bible 8 allowance; until then use verified D13 sources for new clips | sys_owner — Q17 |
| CA-120 (RC-194) | Neon Spire ambience | `audio-genres.md` specifies ambience for four Realms; Bible 4 defines five | Add a Neon Spire ambience specification before that Realm releases | Lead |
| CA-121 (RC-195) | Lighting guidance | Bible 7 sets cool moonlight and fog; `visual-direction.md` §2–4 describe Dust Creek's orange haze and current time-of-day behavior | Keep the existing Dust Creek exception and document it explicitly in Bible 7 | Lead |
| CA-122 (RC-196) | Realm and faction counts | Bible 3.8 opens with seven genre factions and one per logo letter; Bible 1 and D164 define five Realms; D136 merges Rust Lands factions | Rewrite the opening of Bible 3.8 as five Realms and six visible factions, retaining seven data records where needed | Lead |
| CA-123 (New) | Document precedence | `GAME_BIBLE.md` §0 puts code and tests above owner decisions, while the same section says decisions cannot be reversed without approval. Several Bible chunks append newer decisions below older contradictory text | Make owner decisions authoritative for design intent; use code as authority for what is currently built and report mismatches. Replace superseded Bible text with the current rule and a pointer to its decision | Lead |
| CA-124 (New) | Recording the latest owner rulings | D181 records the premium decision. The owner rulings of 2026-12-29 on Personal Realm prices of 30,750 Credits and material matching, described in reports 06, 07 and 10, have no numbered entry in `DECISIONS.md` or Bible 13 | Add numbered decision entries for both owner rulings before changing Personal Realm recipes | Lead |

Other Rifters documents are indexed in [6].

## 5. Owner decisions

Blocking means the answer is needed before writing the affected next build spec. It does not block independent work.

**Q01 — New places for launch.** Blocks next build: Yes, for Sundered Realm and the tutorial. Conflict entries: 2.

A. Approve one new place for Sundered Realm and one for Rift Crossroads, following D79 and D83 (recommended). B. Approve Sundered Realm now and defer Rift Crossroads. C. **Changes D79 or D83:** use only existing places for both. D. Defer both decisions.

**Q02 — Raid timing and protection.** Blocks next build: Yes, for loss protection. Conflict entries: 2.

A. Keep D169 escalation, test a proposed 6-minute limit with 3 tiers, let an extraction already counting down finish, and return protected loadouts on death, disconnect or collapse (recommended). B. Keep current 15-minute escalation and all current loss behavior. C. End raids at the D143 base time without escalation, **changing D169**. D. Keep current escalation but extend loadout protection to every loss case.

**Q03 — Combat damage caps.** Blocks next build: No; can follow on its own. Conflict entries: 2.

A. Keep existing combined caps for all damage, including ambushes and wards, and document the calculation order (recommended). B. Allow ambush damage above the cap with a separate recorded limit. C. Allow wards outside the damage-taken cap only. D. Raise all combined caps after a balance test.

**Q04 — Shared mob cap and events.** Blocks next build: No. Conflict entries: 1.

A. Share each map's current mob cap across ambient, leader and challenge mobs; rare events replace Rift Challenges, while time caches may accompany either (recommended). B. Keep separate caps and document their combined maximum. C. Share the cap but allow unlimited overlap of events. D. Remove challenge mobs until later.

**Q05 — Gear drops and upgrades.** Blocks next build: No. Conflict entries: 2.

A. Enable gear drops only after persistence and repair checks, replacing some existing boss rewards; approve report 07's proposed upgrade cost of 5% of crafting price after simulation (recommended). B. Add gear drops on top of current loot and keep upgrade costs. C. Keep gear drops off and change only upgrade costs. D. Test both changes on a wider design review later.

**Q06 — Matching materials.** Blocks next build: Yes, for crafting and Personal Realms. Conflict entries: 4.

A. **Changes D123:** add Stone as a common material in every region, convert Personal Realm and Blacksmith costs to matching materials while keeping approved Credit prices, make missing essences optional cosmetic finishes, and add a fixed hub exchange (recommended). B. Use existing materials and change building appearances so they match; no exchange. C. Add Stone but keep Personal Realm costs unchanged until later. D. Keep all current costs.

**Q07 — Crafting skills and stations.** Blocks next build: Yes, for crafting and progression. Conflict entries: 2.

A. Raise the skill cap to 100, keep D174 thresholds, and keep every essential recipe available at the hub while personal stations give efficiency or also unlock the same recipes (recommended). B. Lower Epic and Legendary thresholds to fit a cap of 50, **changing D174**. C. Raise the cap to 85 and allow home-only recipes. D. Defer Epic and Legendary crafting.

**Q08 — Personal Realm progression and visits.** Blocks next build: Yes, for Personal Realm progression. Conflict entries: 4.

A. Retire tycoon generators, keep D43 class-change reset with clear confirmation, defer prestige, allow free switching among unlocked Realm themes, and make Phase 2 visits Private by default (recommended). B. **Changes D43 and D103:** preserve the Personal Realm on class change; otherwise same as A. C. Keep tycoon generators alongside Personal Realms. D. Charge Credits for theme changes and default visits to Party.

**Q09 — Faction pacing and Convergence.** Blocks next build: Yes, for material and faction changes. Conflict entries: 5.

A. Add a proposed cap of 90 FP per visible faction per day before multipliers, enable the genre matrix only after simulation, add cosmetic rank rewards, require only factions of released Realms plus one Ashfall Union, and freeze required maps when a player starts (recommended). B. Keep all current FP rates and Convergence rules except fix Ashfall Union. C. Add the FP cap and keep all faction records required for Convergence. D. Defer all faction changes, including material increases.

**Q10 — Friend parties and dropped items.** Blocks next build: Yes, for the social launch spec. Conflict entries: 2.

A. Allow hub friend invites at launch, enable friend-party raids after launch, and let only the original owner retrieve discarded items (recommended). B. Disable all friend invites until after launch; same discard rule. C. Allow friend-party raids at launch, **changing D143**. D. Keep current item pickup by squadmates.

**Q11 — Art budgets.** Blocks next build: No. Conflict entries: 1.

A. Keep whole-map caps, apply 40 Neon as the hub-wide limit and reduce the hub over time to meet it, and set a separate Personal Realm interior budget after measuring phones (recommended). B. Approve the hub tool's per-group Neon limits and record them as exceptions to Bible 7. C. Raise all budgets to match current content. D. Freeze visual work until every budget is remeasured.

**Q12 — Existing region access.** Blocks next build: Yes, for region unlocks. Conflict entries: 1.

A. Preserve Forest Cabin and Rust Junction for existing players who can already enter them; new players follow D167, and every party member must have access (recommended). B. Restart access for everyone under D167. C. Preserve existing access and let any party member join if the leader has access. D. Leave both regions open to everyone.

**Q13 — Contract reward structure.** Blocks next build: No. Conflict entries: 1.

A. Replace old faction quest slots, show several contract choices, and consolidate daily and weekly rewards per visible faction without increasing FP (recommended). B. Keep both old faction quests and contracts and reduce all rewards by simulation. C. Pay the previous template amount for every contract, **with a separate approval if FP rises**. D. Keep current contract rewards.

**Q14 — Controls and accessibility.** Blocks next build: No. Conflict entries: 3.

A. Make keyboard E contextual, use eight phone action buttons with Character and View at top right, move camera to a utility layer, and add separate text-size and reduced-motion settings (recommended). B. Keep current layouts and add accessibility settings only. C. Add more phone buttons to match every current action and retain D-pad camera. D. Defer all control and accessibility changes.

**Q15 — Community goals.** Blocks next build: No. Conflict entries: 1.

A. Use optional local hub celebrations with shared cosmetic decorations under D167 (recommended). B. Keep D125's server-wide extraction count with cosmetic rewards. C. Offer both local celebrations and a cross-server count. D. Disable community goals until later.

**Q16 — Premium offers and handling.** Blocks next build: No; required before any sale. Conflict entries: 1.

A. Start with three visual cosmetics, use the catalog's existing names, later add capped tier I boosters and a free weekly XP booster, and use permanent receipt identifiers with owner-reviewed refunds; no paid storage or squad boosters (recommended). B. Start with cosmetics and emotes. C. Approve the earlier full premium strategy, including paid storage, as a separate change. D. Keep all premium work deferred.

**Q17 — Audio sources.** Blocks next build: No. Conflict entries: 1.

A. Confirm D13's verified Pro Sound Effects plus the original CC0 sounds already allowed by Bible 8 (recommended). B. Use only Pro Sound Effects for new clips and retain existing original clips. C. Use only original sounds for all new clips. D. Replace existing original clips with verified Pro Sound Effects.

**Q18 — Class picker before Hub V2.** Blocks next build: Yes, for onboarding. Conflict entries: 1.

A. Provide the mandatory class picker in the current hub now and bind the same server-side check to the Hub V2 dais (recommended). B. Wait for Hub V2 and bind the dais there. C. Show a nonbinding picker in the current hub. D. Defer the mandatory class pick.

**Other questions from reports 01–19.** The following questions do not need a separate conflict entry. Follow existing decisions for the pitch (report 01), the name Rifters (01, 19), keeping Slasher Town as a region name (19), melee-only combat (03), the mob health floor (04), Cloth-only boosters (06, 18), the permanent taper exception (08), and mob-kill quest credit (13). Group the remaining optional design proposals as follows; none blocks the first build:
- **Combat and pacing details:** boss difficulty tests, skills against bosses, Vanish, pressure timing and revive options (03, 04, 15). Keep current behavior for the first build and revisit after playtests.
- **Loot, economy and progression details:** unified inventory presentation, quality display, container sharing, storage tabs, storage access, XP variants and stat migration details (05, 07, 08). Keep one inventory, the existing quality scale and shared container reservations; preserve existing saves in any migration.
- **Factions and endgame:** hidden-faction order, variant queues, update cadence and retention targets (09, 17). Defer until the first build is stable.
- **Onboarding and presentation:** tour length, class explanations, tutorial replay rewards, shared rift motif, lore, rarity markers and music timing (16, 19). Apply the settled rules first; approve new presentation content separately.
- **Premium release:** first cosmetics, booster tiers, prices, free weekly rewards, private servers and refunds (18). These are grouped under Q16 and do not block non-premium work.

## 6. Builder-chosen values and rules

No owner sign-off was found for the following shipped values in the decision log or Bible. This does not prove that the owner never saw them. Keep them unchanged until reviewed unless another row requires a fix.

| Value or rule | Current location | Suggested disposition |
| --- | --- | --- |
| Escalation every 120 s, maximum tier 5, +2 enemy levels per tier, 15 minutes to collapse | `RiftEscalation.luau` | Decide under raid timing |
| Challenge spawn limit of 6, separate from ambient mobs | Reports 04 and 13, conflict entries on mob caps | Decide under shared mob cap |
| Separate hub budget groups for Neon | `hub_budget.luau`; Bible 7 | Decide under budgets |
| Touch skill fan opens after 0.3 s | Report 14, touch controls | Use D62's 0.25 s |
| Camera on D-pad Down; duplicate keyboard E | Report 14; Bible 3.2, 3.5 and 9 | Decide under controls |
| Combat skill required for wielding gear | `SkillLevels.luau` | Remove; not supported by D174 |
| Saved quest-line limit | Report 12, map and region findings; report 13, quest findings | Preserve permanent region unlocks separately from quest history |
| Whisperwood date unlock, 2027-01-15 | `sundered_realm/src/map/Manifest.luau` | Replace with D167 quest unlock |
| Free choice of any Personal Realm theme | `BaseRules.luau` | Enforce D179 unlocks |
| Scrap Metal for all ten Personal Realm purchases | `BaseRules.luau` | The Credit total was owner-approved; replace unmatched materials |
| Additional gear caps and random Blacksmith base selection | Reports 03 and 06 | Record approved caps; let players choose the base |
| Partial party deployment after a failed save | `rift_points.md` §4; report 15 | Cancel the affected party deployment or obtain approval |

## 7. Glossary

| Term | Canonical meaning |
| --- | --- |
| Rifters | The game. Keep `extract` and other internal IDs unchanged |
| Realm / region | One of five genre domains / an area within a Realm |
| Boss / elite / mob | Boss replaces "killer"; an elite is a weaker boss and a distinct creature related to other enemies; mobs are lesser enemies |
| XP | Generic experience; skill-specific progress is skill XP |
| Credits / FP | Game currency / Faction Points. Never show the internal field name to players |
| Scrap Metal | The existing Scrap component, D123 |
| Central Rift Portal | The hub departure point |
| Personal Realm / Rift Anchor | The player's private home / its entrance in the hub |
| Main questline | The personal questline whose completion unlocks the next region |
| Bound | Cannot be sold or transferred to another player |
| Rarity | Common, Uncommon, Rare, Epic, Legendary in every Realm |

## 8. Recommendations

| Order | Change |
| --- | --- |
| **First** | Adopt the precedence rule and record the two unnumbered 2026-12-29 owner rulings |
| **First** | Collect owner answers that block the next build, especially places, materials, crafting and region access |
| **First** | Write specs for loss protection, preserving saved items, Ashfall Union counting and the permanent taper exception |
| **First** | Refresh the Bible's stale passages, status page and glossary |
| **Later** | Implement remaining approved combat, quest and control behavior |
| **Later** | Revisit optional pacing, social, premium and presentation proposals after playtests |

**Readiness verdict:** **Conditionally ready.** Lead-resolvable entries can become build specs now. The full set of specs is not yet consistent: wait for the blocking owner answers before specifying the affected systems.

## Sources

1. docs/GAME_BIBLE.md — Rifters repository at 485486c. <https://github.com/systematic-creator/rifters/blob/485486c/docs/GAME_BIBLE.md> (checked 2026-12-29).
2. games/extract/docs/DECISIONS.md — Rifters repository at 485486c. <https://github.com/systematic-creator/rifters/blob/485486c/games/extract/docs/DECISIONS.md> (checked 2026-12-29).
3. games/extract/docs/status.md — Rifters repository at 485486c. <https://github.com/systematic-creator/rifters/blob/485486c/games/extract/docs/status.md> (checked 2026-12-29).
4. MADR — Markdown Architectural Decision Records — MADR project. <https://adr.github.io/madr/> (checked 2026-12-29).
5. RFC 8174: Ambiguity of Uppercase vs Lowercase in RFC 2119 Key Words — RFC Editor. <https://www.rfc-editor.org/rfc/rfc8174.html> (checked 2026-12-29).
6. games/extract/docs/INDEX.md — Rifters repository at 485486c. <https://github.com/systematic-creator/rifters/blob/485486c/games/extract/docs/INDEX.md> (checked 2026-12-29).

Checks skipped: live Roblox play on Android and Xbox, a new full run of game tests and the economy simulation, and line-by-line review of every file outside the cited documents and code.
