> Part of the [Game Bible](../GAME_BIBLE.md) (revision on the index page). Edit the chunk, then bump the revision and add a decision-log line as section 0 says.

## 14. Premium purchases (Robux)

**D181 (rev 48), owner decisions, 2026-12-29.** These decisions lift the old "no monetization; later cosmetics only" rule (D7) for Rifters only. Research behind them: [premium purchase strategy](../research/monetization.md) and [premium purchase technology and economy integration](../research/monetization-tech.md). Those reports are proposals; where a report and this chunk disagree, this chunk wins.

### Rules

- **Allowed, within limits.** Optional Robux premium purchases are allowed under **non-unbalancing PvE rules**. Never pay-to-win. **No paid random items or loot boxes**: every offer shows fixed contents or a fixed effect before purchase. No selling Credits, FP, revives, insurance or levels. No trading, gifting or Robux transfers between players. *(amended 2026-12-30, D402, rev 69: player trading is limited to the hub Trade Post under Bible 3.7; gifting and Robux transfers stay prohibited, premium items can never be traded, and Robux never buys tradable items or Credits.)*
- **Launch order.** **Cosmetics first.** **Premium kits later**, after cosmetics: fixed loadouts built from existing weapons, lasting **1 to 2 raids or until the weapon breaks**, with **no repair, sale or salvage**. Premium kits are not built or listed until cosmetics have shipped and the owner asks for them.
- **Boosters.** **XP and resource boosters only. No FP boosters**, because faction progression stays slow. Resource boosters give a **fixed amount of bound Cloth**, never random items and never genre items, essences or quest items. Because builds cost matching materials (D183), show the recipes that use Cloth before purchase. Bonus Cloth cannot be sold, delivered for quests, turned into sellable items or FP, or offered as Convergence tribute. XP boosters affect character XP only, never skill XP, FP or Rift Shards.
- **Booster timers** count down **only during active raids**. They pause in the hub, during teleports and while offline.
- **Free stays free.** The free **Camp Kit** and the free **Safe Pocket** stay free and available to everyone, unchanged.
- **Switched off until approved.** Every product stays **disabled behind a config flag** until **sys_owner** approves it. A merge to \`main\` publishes to Dev, so merging purchase code must never turn sales on.
- **Product IDs** are created by **sys_owner** on the Creator Dashboard, **separately for Dev and Prod**, and are **never invented**. Until an ID exists, the config holds a placeholder (\`nil\` or 0) and the offer stays off.

### Technical direction (from the tech report, adopted for the build)

- One shared \`ProcessReceipt\` handler runs in **every** hub and map server. A place with no handler would acknowledge receipts without granting them.
- Each purchase is delivered into a separate **purchase inbox**, saved in the **same profile write** as its receipt, so a full stash never loses a purchase and a repeated receipt never grants twice.
- Premium items, bound bonus Cloth and booster timers live in **separate premium storage** inside the profile, apart from normal item counts, so premium items cannot be sold, salvaged or merged into normal stacks.
- **Rollback:** before any sale, every rollback target must preserve premium data, and sales stay disabled during a rollback (`docs/release.md`).
- Tests fake receipts with a Studio-free harness; no test needs a real purchase.

### Conflicts with older docs

Where these older texts disagree with this chunk, **this chunk wins** (rev 48):

| Older text | Resolution |
| --- | --- |
| D7 in \`games/extract/docs/DECISIONS.md\`; [decision log](13-decision-log.md) 2026-12-04 | Superseded for Rifters by the 2026-12-29 decisions above. |
| [1 pitch](01-pitch.md), [10 content rules](10-content-rules.md) | Updated in rev 48 to point here. |
| \`design.md\` section 14 | Superseded where it limits later sales to cosmetics. Its bans on loot boxes, Credits, revives and pay-to-win still hold. Selling stash space is not approved. *(superseded 2026-12-29, D239: extra storage may be sold later)* |
| \`progression.md\` rule 4 ("No Robux for XP ... or boosts, ever") | Superseded for capped character-XP boosters only. Levels, stat points, skills and respecs are still never sold. |
| \`loot_layers.md\` ("Components cannot be bought anywhere") | Still true for shops. The one exception is the fixed bound Cloth bonus from a resource booster. *(amended 2026-12-29, D194: also the 2:1 hub exchange)* |
| [3.6 bases](03-6-quests-and-bases.md), \`base_plots.md\` ("No Robux anywhere") | Base upgrades, decor and prestige stay earned. Updated in rev 48. |
| \`faction-shops.md\` | Faction cosmetics stay earned with FP. Premium cosmetics are separate items. |
| \`quests.md\`, \`factions.md\` section 5, \`Shop.luau\`, \`BlacksmithRules.luau\` | Event rewards, Credits, FP and Blacksmith prices stay earned; no boosts to events. |
| D53, \`research.md\` | Paid research speed-ups and the premium research slot stay on hold. |
| \`gear.md\` (broken gear stays repairable) | Normal gear unchanged. Premium kit weapons are the exception: no repair. |

### Still open (not decided by sys_owner)

Prices, product names and tiers; emotes, extra stash space, private servers and squad-wide boosters; daily caps and free weekly rewards proposed in the strategy report; receipt-history retention and refund handling from the tech report. None of these is canon until sys_owner decides. *(resolved 2026-12-29, D236: mostly decided in D236 to D241 and D276; product names and exact caps remain for the spec)*

**Owner decisions, rev 51 (2026-12-29).** These win over older text above. Full text: `games/extract/docs/DECISIONS.md`; open conflicts: [research 24](../research/24-owner-decisions-consistency-check.md).

- **D186 Build in parallel after research.** After the research pass, build **loss protection and clearer raids**, **Sundered Realm** and **premium purchases** in parallel, each from its signed-off spec. Purchases stay disabled under D181.
- **D229 Quality enhancement.** The Blacksmith can **enhance gear to the next quality tier**. Cost depends on the current quality. An attempt **can fail**, and failure can **degrade or break** the item; those chances rise with quality. *Lead interpretation, pending owner change:* "break" means broken but repairable (D46), not deleted, and failure protection is never sold for Robux.
- **D236 First paid set.** The first paid set is **cosmetics and emotes**. Every product stays off until sys_owner approves it (D181).
- **D237 Prices.** Boosters cost **49 / 99 / 149 Robux** by tier. Cosmetics keep the proposed **49 to 99 Robux**.
- **D238 Later boosters.** Later boosters are **Tier I only, with daily caps**. The cap values are set in the Robux spec.
- **D239 Storage and squad boosters later.** **Extra storage and squad boosters** may both be sold later. Replaces Bible 14's "selling stash space is not approved". *Lead interpretation, pending owner change:* keep paid storage modest so it is not pay-to-win; squad boosters cover XP and resources only, never FP.
- **D240 Free boosters and cosmetics.** Every player gets **one free tier I XP booster and one free tier I resource booster each week**, plus **one free cosmetic each month**.
- **D241 Private servers.** Whether to offer private servers is **decided after launch**.
- **D276 Automated purchase recovery.** The owner chose to **automate refunds first**. *Lead interpretation, pending owner change:* Roblox handles Robux refunds and does not tell games, so this means keeping receipt IDs, automatically preventing duplicate grants, and letting players restore purchases they paid for but did not receive. *Design note:* Rifters cannot issue Robux refunds itself, but `monetization-tech.md` records that Roblox sends a Transaction Refunded webhook, which would need an external endpoint and separate approval. Whether that counts as the automation wanted is an open item (research 24). *(2026-12-29: see D296.)*

**Conflict resolutions, rev 52 (2026-12-29).** These settle the conflicts left open in rev 51 and win over older text above. Full text: `games/extract/docs/DECISIONS.md`; log: [research 24](../research/24-owner-decisions-consistency-check.md).

- **D296 Purchase recovery scope.** *Lead interpretation, pending owner change:* D276 means **keeping receipt IDs, preventing duplicate grants and restoring purchases** paid for but not received. Roblox does send a refund webhook, which corrects D276's note that games are not told; using it **needs an external endpoint later** and separate owner approval. Until then the owner reviews refunds. Rifters still cannot issue Robux refunds.
- **D300 Bound items stay with their owner.** *Lead interpretation, pending owner change:* **bound items cannot be picked up by squadmates**, and neither can premium items (D181). Ordinary items and gear still pass under D221. *Design note:* crafted gear counts as bound today, so this covers it too.

**Build spec (rev 61):** [spec 11, Robux](../specs/11-robux.md) (approved by the owner 2026-12-30, D393; free weekly and monthly rewards are claimed by hand or expire, D388; D367 to D373; all products disabled by default).
