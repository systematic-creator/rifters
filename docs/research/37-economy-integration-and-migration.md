# 37 — Economy: integration with Rifters systems and migration

**Target file:** `docs/research/37-economy-integration-and-migration.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

## Summary

Introduce a shared economy registry without changing existing Credits, prices or saved items. Let current system builds finish first. If the owner later enables trading, allow only banked materials in a hub Trade Post, preserve each item's origin through crafting and salvage, and prevent traded items from generating XP or FP. Current approved rules remain until sys_owner signs off (D396).

## 1. Basis and assumptions

Rifters main `7bf804b`, Game Bible rev 68 [1, 2, 3]. Research documents 33 to 36 were not present on rifters main when checked. This report therefore assumes the following proposals: a central registry for rewards and costs; an optional asynchronous hub Trade Post for bartering banked materials; durable escrow and recoverable settlement; and cosmetic, solo-friendly extensions such as Personal Realm showcases. All new rules and timings below are proposals.

## 2. Integration matrix

| System | Interaction and conflict | Proposed rule | Spec to revise |
|---|---|---|---|
| Extraction raids | Extracted loot is the main economic source. Unbanked items must not bypass extraction. | Items become trade-eligible only after successful banking. | 05, 06 |
| Region tiers | Tier 11 rewards are 2.2 times tier 1 rewards. Advanced players could supply beginners with high-tier materials. | Limit the first trade release to common materials. Later, require the recipient to have unlocked the material's source region, or bind regional rare materials. | 02, 05, 08 |
| Credits and NPC traders | Trader sales create Credits; D386 trims sales by 5%. Traded goods could become a resale route. | Keep NPC prices. Mark traded goods and derived outputs so sales give no FP and no XP. | 05 |
| Hub material exchange | Fixed 2:1 exchange is an immediate fallback under D194. | Keep it separate and unchanged. Preserve binding and provenance through exchanges. | 02 |
| Crafting and materials | Crafted gear is currently bound. Bound inputs could be converted into transferable outputs. | Any bound input binds the entire output. Keep crafted gear bound. Preserve material-matched recipes. | 02 |
| Personal Realm | Stash, crafting stations and capped generators interact with stored goods. Prestige makes an unbuilt Stash withdraw-only. | Separate escrow from withdraw-only restrictions by allowing returns into overflow. Generators still pay only for successful extractions. | 03 |
| Gear and Blacksmith | Gear has persistent instances, stats and Combat gates. Trading high gear could skip progression. | No gear trading initially. Bind named Legendaries on pickup for hub-trade purposes. | 02, 05 |
| Progression | Loot value contributes to character XP. Re-extracting or transferring value could repeat rewards. | Give loot XP only for eligible items found in that raid. Traded items and their derived outputs give no loot-value XP. | 04 |
| Combat and loss protection | Items brought into a raid remain subject to death and disconnect rules. | Apply the same loss rules to traded and untraded items once brought into a raid. | 06 |
| Factions | Selling faction genre items gives FP. Transferring goods could move FP-generating value between players. | No trading of FP or faction rewards. Traded items never generate FP. Keep weekly caps. | 07 |
| Convergence | Requires each player's own faction progress and a Credit tribute. | No traded item unlocks Convergence or counts as another player's faction progress. Keep the tribute unchanged. | 07 |
| Prestige | Resets level and Realm upgrades, keeps Credits, gear and Stash. | Preserve stored items and return or retain escrow as described below. | 03 |
| Contracts and quests | Existing contracts and quests reward specific activities. | Quest items remain bound. Check delivery requirements on the server; traded materials do not satisfy quests requiring the player to find and extract an item. | 08 |
| Login, guide and Codex rewards | Free rewards could be collected and passed between accounts. | Bind item rewards from these sources. Codex milestones remain one-time and exempt from caps under D391. | 08, 09 |
| Extraction readout and Codex | Readouts use server-written results. | Add reward source labels through the shared result format. Trading does not grant Codex entries. | 04, 09 |
| Robux | Premium goods and boosters must not become tradable power. | Keep all premium products bound and disabled until owner approval. | 11 |
| Dungeon Rifts | Planned side mode with no final economy. | Use the same reward, provenance and settlement interfaces. | Future Dungeon Rifts spec; 05 |
| Player transfers during raids | D221 allows squadmates to pick up dropped ordinary items. | Preserve current squad cooperation, but add provenance if the owner approves the changes below. | 05, 06 |

## 3. Extraction, tiers and loss

**When items become tradable.** Only after the server saves a successful extraction, or a successful completion of another approved mode. Bind or exclude all items still inside a raid from the hub Trade Post. Safe Pocket items carried out after failure return to the player, but should not become trade-eligible from that failed run in the first version. This keeps the successful extraction as the clear route into trading.

**Items taken back into raids.** A received traded item becomes ordinary carried inventory. At current levels 1 to 4, beginner protection returns the brought-in loadout after death, disconnect or collapse; found loot is lost. At level 5 and above, only the Safe Pocket item survives. Voluntary leaving also keeps only the Safe Pocket item [3, spec 06 §4]. Preserve the traded mark if the item returns.

The Safe Pocket protects one stack and excludes Legendaries and quest items (D389). It does not unlock regions or remove binding. A protected item retains its original provenance.

**High-tier and prestige players.** Start trading with common materials only. Do not allow trading to unlock regions, bypass Combat gear gates or grant region access through an item. Later regional materials require the receiving player to have unlocked their source region. If lower-rarity gear trading is considered later, apply both the recipient's Combat gate and a tier limit based on the recipient's unlocked regions.

**Existing squad drops.** D221 and D300 remain current rules. They allow a squadmate to pick up ordinary dropped items, including potentially useful gear, during a raid. If the owner wants to prevent advanced players from handing over gear, extend binding or provenance to squad pickups as a separate approved change. A moderate option is to retain squad drops for supplies and materials found in the same raid, while binding found Epic and Legendary gear and marking other transferred items as transferred. Preserve held items already owned by players.

Until such a decision, do not change squad pickup behavior. If traded materials are brought into a raid and dropped for a squadmate, they must retain their traded mark so the Trade Post cannot be bypassed.

## 4. Factions, provenance and prestige

Store a small set of provenance categories for each material quantity: ordinary banked, bound reward, premium-derived, and traded. Counts in the current Stash are grouped by item ID [4], so this requires additional saved data.

Carry the most restrictive provenance into crafting, salvage and hub exchange outputs. For example, bound or traded material used in a recipe makes the resulting item follow that restriction. A recipe using bound booster Cloth produces a bound result.

Selling faction-eligible items currently gives FP under spec 07 §2. Award no FP for selling traded items or outputs derived from them. Do not add FP sources or change the 600 FP weekly cap per faction. Trades themselves give neither XP nor FP.

**Prestige.** Before confirming prestige, show any open listings. Recommend cancelling unresolved listings and returning their escrow to the player's Stash or preserved overflow before prestige completes. A listing already accepted should finish its delivery. If settlement is pending, keep the prestige confirmation disabled briefly or complete prestige while preserving the pending delivery record. Preserve all stored items, Credits and gear as spec 03 already requires.

After prestige, Personal Realm Stash upgrades reset and an unbuilt Stash is withdraw-only [3]. Return escrowed items without deleting anything. If trading is approved and the player previously unlocked it, keep that unlock after prestige.

## 5. Robux paths

- **Direct premium items:** cosmetics, emotes, premium kits and boosters remain bound.
- **Booster Cloth:** any item crafted with bound Cloth is bound, even if other inputs are ordinary. Salvaged or exchanged derivatives remain bound.
- **Free substitutes:** a player who uses bound Cloth in one recipe may have more ordinary Cloth left to trade. This indirect effect cannot be fully removed without binding more items. Limit trading quantities, monitor material flows and include booster use in simulation.
- **XP boosters:** boosters increase character XP only. They do not make traded items grant XP.
- **Extra storage:** storage passes provide space, not extra trade rights. Do not increase trade limits for paying players.
- **Squad boosters:** apply the same provenance rules to every recipient.

All Robux products remain disabled until sys_owner approves them (D181).

## 6. Dungeon Rifts and future systems

Every mode settles through one server-side result containing mode, run ID, outcome, registry entries, item provenance and cap usage. The shared economy service applies the same binding, overflow and idempotency rules. Each mode declares whether completion can bank items for trading.

Dungeon Rifts rewards remain those proposed in research 31 and are pending approval. If dungeon materials become tradable, apply the same provenance rules. Dungeon completion does not trigger extraction-only generators or region unlocks. Use the same interface for later modes.

| Future system | Attachment |
|---|---|
| Guilds | Register voluntary contributions as sinks for cosmetic projects; no shared transferable treasury by default |
| Seasons | Register time-limited rewards within an existing budget; keep earned items afterward |
| Player shops | Display existing Trade Post listings through the same escrow and limits |
| New Realms | Add permanent item IDs and regional tags; reuse tier, provenance and reward rules; new places still need approval (D185) |

## 7. Migration plan

**Preserve current values.** Keep the starting 100 Credits, all existing balances, item IDs, saved gear stats, fixed Personal Realm prices and current crafting rules during the registry migration. D182's Personal Realm Credit prices remain fixed. Do not redenominate Credits: there is no demonstrated need, and dividing balances would create rounding and communication problems. Give no general compensation if nothing is lost. If a migration error loses value, compensate only after verifying the affected records.

**Phase 0: finish current builds.** Let in-flight builds for specs 5 to 11 finish against their approved specs. Tell their builders which shared files are likely to change later, without changing approved requirements mid-build. Recheck the code after those builds merge.

**Phase 1: revise specifications.** Revise spec 05 first to define the central economy registry, then spec 02 for crafting, salvage and provenance. Next revise spec 03 for storage and prestige, spec 06 for raid loss and squad drops, spec 04 and spec 07 for XP and FP, then specs 08, 09 and 11. Update Bible 3.7 and Bible 14 only when the owner approves the corresponding changes. Each revised approved spec returns to sys_owner for sign-off.

**Phase 2: import and compare.** Load existing values into the registry behind a disabled flag. Compare registry results with existing code for every current reward, sale, craft and exchange. Run the economy simulation at 30 and 90 days. Include in-flight systems that have merged by then.

**Phase 3: prepare saves.** Profile storage is currently version 10 [4]. The lead should choose the next save version after current builds merge; research 11 proposed version 11 for another combined migration [5]. Add provenance as optional data. Treat legacy bound and premium items according to their existing records. For legacy ordinary materials whose origin is unknown, mark them as ordinary legacy materials; if stricter safety is preferred, keep unknown-origin items out of trading until used or replaced. Do not drop unknown future fields. Preserve a recoverable copy before migration.

Migrate a profile when its owner next loads it in the hub. Let active raids finish on the old rules before moving those players. If a player is offline, migrate on their next login.

**Phase 4: switch reads to the registry.** Enable registry-based settlement with unchanged values. Deploy compatible hub and map builds together as far as possible. Monitor failed saves and differences in rewards.

**Phase 5: optional trading pilot.** Enable trading only after separate owner approval. Use independent flags for registry operation, material barter, and any later Credit or gear trading. Start with a limited pilot and review results before expanding.

**Rollback.** Registry rollback can switch reads back to existing definitions only while values remain identical. Any rollback build must preserve new save fields and pending escrow. Disable new trades first, finish accepted trades and return unaccepted escrow. Never restore all profiles to an older snapshot after players have completed later trades.

**Player communication.** Before a visible change, show a short hub notice on phone and Xbox explaining what changes and what stays the same. For the initial migration: "Your Credits, items and gear stay the same." If trading is enabled later, explain that it is optional and identify bound items. Use the planned two-week update cycle for announced changes (D274).

## 8. Conflicts found

- Bible 3.7 says there is no trading between players; Bible 14 and spec 11 also prohibit trading and gifting. Proposed replacement for Bible 3.7 if approved: **"Eligible items may be bartered through the hub Trade Post only after they are banked and only when sys_owner has enabled trading. Bound items, premium items, quest items and FP cannot be traded. Existing squad pickup rules remain subject to D221 and D300."**
- D221 allows squad sharing inside raids. A stricter gear-transfer rule would change D221 and needs owner approval.
- D300 currently states that crafted gear counts as bound. Extending binding to all outputs made with any bound input should be written explicitly.
- Spec 07 §2 awards FP for selling eligible items. Removing FP from traded items changes that behavior for those items and needs sign-off.
- Current specs 5 to 11 are approved. Revising them while builds are in flight could create conflicting implementations; finish those builds first.
- D396 flags economy specs for possible revision but does not itself approve a redesign.

## 9. Recommendations

| Priority | Recommendation |
|---|---|
| 1 | Finish current system builds and preserve all existing balances and IDs. |
| 2 | Revise specs 05 and 02 first, then introduce the registry without balance changes. |
| 3 | Carry provenance through every conversion before considering trades. |
| 4 | Limit any initial trading to banked common materials. |
| 5 | Keep separate feature flags and rollback-compatible saves. |

## 10. Open questions for the owner

1. **Credit migration:** A (recommended): preserve all current Credit balances and prices. B: preserve balances and review individual prices later. C: redenominate Credits with rounding protection. D: reset part of the economy with compensation.
2. **Legacy materials:** A (recommended): treat ordinary legacy materials as eligible for future trading, preserving known bound items. B: treat all legacy materials as bound. C: make legacy materials tradable only after a separate player confirmation step. D: delay all trading until legacy data can be classified.
3. **Squad drops:** A (recommended): preserve D221 initially and retain provenance on transferred items. B: bind high-rarity gear against squad transfers. C: allow squad transfers only for supplies and materials. D: disable squad transfers of gear entirely.
4. **Prestige and listings:** A (recommended): cancel open listings and return escrow before prestige. B: keep open listings active through prestige. C: require the player to cancel listings manually. D: pause listings until the player rebuilds Personal Realm storage.

## Sources

1. Rifters Game Bible, rev 68. <https://github.com/systematic-creator/rifters/blob/7bf804bcf81c450a8cc33e732581bcb0b79a3589/docs/GAME_BIBLE.md> (checked 2026-12-30).
2. Rifters decision log. <https://github.com/systematic-creator/rifters/blob/7bf804bcf81c450a8cc33e732581bcb0b79a3589/games/extract/docs/DECISIONS.md> (checked 2026-12-30).
3. Rifters specifications. <https://github.com/systematic-creator/rifters/tree/7bf804bcf81c450a8cc33e732581bcb0b79a3589/docs/specs> (checked 2026-12-30).
4. Rifters persistent profile code. <https://github.com/systematic-creator/rifters/blob/7bf804bcf81c450a8cc33e732581bcb0b79a3589/games/extract/shared/src/shared/Stash.luau> (checked 2026-12-30).
5. Rifters research 11, performance, saves and tech. <https://github.com/systematic-creator/rifters/blob/7bf804bcf81c450a8cc33e732581bcb0b79a3589/docs/research/11-performance-saves-and-tech.md> (checked 2026-12-30).

Checks skipped: migration testing on saved profiles; economy simulation runs; review of unmerged system builds.
