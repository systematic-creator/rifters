# 34 — Economy: player trading and bartering design

**Target file:** `docs/research/34-player-trading-and-bartering.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

## Summary

If sys_owner approves player trading, start with an optional hub Trade Post for bartering banked materials. Use fixed offers that other players can accept later, with no free-text messages. Keep the existing 2:1 hub material exchange as an immediate fallback. Add Credit offers only after the first version has been reviewed. Trading remains disabled unless the owner changes the current rules (D396).

## 1. Basis

Rifters main `1feef6d`, Game Bible rev 67 [1, 2, 3]. All proposed limits are for discussion. This report assumes the central economy registry proposed in research 33 and a server-authoritative transaction design.

## 2. Game survey

| Game | How trading works | Lesson for Rifters |
|---|---|---|
| Escape from Tarkov | NPC traders offer sales and barters [4]. The Flea Market lets players list items for other players, with a level requirement, item restrictions and an upfront listing fee [5]. | Restrict eligible items and unlock trading after some progression. An upfront fee can reduce spam but also punishes unsuccessful listings. |
| ARC Raiders | A recent guide reports no auction house or base-level player trade screen. Players can drop and pick up items during raids, and NPC vendors in Speranza buy and sell goods [6]. | This is close to Rifters today. Drop-based swaps do not guarantee that both players complete their side. |
| Albion Online | Marketplaces use buy and sell orders that remain active over time. The wiki lists a 2.5% order setup fee, an 8% sales tax reduced to 4% with Premium, and 30-day orders [7]. | Asynchronous orders help markets function, but several fees and a Premium discount would make a small Rifters market harder to explain. |
| Old School RuneScape | The Grand Exchange matches anonymous buy and sell offers asynchronously. Most sales pay a 2% tax [8]. Players can also trade directly by meeting [9]. | A common market gives better price information. Direct trading is simpler socially but requires both players to be present. |
| Path of Exile | The game relies heavily on barter with useful currency items. Its asynchronous merchant system lets players buy listed items without first meeting the seller and charges the buyer an additional gold fee [10]. | Show every fee before confirmation and deliver completed trades when the absent player returns. |
| Adopt Me! | Direct trades use a shared trade window. Players must pass a short test about safe trades and scams before receiving a Trade License [11]. | A brief first-use explanation is suitable for Rifters' 13+ audience. |
| Pet Simulator 99 | The Trading Plaza gathers traders in a separate server and includes an Auction Board [12]. | Gathering players improves liquidity, but Rifters should use its existing hub rather than require another place. |
| Blox Fruits | Players trade directly at designated locations, with a reported limit of five trades a day. Some tradable things were obtained with Robux [13]. | Daily limits are understandable. Do not copy trading of Robux purchases; Rifters keeps premium items bound. |

**Comparison of trading forms.** Direct trade allows negotiation but needs simultaneous presence. Barter exchanges items for items and does not move Credits. A trade post posts a fixed offer for anyone to accept. An asynchronous market stores offers across time and can span servers. Community value lists help players estimate worth, but they can become unofficial prices and encourage speculation. Roblox trading communities often use such lists; Rifters should show its own recorded values instead. The details of Adopt Me!, Pet Simulator and Blox Fruits above come from community wikis and may change.

## 3. Design options

| Option | Advantages | Disadvantages |
|---|---|---|
| Barter only | Solves missing-material problems; preserves Credits as a separate resource; clear material-for-material screens | A player must want exactly what the other offers |
| Credits only | Easy to compare prices; one number per listing | Wealthier players can accumulate goods; strengthens links between trading and NPC sales |
| Hybrid | Most flexible; supports both missing materials and unwanted goods | More choices, more fee rules and more ways to transfer wealth |

| Format | Advantages | Disadvantages |
|---|---|---|
| Direct, simultaneous trade | Personal and immediate; easy to negotiate | A hub has at most 14 players [3]; both must be available; changing an offer can cause disputes |
| Hub trade post on one server | Simple; works while the poster is in a raid | Few listings if only one hub server sees them |
| Asynchronous market across hub servers | Pools a small population; phones suit short visits | Needs cross-server storage and reliable settlement between servers |

Recommend barter first, on a shared asynchronous hub Trade Post if the owner approves cross-server storage. Otherwise, prototype on a single hub server. A hybrid can follow later. Across all options, use fixed offers rather than auctions: auctions need repeated checking and are harder to manage on a phone.

## 4. Tradable and bound items

Today there is no general player trading. Squadmates may pick up dropped ordinary items during raids; bound and premium items stay with their owner [1, 2]. "No trade today" means the item has no dedicated trade system now, even if a squadmate can pick it up.

| Category | Proposed classification | Change from today |
|---|---|---|
| Banked ordinary materials and regional rare materials | Tradable | New permission for hub trades. First version: common materials only; regional rare materials after review. |
| Materials created by Dungeon Rifts, if approved | Tradable if otherwise eligible | New permission; same provenance rules as raid materials |
| Bound booster Cloth | Never tradable | No change |
| Crafted gear | Never tradable in the first versions | Keeps D300. Could be revisited if crafting professions are added. |
| Found Common, Uncommon and Rare gear | Bind on equip, in a later phase | Initially keep all gear out of trading. Later, unequipped eligible gear could be traded before its first equip; gear already saved as equipped would remain bound. |
| Found Epic gear | Bind on pickup | No new transfer permission at the hub |
| Named Legendaries and other Legendary gear | Bind on pickup | Preserves the value of region-boss and raid rewards |
| Quest items | Never tradable | No change |
| Faction shop goods and faction rank rewards | Never tradable | Extends existing faction-weapon binding to a uniform trade rule for faction rewards |
| FP | Never tradable | No change; faction progression stays personal and slow |
| Credits | Not transferable at first; usable as payment only in a later hybrid phase | Later hybrid would be a new permission |
| Login, guide and Codex rewards | Bind on pickup for items; reward Credits stay usable only as the owner allows for Credits generally | Prevents accounts from collecting free rewards to pass onward |
| Robux items and premium products | Never tradable | No change |
| Cosmetics, titles and keepsakes | Never tradable | No new transfer permission |

Show a clear "Tradable" or "Bound" label on every item. Preserve bound status when splitting or combining stacks, and never merge bound and unbound quantities into an ambiguous stack. Existing equipped gear should be marked bound if a later bind-on-equip rule is introduced. Binding for a trade does not by itself change squad pickup during raids unless the owner also changes D221.

## 5. Taxes and fees

| Option | Example | Effect |
|---|---|---|
| A. Free listing, fee on completed Credit trade | Listing 0; completed Credit trade removes 5% of the Credit price, rounded up | No loss if nobody accepts; removes Credits from circulation |
| B. Upfront listing fee | 2% of the item's base value when listing, nonrefundable | Discourages spam; can discourage legitimate listings in a small market |
| C. Barter fee in Credits | Listing player pays 2% of the higher side's base value, rounded up, minimum 1 Credit | Creates a Credit sink without destroying useful materials |
| D. Completely free trades | No listing or completion fee | Easiest start; relies on listing and daily limits to prevent spam |

Recommend option A for any later Credit trades and free barter during the initial barter-only phase. Allow three active listings per player and five completed trades per player per UTC day, counting both posting and accepting. These counts are proposals.

Example: a player buys an item for 100 Credits. With a 5% completed-trade fee, the seller receives 95 and 5 Credits are destroyed. The 95 transfer is not a sink. If the listing is a barter, neither player creates Credits or materials.

Listings last 48 hours. The poster can cancel before acceptance. On cancellation or expiry, return the escrowed items to the poster's Stash or preserved overflow, never to another player. Editing a listing cancels it and creates a new one. A listing that has already been accepted cannot be cancelled. Do not charge a fee for expiry or cancellation under the recommended option. Notify the player quietly when they next open the hub.

**Arbitrage prevention**

- Keep General Store purchase prices above trader sale values, and keep the 2:1 hub exchange.
- Mark every received trade item as traded. Preserve that mark through salvage and crafting outputs. Traded items and their derived outputs give **no XP from extraction and no FP when sold to a faction**, because otherwise two players could circulate goods to generate progression. This needs an explicit rule: some existing selling and salvage paths grant FP [3].
- Normal NPC sales of traded items may still pay the usual Credits, but track those Credits separately in telemetry. If resale becomes excessive, bind traded items against NPC resale or reduce their NPC resale value only after owner approval.
- Reject self-trades, empty offers on either side, and trades involving the same listing twice.
- Track repeated trades between the same accounts. A colluding pair could still move wealth through uneven trades; flag extreme value differences for review rather than silently changing the trade.
- Check conversion cycles in the economy simulation before adding gear or Credit trading.

## 6. Recommended trade flow

1. **Unlock.** After the player's first successful extraction, show the Trade Post as an optional hub screen reached from the existing salvage bench or an existing hub menu. Do not add a new place. The first visit shows three short rules: check both sides, completed trades are final, and never trade for real money.
2. **Open.** Show three tabs: **Browse**, **My listings** and **History**. Browse has category filters and a filter for materials the player needs.
3. **Create a listing.** Choose up to three banked material stacks to offer and up to three banked material types to receive. Only whole positive quantities are allowed. Show the base value of each side as a reference, not as a required price.
4. **Compare.** Display what the fixed 2:1 hub exchange would give for the same offered materials. The player can choose that exchange immediately or post a player listing.
5. **Post.** Confirm once. The server checks eligibility and unlock state, reserves the offered items, and saves the listing. Reserved items cannot be equipped, sold, crafted or listed again.
6. **Accept.** Another player opens the listing and sees both sides on one screen. Phone layout stacks "You give" and "You receive"; Xbox focus starts on Cancel or Back rather than the final confirmation. The accepting player must have enough eligible materials.
7. **Complete.** The server rechecks the listing version and both inventories, then transfers both sides together. If another player accepted first, show "This listing is no longer available" and take nothing.
8. **Record.** Both players receive a short result and a history entry. Offline players see the result on their next hub visit.

The existing hub material exchange remains immediate, game-run and available to everyone under D194. The Trade Post never automatically fills an unmatched listing with game-generated items.

**Small population.** One shared market across existing hub servers would help most. Start with common materials that many players gather. Add simple "Wanted" filters that only change the viewer's own display; do not add chat or open requests in the first version. Show only actual listings and recent completed barter ratios after at least five completed trades for a material, to avoid exposing one player's activity. If there are no matches, point to the fixed exchange. Do not seed the market with disguised game-created offers.

## 7. Conflicts found

- **Bible 3.7:** current text says, "No trading between players, ever (scams and dupes)." Proposed replacement if approved: **"Players may barter eligible banked materials through the hub Trade Post when sys_owner has enabled it. Bound items, premium items, quest items, faction rewards and FP cannot be traded. Squadmates may still pick up dropped ordinary items during a raid (D221, D300)."** Later Credit or gear trading would require another wording change.
- **Bible 14 and spec 11 §3** prohibit player trading, gifting and Robux transfers. Proposed replacement: **"Player trading is limited to the hub Trade Post under Bible 3.7. Gifting and Robux transfers remain prohibited, and premium items can never be traded."**
- Opening any player trade changes the scope of D221 and D300's surrounding no-trading rule. List this as an owner decision.
- Shared listings across servers require cross-server storage. D272 required owner approval for cross-server storage for community counters; ask for approval here as well.
- FP currently comes from selling eligible items and salvaged materials. A new provenance rule is needed to stop traded items generating FP.
- Binding all faction rewards is stricter than the stated rule for FP-bought weapons. The owner may prefer to allow some faction reward materials.
- Personal Realm Prestige and storage rules must preserve escrowed items.

## 8. Recommendations

| Priority | Recommendation |
|---|---|
| 1 | Keep trading disabled until the owner approves revised Bible wording. |
| 2 | Start with asynchronous barter of banked common materials at a hub Trade Post. |
| 3 | Keep Legendaries, crafted gear, faction rewards and premium items out of trading. |
| 4 | Use listing limits instead of upfront fees during the first phase. |
| 5 | Preserve the fixed 2:1 exchange and prevent traded goods from generating XP or FP. |

## 9. Open questions for the owner

1. **Trading model:** A (recommended): barter materials first, review hybrid trading later. B: hybrid from the start. C: Credits-only trading. D: no player trading.
2. **Market reach:** A (recommended): one Trade Post shared across existing hub servers. B: separate Trade Post on each hub server. C: direct trades only. D: direct trades plus a shared market.
3. **Gear:** A (recommended): no gear trading initially; consider bind-on-equip for lower-rarity found gear later. B: allow lower-rarity found gear from the start. C: allow found and crafted gear. D: never allow gear trading.
4. **Fees:** A (recommended): free initial barter with limits; 5% on later Credit trades. B: small Credit fee on every completed trade. C: upfront listing fee. D: no fees permanently.

## Sources

1. Rifters Game Bible, rev 67. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/docs/GAME_BIBLE.md> (checked 2026-12-30).
2. Rifters decision log. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/games/extract/docs/DECISIONS.md> (checked 2026-12-30).
3. Rifters specifications. <https://github.com/systematic-creator/rifters/tree/1feef6db1eb630449bed3de71cce6d52411e8930/docs/specs> (checked 2026-12-30).
4. Official Escape from Tarkov Wiki, Trading. <https://escapefromtarkov.fandom.com/wiki/Trading> (checked 2026-12-30).
5. SenseOS, Tarkov Flea Market (secondary). <https://senseos.gg/guides/escape-from-tarkov/how-the-flea-market-works/> (checked 2026-12-30).
6. All Things How, ARC Raiders trading (secondary). <https://allthings.how/arc-raiders-trading-how-item-swaps-and-vendors-really-work/> (checked 2026-12-30).
7. Albion Online Wiki, Marketplace. <https://wiki.albiononline.com/index.php?title=Marketplace> (checked 2026-12-30).
8. Old School RuneScape Wiki, Grand Exchange. <https://oldschool.runescape.wiki/w/Grand_Exchange> (checked 2026-12-30).
9. Old School RuneScape Wiki, Trading. <https://oldschool.runescape.wiki/w/Trading> (checked 2026-12-30).
10. Path of Exile Wiki, Asynchronous trading. <https://www.poewiki.net/wiki/Asynchronous_trading> (checked 2026-12-30).
11. Adopt Me! Wiki, Trade License (secondary). <https://adoptme.fandom.com/wiki/Trade_License> (checked 2026-12-30).
12. Pet Simulator Wiki, Trading Plaza (secondary). <https://pet-simulator.fandom.com/wiki/Trading_Plaza_(Pet_Simulator_99)> (checked 2026-12-30).
13. Blox Fruits Wiki, Trading (secondary). <https://blox-fruits.fandom.com/wiki/Trading> (checked 2026-12-30).

Checks skipped: live play of external trading systems; player testing on phone and Xbox; economy simulation of proposed trade rules.
