# Rifters spec 11: Robux

**Status:** Approved by the owner on 2026-12-30 (D393, Game Bible rev 63)
**Provisional approval:** 2026-12-29 evening AKST, under the owner's overnight authority (D327). The lead's recommended answer is applied to each open question in [§12](#12-open-questions-with-the-answers-applied). The owner can overturn any of them in the morning. Build listings follow the split in §15.
**Date:** 2026-12-29 · **Checked against:** Game Bible rev 61, decisions D1 to D373 · **Updated:** 2026-12-30, approved by the owner with D388 (Game Bible rev 63, D393)
**Scope:** Optional Robux purchases for Rifters only (all products disabled by default until owner approval), first paid set (cosmetics and emotes), later premium kits guardrails, booster pricing (49/99/149 Robux) and later Tier I boosters with daily caps (XP and bound-Cloth resource boosters only, never FP), active-raid-only booster timers, later extra storage and squad boosters guardrails, private servers deferred until after launch, free weekly boosters and monthly cosmetic, automated purchase recovery (receipts, duplicate-grant protection, self-serve restore) and refund revocation (owner-reviewed now, Roblox Transaction Refunded webhook later with external endpoint approval), bound premium items, and 13+ non-pay-to-win rules.

*Sources: D7 (superseded for Rifters by D181), D53, D181, D183, D186, D194, D236, D237, D238, D239, D240, D241, D276, D296, D297, D300, D327; [Bible 14](../bible/14-premium-purchases.md); [research 18](../research/18-robux-monetization.md); [research 24](../research/24-owner-decisions-consistency-check.md); [`docs/research/monetization.md`](../research/monetization.md); [`docs/research/monetization-tech.md`](../research/monetization-tech.md).*

## Reading guide

- **What changes for players:** nothing turns on automatically. Every product stays disabled behind server config flags until **sys_owner** creates real Dev/Prod product IDs and enables it. When enabled, players see a hub-only shop (after their first session) offering fixed cosmetics and emotes (49–99 Robux), a Free Rewards tab giving every player one free Tier I XP booster and one free Tier I resource booster per UTC week plus one free cosmetic per UTC month, and self-serve purchase restore. Later waves may add Tier I XP/bound-Cloth boosters with daily caps, modest extra stash storage, squad boosters (never FP), and fixed-loadout premium kits after separate owner approval.
- **Numbers:** every amount below is a proposal unless marked **[fixed]**. Amounts marked **[sim]** must be checked by the economy simulation before release (D297).
- **Lead decision under owner authority** marks an answer the lead applied under D327. It stands until the owner changes it.
- Player-facing text says **Realm**, **Credits** and **FP** (Faction Points). Internal fields and keys stay unchanged.
- Code paths are relative to `games/extract/`. `shared/` means `shared/src/shared/`.
- No asset IDs or Roblox product IDs are introduced.

## 1. Goals and scope

**In scope:** the items in the scope line above.

**Out of scope:** other games (Robux is allowed for **Rifters only** [fixed, D181]), creating Roblox Developer Product or Game Pass IDs (owner only on Creator Dashboard), enabling any product flag (owner only), building an external HTTPS webhook server (deferred until separately approved, D296), paid random items or loot boxes (banned unless the owner explicitly decides otherwise, D181), and private servers (decided after launch, D241).

## 2. Premium foundation today

- `shared/PremiumCatalog.luau` (pure data): defines permanent keys for 2 cosmetics (`cosmetic_glasswing_beam`, `cosmetic_patched_wanderer_pack`) and 6 boosters (`xp_booster_1..3`, `resource_booster_1..3`), with no prices and no platform IDs.
- `shared/PremiumStorage.luau`: separate `profile.premium` block holding `inbox`, `items`, `boundCloth`, `boosters`, and `receipts`, kept apart from ordinary item stacks so premium items cannot be sold, salvaged or merged.
- `server/PremiumConfig.luau` and receipt test fakes are merged; every product flag defaults to disabled (`false`) with placeholder IDs.
- Not yet built: the shared `ProcessReceipt` handler, place boot scripts across hub and map servers, active-raid booster timers, first cosmetics/emotes equip rules, free weekly/monthly grants, daily booster caps, purchase recovery/revocation, and the disabled-by-default shop view model.

## 3. Core guardrails (D181, D300)

- **Rifters only; disabled by default** [fixed, D181]: every offer stays off behind a server config flag until **sys_owner** approves it and sets real Dev and Prod IDs separately. Merging purchase code to `main` must never turn sales on.
- **No pay-to-win, no FP, no random paid items** [fixed, D181]:
  - Never sell Credits, FP, revives, insurance, character/skill levels, research speed-ups (D53), or faction progression.
  - **No randomized paid items or loot boxes** unless the owner explicitly decides otherwise: every paid offer shows its exact fixed contents or fixed effect before checkout.
  - No player trading, gifting or Robux transfers.
  - *Addendum (2026-12-30, D402, rev 69):* player trading is limited to the hub Trade Post under Bible 3.7: banked material barter and Credit trades with a 5% fee, with gear trading off. Gifting and Robux transfers stay prohibited, premium items can never be traded, and Robux never buys tradable items or Credits.
  - The free **Camp Kit** and free **Safe Pocket** stay free and unchanged.
- **Bound to owner** [fixed, D300]: premium cosmetics, emotes, bound Cloth and future kit gear cannot be dropped for or picked up by squadmates, and cannot be sold, salvaged or exchanged at the hub exchange (D194).
- **13+ and alcohol-free:** all cosmetic names, emote text and shop copy stay 13+ and alcohol-free.
- **Rollback safety:** before any sale turns on, every rollback target must preserve `profile.premium`, and sales stay disabled during a rollback (`docs/release.md`).

## 4. First paid set: cosmetics and emotes (D236, D237)

- **Wave 1 paid set** [fixed, D236]: **cosmetics and emotes** only.
  - **Cosmetics (Game Passes, bought once):** reuse `cosmetic_glasswing_beam` (flashlight beam colour, same brightness/range as default; earned faction beam colours in `shared/Cosmetics.luau` are never sold) and `cosmetic_patched_wanderer_pack` (primitive backpack look), plus room for additional fixed passes approved by **sys_owner**.
  - **Emotes (Game Passes, bought once)** (*Lead decision under owner authority, D368*): pure-data emote definitions (permanent key, name, short pose/motion spec using existing character poses or primitive props, optional 13+ caption line, cooldown) with **no invented animation asset IDs**, disabled until approved.
- **Pricing** [fixed, D237]: cosmetics and emotes target **49 to 99 Robux** on the Creator Dashboard. The client always reads live regional prices from `MarketplaceService` and never hardcodes a checkout price.
- **Shop entry** (*Lead decision under owner authority, D370*): the shop opens **in the hub only**, after the player's first completed session — never during a raid, never on a death/failure screen, and never as an unrequested popup. When all products are disabled, paid tabs stay hidden.

## 5. Boosters and daily caps (D181, D237, D238)

- **Kinds allowed** [fixed, D181]: **XP boosters** (character XP only — never skill XP, FP or Rift Shards) and **resource boosters** (fixed amount of **bound Cloth** only — never random items, genre items, essences or quest items; recipes using Cloth are shown before purchase). **FP boosters are forbidden.**
- **Reference prices** [fixed, D237]: **49 / 99 / 149 Robux** by tier (I / II / III).
- **Later boosters are Tier I only with daily caps** [fixed, D238; *Lead decision under owner authority, D367*]:
  - When boosters are later enabled after economy simulation, only **Tier I** paid boosters are offered (Tier II/III remain disabled in config unless the owner later lifts D238).
  - **Daily cap (D367):** at most **2 paid Tier I XP boosters** and **2 paid Tier I resource boosters** purchased per UTC day, and at most **60 minutes** of queued active-raid booster time per kind. Free weekly boosters sit outside the paid daily purchase cap.
- **Active-raid timers only** [fixed, D181]: booster timers tick down **only during active raids** using server-measured active seconds (never wall-clock or client time). They pause in the hub, during teleports and while offline, with no crash catch-up. One XP and one resource booster may run together; same-kind time queues.

## 6. Free weekly boosters and monthly cosmetic (D240)

- **Free cadence** [fixed, D240]: every player receives:
  - **1 free Tier I XP booster** per UTC week (resets Monday 00:00 UTC).
  - **1 free Tier I resource booster** (fixed bound Cloth) per UTC week (resets Monday 00:00 UTC).
  - **1 free cosmetic** per UTC calendar month from a curated free cosmetic rotation (never granting duplicates; if a player owns all rotation items, shows a clear "All rotation cosmetics owned" state rather than a random roll).
- **Claim flow** (*Lead decision under owner authority, D369*, approved by the owner, D388): claimed **by hand** from a hub **Free Rewards** tab (works even while paid offers remain disabled). Unclaimed weekly/monthly rewards do not stack across reset periods and **expire** at the next reset.

## 7. Later waves: extra storage, squad boosters, premium kits and private servers (D181, D239, D241)

- **Extra storage and squad boosters (later)** [fixed, D239; *Lead decision under owner authority, D371*]:
  - **Extra storage:** capped at **+20 hub stash slots total**, sold as permanent passes in **+10 slot** increments. Never expands the in-raid backpack or Safe Pocket.
  - **Squad boosters:** Tier I **XP or bound-Cloth only**, **never FP**, capped at **1 active squad booster per squad** with no multiplicative stacking.
  - Neither is built or enabled in Wave 1; this spec sets their binding guardrails.
- **Premium kits (later)** [fixed, D181]: not built or enabled until cosmetics ship and **sys_owner** separately approves a kit proposal. Guardrails: fixed common loadouts from weapons free players can earn; lasts **1 to 2 raids or until broken**; no repair, sale, salvage, research or trade; bound to owner; counts a raid only on arrival (failed teleports do not consume); level 5+ only; proposed caps of 2/UTC day and 3 unused in inbox; economy simulation required.
- **Private servers** [fixed, D241]: decided **after launch**; no private server offers or pricing in this wave.

## 8. Shared receipt handler, purchase inbox and separate storage (D181)

- One shared `ProcessReceipt` handler (`server/Purchases.luau`) starts in **every** hub and map server (`PurchasesBoot.server.luau`), because any place without a handler acknowledges receipts without granting them.
- On receipt: verify player is loaded and this server holds the profile session lock; map `ProductId` via `PremiumConfig`; write the purchase into `profile.premium.inbox` and record the receipt ID in `profile.premium.receipts` in the **same atomic profile write**. Return `PurchaseGranted` only after the DataStore write succeeds; otherwise return `NotProcessedYet`.
- All tests use Studio-free receipt fakes; no test requires a real Robux purchase.

## 9. Automated purchase recovery, refund webhook and revocation (D276, D296)

- **Platform boundary** [fixed, D276, D296]: Rifters **cannot issue Robux refunds**; Roblox handles all Robux refunds.
- **Automated purchase recovery (built now):**
  1. **Receipt ledger & duplicate-grant protection:** every processed receipt ID is persisted alongside its inbox entry so cross-server retries never double-grant.
  2. **Self-serve Restore Purchases:** a button in the hub shop re-checks Game Pass ownership via `UserOwnsGamePassAsync` and flushes any pending `profile.premium.inbox` grants into `profile.premium.items` / `boosters` / `boundCloth`.
- **Roblox Transaction Refunded webhook (later, separate approval)** [fixed, D296]: Roblox can deliver a `Transaction Refunded` webhook when a refund occurs, but receiving it requires an **external HTTPS endpoint** and **separate owner approval** (and Open Cloud credentials) before turning on. Until that endpoint is approved, refunds are **owner-reviewed** and applied via an idempotent revocation helper.
- **Revocation rules** (*Lead decision under owner authority, D372*):
  - Keyed by `receiptId` so a revocation runs **at most once** (idempotent).
  - **Game Passes (cosmetics/emotes/storage):** recheck ownership through Roblox; if revoked, remove entitlement and unequip the cosmetic/emote (for future storage, excess stored items become withdraw-only, never deleted).
  - **Developer Products (boosters / bound Cloth):** deduct **only the remaining unused** booster seconds or remaining unused bound Cloth, **floored at 0**.
  - **Hard floor:** revocation **never** removes free weekly/monthly items, earned gear, normal stash items, or Credits, and **never** creates a negative balance.

## 10. Phone and Xbox shop UX (D25, D26)

- 1024×473 phone landscape, 44 px minimum touch targets, console text >= 18, 5% TV-safe margin.
- Full gamepad navigation (LB/RB tabs, D-pad/stick grid, A inspect/claim, B close), with a clear fixed-contents preview (and Cloth-using recipes for resource boosters) before any purchase prompt.

## 11. Economy simulation and launch gate (D297)

- Cosmetics and emotes have zero economy impact and do not need an economy simulation to enable once **sys_owner** approves them.
- Any booster (free or paid), extra storage, squad booster or future premium kit must pass the economy simulation (`games/extract/tools/economy_sim.luau`) before **sys_owner** enables it, confirming Credits, Cloth and faction pacing stay within target bands.

## 12. Open questions with the answers applied

Under the owner's overnight authority (D327), the lead applied the recommended answer (option A) to each question below. The owner reviews these in the morning and may overturn any of them.

### Q1. What daily cap should apply to later Tier I boosters (D238)?

- A. At most 2 paid Tier I XP boosters and 2 paid Tier I resource boosters bought per UTC day, and at most 60 minutes of queued active-raid time per booster kind; free weekly boosters sit outside the paid daily purchase cap (recommended, applied, D367).
- B. At most 1 paid booster of each kind per UTC day, with no queue.
- C. At most 5 paid boosters per UTC day with unlimited queue time.

### Q2. What should the first wave of paid emotes use before custom animations exist?

- A. Pure-data emote definitions (name, short pose/motion spec, optional caption line, cooldown) using existing character poses or primitive props with no invented asset IDs, disabled until owner approves (recommended, applied, D368).
- B. Wait to add emote definitions until custom Roblox animation asset IDs are uploaded.
- C. Use third-party catalog animation IDs.

### Q3. How should free weekly boosters and the free monthly cosmetic (D240) be claimed?

- A. A hub "Free Rewards" tab inside the shop shell, claimable once per UTC week (Monday 00:00 UTC reset) for the two Tier I boosters and once per UTC calendar month for one unowned rotation cosmetic; unclaimed rewards do not stack (recommended, applied, D369).
- B. Granted automatically into the inbox on login with no claim button, stacking indefinitely.
- C. Awarded only after finishing 5 raids that week.

### Q4. Where and when can players open the Robux shop once enabled?

- A. Hub only, after the player's first completed session (never during a raid, never on a death/failure screen, and never as an auto-popup) (recommended, applied, D370).
- B. Anywhere, including during raids and on the death screen.
- C. Hub only, immediately on first spawn before the hub tour.

### Q5. What guardrails should bound later paid extra storage and squad boosters (D239)?

- A. Extra storage capped at +20 stash slots total (sold as permanent passes in +10 increments, never expanding raid backpack/Safe Pocket); squad boosters are Tier I XP or bound-Cloth only, never FP, capped at 1 active per squad with no multiplicative stacking (recommended, applied, D371).
- B. Unlimited extra stash slots and stackable squad boosters.
- C. Extra storage expands the in-raid Safe Pocket instead of the hub stash.

### Q6. How should refund revocation behave when a confirmed refund arrives (owner-reviewed now, webhook later)?

- A. Idempotent revocation keyed by receipt ID: recheck pass ownership (lock & unequip if revoked), deduct only remaining unused booster seconds or unused bound Cloth floored at 0, and never touch free items, earned gear, or Credits (recommended, applied, D372).
- B. Allow negative bound Cloth or Credit debt to recover spent boosters.
- C. Lock the player's account until an admin reviews it.

## 13. Concerns

- **Bound Cloth usefulness:** under material-matched crafting (spec 02, D183), bound Cloth only helps Cloth-using recipes. Showing those exact recipes before purchase is essential so players never feel misled, and the economy simulation should verify free weekly bound Cloth does not warp early crafting.
- **External webhook server:** automating refund revocation end-to-end via Roblox's `Transaction Refunded` webhook requires hosting an external HTTPS endpoint and separate owner approval (D296). Until then, refund revocation is manual/owner-reviewed even though the in-game revocation code is automated and idempotent.
- **Naming mismatch in older drafts:** older strategy text used "Bright Hours" / "Mender's Stores" while `PremiumCatalog.luau` uses "XP Booster I" / "Resource Booster I". This spec keeps the clear `PremiumCatalog` names unless the owner prefers flavour names.
- **D237 vs. D238 pricing:** D237 sets 49 / 99 / 149 Robux across tiers I–III while D238 restricts later boosters to Tier I only with daily caps. Keeping Tier II/III disabled in config satisfies both without deleting catalog keys.
- **Emote visuals:** pose/primitive emotes are functional placeholders until custom Roblox animations are created and uploaded by the owner.

## 14. Cross-check

| Decision | Where handled |
| --- | --- |
| D181 Robux allowed for Rifters only, disabled by default, no FP/random/P2W, kits later | §3, §5, §7, §8 |
| D183 material-matched Cloth disclosure; D194 no hub exchange for bound/premium | §3, §5 |
| D236 first paid set: cosmetics and emotes | §4 |
| D237 prices: 49/99/149 boosters, 49–99 cosmetics | §4, §5 |
| D238 later boosters: Tier I only with daily caps | §5 |
| D239 extra storage and squad boosters later | §7 |
| D240 free weekly XP + resource booster, monthly cosmetic | §6 |
| D241 private servers decided after launch | §7 |
| D276, D296 automated purchase recovery, refund webhook needs external endpoint | §9 |
| D300 bound items stay with owner | §3 |
| D53 no paid research speed-ups; D297 economy sim | §3, §11 |
| D327 overnight authority | Status, §12 |

No conflict with D1 to D366 was found. Bible 14's old "selling stash space is not approved" clause was already superseded by D239.

## 15. Build listings

Each is Size S or M. Posted after this spec under D327, staged by dependency. Every product stays disabled by default in config until **sys_owner** approves it.

| # | Listing | Size | Scope | Depends on | Auto-merge |
| --- | --- | --- | --- | --- | --- |
| B1 | Shared `ProcessReceipt` handler with purchase inbox saved in same profile write (reopened) | M | §8. | Spec 11 approved (D393) | no (purchases, saves) |
| B2 | Start shared receipt handler in hub and every map server (reopened) | S | §8. | B1 | no (purchases) |
| B3 | Booster timers that tick only during active raids, rejecting FP (reopened) | S | §5. | Spec 11 approved (D393) | no (purchases) |
| B4 | First cosmetics set as pure data with equip and display rules (reopened) | S | §4. | Spec 11 approved (D393) | no (purchases) |
| B5 | First emotes set as pure data with pose/caption fallback (disabled by default) | S | §4. | Spec 11 approved (D393) | no (purchases) |
| B6 | Tier I booster daily purchase caps and 60-minute queue limits (disabled by default) | S | §5. | B3 | no (purchases, economy) |
| B7 | Free weekly boosters (Monday 00:00 UTC) and monthly cosmetic grant rules | M | §6. | Spec 11 approved (D393) | no (purchases, economy) |
| B8 | Automated purchase recovery (self-serve restore) and idempotent refund revocation | M | §9. | B1 | no (purchases, saves) |
| B9 | Hub-only Robux shop view model (disabled by default) and Free Rewards tab | M | §4, §6, §10. | B4, B5, B7 | yes (UI only) |

Checks skipped: economy simulation; live Creator Dashboard product creation and test purchases; phone and Xbox shop playtests; external refund webhook endpoint.
