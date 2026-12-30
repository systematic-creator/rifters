# Rifters spec 05: Loot, gear and economy

**Status:** Approved by the owner on 2026-12-30 (D393, Game Bible rev 63)
**Provisional approval:** 2026-12-29 evening AKST, under the owner's overnight authority (D327). The lead's recommended answer is applied to each open question in [§16](#16-open-questions-with-the-answers-applied). The owner can overturn any of them in the morning. Build listings follow the split in §18.
**Date:** 2026-12-29 · **Checked against:** Game Bible rev 57, decisions D1 to D334 · **Updated:** 2026-12-30, owner decisions D380 to D381 (Game Bible rev 62); **Updated:** 2026-12-30, approved by the owner with D386 (Game Bible rev 63, D393)
**Scope:** One gear system and the conversion of all weapons, gear drops on top of current loot, Legendary sources and the 0.1% Legendary roll, quality beside rarity, Blacksmith level upgrades and quality enhancement, personal container loot and dropped items, mixed Credit sinks, faction rank gear rewards, the materials tab, storage and overflow, region tiers and how loot, materials, gear and enemies scale per region tier, and economy pacing.

*Sources: D15, D30, D44, D46, D49, D50, D55, D71, D105, D142, D143, D167, D169, D174, D181, D182, D184, D199, D221, D224, D225, D226, D227, D228, D229, D230, D231, D247, D248, D249, D250, D257, D290, D293, D297, D300, D302, D305, D306, D307, D308, D320, D321, D323, D324, D325, D326, D327; [spec 02](02-crafting-and-materials.md) (approved); [spec 03](03-personal-realm-and-prestige.md) (approved); [spec 04](04-progression.md) (approved); [research 05](../research/05-loot-tables-rarity-and-gear.md); [research 06](../research/06-crafting-and-materials-economy.md); [research 07](../research/07-credits-economy-and-shops.md); [research 24](../research/24-owner-decisions-consistency-check.md).*

## Reading guide

- **What changes for players:** every weapon becomes part of one gear system, gear starts dropping on top of today's loot, Legendary gear comes from region bosses and Legendary challenges with a rare 0.1% roll elsewhere, quality shows beside rarity, the Blacksmith upgrades and enhances gear, each squad member gets their own container loot, and future higher-tier regions pay and hit harder.
- **Numbers:** every amount below is a proposal unless marked **[fixed]**. Amounts marked **[sim]** must be checked by the economy simulation before release (D297).
- **Lead decision under owner authority** marks an answer the lead applied under D327. It stands until the owner changes it.
- Code paths are relative to `games/extract/`. `shared/` means `shared/src/shared/`.
- No asset IDs are introduced.

## 1. Goals and scope

**In scope:** the items in the scope line above.

**Out of scope:** material-matched crafting costs, stations, the hub exchange and the enhancement risk table (spec 02, approved), Personal Realm storage upgrades and the Stash rule (spec 03, approved), the Combat gear gate (spec 04, approved), Safe Pocket, Camp Kit and loss protection (spec 6), faction ranks and the weekly FP cap (spec 7), and paid storage (spec 11).

## 2. One gear system: converting all weapons

- **Convert all weapons to the new gear system** [fixed, D224]. The 12 catalog weapons become Weapon-slot bases beside the three newer weapon bases; armor and relic bases are unchanged. Item ids stay permanent (D15).
- **Migration never loses or weakens a saved item** [fixed, D224 lead interpretation, D302]. Conversion **never lowers saved stats**, and the D49 level clamp **applies only to new upgrades**, not to existing weapons on load [fixed, D302].
- Steps (*lead decision under owner authority*, D328):
  1. One inventory view reads both the catalog weapon collection and `ownedGear`, with no save change.
  2. Combat reads the one weapon the player holds. If both a catalog weapon and a newer weapon are selected, the player chooses one; bonuses never stack from two weapons.
  3. Catalog weapon prefixes stay in a legacy prefix list and keep their values; they are not rewritten as new affixes.
  4. If records are moved later, one versioned migration runs once, keeps unique ids, saves a recoverable copy, and stops without deleting anything if an item cannot be read.
- The clause in D302 that let converted items stay wieldable by their current owners is replaced by D320: the Combat gate also applies to gear already wielded, which is unequipped, kept in the inventory and shown as locked (D321). Prestige keeps skills (D326), so prestige does not unequip gear.
- **Damage cap [fixed, D380, owner 2026-12-30]:** combined damage bonuses, including gear, are capped at **+25% against regular enemies (mobs and elites)** and **+15% against bosses**, quest bosses and region bosses. The damage-taken cap is unchanged. This confirms D232's lead interpretation.
- Broken gear stays and can be repaired (D46). Gear drops stay off until a found piece can be extracted, saved, equipped, lost on death and restored by a checkpoint (research 05).

## 3. Gear drops on top of current loot

- Gear drops are **added on top of current loot** [fixed, D225], so total loot rises. The economy simulation balances it with the other sources and sinks (D297).
- Sources (*lead proposal*, [sim]):

| Source | Gear chance |
| --- | --- |
| Containers that already roll gear (storage 3%, valuables 4%, weapons 6%, rare cache 8%) | Keep |
| Other general and Realm room containers | Add 2% |
| Common mobs | No gear at first; mobs stay a source of materials and supplies |
| Elite, boss, quest boss, region boss | Half of each eligible boss reward (50%) is a gear piece of the same rarity (D105 shares) |
| Won Rift Challenges | 10% Common to Rare, 15% Epic, 25% Legendary challenge |

- Gear drops use a small primitive model of the item, not a colored cube. Rarity shows by name and shape, not color alone.
- Pickup offers a compact comparison with the equipped item. A full backpack offers a swap.

## 4. Legendary sources and the 0.1% roll

- Legendary gear drops from **region bosses and Legendary Rift Challenges** [fixed, D226]. Named genre legendaries stay with region bosses (D71, D105: region boss gives a guaranteed epic plus a 10% roll for the genre legendary).
- The **0.1% Legendary roll** covers **containers and elite or boss gear drops, not common mobs** [fixed, D227, D293].
- *Lead decision under owner authority (D329):* the roll happens **once per container and once per elite or boss gear drop**, draws from a **chosen pool of Legendary gear** that excludes named genre legendaries, and **excludes the tutorial**. Ordinary gear rarity rolls no longer produce Legendary gear outside these sources.
- Legendary pacing is long by design: Combat 85 is needed to wield Legendary gear (spec 04 §5, D335), and higher region tiers add more Legendary sources (§13).

## 5. Quality beside rarity

- Item quality stays and is **shown beside rarity** [fixed, D248], as text on the item panel and item details, not by color alone.
- Quality is the 7-step scale: terrible, bad, poor, average, decent, good, great (D44). A piece with no quality counts as average.
- Quality changes the weapon level cap by −3 to +3 (D49); after conversion the cap applies only to new upgrades (D302).

## 6. Blacksmith upgrades and quality enhancement

From spec 02 (approved), restated here because loot and economy pacing depend on them:

- Item-level upgrades, affix rerolls and quality enhancement happen at the **Hub Blacksmith for every rarity** [fixed, D305].
- Each item-level upgrade costs **10% of the crafting price** [fixed, D228]: 60 / 150 / 400 / 1,000 / 2,500 Credits at item level 1 from Common to Legendary, plus 10% of each crafting material, rounded up.
- Enhancement raises quality by one step and **can fail**; failure can **degrade or break** the item, and the chances rise with quality [fixed, D229]. A break means **broken but repairable** (D46), never deleted. Failure protection is never sold for Robux.
- **Safer rule:** items **below good quality can never break**; from good quality up the drafted chances stay (18% break at good) [fixed, D308].
- Enhancement cost per attempt is 25% / 30% / 35% / 40% / 50% / 60% of the piece's crafting materials and Credit price from terrible to good [sim].

## 7. Personal container loot and dropped items

- **Each squad member gets personal loot** from containers [fixed, D247]. *Lead decision under owner authority (D330):* each member gets their **own roll** from each container, searched separately, and one member's search does not empty the container for others. Squad loot totals rise, so this is **[sim]**.
- **Any squadmate can pick up** items a player drops [fixed, D221]. **Bound items and premium items cannot be picked up by squadmates** (D300); crafted gear counts as bound today.

## 8. Mixed Credit sinks

- Surplus Credits leave through a **mix of all options**: home builds, repairs, storage and cosmetics, plus lower Credit income and higher crafting prices [fixed, D230]. The income trim and price rise stay **modest** and all of it is tuned by the economy simulation. D182's Personal Realm Credit prices stay final.
- *Lead decision under owner authority (D331), approved by the owner (D386):* start with a **5% trim of Credit income from sales** and a **10% rise in gear crafting Credit prices**, then tune by simulation. Research 07 found actual sinks remove only about 11.4% of earned Credits, leaving a steady player about 127,600 Credits after 30 days.
- Other sinks keep their approved prices: Personal Realm Phase 1 (30,750 Credits), Phase 2 wings (8,000 / 12,000 / 18,000, D250), repairs (5% of crafting price, 1.5× if broken), storage upgrades, decorations (250 / 750 / 1,500) and cosmetic gear finishes (500 plus 1 essence).
- Target bands from research 07: sinks take at least 40% of steady income over 30 days and 50% over 90 days **[sim]**. No buy, sell, craft, salvage or exchange loop creates Credits or FP.

## 9. Faction rank gear rewards

- Faction ranks also give **access to better faction loot and gear**, **faction-tied gear rewards** and **Credits on rank up** [fixed, D257]. Rank-up Credits stay inside the income caps and give no FP. D179's cosmetic-only limit still covers Personal Realm rank rewards.
- *Lead proposal:* faction gear rewards follow the Combat gear gate (spec 04 §6), so a reward above the player's Combat level is kept and shown as locked. Rank rewards never give FP. Details of ranks and the weekly FP cap belong to spec 7.

## 10. Materials tab and storage

- Stored materials go in a **separate materials tab** [fixed, D249].
- **Storage upgrades require the Personal Realm Stash** [fixed, D231]. Storage upgrades are Personal Realm upgrades, so prestige resets them and refunds half; stored items are never lost (spec 03 §8).
- *Lead proposal (research 07):* starting capacities at the hub stash: general items 400 weight, materials 300 units of each common material, 50 of each essence or rare material, equipment rack 12 pieces. Overflow goes to an overflow tab, is never deleted or auto-sold, and warns at 80% and 100%. Extraction always banks loot.

## 11. Region tiers

**Owner direction [fixed, D323]:** future higher-tier regions will have **higher spawn level caps** and **higher-tier loot, materials, gear and enemies**. **Region tier** is an **extra layer of level scaling on top of level**. **Late-game regions should be almost impossible to delve without a few prestige ranks.**

- **Gating [fixed, D324]:** a higher region tier shows a **soft warning with a recommended level and prestige rank**. There are **no hard locks** by level or prestige rank. Region access still follows the personal main-questline unlock (D167).
- **Mixed squads [fixed, D325]:** enemies are **fixed by the region tier, with no squad scaling**. The only exception is boss, quest boss and region boss health: **+10% per extra squad member** [fixed, D381], replacing D85's +25%. The small party-average nudge in the enemy level roll is not used for region tier scaling.
- Prestige keeps skills (D326), so a prestiged player keeps Combat and gear access while levelling again; the prestige advantage in late regions comes from gear kept, skills kept and the higher point gain per level (D315).

*Lead decision under owner authority (D332):* region tiers map to the existing level bands, and each tier scales as follows. All scaling numbers are **[sim]**.

| Region tier | Level band | Spawn level cap | Recommended level | Recommended prestige rank | Reward multiplier (Credits, materials, loot value, XP) | Gear rarity shift |
| --- | --- | --- | --- | --- | --- | --- |
| 1 (all live regions) | 1 to 8 | 8 | 1 | 0 | 1.00 | none |
| 2 | 7 to 16 | 16 | 8 | 0 | 1.12 | none |
| 3 | 15 to 25 | 25 | 16 | 0 | 1.24 | none |
| 4 | 24 to 35 | 35 | 25 | 0 | 1.36 | +1 step chance 10% |
| 5 | 34 to 45 | 45 | 35 | 1 | 1.48 | +1 step chance 15% |
| 6 | 44 to 55 | 55 | 45 | 1 | 1.60 | +1 step chance 20% |
| 7 | 54 to 65 | 65 | 55 | 2 | 1.72 | +1 step chance 25% |
| 8 | 64 to 75 | 75 | 65 | 3 | 1.84 | +1 step chance 30% |
| 9 | 74 to 85 | 85 | 75 | 3 | 1.96 | +1 step chance 35% |
| 10 | 84 to 95 | 95 | 85 | 4 | 2.08 | +1 step chance 40% |
| 11 | 94 to 105 | 105 | 95 | 5 | 2.20 | +1 step chance 45% |

- **Enemies:** enemy levels roll inside the tier's band, which raises the spawn level cap. Enemy health and damage scale with enemy level as today (+3% health per level; mobs +2% damage, bosses +1% damage per level). From tier 5, enemies also gain **+5% health and +3% damage per tier above 4** on top of level, so late regions stay dangerous for a player at the level cap without prestige bonuses and gear from earlier high tiers. Speed, telegraphs and recovery never change with level.
- **Loot and materials:** the reward multiplier applies to Credits, direct materials and loot value. Tiers 1 to 4 keep research 07's existing increases (0%, 12%, 24%, 36%); each later tier adds 12%. Higher tiers add higher-tier materials: region materials and essences get +0.5 percentage points of chance per tier above 1.
- **Gear:** the gear rarity shift is the chance that a gear drop rolls one rarity step higher, never above Epic from ordinary sources. Legendary gear still comes only from region bosses, Legendary challenges and the 0.1% roll; from tier 5, region boss Legendary chances rise by 2 percentage points per tier.
- **XP:** character XP and skill XP use the same reward multiplier, so the day estimates in spec 04, which assume current tier 1 regions, are **upper bounds** (D323).
- **Prestige recommendation:** the recommended prestige rank rises from tier 5 and reaches 5 at tier 11, matching "almost impossible without a few prestige ranks". It is advice in the warning, never a lock (D324).
- Faction FP never scales faster with tier.

## 12. Economy pacing

- All new loot, material and Credit sources and the D230 sinks are simulated together (D297).
- The simulation adds: gear drops on top of loot (D225), personal container loot (D247), the 0.1% roll, Blacksmith upgrades and enhancement, the Credit sinks in §8, faction rank rewards, and region tier multipliers (§11).
- Phase 1 pacing stays about 27 direct components per successful steady raid, about 10 days (D307), measured in tier 1 regions.
- Legendary pacing: a steady player should see Legendary gear mainly from region bosses and Legendary challenges; the 0.1% roll stays a rare surprise. Expected Legendary drops per 100 raids are reported by the simulation **[sim]**.

## 13. Saves

- Converted weapons keep their saved fields; new fields are optional. A migration, if needed, is versioned and reviewed by the lead.
- Personal container rolls, region tier and overflow add small optional fields.

## 14. Phone and Xbox

- Inventory, comparison, Blacksmith and materials tab use one column on phone, large text and reduced motion (D262). Locked gear and quality show as text.

## 15. Concerns

- Gear drops on top of loot, personal container loot and higher region tier rewards all add income. Together they can speed up Credits and materials well past the targets; the simulation must run before gear drops go live.
- The region tier scaling in §11 is a lead proposal with no measured baseline. Higher-tier regions have no maps yet, so it cannot be playtested now.
- The smooth skill curve reaches Combat 85 in about 180 steady days and Combat 100 in about 365 in current regions (spec 04 §5, D335 targets, lead default D343, which replaced D336 and the earlier 1,171-day curve). Higher-tier skill XP shortens this further.

## 16. Open questions, with the answers applied

Under D327 the lead applied the recommended option (A) to each question. The owner can overturn any answer in the morning. Region tier gating and mixed squads were answered by the owner (D324, D325), so they are not asked here.

### Q1. How should weapons be converted to the one gear system?

- A. Show both collections in one inventory, register catalog weapons as Weapon-slot bases, and keep legacy prefixes as they are (recommended, applied, D328). No saved item is lost or weakened.
- B. Move all weapons into the newer saved collection in one migration now.
- C. Keep the two collections separate in the inventory.

### Q2. What should the 0.1% Legendary roll draw from?

- A. A chosen pool of Legendary gear, once per container and once per elite or boss gear drop, excluding named genre legendaries and the tutorial (recommended, applied, D329).
- B. Any Legendary, including named genre legendaries.
- C. Only Legendary gear of the current Realm's genre.

### Q3. How should personal container loot work?

- A. Each squad member gets their own roll from each container and searches it separately (recommended, applied, D330).
- B. One roll per container, split between members.
- C. Personal rolls only for materials; gear stays shared.

### Q4. How large should the modest Credit income trim and crafting price rise be?

- A. 5% trim of Credit income from sales and 10% higher gear crafting Credit prices, tuned by simulation (recommended, applied, D331; approved by the owner, D386).
- B. No income trim; sinks only.
- C. 10% trim and 20% higher crafting prices.

### Q5. How should higher region tiers scale rewards and enemies?

- A. Reward multiplier rising 12% per tier, a gear rarity shift from tier 4, and +5% enemy health and +3% damage per tier above 4, all checked by simulation (recommended, applied, D332).
- B. Rewards and enemies scale with the level band only, with no extra tier layer.
- C. Rewards rise 25% per tier.

### Q6. How should faction rank gear rewards be given?

- A. Faction shops unlock better faction gear by rank, with one faction-tied gear piece at ranks 3 and 5 and Credits on rank up inside the income caps, never FP (recommended, applied, D333).
- B. Gear only at the highest rank.
- C. Rank-up Credits only, no gear.

## 17. Cross-check

| Decision | Where handled |
| --- | --- |
| D224 convert all weapons; D302 conversion keeps saved stats | §2 |
| D225 gear drops on top | §3 |
| D226 Legendary sources; D227, D293 0.1% roll | §4 |
| D248 quality beside rarity | §5 |
| D228 upgrade cost; D229, D308 enhancement; D305 Blacksmith services | §6 |
| D247 personal container loot; D221, D300 dropped items | §7 |
| D230 mixed Credit sinks; D297 simulation | §8, §12 |
| D257 faction rank gear and Credits | §9 |
| D249 materials tab; D231 storage upgrades need the Stash | §10 |
| D323 region tiers; D324 soft warning; D325 fixed enemies | §11 |
| D320, D321, D326 Combat gate and prestige keeps skills | §2, §9, §11 |
| D327 overnight authority | Status, §16 |

No conflict with D1 to D327 was found. Research 05's proposal to keep quality only in item details gives way to D248, and its shared container roll gives way to D247.

## 18. Build listings

Each is Size M. Posted after this spec under D327, staged by dependency.

| # | Listing | Size | Scope | Depends on | Auto-merge |
| --- | --- | --- | --- | --- | --- |
| L1 | Unified gear inventory view and weapon conversion | M | §2 steps 1 to 3. | Spec 01 T2 (item and gear tags) | no (saves, gear) |
| L2 | Gear drops on top of current loot | M | §3 sources and models. | L1 | no (economy) |
| L3 | Legendary sources and the 0.1% roll | M | §4. | L2 | no (economy) |
| L4 | Personal container loot | M | §7. | Sign-off | no (economy) |
| L5 | Quality beside rarity | M | §5. | L1 | yes (UI only) |
| L6 | Mixed Credit sinks | M | §8. | Spec 02 C8 (materials simulation) | no (economy) |
| L7 | Materials tab, storage capacities and overflow | M | §10. | Spec 03 P7 (storage upgrades) | no (saves) |
| L8 | Region tier scaling and soft warning | M | §11. | L2 | no (economy, combat) |
| L9 | Faction rank gear rewards | M | §9. | L1 | no (economy) |
| L10 | Extended economy simulation | M | §12. | L2 to L9 | no (economy) |

Checks skipped: economy simulation; phone and Xbox playtests.
