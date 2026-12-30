> Part of the [Game Bible](../GAME_BIBLE.md) (revision on the index page). Edit the chunk, then bump the revision and add a decision-log line as section 0 says.

## 14. Premium purchases (Robux)

**D181 (rev 48), owner decisions, 2026-12-29.** These decisions lift the old "no monetization; later cosmetics only" rule (D7) for Rifters only. Research behind them: [premium purchase strategy](../research/monetization.md) and [premium purchase technology and economy integration](../research/monetization-tech.md). Those reports are proposals; where a report and this chunk disagree, this chunk wins.

### Rules

- **Allowed, within limits.** Optional Robux premium purchases are allowed under **non-unbalancing PvE rules**. Never pay-to-win. **No paid random items or loot boxes**: every offer shows fixed contents or a fixed effect before purchase. No selling Credits, FP, revives, insurance or levels. No trading, gifting or Robux transfers between players.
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
| \`design.md\` section 14 | Superseded where it limits later sales to cosmetics. Its bans on loot boxes, Credits, revives and pay-to-win still hold. Selling stash space is not approved. |
| \`progression.md\` rule 4 ("No Robux for XP ... or boosts, ever") | Superseded for capped character-XP boosters only. Levels, stat points, skills and respecs are still never sold. |
| \`loot_layers.md\` ("Components cannot be bought anywhere") | Still true for shops. The one exception is the fixed bound Cloth bonus from a resource booster. |
| [3.6 bases](03-6-quests-and-bases.md), \`base_plots.md\` ("No Robux anywhere") | Base upgrades, decor and prestige stay earned. Updated in rev 48. |
| \`faction-shops.md\` | Faction cosmetics stay earned with FP. Premium cosmetics are separate items. |
| \`quests.md\`, \`factions.md\` section 5, \`Shop.luau\`, \`BlacksmithRules.luau\` | Event rewards, Credits, FP and Blacksmith prices stay earned; no boosts to events. |
| D53, \`research.md\` | Paid research speed-ups and the premium research slot stay on hold. |
| \`gear.md\` (broken gear stays repairable) | Normal gear unchanged. Premium kit weapons are the exception: no repair. |

### Still open (not decided by sys_owner)

Prices, product names and tiers; emotes, extra stash space, private servers and squad-wide boosters; daily caps and free weekly rewards proposed in the strategy report; receipt-history retention and refund handling from the tech report. None of these is canon until sys_owner decides.
