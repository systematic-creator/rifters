# 35 — Economy: trading safety on Roblox

**Target file:** `docs/research/35-roblox-trading-safety.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

## Summary

If trading is approved, keep it disabled by default behind an owner-controlled switch. Use server-owned escrow, one durable decision record per listing, and repeatable recovery steps that preserve every item. Offer fixed, anonymous barter listings without player-written messages. Current rules still prohibit player trading except for squad pickups under D221 and D300 (D396).

## 1. Basis

Rifters main `1feef6d`, Game Bible rev 67 [1, 2, 3]. This report uses research 34's proposed hub Trade Post: barter of banked materials first, with Credit trading considered later. New timings, limits and retention periods are proposals.

## 2. Roblox platform rules

- **Terms of Use:** Roblox states that Robux are not real currency and cannot generally be resold or traded on secondary markets [4].
- **Community Standards:** Roblox prohibits scams and cheating, third-party trading of Robux, and off-platform secondary-market transactions for accounts or virtual content [5].
- **Trading support:** Roblox warns players about trust-based deals, lending accounts and exchanging items for real-world money. It cannot enforce deals outside its official features [6].
- **Built-in trading:** Roblox's own trading system covers Limited avatar items and, within limits, Robux [7]. A Rifters Trade Post would be a custom game system moving saved game materials. Those platform eligibility rules should not be assumed to authorize or govern every detail of a custom system. Rifters would still prohibit all Robux and premium-item transfers.
- **Monetization:** Roblox requires odds disclosure for paid random items and provides PolicyService fields including `IsPaidItemTradingAllowed` for paid-item trading [8]. Rifters' stricter rule is no paid random items and no transfer of premium items [1].
- **Communication:** Roblox requires age checks for chat and limits communication between age groups [9]. Any user-created text shown to another player must be filtered [10]. A listing made only from item selectors avoids introducing another communication channel. Rifters remains 13+.
- **Privacy:** Roblox's data-store guidance describes templates for deleting a user's stored data when an erasure request is received [11].

Recheck these policies before enabling trading, since platform policies can change.

## 3. Server design

**Authority.** The client sends only a listing ID, the version it reviewed and selected item IDs and quantities. The server checks hub location, unlocks, ownership, binding, quantities, daily limits and the kill switch. Prefer an existing remote; any new client-to-server remote needs the written reason, validation, rate limit and approval required by Bible 11 [1]. Disable persistent trading when profiles are in memory-only mode.

**Data limits.** Roblox documents a standard per-key write throughput limit of 4 MB per minute and shared request limits that scale with users [12]. `UpdateAsync` updates one key and may repeat its callback, which must not yield [13]. Do not assume that separate profile and listing writes form one transaction. Write only at meaningful trade steps, use cached browse data for browsing, and never rely on expiring MemoryStore data as the only copy of escrow.

**Proposed transaction**

1. **Create escrow.** The poster's owning server saves one profile update that moves offered materials from available Stash into a profile escrow entry with a unique listing ID.
2. **Publish.** Create a durable listing record with the same ID and immutable terms. It acts as the decision record; it does not create another copy of usable items. Publish only after escrow is saved. Recovery repeats publication with the same ID if interrupted.
3. **Reserve acceptance.** After confirmation, the accepting player's owning server saves an escrow entry containing that player's offered materials and a unique acceptance ID.
4. **Decide.** Update the listing record once. If it is still open and the reviewed version matches, mark it accepted by that acceptance. Cancellation and expiry use the same record, so only one of acceptance, cancellation or expiry can win.
5. **Deliver.** Each player's profile is updated only by the server holding that player's session lock. The accepting player receives the poster's materials, and the poster receives the accepting player's materials. Each update also clears that player's escrow and records the completed delivery ID together.
6. **Finish.** Keep listing records until both deliveries are confirmed. Offline players receive pending deliveries when they load. A player about to start a raid receives or leaves pending deliveries through the same hub settlement step.

This design keeps each player's inventory under one server's session lock. If a request times out, read the durable record and continue from its state. Before returning an unsuccessful acceptance's escrow, atomically mark that acceptance rejected on the listing, unless it is already the winner. A rejected acceptance can never win later. Keep a separate limit on acceptance attempts; if the listing's rejection list grows too large, close it through the same decision record, return the poster's items, and refund remaining acceptances after confirming closure.

The decision rule also needs a recovery guard: before releasing an acceptance's escrow, the server must atomically record on the listing that this acceptance is rejected, unless it is already the winner. This prevents a delayed acceptance from winning after its escrow was returned.

**Counts and limits.** Store daily trade counters and pending reservations in the same profile. Reserve a daily allowance when accepting and release it if the trade is rejected. Keep idempotency records for as long as a related listing can retry; delete them only after a final state is confirmed.

**Inventory space.** Trade only banked materials. Deliver into the Stash or existing preserved overflow if the Stash is full. Do not delete, auto-sell or drop items. If Credit trading is added later, escrow Credits under the same rules and record destroyed fees separately.

**Disconnect and shutdown.** Persist every transition before showing success. On disconnect, leave unresolved escrow saved for recovery. During shutdown, use existing release and save hooks to finish or preserve pending records. Never return items merely because a player disconnected.

**Rollback.** Every rollback-compatible build must understand escrow and delivery fields. If an older build cannot, disable trading and keep players on a compatible build. Do not restore an entire old profile to undo one trade, because that can duplicate items or erase later progress.

## 4. Scams and real-money trading

| Risk | Prevention |
|---|---|
| Trust trades, where one player gives first | Exchange both sides through the same saved transaction; show a warning on first use [6] |
| Last-second changes to an offer | Make posted listings immutable; reset confirmation if anything differs |
| Impersonation or misleading descriptions | Show game item names, icons, rarity and quantities; omit custom listing text |
| Real-money trading and off-platform deals | Keep all terms inside the game; prohibit external payments in player guidance; provide preset report reasons [5, 6] |
| Alternate accounts passing value | Unlock after meaningful play, limit daily trades, review repeated one-sided exchanges; flag only at first |
| Market manipulation | Show fixed base values and aggregated recent results; avoid paying rewards based on player-set prices |
| Value transferred through crafted items | Keep crafted gear bound; carry provenance into crafted or salvaged outputs |
| Progress laundering | Traded materials and derived outputs give no extraction XP or faction FP, as proposed in research 34 |

Do not make alternate-account judgments from a single uneven trade. Some players simply want a missing material. Review patterns using trade records only.

## 5. Player controls

Roblox offers a filter for uneven incoming trade offers [6]. Adopt Me! requires a short safety test before trading [14]. Old School RuneScape uses confirmation stages for direct trades [15]. Steam can hold certain trades before delivery as a security measure [16].

Proposed Rifters controls:

- **Gate:** finish one successful extraction, matching research 34. Require the first-use safety tutorial as well.
- **Default and opt-out:** require the player to open the trade tutorial once. A setting turns off all trading, hides trade prompts and cancels that player's open listings safely. Raiders and solo players lose nothing by opting out.
- **Review:** show "You give" and "You receive", both base values, fees and the notice that completed trades are final. Wait a proposed 2 seconds before enabling final confirmation. Phone and Xbox initial focus is on Back.
- **Changed offers:** any change to items, quantities or fees clears confirmation on both sides if direct trading is ever added.
- **Cooldown:** materials can be listed only after successful banking. Received traded items cannot be relisted for a proposed 24 hours, but can be used immediately for crafting.
- **Limits:** three active listings and five completed trades per player per UTC day. If direct trades are added, apply the same shared limits.
- **Block:** store a private block list. Blocked players cannot accept each other's listings. Existing completed trades remain recorded.
- **Report:** choose a preset reason from a listing or history entry. Link the report to the trade ID and point serious Roblox abuse to Roblox's reporting tools.

## 6. Logs and recovery

Store for each trade: unique trade and listing IDs, both user IDs, item IDs and quantities, provenance flags, any Credit amounts and fees, timestamps, server build and registry version, state transitions, and report or moderation actions. Do not store chat, real names, contact details or device information.

Keep detailed logs for a proposed 90 days, and keep unresolved escrow records until resolved. Extend access to a specific record only as needed for an active investigation. Show each player a personal history, using a generic counterparty label where possible. Give full access only to sys_owner and explicitly designated moderators; record moderator access to investigations. Include all trade records in Roblox erasure handling [11]. Do not export individual logs into public repositories.

**Investigation and reversal.** A moderator reviews both players' records and holds any still-available disputed items. If both sides still have the items, create a new compensating transaction that returns them. If items were consumed or passed onward, do not erase unrelated inventory; record the outcome and ask sys_owner to approve any compensation. Log every correction as a new transaction.

**Kill switch.** Use a server-read setting that stops new listings and acceptances on every server. Check it again before committing a decision. Already accepted trades finish delivery; unaccepted listings return escrow or remain safely paused until players return. Keep the switch state persistent across server restarts. Display a calm message such as "Trading is paused. Your items are safe."

## 7. Existing save and inventory gaps

| Existing code | Current behavior | Gap to close |
|---|---|---|
| `games/extract/shared/src/server/ProfileStore.luau` | One shared profile store with session locks; saves check lock ownership; writes are queued [3] | No cross-player trade coordinator or delivery protocol was found |
| Same file | Memory fallback exists for unavailable data stores, including Studio | Explicitly disable trades in memory mode |
| `games/extract/shared/src/shared/Stash.luau` | Profile v10 stores Stash materials as counts; gear has instance records | Counts do not distinguish bound, gifted or previously traded units of the same material |
| Same file | Loading begins from a default profile and sanitizes known fields; unknown items can be dropped | Add and preserve escrow, provenance and trade fields before any trade writes; rollback must preserve them |
| `games/extract/shared/src/shared/Inventory.luau` | Raid backpack uses slots and weight and validates whole positive counts | Reuse quantity validation for trade requests; keep raid backpacks ineligible |
| `Stash.beginRaid` and `Stash.recover` | Move and recover raid loadouts | Ensure raids, checkpoints and Prestige cannot include or overwrite escrow |
| Premium save handling | Preserves and merges premium purchase data | Verify premium and boosted-resource provenance cannot enter trade escrow |
| Existing anti-cheat | D19 flags suspicious activity and does not ban | Decide whether trading needs a separate moderation policy; do not change D19 silently |

The shared save code belongs to the lead, and the lead should review any migration [3]. Test recovery with ordinary failure cases: disconnects, shutdowns, full inventories, repeated requests and delayed saves.

## 8. Conflicts found

- Bible 3.7, Bible 14 and spec 11 §3 prohibit player trading. No safety design changes that rule without owner approval.
- Proposed wording if approved, for Bible 3.7: **"Players may use only the server-run hub Trade Post enabled by sys_owner to exchange eligible banked items. Premium items, bound items, quest items and FP cannot be traded. Squadmates may still pick up dropped ordinary items during a raid."** For Bible 14 and spec 11, retain: **"No gifting or Robux transfers; premium items cannot be traded."**
- D19 is a flag-only anti-cheat policy. Restricting a player's trading would require an owner-approved moderation rule.
- Cross-server storage needs owner approval, consistent with D272.
- D221 allows squadmates to pick up dropped ordinary items. Raid drops remain a separate transfer route that the Trade Post would not log as a normal trade.

## 9. Recommendations

| Priority | Recommendation |
|---|---|
| 1 | Keep trading disabled until owner sign-off and recovery tests pass. |
| 2 | Use profile escrow, durable listing decisions and idempotent delivery. |
| 3 | Use fixed listings without free text or premium-item transfers. |
| 4 | Add clear confirmation, limits, blocking, reporting and opt-out controls. |
| 5 | Preserve escrow and compatible save formats when trading is paused or rolled back. |

## 10. Open questions for the owner

1. **Initial scope:** A (recommended): materials-only barter after safety review. B: materials and Credits. C: direct trades between friends only. D: keep trading disabled.
2. **Trading eligibility:** A (recommended): one successful extraction, with a first-use tutorial. B: level 10 and several successful extractions. C: level 5 without requiring a trade tutorial. D: friends only.
3. **Log retention:** A (recommended): 90 days for detailed logs. B: 30 days. C: 180 days. D: 365 days.
4. **Moderation:** A (recommended): keep D19 flags, and allow sys_owner to pause trading for a specific player after review. B: flags only, with no trading restrictions. C: allow designated moderators to pause individual trading. D: automatically pause a player's trading after repeated flags, with owner review.

## Sources

1. Rifters Game Bible, rev 67. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/docs/GAME_BIBLE.md> (checked 2026-12-30).
2. Rifters decision log. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/games/extract/docs/DECISIONS.md> (checked 2026-12-30).
3. Rifters specifications. <https://github.com/systematic-creator/rifters/tree/1feef6db1eb630449bed3de71cce6d52411e8930/docs/specs> (checked 2026-12-30).
4. Roblox Terms of Use. <https://www.roblox.com/info/terms> (checked 2026-12-30).
5. Roblox Community Standards. <https://about.roblox.com/community-standards> (checked 2026-12-30).
6. Roblox Support, player trading scams. <https://en.help.roblox.com/hc/en-us/articles/203312390> (checked 2026-12-30).
7. Roblox Support, Trading on Roblox. <https://en.help.roblox.com/hc/en-us/articles/203313310-Trading-on-Roblox> (checked 2026-12-30).
8. Roblox Creator Hub, paid random items. <https://create.roblox.com/docs/production/monetization/paid-random-items> (checked 2026-12-30).
9. Roblox, age checks required to chat. <https://corp.roblox.com/newsroom/2026/01/roblox-age-checks-required-to-chat> (checked 2026-12-30).
10. Roblox Creator Hub, text filtering. <https://create.roblox.com/docs/ui/text-filtering> (checked 2026-12-30).
11. Roblox Creator Hub, data store right to be forgotten. <https://create.roblox.com/docs/en-us/cloud-services/data-stores/right-to-be-forgotten.md> (checked 2026-12-30).
12. Roblox Creator Hub, data store error codes and limits. <https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits> (checked 2026-12-30).
13. Roblox Creator Hub, data stores. <https://create.roblox.com/docs/cloud-services/data-stores> (checked 2026-12-30).
14. Adopt Me! Wiki, Trade License (secondary). <https://adoptme.fandom.com/wiki/Trade_License> (checked 2026-12-30).
15. Old School RuneScape Wiki, Trading. <https://oldschool.runescape.wiki/w/Trading> (checked 2026-12-30).
16. Steam Support, Trade and Market Holds. <https://help.steampowered.com/en/faqs/view/34A1-EA3F-83ED-54AB> (checked 2026-12-30).

Checks skipped: implementation or testing of trades; legal review of platform policies; live Roblox server tests.
