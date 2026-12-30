# 05 — Loot tables, rarity and gear: drops, affixes, durability and containers

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](../../games/extract/docs/DECISIONS.md). Building waits for signed-off specs.
>
> - **D293 Reach of the 0.1% Legendary roll.** The 0.1% random Legendary roll (D227) covers **containers and elite or boss gear drops, not common mobs**. *Lead interpretation, pending owner change:* it rolls once per container and once per elite or boss gear drop, draws from a chosen pool of Legendary gear set in the loot spec, leaves named genre legendaries with region bosses (D71, D226), and excludes the tutorial.
> - **D302 Conversion keeps saved stats.** *Lead interpretation, pending owner change:* weapon conversion (D224) **never lowers saved stats**. The D49 level clamp **applies only to new upgrades**, not to existing weapons on load. Converted items also stay wieldable by their current owners despite the D199 Combat gate.

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D224 One gear system.** **Convert all weapons** to the new gear system. Replaces Bible 3.6's note that existing weapon instances stay as they are. Item ids stay permanent (D15). *Lead interpretation, pending owner change:* the migration must not lose or weaken saved items. *(2026-12-29: see D302.)*
> - **D225 Gear drops on top.** Gear drops are **added on top of current loot**. *Design note:* needs an economy simulation.
> - **D226 Legendary gear sources.** Legendary gear drops from **region bosses and Legendary Rift Challenges**. Named genre legendaries stay with region bosses (D71).
> - **D227 0.1% Legendary chance.** Some Legendary loot also has a **0.1% chance on loot generation or gear drops**. Which items and sources qualify is an open item (research 24). *(2026-12-29: see D293.)*
> - **D247 Personal container loot.** **Each squad member gets personal loot** from containers. *Design note:* squad loot totals rise, so this needs an economy simulation.
> - **D248 Quality beside rarity.** Item quality stays and is **shown beside rarity**.

**Target file:** `docs/research/05-loot-tables-rarity-and-gear.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `02fbffc`, Game Bible rev 49, and reports 01–04 and 06 of this research pass. Report 06 was delivered first because other topics depend on it. This report responds to sys_owner's request for a full research pass. New features remain on hold until the pass ends and sys_owner signs off. All new numbers and names below are proposals.

## Summary

- Make one gear system in which **existing catalog weapons and the newer gear pieces all fit the same Weapon, Armor and Relic slots**. Keep every saved item and ID unchanged under D169 and D15.
- Keep gear drops off until picked-up gear persists through raids, applies its affixes in combat, and breaks without being deleted, as D46 requires.
- Implement the approved boss loot by tier (D105). Current boss loot depends on who dealt the most damage, not on the boss tier.
- Keep the existing rarity weights as a starting point, but restrict random **Legendary** gear to sources allowed by the boss rules.
- Improve phone pickup with a comparison view and an optional simple loot filter.

## 1. What ships today versus what the docs say

Paths are relative to `games/extract/` unless noted.

| Area | Built code | Documents |
| --- | --- | --- |
| Catalog weapons | 12 melee weapons, each saved as an instance with rarity, level, up to 2 prefixes and durability (`Weapons.luau`, `WeaponAffix.luau`) | D33, D46, D49 |
| Newer gear | Weapon, Armor and Relic slots, with 3 base pieces each (`GearSlots.luau`). Profiles can store and equip these pieces (`Stash.luau`). Drops remain off: `GearSlots.DropsLive = false` | D169: existing weapon instances stay; new gear builds on them |
| Affixes | 11 affixes with per-affix and combined caps (`GearAffixes.luau`). No combat application found | D169–D171 and Bible 3.15 |
| Boss loot | Final death: the top damage dealer always gets an epic or legendary item, with a 25% chance of legendary. Other eligible players get a 20% chance of epic, otherwise a lesser item (`KillerLoot.luau`, `KillerKnockout.luau`) | D105 sets different rewards for elite, boss, quest boss and region boss |
| Mob loot | For example, a Gremlin has a 60% base drop chance. Caps are 10 loot kills and 150 Credits' worth of loot per player per raid | D30, D143 |
| Durability | A broken catalog weapon is removed from the raid gear and unequipped (`Melee.luau`). Newer crafted pieces start with 100 durability | D46: broken gear remains and can be repaired |
| Containers | One search per container; loot is reserved for the searcher for 10 s | Bible 3.5; containers replace loot spots rather than adding loot |

## 2. Reference comparison — verified facts

| Game | Verified mechanics | Lesson for Rifters (proposal) |
| --- | --- | --- |
| **Diablo IV** | Rarity indicates general item power; the rarest items have unique effects that change more than statistics [1] | Give named legendaries one readable, capped utility effect later |
| **Last Epoch** | Players can filter loot to narrow down what they see [2]. Filtering hides labels while the items still drop [3] | Add a small display filter that never deletes drops |
| **Borderlands 3** | A 2021 update assigned dedicated sources to specific gear and also adjusted boss loot, including Class Mods and Artifacts [4] | Keep region-boss legendaries specific to their boss |
| **ARC Raiders** | Extracted items differ in use: some are consumables, some can be recycled into crafting materials, and some can only be sold [5, 6] | Label each item's uses so players know whether to sell, keep or salvage |
| **The Division 2** | A repost of a 2019 update says selected areas increase the chance of particular types of loot [7] | Show regional favorites on the drop-select screen |

## 3. One gear model — proposal

| Current item | Proposed place | Migration |
| --- | --- | --- |
| 12 catalog weapons | **Weapon** slot | Keep the original item ID, unique ID, rarity, level, prefixes, durability and bound state. Add each catalog weapon ID as a valid weapon base |
| 3 newer weapon bases | **Weapon** slot | Keep their IDs. Assign each a melee profile using the existing weapon rules: damage, swing time, range and durability |
| 3 armor bases | **Armor** slot | Unchanged |
| 3 relic bases | **Relic** slot | Unchanged |

Migration steps:
1. First show both saved collections in **one inventory screen**, reading the existing catalog-weapon collection and `ownedGear` through a shared view. This requires no change to saved data.
2. Make combat read the one weapon the player actually holds. If both a catalog weapon and a newer weapon are selected, let the player choose one; never apply two weapons' bonuses together.
3. Add missing fields only as optional data. For a catalog weapon, retain its old prefixes in a legacy prefix list rather than converting them into new affixes, which could change its value.
4. If records are physically moved later, write one versioned profile migration that runs once. Preserve unique IDs, save a recoverable copy in the same migration process, and stop without deleting anything if an item cannot be read. Use `ItemDb.Aliases` only for a real renamed ID (D15).
5. Apply the approved D49 level clamping only with a clear notice. Do not add any further reduction of saved stats.
6. Enable gear drops only after a test raid shows that a found piece can be extracted, saved, equipped, lost on death, and restored by a checkpoint.

Retain the three newer weapon bases, and ask the owner to confirm their names and the rarity weights before release.

## 4. Drop sources — proposal

| Source | Current gear or loot | Proposed change |
| --- | --- | --- |
| **Containers** | Only 4 default tables have a gear chance: storage 3%, valuables 4%, weapons 6%, rare cache 8%. The code rolls gear at most once each time it spawns a table's loot | Keep those chances. Add **2%** to general and Realm room tables. Keep existing roll counts |
| **Mobs** | Common and uncommon items, at most about 1% rare; capped as above | Keep D30 and D143. Do not add gear to ordinary mobs at first, so mobs remain a source of materials and supplies |
| **Elite** | Uses the general boss payout | D105: 1 roll, 15% rare |
| **Boss** | Same | D105: rare guaranteed, 20% epic |
| **Quest boss** | No separate tier payout found | D105: epic guaranteed |
| **Region boss** | Same general payout; tables differ by map | D105: epic guaranteed, plus 10% roll for the genre legendary. Add the Golden Railroad Spike for the Trapper (D101, D126) |
| **Rift Challenges** | 1–3 base reward rolls through mob loot, plus up to 2 during escalation, inside mob caps | Keep those rolls. Add a chance of one gear piece: **10%** for Common–Rare, **15%** for Epic, **25%** for Legendary, only for a won challenge. 25% is the current per-roll gear ceiling in code |
| **Rift Escalation** | Shifts mob drops toward rarer items without changing drop frequency | Keep. If gear drops from mobs are added later, apply the same existing caps |

Boss gear: when enabling gear, let **half** of each eligible boss reward (proposed 50%) be a gear piece of the **same rarity** as the reward it replaces. Keep named legendaries as their existing items. This adds useful gear without adding another reward to the raid economy.

Proposed monitoring split for container finds, counting only non-empty finds:

| Kind | Proposed target share | Measurement |
| --- | --- | --- |
| Materials | **35%** | Every region should still provide some of each common material |
| Supplies and consumables | **20%** | Keep enough healing supplies for a solo raid |
| Valuables to sell or give to factions | **30%** | Preserve slow faction FP |
| Weapons and gear | **15%** | Include both catalog weapons and newer gear |

These shares are starting targets, not measured current values. Measure current shares first, change one source at a time, and run the economy simulation. D169 asks for a shift toward equippable gear, while the owner's 2026-12-29 direction requires distinct regional materials. Balance both by changing the **materials** available in each region without doubling total loot. The crafting report sets out that regional distribution.

Keep D55's loot layers, the reward taper and the existing boss farming caps. Use the crafting report's regional distribution: each region provides every common material, with three favorites. Regional and boss specialty materials remain optional or cosmetic inputs.

Rarity weights (proposed changes from the current weights):

| Source | Common | Uncommon | Rare | Epic | Legendary |
| --- | --- | --- | --- | --- | --- |
| Current gear roll | 55% | 28% | 12% | 4% | 1% |
| **Proposed containers** | **55%** | **29%** | **12%** | **4%** | **0%** |
| **Proposed Common–Rare challenges** | **45%** | **35%** | **17%** | **3%** | **0%** |
| **Proposed Epic and Legendary challenges** | **20%** | **35%** | **30%** | **15%** | **0%** |
| **Bosses** | Use D105 | Use D105 | Use D105 | Use D105 | Region boss only, D105 |

## 5. Rarity and affixes — proposal

| Rarity | Current affixes | Current affix rarity scale | Weapon level base cap (D49) | Proposal |
| --- | --- | --- | --- | --- |
| Common | 0 | 1.00 | 40 | Keep |
| Uncommon | 1 | 1.00 | 55 | Keep |
| Rare | 2 | 1.25 | 70 | Keep |
| Epic | 3 | 1.50 | 85 | Keep |
| Legendary | 4 | 2.00 | 100 | Keep |

Keep plain rarity names in every Realm (D95).

| Affix | Current level-1 range | Current maximum per affix | Combined cap in code |
| --- | --- | --- | --- |
| Crit | 1–2% | 5% | 10% |
| Haste | 1–2% | 5% | 10% |
| Life on Hit | 1 | 3 | 5 |
| Realm Damage | 1–2% | 5% | 15% damage dealt |
| Max Health | 1–2 | 5 | +15 |
| Damage Taken | −1% | −4% | −10% |
| Stamina | 1–3% | 8% | +25% |
| Search Time | −1 to −3% | −8% | −25% |
| Noise | −2 to −4% | −10% | −25% |
| Ambush Damage | 2–4% | 10% | 25% |
| Crouch Speed | 2–4% | 10% | 20% |

- Apply all bonuses, including legacy prefixes, through one combined calculation, as proposed in the combat report. Keep the combined caps from D169.
- Define Haste and Realm Damage in the player-facing text. Propose that Haste shortens skill cooldowns within the existing −20% cooldown cap, and Realm Damage applies only in the item's own Realm within the +15% damage cap.
- Resolve ambush overlap as in the combat report: keep ambush as a single opening-hit rule with a maximum of ×1.75. Proposed: the ambush affix increases the bonus above ×1, and the result is still clamped at ×1.75.
- Add two D171 resource affixes: **Max Resource** and **Resource Gain**, each initially **2–5%**, within the existing +25% resource caps (proposed).
- Several current affixes have narrow ranges. Keep integer values for readability.
- Do not change the range of an existing affix without preserving saved pieces: saved gear is checked against those ranges.
- When a player's combined bonus reaches a cap, show **"at limit"** on the character sheet so the player understands why another upgrade adds nothing.

## 6. Durability and repair — proposal

- Implement D46 before enabling gear drops: a broken item stays with the player, cannot be used, and can be repaired or salvaged. Show a warning when durability falls to **25%** and **10%** (proposed).
- Keep catalog weapon wear at its current rate per landed hit; correct `docs/gear.md`, which says each swing costs durability, if the owner confirms landed hits only.
- New gear starts at 100 durability. Unify the display as a percentage.
- Proposed armor wear: **1 durability per hit taken** from a boss or mob. **No relic wear at first** (proposed), because adding wear to three slots at once increases the repair burden.
- Repair at the Hub Blacksmith using matching materials and a small Credit fee, following D46, D174 and the owner's 2026-12-29 material-matching rule.
- Keep the draft repair surcharge of **1.5×** for a fully broken item.
- Keep the seven-step quality scale (D44) for crafted items, because it affects level caps under D49. Show it only in item details, separate from rarity. Found items without quality remain average.
- Keep salvage rules from D50 and camp-item restrictions. The crafting report covers material quantities.

## 7. Squad loot and readability — proposal

- Keep **personal boss rewards** for eligible players. Keep container loot reserved for the searcher for 10 seconds.
- Keep mob loot credited to the top damage dealer, and return stolen items to the victim first. Later, consider giving assists a shared roll only if playtests show resentment; do not duplicate drops without simulation.
- Replace the colored cube used for newer gear drops with a small primitive model of the item, within the existing part budget.
- Show rarity by **name and shape**, not color alone. Ground loot already uses glows and beams.
- On pickup, offer a compact comparison: slot, rarity, level, main stats and difference from the equipped item. Use **Take** and a separate **Details** action; do not block quick pickup.
- If the backpack is full, offer to swap with a chosen item, retaining the existing Safe Pocket restrictions.
- Add an optional display filter with three presets: **All**, **Upgrades and supplies**, and **Rare and above**. Never hide quest items, materials needed for a tracked recipe, or stolen items being returned. Hidden items remain in the world.
- Add a label to materials showing how many unlocked recipes use them, such as **"Used in 2 recipes"**.
- Show each region's favored loot and materials on the drop-select screen, using fixed regional preferences rather than a daily rotation.

## 8. Conflicts found

1. Current boss loot uses the top damage dealer for every boss; D105 defines loot by boss tier. 
2. Generic gear rolls can produce Legendary gear from ordinary containers, while D71 places genre legendaries with region bosses.
3. Catalog weapons are still deleted from raid gear when they break, contrary to D46. `docs/gear.md` says every swing costs durability; `Melee.luau` applies wear after a hit.
4. D49 sets rarity-based weapon level caps up to 100; catalog weapons and newer gear in code still cap levels at 50.
5. Three newer weapon bases have no melee definition in the checked gear data.
6. Newer gear is already stored and equippable in `Stash.luau`, while comments in `GearSlots.luau` and `LootSpawner.luau` still describe saving as future work. Drops remain off.
7. D171 defines resource affixes; none are in the current gear affix pool.
8. No combat application of newer gear affixes was found.
9. No Golden Railroad Spike item was found in the shared game code, although D101 assigns it to the Trapper.
10. `docs/loot_layers.md` and `docs/gear.md` still say their systems are not built, although loot layers and related gear systems exist.
11. Gear drops use a colored Neon cube, contrary to the loot-model direction in Bible 3.6 and `docs/containers.md`.
12. Bible 3.5 lists eight container types; `docs/containers.md` also includes the fantasy reliquary chest. The container counts in that document are older than the current maps.
13. Because gear drops are added on top of normal rolls, enabling them increases total loot unless other rewards are reduced.

## 9. Recommendations

| Change | When |
| --- | --- |
| Keep broken weapons and add repair | First |
| Unified inventory view and combat support for both weapon types | First |
| Apply affixes through combined caps | First |
| Implement boss loot by tier and add the western legendary | First |
| Enable gear drops after persistence tests and economy simulation | Next |
| Add region-room gear drops and challenge gear rewards | Next |
| Add recognizable gear models and comparison view | Next |
| Add resource affixes | Next |
| Add optional loot filter presets and regional loot preview | Later |
| Add unique utility effects to named legendaries | Later |

## 10. Open questions for the owner

1. **Gear unification:** A. Show both systems in one inventory and register existing catalog weapons as Weapon-slot bases (recommended). B. Migrate all weapons into the newer saved collection immediately. C. Retire the three newer weapon bases and keep only catalog weapons. D. Keep the two systems separate.
2. **Legendary gear:** A. Only region bosses drop Legendary gear, following D71 (recommended). B. Allow the current 1% chance from any gear drop. C. Allow Legendaries from region bosses and Legendary challenges. D. Allow only named legendaries, with no random Legendary gear.
3. **Enabling gear drops:** A. Enable after persistence, repair and combat checks, replacing some boss rewards with gear (recommended). B. Enable only the four existing container chances first. C. Enable all proposed sources at once. D. Keep gear drops off and obtain gear only through crafting.
4. **Quality:** A. Keep the seven-step quality scale in item details (recommended). B. Remove quality for new items and preserve it on old ones. C. Show quality prominently beside rarity. D. Roll quality on found items too.
5. **Squad container loot:** A. Keep one shared container roll with a 10-second reservation (recommended). B. Give every squad member a personal roll from each container. C. Reserve loot for 20 seconds. D. Make all container loot immediately available to everyone.

## Sources

1. Diablo IV — Wikipedia contributors. <https://en.wikipedia.org/wiki/Diablo_IV> (checked 2026-12-29).
2. How to use loot filters in Last Epoch — PCGamesN. <https://www.pcgamesn.com/last-epoch/loot-filters> (checked 2026-12-29). Secondary guide.
3. Loot Filter Guide — Last Epoch — Maxroll. <https://maxroll.gg/last-epoch/resources/loot-filter-guide> (checked 2026-12-29). Secondary guide.
4. Borderlands 3 Update Will Readjust Legendary Drops, Increase Eridium Rewards — GameSpot. <https://www.gamespot.com/articles/borderlands-3-update-will-readjust-legendary-drops-increase-eridium-rewards/1100-6490477/> (checked 2026-12-29). Published 2021-04-22.
5. ARC Raiders — Wikipedia contributors. <https://en.wikipedia.org/wiki/Arc_Raiders> (checked 2026-12-29).
6. Loot — ARC Raiders Wiki — ARC Raiders Wiki. <https://arcraiders.wiki/wiki/Loot> (checked 2026-12-29).
7. Target Specific Loot in Title Update 6 from Ubisoft — The Division Forums. <https://thedivisionforums.com/threads/target-specific-loot-in-title-update-6-from-ubisoft.6356/> (checked 2026-12-29). Repost from 2019.

Checks skipped: phone and Xbox playtests; economy simulation; measurement of current loot-category shares; automated tests and builds (documentation only).
