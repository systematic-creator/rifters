# Rifters — Premium purchase strategy (non-unbalancing, PvE)

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](../../games/extract/docs/DECISIONS.md). Building waits for signed-off specs.
>
> - **D296 Purchase recovery scope.** *Lead interpretation, pending owner change:* D276 means **keeping receipt IDs, preventing duplicate grants and restoring purchases** paid for but not received. Roblox does send a refund webhook, which corrects D276's note that games are not told; using it **needs an external endpoint later** and separate owner approval. Until then the owner reviews refunds. Rifters still cannot issue Robux refunds.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D236 First paid set.** The first paid set is **cosmetics and emotes**. Every product stays off until sys_owner approves it (D181).
> - **D237 Prices.** Boosters cost **49 / 99 / 149 Robux** by tier. Cosmetics keep the proposed **49 to 99 Robux**.
> - **D238 Later boosters.** Later boosters are **Tier I only, with daily caps**. The cap values are set in the Robux spec.
> - **D239 Storage and squad boosters later.** **Extra storage and squad boosters** may both be sold later. Replaces Bible 14's "selling stash space is not approved". *Lead interpretation, pending owner change:* keep paid storage modest so it is not pay-to-win; squad boosters cover XP and resources only, never FP.
> - **D240 Free boosters and cosmetics.** Every player gets **one free tier I XP booster and one free tier I resource booster each week**, plus **one free cosmetic each month**.
> - **D241 Private servers.** Whether to offer private servers is **decided after launch**.
> - **D276 Automated purchase recovery.** The owner chose to **automate refunds first**. *Lead interpretation, pending owner change:* Roblox handles Robux refunds and does not tell games, so this means keeping receipt IDs, automatically preventing duplicate grants, and letting players restore purchases they paid for but did not receive. *Design note:* Rifters cannot issue Robux refunds itself, but `monetization-tech.md` records that Roblox sends a Transaction Refunded webhook, which would need an external endpoint and separate approval. Whether that counts as the automation wanted is an open item (research 24). *(2026-12-29: see D296.)*

**Status: Proposal pending owner sign-off.** Every proposed product, name, price, limit and rule below needs lead review and owner approval. Nothing here creates a product.
**Read:** Rifters `main` `9e1ee1b`, Game Bible rev 47. The owner's decision of 2026-12-29 to allow optional Robux purchases in Rifters overrides the older no-Robux notes for this research.

## Summary

- Sell **cosmetics first**, then **fixed, bound kits** and **small timed boosters**. Never sell FP, Credits, revives or random items.
- Proposed premium kits reuse existing weapons at catalog values. They would end when the weapon breaks or after **1 or 2 raids**, and cannot be repaired, sold or salvaged.
- **Do not sell FP boosters.** Resource boosters give only bound, non-sellable components, so they cannot become FP.
- The free Camp Kit, the 1-slot Safe Pocket and every map remain available to everyone.
- Delay any product that fails the economy simulation against the current free-player baseline.

ARC Raiders is a useful reference for loadouts, but its real-money store sells cosmetics and its equipment is found or earned in play [1], [2]. Selling functional kits in Rifters would therefore go further than ARC Raiders does.

## Sources

All web sources were checked on **2026-12-29**. Older publications are marked.

1. **Raider Tokens** — ARC Raiders Wiki. <https://arcraiders.wiki/wiki/Raider_Tokens> (checked 2026-12-29)
2. **Free Loadout** — ARC Raiders Wiki. <https://arcraiders.wiki/wiki/Free_Loadout> (checked 2026-12-29)
3. **ARC Raiders** — Steam / Embark Studios. <https://store.steampowered.com/app/1808500/ARC_Raiders/> (checked 2026-12-29)
4. **Arc Raiders' Cosmetics Just Got Cheaper After Community Backlash** — TheGamer. <https://www.thegamer.com/arc-raiders-price-reduction-cosmetics-duo-queue/> (published 2025-11-13; checked 2026-12-29)
5. **Escape from Tarkov** — Wikipedia contributors. <https://en.wikipedia.org/wiki/Escape_from_Tarkov> (checked 2026-12-29)
6. **Escape from Tarkov** — Steam / Battlestate. <https://store.steampowered.com/app/3932890/Escape_from_Tarkov/> (checked 2026-12-29)
7. **How Escape From Tarkov wiped out years of goodwill in one catastrophic week** — PC Gamer. <https://www.pcgamer.com/games/fps/how-escape-from-tarkov-wiped-out-years-of-goodwill-in-one-catastrophic-week/> (published 2024-04-29; checked 2026-12-29)
8. **Revives** — Official DOORS Wiki. <https://doorsgame.wiki/wiki/Revives> (checked 2026-12-29)
9. **How to Get and Use Bonds in Dead Rails** — Beebom. <https://beebom.com/how-to-get-and-use-bonds-in-dead-rails/> (published 2025-04-14; checked 2026-12-29)
10. **Dead Rails Classes: All 35, Prices and How to Get Them** — Roblox Database. <https://robloxdatabase.com/guides/dead-rails-classes/> (checked 2026-12-29)
11. **Shops** — Official Pressure Wiki. <https://urbanshade.org/wiki/Shops> (checked 2026-12-29)
12. **Item Skins** — Grace Wiki (Miraheze). <https://grace.miraheze.org/wiki/Item_Skins> (checked 2026-12-29)
13. **Paid random items policy guidelines** — Roblox. <https://create.roblox.com/docs/production/monetization/paid-random-items> (checked 2026-12-29)
14. **Private servers** — Roblox. <https://create.roblox.com/docs/production/monetization/private-servers> (checked 2026-12-29)
15. **Passes** — Roblox. <https://create.roblox.com/docs/production/monetization/passes> (checked 2026-12-29)
16. **Subscriptions** — Roblox. <https://create.roblox.com/docs/production/monetization/subscriptions> (checked 2026-12-29)
17. **Turn your creativity into income on Roblox** — Roblox. <https://create.roblox.com/docs/production/earning-on-roblox> (checked 2026-12-29)
18. **Roblox Developer Exchange Program** — Roblox. <https://create.roblox.com/docs/production/monetization/developer-exchange> (checked 2026-12-29)
19. **Creator Rewards** — Roblox. <https://create.roblox.com/docs/creator-rewards> (checked 2026-12-29)
20. **Roblox Plus** — Roblox. <https://create.roblox.com/docs/production/monetization/roblox-plus> (checked 2026-12-29)
21. **Loot box** — Wikipedia contributors. <https://en.wikipedia.org/wiki/Loot_box> (checked 2026-12-29)
22. **Community Standards** — Roblox. <https://about.roblox.com/community-standards> (checked 2026-12-29)
23. **Monthly Spending Limits and Notifications FAQ** — Roblox Support. <https://en.help.roblox.com/hc/en-us/articles/4409558125460-Monthly-Spending-Limits-and-Notifications-FAQ> (checked 2026-12-29)
24. **Immersive ads** — Roblox. <https://create.roblox.com/docs/production/monetization/immersive-ads> (checked 2026-12-29)
25. **Rewarded video ads** — Roblox. <https://create.roblox.com/docs/production/promotion/rewarded-video-ads> (checked 2026-12-29)
26. **PolicyService** — Roblox. <https://create.roblox.com/docs/reference/engine/classes/PolicyService> (checked 2026-12-29)
27. **Regional pricing** — Roblox. <https://create.roblox.com/docs/production/monetization/regional-pricing> (checked 2026-12-29)

## Source notes

1. Paid currency buys cosmetics and premium reward passes. Lists token bundles but no cash prices.
2. A free basic loadout is available when starting a raid.
3. Paid base game; deluxe edition adds cosmetics and tokens. Prices seen were list prices during a temporary sale.
4. Older: reports complaints about cosmetic prices and Embark's price cuts and refunds in November 2025.
5. Editions differ in starting equipment and stash size. In-game equipment is bought from traders or the player market.
6. Current edition list prices; temporary discounts were also displayed.
7. Older: covers the 2024 backlash to the Unheard Edition.
8. Roblox game. Revive prices; notes that prices can vary by account and region.
9. Older: Bonds are earned in play and buy classes, boosts and equipment.
10. Secondary guide: classes can be bought with earned Bonds, and Bonds can be bought with Robux. Individual pack prices are not relied on here.
11. Roblox game. Lists prices for buying in-game currency with Robux.
12. Roblox game. Skins are randomly obtained and some grant unique effects. No Robux price verified.
13. Applies to direct and indirect paid random items and lists enhanced resource drops among probability modifiers. Requires odds disclosure and respects per-user restrictions.
14. Private servers may be free or charge a monthly Robux fee. Changing the price cancels active subscriptions.
15. Passes are one-time purchases. Ownership must be checked again; free trials return true from the general ownership check.
16. Auto-renewing monthly subscriptions start at 49 Robux. Creators receive 70% of Robux subscriptions.
17. Creators generally earn 70% of Robux sales in their game.
18. Standard rate $0.0038 per Earned Robux; $0.0054 for certain purchases by verified U.S. adults. Minimum cash-out 30,000 Earned Robux, age 13 or older.
19. Engagement rewards, including 5 Robux per qualifying daily Active Spender.
20. Roblox covers subscriber discounts. Also describes transfers between users.
21. Summarizes Belgian and Dutch decisions from 2018 and Brazil's restriction, with enforcement from March 2026. Secondary source for national rules.
22. Prohibits gambling and deceptive content used for monetization. A bundle containing a random item is itself a paid random item.
23. In most regions, parents can set monthly spending limits for children under 13.
24. Ads must be hidden or replaced for ineligible users.
25. Ad rewards must not be random or unbalance the economy.
26. Per-player flags for ads and paid random items.
27. Custom shop interfaces should read the current product price at runtime.

Internal sources: `docs/GAME_BIBLE.md` rev 47; `docs/bible/01-pitch.md`, `docs/bible/03-4-economy-and-factions.md`, `docs/bible/03-5-convergence-light-stash-onboarding.md`, `docs/bible/03-6-quests-and-bases.md`, `docs/bible/03-7-levels-and-enemy-levels.md`, `docs/bible/03-9-research-crafting-classes.md`, `docs/bible/10-content-rules.md`; `games/extract/docs/DECISIONS.md`, `design.md`, `economy.md`, `gear.md`, `factions.md`, `loot_layers.md`, `progression.md`; `games/extract/shared/src/shared/ItemDb.luau`, `Weapons.luau`, `Shop.luau`, `Cosmetics.luau`.

## 1. How successful games monetize — verified facts, then opinion

| Game | Verified facts | Opinion for Rifters |
| --- | --- | --- |
| **ARC Raiders** (PC and consoles) | A paid game: Steam lists $39.99 for Standard and $59.99 for Deluxe; Deluxe adds cosmetics and 2,400 Raider Tokens [3]. Tokens buy cosmetics and premium reward passes [1]. Players can deploy with a free basic loadout [2]. After complaints, Embark announced lower cosmetic prices and refunds of the difference in November 2025 [4]. | Keep loot exciting by having the best gear come from raids. Watch price complaints and correct them for earlier buyers too. Be clear that selling equipment is a Rifters-specific choice. |
| **Escape from Tarkov** (PC) | Four editions give progressively more starting equipment and larger stashes [5]. Steam list prices: Standard $49.99, Left Behind $81.99, Prepare for Escape $109.99, Unheard Steam Edition $184.98 [6]. Equipment inside the game is looted or bought with in-game currency from traders or other players [5]. The $250 Unheard Edition in 2024 caused a major backlash, especially among owners of the $150 Edge of Darkness Edition [7]. | Avoid selling permanent progression or large storage advantages. Never reduce what an earlier purchase promised. Do not copy player trading. |
| **DOORS** (Roblox) | The official wiki lists one revive at 40 Robux on the death screen, or five for 145 Robux in the lobby; revives can also be earned. Prices vary by account and region [8]. I found no reliable published source on player reaction. | Do not offer purchases on the death screen, when a player is most pressured. |
| **Dead Rails** (Roblox) | Bonds earned in play buy classes, boosts and equipment [9]. A more recent guide says Bonds can also be bought with Robux and that every shop class remains available for earned Bonds [10]. The recent guide lists 5 Bonds for 65 Robux [10]. No reliable reaction source found. | Keep a free route to every functional benefit. Do not sell a currency that mixes with earned currency. |
| **Pressure** (Roblox) | The official wiki lists currency packs: 300 Kroner for 49 Robux, 750 for 99, 2,500 for 325, 5,000 for 599 and 10,000 for 1,099 [11]. No reliable reaction source found. | These are useful small price points. Do not sell Credits, because Credits can affect the whole economy. |
| **GRACE** (Roblox) | Item skins are obtained randomly, and some grant unique effects [12]. No Robux price or reliable reaction source was verified. | Sell chosen cosmetics directly. A cosmetic must never change gameplay. |

## 2. Tiered kit loadouts — proposal pending owner sign-off

Existing catalog weapons (`games/extract/shared/src/shared/Weapons.luau`): Crowbar 22 damage and 14 durability; Bat with Nails 24 and 10; Machete 30 and 12. Each swing costs 1 durability (`games/extract/docs/gear.md` §1). The General Store sells a Bat with Nails for 180 Credits and a Machete for 240 Credits.

All values in this section are **proposals**.

| Tier | Name | Robux | Fixed contents | Ends after |
| --- | --- | --- | --- | --- |
| Free | Camp Kit (existing) | 0 | Crowbar, 2 bandages, 1 battery, 1 Zip Soda | Existing rules |
| 1 | **Trailkeeper Pack** | 25 | 1 Bat with Nails, 2 bandages, 1 battery | 1 deployed raid, or when the weapon breaks |
| 2 | **Wayfinder Pack** | 49 | 1 Machete, 3 bandages, 2 batteries | 2 deployed raids, or when the weapon breaks |
| 3 | **Hearthbound Pack** | 79 | 1 Machete, 1 medkit, 2 bandages, 3 batteries, 1 canned food | 2 deployed raids, or when the weapon breaks |

- Weapons are catalog versions at level 1, with no prefixes, suffixes or affixes. No tier sells Rare or better gear. Tier 3 uses the same Machete as tier 2 and adds supplies. Faction-exclusive weapons are not sold.
- **How fast the advantage ends:** after the 10 or 12 swings of the purchased weapon, or at the stated raid limit, at most about **10 to 24 minutes** of raiding. When the weapon breaks during a raid, remove only the weapon; remaining kit supplies can be used until the last allowed raid ends. Remaining supplies from that kit then disappear; say this before purchase. The player may also discard a kit, with confirmation.
- **Timing:** equip one premium kit in the hub before deploying. The raid count starts only when the player actually enters the raid. An unused kit stays in a separate purchase inbox indefinitely.
- **Limits:** at most **2 premium kits purchased per UTC day** and **3 unused premium kits** held. Unlock gameplay purchases after the tutorial and at **level 5**, so new players learn the free loop first.
- **Repair:** premium items cannot be repaired. Otherwise a repair would extend a paid advantage. When the weapon reaches 0 it is shown as used up and removed permanently. This differs from the approved design for normal gear, where broken gear remains repairable. The current `games/extract/docs/gear.md` header says that approved design is not yet built.
- **Extraction:** remaining durability and raid count carry back until the kit ends.
- **Death, MIA and leaving:** the deployed kit is lost under the normal loss rules. The free Safe Pocket keeps its existing eligibility. One premium item saved there retains its remaining uses, and the raid counts against the kit. A saved item from a failed raid expires at the end of the kit's original raid limit, so the player may use it only if another raid remains; an item saved from a kit's final raid expires immediately. The confirmation screen states this. Do not sell insurance or revives.
- **Selling, salvage and conversion:** every premium item is worth **0 Credits**, cannot be sold, salvaged, researched, turned into another item, delivered for a quest or offered as tribute, and does not count toward extraction-value XP. Follow the free Camp Kit precedent in D89 and D107.
- **Storage:** remaining premium items can go in the stash, never the vault. If the stash is full, the purchase waits in the purchase inbox.
- **Free Camp Kit:** unchanged. It remains free whenever the loadout has no weapon. When a premium kit ends, the player can claim the Camp Kit as usual. If the premium weapon breaks during a raid, the player can still use another carried weapon or avoid combat, as with any broken normal weapon. Never replace a player's saved loadout automatically; ask which loadout to deploy and move existing items back to the stash with confirmation.
- **Free players:** they can find the Bat with Nails and Machete or buy them for Credits. Rare and better found, crafted and FP gear remains stronger over time. In addition, every player earns one free Trailkeeper Pack after **5 successful extractions in a UTC week**, at most once per week. If simulation shows free players falling behind, give the free kit more often rather than weakening raids.

## 3. Tiered timed boosters — proposal pending owner sign-off

All boosters run only during **active raid time**. They pause in the hub, during teleports and offline, and start when the player activates them in the hub.

| Booster | Tier 1 | Tier 2 | Tier 3 |
| --- | --- | --- | --- |
| **Bright Hours** — character XP | ×1.10, 15 min, **25 Robux** | ×1.20, 30 min, **49 Robux** | ×1.25, 60 min, **89 Robux** |
| **Mender's Stores** — resources | +2 bound Cloth per raid, 15 min, **25 Robux** | +3 per raid, 30 min, **49 Robux** | +4 per raid, 60 min, **89 Robux** |
| **Shared Lantern** — squad XP | ×1.10, 30 min, **69 Robux** | ×1.20, 30 min, **99 Robux** | ×1.25, 60 min, **149 Robux** |
| Shared squad FP booster — comparison only | ×1.05, 30 min; would be 99 Robux | ×1.10, 30 min; would be 149 Robux | ×1.10, 60 min; would be 199 Robux |
| **Shared Stores** — squad resources | +2 per raid, 30 min, **69 Robux** | +3 per raid, 30 min, **99 Robux** | +4 per raid, 60 min, **149 Robux** |
| FP booster — comparison only | ×1.05, 15 min; would be 49 Robux | ×1.10, 30 min; would be 79 Robux | ×1.10, 60 min; would be 129 Robux |

These are proposed values.

- **XP:** applies only to character XP from a successful extraction, after existing genre multipliers and taper. It does not apply to skill XP, which the Bible says is never bought (Bible 3.15), or to Rift Shards, FP or quests. Bonus XP is capped at **+25%** of the base XP and at an extra **500 XP per UTC day**.
- **Resources:** a fixed bonus on successful extraction, not a change to drop chances. Roblox lists enhanced resource drops as a type of paid random item [13]. Bonus Cloth is bound: it can be used for crafting, building or repair, but cannot be sold, delivered for quests or converted into sellable items. Cap bonus resources at **12 Cloth per UTC day**. Components are currently not sold anywhere (`games/extract/docs/loot_layers.md`), so this needs explicit owner approval; see conflicts.
- **Squad boosters:** the buyer and up to **3** squadmates in the same raid receive the same effect, free for the other members. Any squadmate may decline. Solo players can buy them too, but the shop tells them a personal booster is cheaper.
- **Stacking:** one XP effect and one resource effect may run together. Overlapping effects of the same kind never multiply: only the highest applies. Buying the same tier queues its time; a different tier waits in the inbox. No more than **60 minutes** of active and queued time per kind may be held. Each player can buy at most **2 boosters per UTC day**. A received squad bonus counts toward the recipient's daily caps.
- **Free alternative:** every player receives one free Tier 1 XP booster after the first successful extraction of each UTC week.

### FP boosters

**Recommendation: exclude FP boosters entirely.**

| Choice | Benefit | Problem |
| --- | --- | --- |
| Exclude (recommended) | Bible 3.8 stays unchanged; no new FP source; no conversion leak | One fewer product |
| Sell capped FP boosters | Gives the owner the option that was raised | Even the comparison options above, capped at +20 bonus FP per player per day across all factions and squad boosters, would add an FP source and let paying players reach ranks sooner. Bible 3.8 treats roughly 7 to 26 days to tier 5 as the fastest acceptable. It would need approval from the lead and the owner. Hub faction stages and the Convergence unlock depend on the highest FP present (Bible 3.8 and 3.9), so paid FP could also change the shared hub for other players |

**Indirect FP:** selling a faction's genre items gives 0.2 FP per Credit of value (Bible 3.8). A resource booster that added genre items, such as Scrap Metal, which belongs to the western and post-apocalyptic genres, could therefore raise FP. Unbound items could also be sold for Credits and save the player supplies. Cloth is a general component in every genre, but it still has a trader value, so it must be bound too.

To prevent this:
1. Resource bonuses are fixed, bound Cloth only. Genre items, essences and quest items are never added.
2. 
3. Anything crafted, repaired or built with a bonus component must not produce a sellable item or FP. Permanently mark every resulting item as bound, even if crafted items later lose the temporary binding in D48. Never allow bonus components to count toward Convergence tribute.
4. Kits and boosters do not change loot rolls for the squad.

A stronger kit can still help a player survive and extract more normal loot. That indirect effect cannot be removed completely, which is why kits are modest and short-lived. The economy simulation must show that no faction tier is reached earlier than baseline. If it fails, reduce or remove the product.

## 4. Other premium offers — proposal pending owner sign-off

| Offer | Proposed price | Free players keep | Recommendation |
| --- | --- | --- | --- |
| Cosmetics | 49 to 149 Robux for one; 249 for a fixed bundle | All existing faction beam colors and other earned cosmetics | Launch first. Build from primitives. No gameplay change; flashlight colors must not change brightness, range or visibility to bosses |
| Emotes | 39 Robux each, playable in the hub | Default movement and all existing earned animations | Launch first. No emote hides a player or masks enemy warnings in a raid |
| Extra stash space | 149 Robux one-time for **+100 stash weight**, 399 for **+300**, never more than +300 | All free stash capacity and every base upgrade, 400 up to 1,600 weight | Later, only after storage caps exist. Stash limits are an anti-hoarding lever (Bible 3.11), so extra space has an economic effect. Never sell Safe Pocket slots |
| Private servers | Later: offer **free** private servers on the existing experience; or charge **99 Robux per month** if the owner prefers | All public matchmaking and reserved squad raids | Later. Use the existing experience only. Private servers must give the same loot and rewards |

Squad raids already run on reserved servers (`design.md` §4), and the Convergence ritual needs at least 2 players on live servers (Bible 3.9). Check that a private hub returns players to the right hub and does not grant easier rewards before enabling private servers. Roblox lets the owner enable private servers for the experience [14].

## 5. Game passes, developer products and subscriptions — verified facts and proposal

**Verified:**
- Passes are one-time purchases. Roblox points repeatable items, such as temporary power-ups, to developer products [15].
- Game subscriptions renew monthly. Robux subscriptions cost at least 49 Robux and pay the creator 70% [16].
- Creators generally receive 70% of Robux spent in their game [17]. DevEx converts Earned Robux at $0.0038, or $114 per 30,000; certain purchases by verified U.S. adults convert at $0.0054 [18].
- Creator Rewards pays 5 Robux for a qualifying Active Spender who spends at least 10 minutes in the game, under its conditions [19]. Roblox Plus discounts are paid for by Roblox [20].

**Calculated examples:** 100 Robux sold in game gives about 70 Earned Robux, or about **$0.266** at the standard rate. 1,000 Robux gives about **$2.66**. These are illustrations before any other adjustments.

**Proposal:**
- Use **game passes** for permanent cosmetics, emote collections and the optional stash upgrade.
- Use **game passes** for individual permanent emotes as well, since each is a one-time unlock. Use **developer products** for consumable kits and timed boosters.
- Use Roblox's own private-server setting for private servers.
- **No game subscription at launch.** Automatic renewal adds spending risk.
- Let Creator Rewards work without special offers.
- **No gifting, trading or Robux transfers** between players, consistent with the no-trading rule.
- Price points of 25, 49, 79, 99, 149 and 249 Robux sit near the observed Roblox prices: DOORS revives at 40 and 145 [8] and Pressure currency at 49 and 99 [11].

## 6. Roblox policy — verified facts and proposal

**Verified:**
- Players must see all possible outcomes and actual numerical odds of paid random items before purchase. This includes purchases made with in-game currency bought with Robux and items that improve the odds of random outcomes. Odds are displayed as percentages totaling 100% [13].
- Where `ArePaidRandomItemsRestricted` is true, the user cannot use paid random item generators. Roblox lists alternatives such as free rewards, fixed outcomes or hiding the offer [13].
- Belgium treated several paid loot boxes as gambling in 2018; the Netherlands also acted in 2018. Brazil passed a law restricting loot boxes for under-18s, enforced from March 2026 [21]. This is a summary from a secondary source, not legal advice.
- Roblox prohibits gambling and deceptive content used for monetization [22].
- In most regions, parents can set monthly spending limits for children under 13 [23]. Players under 13 may be unable to join private servers because of privacy settings [14].
- Ineligible users must not see ads [24]. Rewarded ad rewards must be developer products, cannot be random, and must not inflate currency or unbalance the economy [25].

**Proposal:**
- Sell only fixed contents shown in full before purchase. No crates, random kits, random affixes or luck boosts.
- Do not sell Credits. Otherwise Credits could be treated as paid currency in any system that rolls random results.
- Check `PolicyService` on the server and cache the result per session [26]. If the check fails, offer only direct cosmetic purchases until a later successful check.
- Keep the 13+ Moderate rating. Apply the same protective rules to every player, because most parental spending limits described above cover children under 13. Re-check the experience questionnaire before launch if purchases change its answers.
- **No advertising** in Rifters. It would add pressure and interrupt a horror game.
- Never sell alcohol-related cosmetics or names.

## 7. Anti-predatory design and retention — proposal pending owner sign-off

| Safeguard | Proposal |
| --- | --- |
| No pressure | Shop only in the hub. No pop-ups during raids, after death, during the tutorial or on first joining. No countdown offers or fake scarcity |
| Clear offers | Show exact contents, Robux price read from Roblox [27], duration, raid limit, binding and loss rules. Put the free alternative on the same screen |
| Confirmation | Show a confirmation screen with **Cancel** focused first, then the Roblox purchase prompt |
| Spending limits | Optional personal daily and monthly Robux reminders, plus the daily product limits above. A monthly reminder appears at **300 Robux** in this game; it can be changed only in the hub. Limits never block delivery of an already completed purchase |
| No loss of value | Store unstarted purchases indefinitely. Pause timers outside raids |
| Fair matchmaking | Enemy scaling never rises because one player bought something |
| Reviewed changes | Announce balance changes that reduce an owned product, and restore equivalent value to affected owners where possible |

| Offer | Retention effect (opinion) | Fairness |
| --- | --- | --- |
| Cosmetics and emotes | Gives long-term self-expression | Highest; no gameplay effect |
| Kits | Makes returning after a loss easier | Moderate; limited by wear, binding and daily caps |
| XP and resource boosters | Shortens some repetition | Lower; keep small and test |
| Stash space | Reduces inventory management | Moderate; delays hoarding pressure |
| Squad boosters | Shares a benefit with friends | Good if nobody is pressured to buy; never show who in a squad has not paid |

**Metrics after a later launch:** compare free and paying players in weekly cohorts. Proposed review thresholds:
- Day 1, day 7 and day 30 retention for free and paying players. Review if free-player day 7 retention falls by more than **5 percentage points** from the pre-launch baseline.
- Extraction success rate: review if paying players are more than **10 percentage points** higher at the same level band.
- Credits, XP and FP per hour, and days to faction tiers: review any increase for either group beyond simulation; **no** earlier faction tier is acceptable.
- Purchases per payer, share of spend concentrated in the top spenders, purchases within **5 minutes** after a death, refund and support requests.
- Failed or delayed receipts, duplicate-grant reports and items waiting in the purchase inbox.
- Sentiment about fairness. Pause sales of a product if complaints rise sharply.

**If PvP is added later:** disable premium kits, XP effects that change combat, and resource effects in PvP, or normalize all participants to the same loadout. Keep cosmetics. Remove passive advantages from stash upgrades as well by using the same entry rules. Re-run balance tests before enabling PvP.

## 8. Conflicts with current Rifters documents

The owner's 2026-12-29 change overrides the old no-Robux rule for Rifters. Keep the bans on pay-to-win and loot boxes.

| Document | Current text or rule | Change needed after owner sign-off |
| --- | --- | --- |
| `docs/bible/01-pitch.md`, `docs/bible/10-content-rules.md`, D7 in `games/extract/docs/DECISIONS.md`, `docs/bible/13-decision-log.md` | No monetization now; later cosmetics only | Record the new decision |
| `games/extract/docs/design.md` §14 and later summary | No selling loot, Credits, backpack levels, stash space, revives or anything that changes raid outcomes | Allow only the approved kit, booster and storage types |
| `games/extract/docs/progression.md` | No Robux for XP or boosts, ever | Allow capped character-XP boosters or remove XP boosters from this plan |
| `docs/bible/03-6-quests-and-bases.md`, `games/extract/docs/base_plots.md` | No Robux anywhere in bases | Clarify that base upgrades stay earned; bonus bound components could still affect building |
| `games/extract/docs/faction-shops.md` | Cosmetics are never bought for Robux; later cosmetic types deferred | Keep faction cosmetics earned; allow separate premium cosmetics |
| `games/extract/docs/loot_layers.md` | Components cannot be bought anywhere | Approve the fixed resource bonus or remove resource boosters |
| `games/extract/docs/factions.md` §5, `Shop.luau`, `BlacksmithRules.luau` | Credits and FP earned only; no Robux in Blacksmith | Keep these rules for Credits, FP and Blacksmith prices; clarify wording |
| `games/extract/docs/quests.md` | No Robux affects events | Keep event rewards unboosted |
| D53, Bible 3.18 | Paid research speed-ups and premium research slot on hold | Keep on hold |
| `games/extract/docs/research.md` | No paid boosts; D7 stands | Keep research earned |
| `games/extract/docs/gear.md` | Broken gear remains repairable | Add an explicit exception for premium kits |

## 9. Open decisions for the owner

1. **How should the store start?**
   - A. Launch cosmetics and emotes first, then add kits and boosters after simulation (recommended).
   - B. Launch cosmetics and the two lower kits together.
   - C. Launch all proposed products together after simulation.
   - D. Sell cosmetics and emotes only.
2. **FP boosters:**
   - A. Exclude them (recommended).
   - B. Allow a capped bonus after a separate simulation.
   - C. Allow FP boosters only as free rewards earned in play, never for Robux.
   - D. Revisit after six months.
3. **Premium kit repair:**
   - A. No repair; kits end quickly (recommended).
   - B. Allow one Credit-paid repair at reduced durability.
   - C. Allow normal repairs but limit premium purchases to once a week.
   - D. Let the weapon remain as a free Crowbar equivalent after breaking.
4. **Private servers:**
   - A. Later, free private servers on the existing experience (recommended).
   - B. Later, paid at 99 Robux per month.
   - C. Try paid private servers on the Dev experience first, then decide on the live price.
   - D. Never offer private servers.

## 10. Recommended Rifters items — proposal pending owner sign-off

All prices and effects are proposals. Launch phases follow the recommended order in question 1.

| Original item name | Category | Tier | Fixed contents or effect | Type | Robux | Duration or wear | Free-player alternative | Launch phase | Rifters systems |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **Glasswing Beam** | Cosmetic | 1 | One selectable flashlight color, same brightness and range | Game pass | 49 | Permanent | Existing faction beam colors | First launch | Cosmetics |
| **Patched Wanderer Pack** | Cosmetic | 2 | One selectable backpack appearance from primitives | Game pass | 99 | Permanent | Default backpack and faction decor | First launch | Cosmetics, hub |
| **Hearthlight Collection** | Cosmetic | 3 | Fixed bundle of three named, shown backpack appearances | Game pass | 249 | Permanent | Default backpack | Later | Cosmetics |
| **Lantern Salute** | Emote | 1 | One hub emote | Game pass | 39 | Permanent | Default animations | First launch | Cosmetics, hub |
| **Campfire Gathering** | Emote | 2 | A shown set of three hub emotes | Game pass | 99 | Permanent | Default animations | Later | Cosmetics, hub |
| **Trailkeeper Pack** | Kit | 1 | Bat with Nails, 2 bandages, 1 battery | Developer product | 25 | 1 raid or 10 swings | Camp Kit; Bat with Nails for 180 Credits; free weekly Trailkeeper Pack after 5 extractions | Later | Gear, stash, economy |
| **Wayfinder Pack** | Kit | 2 | Machete, 3 bandages, 2 batteries | Developer product | 49 | 2 raids or 12 swings | Find a Machete or buy one for 240 Credits | Later | Gear, stash, economy |
| **Hearthbound Pack** | Kit | 3 | Machete, 1 medkit, 2 bandages, 3 batteries, 1 canned food | Developer product | 79 | 2 raids or 12 swings | Find a Machete or buy one for 240 Credits; buy supplies for Credits | Later | Gear, stash, economy |
| **Bright Hours I / II / III** | XP booster | 1 / 2 / 3 | Character XP ×1.10 / ×1.20 / ×1.25 | 3 developer products | 25 / 49 / 89 | 15 / 30 / 60 raid minutes | Normal XP; free weekly Bright Hours I after first extraction | Later | Progression |
| **Mender's Stores I / II / III** | Resource booster | 1 / 2 / 3 | +2 / +3 / +4 bound Cloth per successful extraction | 3 developer products | 25 / 49 / 89 | 15 / 30 / 60 raid minutes; 12 bonus items per day | Found and salvaged components | Later | Economy, stash, factions |
| **Shared Lantern I / II / III** | Squad XP booster | 1 / 2 / 3 | ×1.10 / ×1.20 / ×1.25 character XP for up to 4 squad members | 3 developer products | 69 / 99 / 149 | 30 / 30 / 60 raid minutes | Free share when another member activates one; normal XP | Later | Progression, hub |
| **Shared Stores I / II / III** | Squad resource booster | 1 / 2 / 3 | +2 / +3 / +4 bound Cloth per successful extraction for up to 4 squad members | 3 developer products | 69 / 99 / 149 | 30 / 30 / 60 raid minutes; same daily cap | Free share; found components | Later | Economy, factions, hub |
| **Side Locker I / II** | Extra stash | 1 / 2 | +100 / +300 stash weight; owning both gives only +300 | 2 game passes | 149 / 399 | Permanent | Free stash and base upgrades | Later | Stash, hub |
| **Rifters Gathering Server** | Private server | — | Private server on the existing experience with normal rewards | Roblox private-server setting | Free (alternative 99 per month) | Monthly if paid | Public servers and squad raids | Later | Hub |
