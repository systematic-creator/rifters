# 24 — Owner decisions D185 to D288: consistency check and spec order

> Lead follow-up, Bible rev 51, 2026-12-29. Checks the new decisions in [DECISIONS.md](../../games/extract/docs/DECISIONS.md) against each other and the existing docs. Follows the [consistency audit](20-cross-document-consistency-audit.md) and [resolution log](21-audit-resolution-log.md).

## Verdict

**Rev 52 update (2026-12-29):** all 14 conflicts are resolved. The owner settled five (D289 to D293); the lead settled nine as interpretations pending owner change (D294 to D302). The paragraph below is the original rev 51 verdict.

The design is consistent enough to start writing specs, beginning with the tag registry, which none of the open conflicts blocks. Each conflict below should be settled before the spec it affects is signed off. No answer has been assumed for them.

## Settled by the decisions

| Pair | Resolution |
| --- | --- |
| D197 and D61, D174 | The later owner decision wins: hub crafting is tier 1 only. |
| D202 and D43, D103 | Only the base reset and refund are replaced. |
| D232, D233 and the caps kept by D169 | Written exceptions for mob damage and ambush; other caps stay. |
| D191 and D123 | Stone is a narrow exception. |
| D194 and the trading ban | A game-run exchange is not player trading; bound booster Cloth stays excluded. |
| D220 and D178 | Invites are deferred until after launch, consistent with D143. |
| D257 and D179 | D179's cosmetic-only limit covers Personal Realm rank rewards; gear access fits D34. |
| D277 and D13 | Original sounds are now allowed. |
| D284 and D143 | D143 holds until the quest rework. |
| D244 and hunted quests | Only forced lures go; the opt-in objective stays for the spec to adapt. |
| D230 and D182 | D182's Credit prices remain final. |
| D260 and the earlier right-click idea | The later answer wins. |

## Conflicts for the owner (resolved 2026-12-29)

Option A was the lead's suggestion in each case. The Status column gives the decision that settled it.

| ID | Conflict | Decisions | What conflicts | Needed before | Options | Status |
| --- | --- | --- | --- | --- | --- | --- |
| OC-01 | Queued squads before parties | D187, D220, D215, D207 | Co-op is at launch but parties and invites come after, so launch squads are strangers from the queue. Leader-only access lets a stranger carry others into locked regions, and party-default Realm visits have no parties to apply to. | Quests and regions; Personal Realm | A. Keep every-member access and Private visits until parties ship; B. Apply both rules to queued squads; C. Apply leader access to queued squads but keep visits Private | Resolved by D291 |
| OC-02 | Manual launch and split variant queues | D263, D273 | With few players online, separate variant queues that never launch on their own can leave players waiting. | Quests and regions | A. Keep both, show waiting counts and an obvious Launch Now; B. Delay variants until enough players are online; C. Allow an automatic launch for variant queues only | Resolved by D294 (lead interpretation) |
| OC-03 | Neon per group | D252 | Counting 40 Neon per group lets the whole hub glow far more, and Neon is costly on phones. | Controls and onboarding (performance) | A. Keep per group and watch it in phone tests; B. Keep per group and add a whole-hub ceiling after phone tests | Resolved by D295 (lead interpretation) |
| OC-04 | Refund automation | D276 | Rifters cannot issue Robux refunds. The lead read the answer as duplicate-grant protection and self-serve restore, but `monetization-tech.md` records a Roblox Transaction Refunded webhook that could automate removing refunded benefits through an external endpoint. | Robux | A. Confirm duplicate protection and self-serve restore; owner reviews refunds; B. Also build webhook-based removal of refunded benefits before any sale | Resolved by D296 (lead interpretation) |
| OC-05 | Prestige gates above the level cap | D203, D60 | Gates at levels 70 and 100 are unreachable while the live cap is 50, and region tiers 8 to 11 have no maps. | Personal Realm and prestige | A. Open those gates when D60 raises the cap; B. Raise the level cap for prestige now; C. Lower the last two gates | Resolved by D289 |
| OC-06 | What else prestige resets | D203, D197, D231, D190, D43, D103, D175 | Resetting level and Realm upgrades removes the Craft station needed for higher recipes and the Stash needed for storage upgrades. A reset level also brings back beginner loadout protection, lowers the 500 x level class-change price and affects stat points and level-gated passives. Whether skills, trees and region unlocks survive is unstated. | Personal Realm and prestige | A. Keep the Stash and Craft stations and judge protection and prices by highest level reached; B. Full reset of all upgrades; spec proposes the rest; C. Keep storage and crafting access through prestige without the stations | Resolved by D290 |
| OC-07 | Stacked income | D225, D247, D227, D204, D201, D240, D257, D268, D288 against D230 | Several answers add loot, materials or Credits while another asks to drain surplus Credits. Older rules say added loot and quest rewards replace income. | Loot and gear | A. Simulate all together and let the lead scale amounts inside the caps; B. Bring the simulated totals back for a choice of which sources to trim | Resolved by D297 (lead interpretation) |
| OC-08 | Reach of the 0.1% Legendary roll | D227, D71, D143 | It is open which Legendary items qualify, whether the roll is per item or per container, and whether mob drops (never Legendary, capped at 150 Credits) and the tutorial are included. | Loot and gear | A. A chosen pool of Legendary gear, per gear drop and per container, excluding mobs and the tutorial; B. Every loot roll, including mobs; C. Gear drops only | Resolved by D293 |
| OC-09 | Scope of tier 1 hub crafting | D197, D174, D180 | "Beginner / tier 1" is undefined. Alchemy has no station, and it is open whether salvage, repair, level upgrades and quality enhancement stay at the hub. | Crafting and materials | A. Hub crafts Common only and keeps salvage and repair; upgrades move home; B. Hub crafts Common and Uncommon; everything else moves home; C. Only crafting moves; salvage, repair and upgrades stay at the hub | Resolved by D298 (lead interpretation) |
| OC-10 | Magic strikes against elites | D242, D86 | Elites are a boss tier, and D86 bars damage spells against bosses. | Combat and raids | A. Physical strikes only against elites; B. All class strikes may hit elites | Resolved by D299 (lead interpretation); corrected by D303 (owner: spells too, on elites only) |
| OC-11 | Bound items and drops | D221, D34, D181 | Any squadmate picking up drops could pass on bound faction or crafted gear. Bible 14 forbids gifting premium items. | Loot and gear | A. Ordinary items and gear pass; bound and premium items stay with their owner; B. Everything except premium items passes, as today | Resolved by D300 (lead interpretation) |
| OC-12 | Carried squadmates | D215, D167 | Research 12's version of this option gave carried members no permanent unlock. Whether they earn quest progress in that region, and what happens if the leader leaves, is open. | Quests and regions | A. Visit only: no unlock or main-quest progress; B. Visit and earn progress | Resolved by D301 (lead interpretation) |
| OC-13 | Convergence check and FP cap | D211, D209, D41 | Research 17's option used the starting player's own ranks, while the live check uses the highest FP on the server. It is also open whether the 150 FP Convergence reward counts toward the 600 weekly cap and whether the cap applies before the genre multiplier. | Factions | A. Starting player's own ranks; reward outside the cap; cap before the multiplier as in D41; B. Highest FP on the server; reward inside the cap | Resolved by D292 |
| OC-14 | Gear conversion and old limits | D224, D199, D49 | D49 clamps old weapons above their cap, and the Combat gate could stop players wielding gear they already own. Both pull against a migration that weakens nothing. | Loot and gear | A. Converted items keep their strength and stay wieldable by current owners; B. Apply D49 and the Combat gate to converted items | Resolved by D302 (lead interpretation) |

## Resolution log (rev 52, 2026-12-29)

- **OC-01** resolved by D291 (Squad access before parties) in `games/extract/docs/DECISIONS.md`.
- **OC-02** resolved by D294 (Variant queue fallback) in `games/extract/docs/DECISIONS.md`.
- **OC-03** resolved by D295 (Neon fallback) in `games/extract/docs/DECISIONS.md`.
- **OC-04** resolved by D296 (Purchase recovery scope) in `games/extract/docs/DECISIONS.md`.
- **OC-05** resolved by D289 (Level cap 100 with prestige) in `games/extract/docs/DECISIONS.md`.
- **OC-06** resolved by D290 (Prestige resets all Realm upgrades) in `games/extract/docs/DECISIONS.md`.
- **OC-07** resolved by D297 (Income balanced by simulation) in `games/extract/docs/DECISIONS.md`.
- **OC-08** resolved by D293 (Reach of the 0.1% Legendary roll) in `games/extract/docs/DECISIONS.md`.
- **OC-09** resolved by D298 (Hub crafting services) in `games/extract/docs/DECISIONS.md`.
- **OC-10** resolved by D299 (Class strikes and the magic ban) in `games/extract/docs/DECISIONS.md`. *(2026-12-29: corrected by D303, owner: class strikes, including spells, hit elites.)*
- **OC-11** resolved by D300 (Bound items stay with their owner) in `games/extract/docs/DECISIONS.md`.
- **OC-12** resolved by D301 (Carried squadmates' progress) in `games/extract/docs/DECISIONS.md`.
- **OC-13** resolved by D292 (Convergence reward outside the FP cap) in `games/extract/docs/DECISIONS.md`.
- **OC-14** resolved by D302 (Conversion keeps saved stats) in `games/extract/docs/DECISIONS.md`.

## Details left to the specs

- Pacing for levels 51 to 100 (D289), and the prestige reset details listed in D290.
- The Legendary pool for the 0.1% roll (D293), the variant queue wait (D294), and where Alchemy, level upgrades and quality enhancement happen (D298).

- Whether free boosters share daily caps and need a weekly extraction, and holding the Tier II and III prices for later (D237, D238, D240).
- Whether paid storage needs the home Stash (D239, D231).
- Whether tutorial skippers can earn replay loot (D268, D269).
- The starting theme before any extraction and the theme after a class change (D202, D205).
- Pacing for 285 material units (D192) and emote prices (D236).
- Which slot Vanish uses (D243) and where hub services move when Y opens Character (D261).

## Proposed spec order

Each spec needs owner sign-off and a cross-check against every decision it touches. D186 asks for parallel building, so the combat and Robux specs may be drafted alongside earlier ones.

| # | Spec | Covers | Decisions | Research |
| --- | --- | --- | --- | --- |
| 1 | Tag registry | One registry with public and internal tags, no gradual discovery; material families and interchangeability first, then creature, item and quest tags; migration from hardcoded ids. | D212, D282, D283, D284,  | 22 |
| 2 | Crafting and materials | Material-matched Personal Realm Phase 1 costs (the earlier material-cost review): 285 units in total split across the ten purchases, Stone common in every region, regional supply and pacing, the 2:1 hub exchange, any available essence for Legendary, chosen Blacksmith pieces, tier 1 hub crafting versus the home Craft station, and the materials tab. | D191, D192, D193, D194, D195, D197, D249, D282, D290, D298 | 06, 07, 22 |
| 3 | Personal Realm and prestige | Stations, themes, visits, capped resource generators, class-change theme reset, Phase 2 wings, storage upgrades, interior budget; the general prestige reset and bonus pool. | D201, D202, D203, D204, D205, D206, D207, D231, D250, D253, D289, D290, D291, D297 | 10, 08, 11 |
| 4 | Progression | Mixed character XP, skill cap 100 and the curve after 50, Combat gear gating, stat points. | D196, D198, D199, D200, D289, D290, D302 | 08 |
| 5 | Loot, gear and economy | Weapon conversion, gear drops, Legendary sources and the 0.1% roll, Blacksmith upgrades and quality enhancement, personal container loot, drops between squadmates, Credit sinks, and the extended economy simulation. | D221, D224, D225, D226, D227, D228, D229, D230, D247, D248, D293, D297, D300, D302 | 05, 07 |
| 6 | Combat, raids and loss protection | Added to the requested list because these decisions and three held listings have no other home. Escalation, collapse, beginner protection, Safe Pocket and Camp Kit, damage and ambush caps, class strikes, Vanish, lures, mob limits, boss playtests, first enemies, revives. | D186, D187, D188, D189, D190, D232, D233, D234, D235, D242, D243, D244, D245, D264, D290, D291, D299 | 02, 03, 04, 15 |
| 7 | Factions and Convergence | Weekly FP cap, genre multipliers, rank rewards, Convergence requirement and map rule. | D209, D210, D211, D256, D257, D258, D292, D297 | 09, 17 |
| 8 | Quests, regions and live ops | New places, region locks, leader access, the multi-route main questline, claims, contracts, events, quest bosses, guide quests, community goals, variants, cadence and retention. | D185, D214, D215, D216, D217, D218, D246, D259, D271, D272, D273, D274, D275, D284, D291, D294, D301 | 12, 13, 17 |
| 9 | Extraction readout and codex | Server-written readout and the bestiary, glossary and lore journal. | D208, D213, D279, D285, D286, D287, D288, D297 | 23, 19, 11 |
| 10 | Controls, onboarding, performance and presentation | Bindings and layouts, accessibility, queue launch, parties timing, class pick and previews, tutorial rules, budgets, art and audio. | D219, D220, D222, D223, D251, D252, D254, D255, D260, D261, D262, D263, D265, D266, D267, D268, D269, D270, D277, D278, D280, D281, D291, D294, D295 | 11, 14, 15, 16, 19 |
| 11 | Robux | First cosmetics and emotes, prices, boosters and caps, free grants, later storage and squad boosters, receipts and recovery. | D236, D237, D238, D239, D240, D241, D276, D296 | 18, monetization, monetization-tech |
