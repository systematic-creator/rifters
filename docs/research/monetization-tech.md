# Rifters — Premium purchase technology and economy integration

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](../../games/extract/docs/DECISIONS.md). Building waits for signed-off specs.
>
> - **D296 Purchase recovery scope.** *Lead interpretation, pending owner change:* D276 means **keeping receipt IDs, preventing duplicate grants and restoring purchases** paid for but not received. Roblox does send a refund webhook, which corrects D276's note that games are not told; using it **needs an external endpoint later** and separate owner approval. Until then the owner reviews refunds. Rifters still cannot issue Robux refunds.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D276 Automated purchase recovery.** The owner chose to **automate refunds first**. *Lead interpretation, pending owner change:* Roblox handles Robux refunds and does not tell games, so this means keeping receipt IDs, automatically preventing duplicate grants, and letting players restore purchases they paid for but did not receive. *Design note:* Rifters cannot issue Robux refunds itself, but `monetization-tech.md` records that Roblox sends a Transaction Refunded webhook, which would need an external endpoint and separate approval. Whether that counts as the automation wanted is an open item (research 24). *(2026-12-29: see D296.)*

**Status: Proposal pending owner sign-off.** Every new module, field, limit, timing and product rule in this report is a proposal. No code or Robux products are created here.
**Read:** Rifters `main` `9e1ee1b`, Game Bible rev 47. The owner's decision of 2026-12-29 allows optional Robux purchases in Rifters and overrides the older no-Robux notes for this research.

## Summary

- Save each purchase and its receipt **together**, as one atomic write to the player's existing profile. Confirm the purchase only after that write succeeds.
- Deliver purchases into a separate **purchase inbox**, so a full stash never loses a purchase.
- Keep premium items, bound resources and boost timers **outside the existing item counts**, so they cannot be sold or converted into Credits or FP.
- Run timers only during active raid time and save them with every checkpoint.
- Build everything **switched off**. The owner supplies all product IDs from Creator Hub and approves each product. Dev and Prod never share product mappings.

## Sources

1. **Developer Products** — Roblox. <https://create.roblox.com/docs/production/monetization/developer-products> (checked 2026-12-29)
2. **MarketplaceService** — Roblox. <https://create.roblox.com/docs/reference/engine/classes/MarketplaceService> (checked 2026-12-29)
3. **GlobalDataStore** — Roblox. <https://create.roblox.com/docs/reference/engine/classes/GlobalDataStore> (checked 2026-12-29)
4. **Passes** — Roblox. <https://create.roblox.com/docs/production/monetization/passes> (checked 2026-12-29)
5. **Data store error codes and limits** — Roblox. <https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits> (checked 2026-12-29)
6. **Webhook notifications** — Roblox. <https://create.roblox.com/docs/cloud/webhooks/webhook-notifications> (checked 2026-12-29)
7. **Subscriptions** — Roblox. <https://create.roblox.com/docs/production/monetization/subscriptions> (checked 2026-12-29)
8. **Data stores** — Roblox. <https://create.roblox.com/docs/cloud-services/data-stores> (checked 2026-12-29)
9. **Regional pricing** — Roblox. <https://create.roblox.com/docs/production/monetization/regional-pricing> (checked 2026-12-29)
10. **PolicyService** — Roblox. <https://create.roblox.com/docs/reference/engine/classes/PolicyService> (checked 2026-12-29)
11. **Paid random items policy guidelines** — Roblox. <https://create.roblox.com/docs/production/monetization/paid-random-items> (checked 2026-12-29)

## Source notes

1. Repeatable products; grant them on the server through receipt processing, not through the purchase-finished event. Products can also be bought outside the game and are granted when the player enters.
2. Documents ProcessReceipt, its retry behavior, receipt fields and pass ownership caching. Also documents the newer BindReceiptHandler alternative.
3. UpdateAsync may rerun its transform function if another server changes the key. Returning nil cancels the write.
4. Passes are one-time purchases. Ownership must be checked again; free trials return true from the general ownership check.
5. A stored value can contain at most 4,194,304 characters. Writes are also subject to throughput limits.
6. Transaction Refunded covers developer products, passes, private servers and paid access. The developer must remove developer-product benefits; Roblox revokes refunded pass ownership.
7. Auto-renewing monthly subscriptions start at 49 Robux. Creators receive 70% of Robux subscriptions.
8. Data stores are shared by the places of a game. Studio access to data stores can affect the same data as the live game.
9. Custom shop interfaces should read the current product price at runtime.
10. Per-player flags for ads and paid random items.
11. Applies to direct and indirect paid random items and lists enhanced resource drops among probability modifiers. Requires odds disclosure and respects per-user restrictions.

Internal sources are cited by path. Unless a path starts with `docs/`, `shared/`, `server/` and `client/` below mean the folders under `games/extract/shared/src/`.

## 1. Receipts and saves

### Verified platform rules

- Developer products are granted through the server's `MarketplaceService.ProcessReceipt`, not through `PromptProductPurchaseFinished` [1]. Only one server-side script should set `ProcessReceipt` in each server [2].
- If a place has no `ProcessReceipt` callback, its receipts are automatically acknowledged. Unresolved purchases are not automatically refunded. Roblox does not retry an unresolved receipt on a timer; it calls again after another purchase or when the player joins. The same receipt can reach two servers during a move [2].
- `BindReceiptHandler` is a newer alternative to `ProcessReceipt`. A matching bound handler takes precedence, and other receipts fall through to `ProcessReceipt` [2].
- `UpdateAsync` can run its transform more than once. Returning nil cancels the write [3].
- Players can buy listed products and passes outside the game [1], [4].
- A DataStore value can contain at most 4,194,304 characters [5].

### Current Rifters behavior

- `server/ProfileStore.luau` keeps one record per player under an existing DataStore name and key prefix in `shared/Config.luau`. It autosaves every 60 seconds and treats a lock older than 120 seconds as stale. `writeRecord` saves only while the current server owns the lock. The save procedure copies the in-memory profile over the stored record, using a shallow clone.
- In Studio, a DataStore access error switches that service to memory. A memory save reports success but persists nothing.
- The current profile is version 10. `shared/Stash.luau` rebuilds the profile in `Stash.sanitize`, so a new field that is not explicitly preserved there is lost on load. The Bible requires a migration and a test for a new profile field (Bible 3.11).

### Proposed receipt flow

1. **Install once per server.** Add a proposed server module, `server/Purchases.luau`, started by both `server/HubServer.luau` and `server/RaidManager.luau`. A shared start guard prevents a second registration. Install `ProcessReceipt` at server start, before players are loaded. Do not add a second granting path through `BindReceiptHandler`; it can be reconsidered later.
2. **Locate the player.** Read the player from the receipt's `PlayerId`. If the player is absent, the profile has not loaded, the profile is being released, or this server has lost the lock, wait up to a proposed **10 seconds** for loading and otherwise return `NotProcessedYet`.
3. **Map the product.** Convert the receipt's `ProductId` to a stable internal product key using only the current experience's configuration. Keep mappings for retired products so late receipts still deliver.
4. **Serialize saves.** Add one save queue per player to `ProfileStore`. Receipts, autosaves, extraction saves, teleports and release saves use that same queue.
5. **Write atomically.** In one `UpdateAsync` transform, read the **stored** record, verify the session lock, check whether `PurchaseId` is already recorded, and if not, add both the inbox entry and the receipt. The grant and receipt must never be written to separate DataStores. Reset the transform's local result at the start of every attempt, because Roblox may repeat it. Do not yield or change in-memory state inside it.
6. **Merge with existing saves.** When saving the in-memory profile, preserve every receipt already present in the stored record. If an ordinary save would remove a stored purchase or receipt, merge the stored purchase data forward or reject that save. This protects against an older snapshot overwriting a purchase.
7. **Confirm.** Only after a successful durable write, update the player's in-memory purchase data and return `PurchaseGranted`. Show the player a quiet confirmation in the hub.
8. **Duplicates.** If the stored record already contains the `PurchaseId`, grant nothing more and return `PurchaseGranted` only if that record is confirmed as stored.

A safe implementation detail: build the purchase write from the latest stored profile, or ensure all profile changes are included consistently. If the receipt write uses the live profile, take a deep snapshot so that gameplay changes during the web request are not lost when the result returns. After the write, apply only the new receipt and inbox entry to the live profile.

| Case | Proposed handling |
| --- | --- |
| Save fails | Retry inside the callback up to **3 attempts**, with waits of **1 and 2 seconds**. Each retry checks the stored receipt first. Then return `NotProcessedYet` and tell the player the purchase is pending. On a later save or load, merge any stored grant that actually succeeded before an ambiguous error |
| Crash after write, before confirmation | The next delivery finds the receipt in the profile and confirms without granting again |
| Crash before write | Nothing was granted; Roblox delivers the receipt again |
| Player leaves during a purchase | If the load still owns a locked profile, the release save must wait for an in-progress receipt write and preserve it. If the player has already left and there is no profile, return `NotProcessedYet` |
| Unknown product | Return `NotProcessedYet`, log the product ID and environment without personal data, and alert through existing server logs. Never delete mappings for products that were sold |
| Full stash | Still deliver into the purchase inbox. The player moves or equips the item later in the hub. Never delete a paid item |
| Daily or holding limit exceeded by an external purchase | Deliver the completed purchase to the inbox anyway. Limits block new prompts; they never withhold a completed purchase. Disable further prompts for that category until the player uses or, after confirmation, discards items |
| Sales switched off after a purchase | Continue to deliver receipts for known, previously approved products |
| Memory-only profile | Never acknowledge a real purchase from a memory-only profile. Simulated test receipts use a separate test adapter |
| Receipt arrives on a raid map | Save it to the inbox without opening any shop or interrupting play. It becomes usable in the hub |

### Profile data and migrations

Propose one block, `premium`, in the same player record:
- **Inbox:** entries with an internal entry key, product key, definition version, and a fixed snapshot of contents or effect.
- **Active kits:** individual kit instances, remaining raids, durability and remaining supplies.
- **Bound resources:** separate counts of bonus Cloth.
- **Boosters:** remaining seconds per effect, and the current raid's settlement marker.
- **Receipts:** keyed by the string `PurchaseId`, with product key, amount spent, time and refund status.
- **Counters:** daily and weekly counters using UTC.

Keep the existing DataStore name, player key prefix and internal names such as `coins` and `cp`. Assign the next available profile version when the change lands. The table in `games/extract/docs/status.md` plans v11 for gear and research, v12 for progress and v13 for bases, and says the first block to land takes the next number. Older profiles get an empty block. If the sanitizer encounters a paid entry with a retired definition, preserve that entry unchanged and mark it unavailable rather than dropping it.

Deploy migration-capable code to **all** hub and map places, with sales still off, before enabling any purchase. An older server that rebuilds a profile would otherwise erase the new block. For a rollback, turn off sales but keep a server version that preserves `premium`.

### Receipt-history growth

Keep every purchase identifier for as long as the profile exists, because Roblox states that unresolved purchases are not removed when escrow expires [2]. Remove only nonessential details from old receipt entries after a proposed **90 days**, leaving the identifier and a compact refund status. Never prune identifiers merely by keeping the last fixed number. Monitor the serialized profile size, warn at a proposed **1 MB**, and stop new purchase prompts for that player at a proposed **2 MB**, while still delivering completed purchases. These limits leave room below Roblox's limit. Do not create a separate archive at first; if archiving becomes necessary, it needs its own approved design.

### Refunds and passes

**Verified:** Roblox sends a **Transaction Refunded** webhook for developer products, passes, private servers and paid access. Roblox automatically revokes a refunded pass; the game must remove a developer-product benefit itself. Refunds are not available for Robux subscriptions [6], [7].

**Proposal:** at launch, handle developer-product refunds through owner-reviewed corrections. Do not add a public web endpoint or wider API scopes. An automated webhook would require separate approval. Apply each correction once, mark the original receipt refunded, and remove only the unused benefit from that purchase. If it was already used, do not create negative Credits, XP or FP, and do not take free items.

**Verified:** pass ownership is cached by `UserOwnsGamePassAsync`, and that method also returns true during a free trial. For permanent grants, Roblox says to use `GetPassOwnershipAsync` and check `Owned`. Passes' free trials are disabled by default [4], [2].

**Proposal:** check pass ownership on the server when the player joins the hub or a map, after the pass purchase event, and before equipping or applying the benefit. Do not copy pass ownership permanently into `profile.cosmetics.owned`; keep premium passes as checked entitlements so a refund or ended trial removes access. If a check fails, retain the last successful check for the current session; without one, withhold the premium benefit and retry later, without deleting stored data. Leave free trials off at launch. Block a new pass prompt if the player already owns it.

### Hub and maps

Sell only in the hub, but every place must process receipts. Include each existing map project, and add a test that reads `shared/MapList.luau` or the place projects to confirm that every place starts the same handler. A receipt delivered on a map is saved; it is not activated there.

## 2. Timers — proposal pending owner sign-off

A raid lasts about 10 to 12 minutes. The map server checkpoints carried items every 30 seconds and after drops; the hub and maps share one profile, and teleport data is display-only (Bible 3.11; `server/Teleport.luau`).

| Timer design | Advantages | Disadvantages |
| --- | --- | --- |
| **Real-time expiry:** store an end time from the server's clock | Simple; needs almost no timer saves | Time is lost while offline, loading, teleporting or in the hub. Creates pressure to play immediately. Depends on wall-clock time |
| **Play-time only:** store remaining seconds | Does not consume time offline or in the hub; fairer to short sessions | Needs regular saves; a crash can restore the time at the last checkpoint |
| **Active raid time only (recommended):** a form of play-time timer | Spends the purchase only when it can help; consistent across devices | Slightly more integration with raid start and end |

**Recommendation:** active raid time only. Activation happens manually in the hub before deployment. Store remaining seconds, never a client-provided time.

### Proposed lifecycle

- **Start:** the map server starts counting when the raid actually begins for that player, using a monotonic server clock. The existing `Raid` has its own identifier, which deduplicates start and end actions.
- **Checkpoint:** update remaining time in the existing checkpoint at `server/RaidManager.luau`. Also save at raid end and before release.
- **Pause:** pause in the hub, during teleport, offline, during server shutdown, and after the player extracts or dies. A retained timer continues on the next raid.
- **Crash:** restore the remaining time from the last checkpoint. This favors the player slightly and avoids charging time for a lost session. Do not catch up against wall-clock time.
- **Daily limits:** daily caps use server UTC time. They are separate from booster duration.

### Expiry during a raid

**XP:** measure the active raid time during which each booster applied and weight the bonus by that fraction. At extraction, compute the base character XP exactly as today in `server/RaidManager.luau`, after `server/RewardTaper.luau`. Add a bonus equal to base XP times the sum of each booster's extra fraction multiplied by the share of the raid it covered. Round down, then apply the daily cap.
**Resources:** award the fixed resource bonus only on successful extraction if a resource booster was active for **at least half** of that player's active raid time. If several resource strengths applied, use the strength active for the longest time. If the booster expires earlier, give no resource bonus and show this rule before purchase.
If a different booster of the same kind is queued, start the next one automatically and attach each interval to the correct booster.

Example, using proposed values: a 12-minute raid with 6 minutes of a ×1.20 XP booster gives an average bonus of 10%. Base XP is unchanged if the booster expired before the raid began.

### Stacking and kinds

- One XP effect and one resource effect can run at the same time. For overlapping effects of the same kind, including personal and squad effects, apply only the highest.
- Proposed XP boosters: ×1.10 for 15 minutes, ×1.20 for 30 minutes, ×1.25 for 60 minutes. Proposed resource boosters: 2, 3 or 4 bound Cloth per successful extraction for the same durations.
- Hold at most **60 minutes** of active and queued time per kind. Give no boost to skill XP, Rift Shards, Credits, quests or FP.
- **FP boosters: do not implement.** Leave no FP effect type enabled in the data. If the owner and lead later approve a capped FP booster, add it only as a separate, explicitly reviewed effect that changes the existing `Faction.addCp` path, with its own simulation. The strategy alternative is ×1.05 to ×1.10, capped at 20 bonus FP per player per day across all factions; it is not recommended.
- Use the server's saved raid identifier to ensure extraction bonuses are applied once. Proposed settlement marker: the last settled raid identifier and the bonuses given.

### Squad-wide boosters

- The map server builds the squad from its own raid records in `server/RaidManager.luau` and `server/PartyQueue.luau`. Ignore squad benefit claims sent by clients or carried in teleport data.
- A squad booster covers the buyer and up to **3** squadmates in the same raid. A player who joins the raid through normal party fill after it starts receives the benefit from the moment they join. A player already in the hub receives nothing until the raid starts. *(Lead note, Bible rev 50: raids are closed after launch, so no player joins mid-raid through party fill.)*
- Each recipient may decline shared effects before deployment or in settings. A recipient's own stronger effect takes priority.
- Only the buyer's timer decreases. If the buyer extracts, dies or disconnects, the shared effect ends for the other members when the buyer's raid ends. The buyer keeps any remaining time for later raids. Each recipient keeps the benefit already accumulated for that raid.
- If a recipient leaves or disconnects, follow the existing loss rules; no bonus is paid for a lost raid. A recipient who extracts keeps the benefit calculated for the time they were covered.
- Save each player's own entitlement only in that player's profile. If a server crashes, do not transfer effects between players through teleport data; the recovered raid follows existing recovery rules.

## 3. Kit grants, wear and the economy

### Current Rifters behavior

- `shared/Stash.luau` stores stash and loadout supplies as counts by catalog item, and weapons as instances. The raid backpack still mirrors weapon counts. `Stash.settleGear` can create a plain weapon when it finds an unmatched weapon count. `Stash.add` caps counts at `Config.StashItemCap`, currently 9999.
- `server/RaidManager.luau` calculates extracted value with `Inventory.value`, records faction progress, and saves extraction in the same profile. `server/Extraction.luau` only runs the extraction-zone countdown.
- The current code removes a weapon when it breaks ( `server/Melee.luau` ). The approved design in `games/extract/docs/gear.md` says broken gear remains repairable; that document's header says the design is not yet built.
- `Salvage.luau` already refuses to salvage bound items. The catalog flag `bound` in `shared/ItemDb.luau` is used for quest items and means never sold, traded or stashed.
- The free Camp Kit and Safe Pocket are approved design rules in Bible 3.11; I found no current gameplay implementation of either under those names in the shared game code. Integrate with them when they are built.

### Proposed separate premium items

Keep premium items in a separate `premium` block throughout stash, deployment and raid storage. Present them alongside normal items in the stash and backpack screens. This avoids merging premium bandages with normal bandages and avoids creating sellable copies when count-based inventories are normalized.

- Reference existing catalog item IDs; do not create duplicate catalog items or change existing IDs.
- Do not reuse the catalog-wide `bound` flag for premium items, because it disallows storing and would affect every copy of that item. Mark individual instances as **premium-bound**.
- Count premium carried items toward backpack slots and weight through `shared/Inventory.luau`. Give them **zero** extraction value.
- Keep premium supplies separate from normal stacks; if two premium kits contain the same supply, they may share a display stack but must retain their kit identity.

| Event | Proposed integration |
| --- | --- |
| Grant | Receipt writes an unused kit to the inbox. The server creates only the fixed contents from the saved definition version |
| Deploy | Player chooses one kit in the Ready-Up panel. Reserve it in the hub. Both deployment paths, `server/PartyQueue.luau` and `server/HubServer.luau`, move it into the raid once. A failed teleport handled by `Stash.cancelRaid` restores it without using a raid |
| Wear | `server/Melee.luau` applies existing wear to the premium weapon. At zero, remove only that premium weapon permanently; remaining premium supplies last until the raid ends. Preserve durability across raids |
| Extraction | Add normal loot as today. Exclude premium items from value, XP, extraction quests and Convergence progress. Decrement the kit's remaining raids and return a still-valid kit to the premium stash |
| Death, MIA, leaving | `Stash.lose` and the disconnect path remove deployed premium items. Preserve only the item protected by existing loadout protection or the free Safe Pocket, retaining its premium binding |
| Safe Pocket | Allow at most the existing one item. A retained premium item expires when the kit's original raid allowance ends; nothing from a final raid carries over |
| Crash or shutdown | `Stash.recover` returns premium items from the last checkpoint with the same binding and durability, once. Do not consume an additional raid for recovery |
| Sell | `Faction.sell` and the neutral trader read only normal inventory. Reject any premium identifier explicitly as a second check |
| Salvage | `shared/Salvage.luau`, `shared/BlacksmithRules.luau` and `server/Blacksmith.luau` reject premium items |
| Repair and upgrades | Reject repair, upgrades and rerolls for premium items. Leave normal gear repairs unchanged |
| Storage and vault | Premium items count against stash weight when stash caps are built. If space is insufficient after extraction, keep them in the premium overflow, like the planned overflow crate, and never delete them. Refuse all transfers to the vault |
| Free Camp Kit | Unchanged and always available under its existing rules. Never require a purchase or consume a Camp Kit automatically when equipping a premium kit. If a premium weapon breaks mid-raid, do not grant an extra mid-raid kit; the player can claim the free kit before the next deployment as usual |

### Preventing Credit and FP inflation

- Premium items and bonus resources cannot be sold, salvaged, researched, delivered for quests, used as Convergence tribute, or added to extraction-value XP.
- If bonus Cloth is used to craft or repair another item, the result stays permanently premium-bound, even if ordinary crafted items later lose their temporary binding (D48). Set this binding on every output. The simpler alternative is to allow bonus Cloth only for building and for repairs of already bound items.
- Building with bonus Cloth must not grant XP that exceeds normal building, FP, or sellable output.
- Do not change `cpPerCoin`, faction thresholds, quest rewards, loot tables or drop chances.
- No trading, dropping premium items for another player, gifting or Robux transfers. Dropping a premium item, if allowed at all, discards it after confirmation.
- A surviving player can still extract more normal loot because a kit helped them. Measure this indirect effect in simulation.

### Economy simulation before any launch

Extend `games/extract/tools/economy_sim.luau` through an optional scenario switch. Run it from the repository root with `lune run games/extract/tools/economy_sim.luau`. Its current default is **300 players per archetype over 30 days**, with cautious, steady and greedy archetypes and one 60-minute session per day. With the new switch off, results must remain identical to the current simulation.

Add a comparison scenario for each archetype:
1. Current baseline, no purchases and no new free rewards.
2. Free player receiving the proposed free weekly rewards.
3. Occasional payer: one tier 1 kit per week.
4. Each kit tier alone, at the proposed limit of **2 kits per day**.
5. XP boosters alone, resource boosters alone, and combined XP and resource boosters.
6. A mixed squad of one paying player and three free players receiving shared boosters.
7. Maximum use: all permitted kits and both booster kinds every day, plus the largest stash upgrade.
8. Stress cases: premium items lost on every raid; all premium items extracted; a full stash; and higher survival for paying players.

Run each for **30 and 90 simulated days**, using the same seeds for paired comparisons. Test at least two survival assumptions, because the simulator uses extraction chances as inputs: no survival change, and a proposed increase of **5 and 10 percentage points** for payers, capped at 100%. Run the current default population first.

| Measure | Proposed acceptance rule |
| --- | --- |
| Days to each faction tier, FP per day per faction, Fusion FP | No tier reached earlier than baseline beyond simulation noise. Any systematic increase blocks launch pending lead and owner review |
| Credits created directly from purchases | Exactly zero |
| Credits per day, total Credits, spending and savings | Report median and 90th percentile. Investigate if payer median Credits per day exceed the paired free player by more than **15%** |
| Character XP and days to level milestones; skill XP | Skill XP unchanged by direct boosts. Investigate payer level progress more than **25%** faster |
| Extraction and death rates | Investigate a difference above **10 percentage points** |
| Components and bonus Cloth created and consumed | Count bonus resources separately; daily bonus never exceeds **12 Cloth** |
| Generic shop purchases, repairs and other Credit sinks | Report displacement of Credit purchases by premium kits |
| Stash weight and overflow | Report both; zero deleted paid items |
| Direct conversion attempts | Every attempt to sell, salvage, deliver or tribute a premium item fails |

Run any existing encounter checks before launch as well, to confirm that bosses remain dangerous. The thresholds above are proposed review limits.

## 4. Testing without real purchases — proposal pending owner sign-off

The Bible requires Lune tests in new files under `games/extract/tests/specs/`, discovered by `games/extract/tests/run.luau`. Existing tests for equippable gear and persistent skills check that their respective modules contain no Robux or `MarketplaceService` references. Keep purchases out of those modules, and do not change existing tests without explicit approval in the future build brief.

Build the receipt and booster logic as pure modules with injected storage, clock, marketplace and policy adapters. Test identifiers exist only inside mock fixtures and are never valid purchase targets in a published place.

| Mock test | Expected result |
| --- | --- |
| One receipt | One inbox entry and one receipt record |
| Same receipt twice, or two concurrent deliveries | Exactly one grant |
| Transform runs twice after simulated contention | Exactly one grant; no duplicate in-memory effect |
| Save fails before writing | No grant; `NotProcessedYet` |
| Save succeeds but reports an error | Retry or reload finds the original grant and does not duplicate it |
| Autosave or release overlaps a receipt | Receipt and grant remain saved |
| Another server owns the lock | No write; receipt remains unresolved |
| Crash during raid | Restore checkpointed premium items, binding and remaining timer once |
| Full stash | Grant stays in inbox; nothing is deleted |
| Unknown product or missing player | Receipt remains unresolved |
| Refund applied twice | Only the matching unused benefit is removed, once |
| Timer expires mid-raid | Partial XP bonus is proportional; resource bonus follows the half-raid rule |
| Hub, offline time and teleport | Remaining time does not decrease |
| Squad buyer disconnects | Other members stop receiving the effect |
| Sell, salvage, repair, vault, quest and tribute attempts | All rejected for premium items, with zero Credits and zero FP |
| Mixed normal and premium supplies of the same item | Only normal supplies can be sold |
| Death and Safe Pocket | Normal loss rules apply; retained item stays bound |
| Free Camp Kit | Still available without purchase |
| Migrate every earlier profile version | Existing data unchanged; new block empty; second load changes nothing |
| Disabled switch, unset, malformed or duplicate IDs, wrong environment | Offer disabled; server refuses to prompt |
| Memory-only mode | Real receipts are not acknowledged |
| Hub and every map | Each place starts exactly one receipt handler |

**Studio and Dev:** keep Studio on memory or a mocked store for these tests. Roblox warns that Studio access can use the same data stores as the live game [8]. `docs/bible/11-tech-rules.md` describes Dev as the public game, so do not expose test purchases or test grants to ordinary Dev players. If Dev checks are needed, use an injected mock adapter available only in an offline or owner-controlled test session; never ship a client-callable grant function. Cancelling a Roblox purchase prompt is not needed for automated tests, and no test should require a real purchase.

Later playtests on phone and Xbox check layout, focus and controller cancellation using local mock offers.

## 5. UI on phone and Xbox

### Current rules

Bible section 9 requires a phone-first layout designed at 1024×473 landscape, touch targets of at least 44 px, and a 5% title-safe margin on TV. Panels dock through `shared/SafeArea.luau` and `client/Device.luau`. Every panel opens through `client/Nav.luau`. The hub menu opens with Y, tabs switch with LB/RB, A selects and B goes back. HUD interfaces use `CoreUISafeInsets` ( `games/extract/docs/ui-style.md` ).

### Proposed placement

| Element | Placement and behavior |
| --- | --- |
| Shop | Add a clearly named **Premium** tab to the existing hub menu in `client/HubHud.luau`. Keep the Robux offers separate from the General Store, which uses Credits. No new HUD button is needed |
| Offer card | Show every fixed item or effect, exact duration, raid limit, loss rules and binding. Show the current Robux price from `GetProductInfoAsync` [9]. Show the free Camp Kit or other free alternative beside the offer |
| Confirmation | Open a modal through `client/Nav.luau`. Start controller focus on **Cancel**. Use A to select; B always cancels. Trap focus inside the modal and restore the previous selection with `shared/Focus.luau` |
| Cancelling | Cancelling either the Rifters confirmation or the Roblox prompt grants nothing and returns to the same offer. Disable repeated taps while a prompt or save is pending. Cancellation events only update the display |
| Pending or failed save | Show "Purchase pending. It will be delivered automatically." Do not encourage the player to buy again |
| Owned items | Second view inside the Premium panel, with unused kits, boosters, cosmetics and emotes. Equip kits through the existing Loadout tab or Ready-Up panel |
| Durability | Mark premium gear with the words **Premium, bound** and show remaining swings and raids beside the weapon in `client/RaidHud.luau`. Show the same detail in the bag |
| Active timers | Small, noninteractive indicators near the existing raid timer, showing remaining active minutes. Use words or shapes as well as color. Do not cover extraction, health, battery or danger cues |
| Expiry | Change the indicator to **Ended** briefly, without a purchase button |
| Squad effect | In Ready-Up, show that a shared benefit is available and let each player accept or decline. Avoid displaying purchase amounts |

On phones, use a single scrolling column of large cards, keep both Confirm and Cancel visible, and respect notches and the Roblox top bar. Keep controls at least 44 px and away from movement and action controls. On Xbox, use the existing mappings in `shared/Controls.luau`; do not bind Start or Select. Test console scaling and the 18-point minimum console text size.

**No raid interruptions:** the server refuses every purchase prompt unless the player is in the hub, has a loaded and durable profile, is not queued or teleporting, and has finished the required onboarding for that offer. Close the confirmation if deployment begins. Do not show offers on death or extraction results, and do not interrupt the tutorial. If a delayed receipt arrives during a raid, store it silently.

Use existing server-to-client mechanisms where possible. A purchase request needs a server check; document and justify any new remote, validate arguments with `shared/RemoteArgs.luau`, apply a rate limit, and record the lead's approval, as required by Bible section 11. The client sends only an internal product key. The server decides the product, eligibility and prompt.

## 6. Product ID configuration — proposal pending owner sign-off

`shared/PlaceIds.luau` selects destinations by `game.GameId`, treats zero as unavailable, and never falls back from an unknown experience to Dev. Roblox disabled cross-game sales of developer products and passes starting May 30, 2026 [1], [4].

1. After approving a product, the owner creates it separately in the **Dev** and **Prod** experiences on Creator Hub. The owner or lead copies the resulting IDs into the repository under their existing responsibilities. No ID is guessed or generated by this report. No Open Cloud key or additional API scope is needed.
2. Keep **effect definitions** in a proposed server-independent data module, such as `shared/PremiumCatalog.luau`, keyed by stable internal names. Store fixed contents, effect type, duration and definition version there.
3. Keep **environment mappings and approval switches** in a proposed server module, `server/PremiumConfig.luau`, or another server-only location. Select the mapping only by `game.GameId`, following `PlaceIds.luau`.
4. Start with every ID **unset** and every switch **off**. Use a global switch per environment, a switch per category, and an approval switch per product. An offer is available only when all applicable switches are on.
5. Disable an offer if its ID is missing, zero, negative, fractional, not a number, infinite, or duplicated within the same environment and product type. If any duplicate is detected, disable all conflicting offers and log an error. Also reject a mapping accidentally copied between Dev and Prod when the value is identical.
6. Disable every offer in an unknown experience or an offline run. Never fall back to Dev IDs.
7. If price lookup fails or the product is not for sale, hide the purchase button. Do not display a hardcoded price as the actual price.
8. Keep both environments off by default, even on Dev. A merge to `main` publishes to Dev, so merging code must not enable sales.
9. Send the client only the display data for available offers. Recheck switches on the server immediately before every prompt.
10. Switching sales off stops new prompts **inside the game**. To stop outside purchases as well, the owner must also take the product off sale or unlist it in Creator Hub. Keep receipt delivery and use of previously purchased items working.
11. Keep retired product mappings for fulfillment. If contents change, create a new definition version; previously purchased inbox items retain their original contents. If a change requires a different product, the owner creates a new platform product after approval.

A repository switch takes effect only after publishing. For an urgent stop, the owner can also disable the product on Creator Hub.

Check `PolicyService` on the server for the player's restrictions [10]. Sell only fixed offers. Roblox requires disclosure of numerical odds for paid random items, including probability modifiers such as enhanced resource drops [11]; this design avoids those items.

## 7. Conflicts and changes needed after approval

The owner's change of 2026-12-29 overrides the older no-Robux rule for Rifters only. Paid random items, pay-to-win and player trading remain excluded.

| Document | Conflict | Proposed resolution |
| --- | --- | --- |
| D7 in `games/extract/docs/DECISIONS.md`; `docs/bible/01-pitch.md`; `docs/bible/10-content-rules.md`; `docs/bible/13-decision-log.md`; `games/extract/docs/design.md` §14 | No monetization, later cosmetics only. Design section 14 also excludes selling anything that changes raid outcomes or stash space | Record the approved product categories before building |
| `games/extract/docs/progression.md` | No Robux for XP or boosts | Approve capped character-XP boosters or omit them |
| `games/extract/docs/loot_layers.md` | Components cannot be bought | Approve bound resource bonuses or omit them |
| `docs/bible/03-6-quests-and-bases.md`; `games/extract/docs/base_plots.md` | No Robux in bases | Decide whether bonus components may be used in building |
| `games/extract/docs/faction-shops.md`; `games/extract/docs/quests.md`; `games/extract/docs/factions.md` §5 | Faction cosmetics are not bought with Robux; events and Credits remain earned | Keep faction cosmetics, events, Credits and FP earned |
| D53; `games/extract/docs/research.md` | Paid research features remain on hold | Leave research purchases disabled |
| `games/extract/docs/gear.md` | Broken normal gear is repairable | Add a specific exception for premium kits |
| `games/extract/docs/status.md` and existing persistence tests | Profile versions are planned and existing modules are checked for monetization | Assign a migration version and preserve existing tests |

**If PvP is added later:** normalize loadouts or disable premium kits and gameplay boosters in PvP on the server, and pause their timers there. Retain cosmetic access. Re-run balance tests before enabling it.

## 8. Open decisions for the owner

1. **Where should purchased items be stored?**
   - A. In a separate premium block inside the existing player profile (recommended).
   - B. Inside normal inventory, after converting all count-based inventory to item instances.
   - C. In a separate DataStore, with additional recovery logic.
   - D. Delay kits and sell only permanent passes.
2. **How should booster time run?**
   - A. Active raid time only (recommended).
   - B. All online time, including the hub.
   - C. Real time from activation.
   - D. Real time from purchase.
3. **How should receipt history be retained?**
   - A. Keep every receipt identifier and compact old details after 90 days (recommended).
   - B. Keep complete receipt details permanently, with the same size warnings.
   - C. Build a separate receipt archive before launch.
   - D. Keep only a fixed number of recent receipts, accepting the risk of duplicate grants.
4. **How should developer-product refunds be handled?**
   - A. Owner-reviewed corrections at first, with no new external service (recommended).
   - B. Build an approved webhook receiver before launch.
   - C. Launch passes only and let Roblox revoke refunded pass ownership.
   - D. Delay all purchases until automated refunds are available.

## 9. Component recommendations — proposal pending owner sign-off

Paths beginning `shared/`, `server/` or `client/` are under `games/extract/shared/src/`.

| Component | Existing Rifters files | Recommended approach | Main risk | Tests needed |
| --- | --- | --- | --- | --- |
| Receipt handler | `server/HubServer.luau`, `server/RaidManager.luau` | Start one proposed receipt module in every place | Missing handler auto-acknowledges receipts | Every place starts once; unknown products remain pending |
| Atomic profile save | `server/ProfileStore.luau`, `shared/Config.luau` | Serialize saves; write grant and receipt in one lock-checked `UpdateAsync` | Stale snapshot overwrites a purchase | Duplicates, failed saves, lost locks, overlapping saves |
| Migration and inbox | `shared/Stash.luau`, `games/extract/docs/status.md` | Add and preserve a premium block at the next profile version | Sanitizer or old server drops paid items | All migration versions; full stash; retired definitions |
| Boost timers | `server/RaidManager.luau`, `server/RewardTaper.luau`, `server/Teleport.luau`, `shared/Stash.luau` | Save remaining active-raid seconds; settle once per raid | Lost time, repeated bonus or unintended FP | Pause, crash, mid-raid expiry, daily caps, no FP |
| Squad boosters | `server/PartyQueue.luau`, `shared/PartyQueueRules.luau`, `server/RaidManager.luau` | Map server determines recipients; highest effect only | Stacking or benefits from untrusted data | Join, decline, disconnect, overlapping effects |
| Kit deployment and wear | `shared/Stash.luau`, `shared/Inventory.luau`, `server/Melee.luau`, `server/PartyQueue.luau`, `server/HubServer.luau` | Store premium items separately; use existing durability | Premium items merge with normal items | Deploy, failed teleport, wear, death, Safe Pocket, recovery |
| Sales and conversion guards | `shared/Faction.luau`, `shared/Salvage.luau`, `shared/BlacksmithRules.luau`, `server/Blacksmith.luau`, `server/QuestService.luau`, `shared/Evolution.luau` | Reject premium items in every conversion path | Indirect Credits or FP | Each conversion path; mixed stacks; crafted outputs |
| Economy simulation | `games/extract/tools/economy_sim.luau`, `games/extract/docs/economy.md` | Add optional paired free and paying scenarios | Hidden inflation or faster faction progress | Default output unchanged; acceptance measures in section 3 |
| Passes and cosmetics | `shared/Cosmetics.luau`, `shared/Faction.luau`, `server/ProfileStore.luau` | Check platform ownership; keep earned cosmetics separate | Refunded or trial pass persists | Owned, not owned, trial, refund, lookup failure |
| Shop and HUD | `client/HubHud.luau`, `client/RaidHud.luau`, `client/Nav.luau`, `shared/Focus.luau`, `shared/SafeArea.luau`, `shared/Controls.luau` | Hub-only shop; read-only raid indicators | Small-screen clipping or raid interruption | Touch sizes, TV safe area, focus return, no raid prompts |
| Remote validation | `server/Remotes.luau`, `shared/RemoteArgs.luau`, `games/extract/docs/anticheat.md` | Server validates product key, location and limits | Forged or repeated requests | Invalid arguments, flooding, prompts from a map |
| Configuration and switches | `shared/PlaceIds.luau`, `shared/Config.luau` | Separate Dev and Prod mappings; everything off by default | Unapproved sales or cross-environment IDs | Unset, invalid and duplicate IDs; unknown experience; disabled sales still deliver receipts |

## 10. Suggested follow-up build steps, in order

These are suggestions only. Each build step needs its own approval.
1. Record the owner's decisions and update conflicting design documents.
2. Add server configuration, disabled switches and product-ID validation, with tests.
3. Add the profile migration, premium inbox and receipt history, with sales off.
4. Serialize profile saves and add the atomic receipt handler.
5. Start that handler in the hub and every map; verify deployment preserves the new data.
6. Add pass ownership checks and a small first set of cosmetics.
7. Add the hub shop, confirmation and accessible phone and Xbox controls.
8. Owner reviews the disabled build and separately approves any cosmetic launch on each experience.
9. After the free Camp Kit and Safe Pocket are available, add separate premium kits and conversion guards.
10. Add timed XP and resource boosters, first personal and then squad-wide.
11. Add economy simulation scenarios and review the results with the lead and owner.
12. Enable each approved gameplay product individually, then monitor receipts, retention and economy measures.
