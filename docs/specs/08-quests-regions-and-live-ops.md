# Rifters spec 08: Quests, regions and live ops

**Status:** Approved by the owner on 2026-12-30 (D393, Game Bible rev 63)
**Provisional approval:** 2026-12-29 evening AKST, under the owner's overnight authority (D327). The lead's recommended answer is applied to each open question in [§18](#18-open-questions-with-the-answers-applied). The owner can overturn any of them in the morning. Build listings follow the split in §21.
**Date:** 2026-12-29 · **Checked against:** Game Bible rev 60, decisions D1 to D359 · **Updated:** 2026-12-30, owner decisions D381 and D383 (Game Bible rev 62); **Updated:** 2026-12-30, approved by the owner with D385, D390 and D392 (Game Bible rev 63, D393)
**Scope:** New places (Sundered Realm and Rift Crossroads), personal region unlocks and region locks for everyone, squad region access before and after parties, carried squadmates, the new multi-route main questline, main quest claims, contracts and their rewards, mob kills in tagged quests, hidden quests, quest bosses later, guide quests and delayed hints, the tutorial, Blood Moon and Rift Surge wired into raids, region tiers, regional and Realm materials, queues and variants, the global community counter, update cadence and retention.

*Sources: D22, D23, D65, D74, D79, D83, D87, D94, D100, D102, D106, D109, D110, D113, D114, D115, D117, D118, D119, D125, D138, D140, D142, D143, D146, D166, D167, D173, D178, D184, D185, D186, D208, D214, D215, D216, D217, D218, D220, D244, D246, D259, D263, D268, D269, D270, D271, D272, D273, D274, D275, D284, D291, D294, D297, D301, D323, D324, D325, D326, D327, D332, D339, D345, D347; [spec 02](02-crafting-and-materials.md) (approved); [spec 05](05-loot-gear-and-economy.md) (provisional); [spec 06](06-combat-raids-and-loss-protection.md) (provisional); [spec 07](07-factions-and-convergence.md) (provisional); [research 12](../research/12-maps-realms-and-hub.md); [research 13](../research/13-quests-contracts-and-events.md); [research 16](../research/16-onboarding.md); [research 17](../research/17-retention-and-live-ops.md); [research 24](../research/24-owner-decisions-consistency-check.md); [`games/extract/docs/quests.md`](../../games/extract/docs/quests.md) sections 4, 7 and 8; [`games/extract/docs/maps_genres.md`](../../games/extract/docs/maps_genres.md) section 2.*

## Reading guide

- **What changes for players:** the second regions of the live Realms (Forest Cabin and Rust Junction) lock behind a new main questline for everyone, existing players included; the new main questline offers three routes with different rewards; main quest rewards unlock the next region when claimed; the board offers more contracts, each paying less; mob kills count toward tagged quests; short optional "filler" guide quests teach advanced hints; tutorial replays give loot once a day; Blood Moon and Rift Surge start appearing in raids; higher region tiers show a soft warning; normal and variant versions of a map get separate queues that launch only when someone presses Launch Now; a global community counter gives cosmetic rewards; planned updates ship every two weeks.
- **Numbers:** every amount below is a proposal unless marked **[fixed]**. Amounts marked **[sim]** must be checked by the economy simulation before release (D297).
- **Lead decision under owner authority** marks an answer the lead applied under D327. It stands until the owner changes it.
- Player-facing text says **Realm**, **Credits** and **FP** (Faction Points). Internal fields and keys stay unchanged.
- Code paths are relative to `games/extract/`. `shared/` means `shared/src/shared/`.
- No asset IDs are introduced. New places are created by the owner only.

## 1. Goals and scope

**In scope:** the items in the scope line above.

**Out of scope:** material catalog, crafting costs and the hub exchange (spec 02, approved), region tier reward and enemy scaling numbers (spec 05 §11, provisional, D332), forced boss lures, the hunted objective, the shared mob limit and Rift Challenge rules (spec 06, provisional), faction quest rotations, the weekly FP cap and the Convergence (spec 07, provisional), the post-extraction readout of quest progress and the codex lore from hidden quests and bosses (spec 9, D208, D213), the hub tour, class pick screens, controls and the UI rework (spec 10, D314), and paid items of any kind (spec 11).

## 2. Quests and regions today

- **Live maps:** `slasher_town` (Lantern's Rest, regions Slasher Town and Forest Cabin) and `dust_creek` (Rust Lands, regions Dust Creek and Rust Junction), all tier 1. Forest Cabin and Rust Junction are open today.
- **Region unlocks:** `shared/RegionUnlocks.luau` gates a region behind the previous region's main questline, but `RegionUnlocks.MainLines` is empty, so no region is gated yet. Unlocks are derived from the saved `quests.lines` block.
- **Contracts:** the hub contract board starts `QuestService`. Players hold up to 3 contracts (`Config.Quests.MaxActive`). Six objective types exist: eliminate, capture, defend, escort, scavenge and survive hunted. Contract caps per profile: 3 payouts a UTC day, 12 a UTC week, 600 Credits and 120 FP a UTC day, 1 gear reward a week, 2 freelance payouts a day. Each open faction offers 1 daily and 1 weekly contract (the swap).
- **Questlines:** 16 lines exist in data. `Config.Quests.MaxLines` keeps 20 line entries per profile.
- **Rare events:** the pure Blood Moon and Rift Surge rules are merged (`shared/RaidEvents.luau`, PR #59) but nothing in raids calls them (spec 06 §14).
- **Tutorial:** only the hub tour and first-raid tips exist. Rift Crossroads is not built.
- **Places:** `shared/PlaceIds.luau` has Dev places for the hub, `slasher_town`, `forest_cabin` and `dust_creek` only. There is no Prod universe yet.

## 3. New places

- **New places are approved for Sundered Realm and the Rift Crossroads tutorial** [fixed, D185], keeping D79 and D83. **The owner creates them in Roblox**; APIs cannot create places. No other new place is approved.
- Until the owner supplies the place ids, Sundered Realm and Rift Crossroads stay unregistered and unreachable. Place ids are never invented or guessed; `PlaceIds.luau` gets a real id only from the owner or lead.
- Sundered Realm is built in parallel with loss protection and premium purchases once its spec work is ready (D186). Its region 1 is Ashgrove Keep, with the Hollow Knight as region boss (D68, D79).
- Rift Crossroads keeps its three genre corners (horror alley, western yard, fantasy ruin) and teaches one elite fight (D83, D87). Until it exists, no mandatory tutorial gate is turned on, so a new player can always reach the class pick (research 16).

## 4. Region unlocks and locks

- **Personal unlocks** [fixed, D167]: the first region of each released Realm is open to everyone. Finishing a region's main questline unlocks the next region in that Realm for that player. Community goals never gate a region.
- **New region locks apply to everyone, existing players included** [fixed, D214, confirmed by the owner in D383, 2026-12-30]. Forest Cabin and Rust Junction, open today, lock when the gates turn on, for every player who has not claimed the new main questline (§5). Existing players keep **no grandfathered access**.
- **One-time notice** [lead default, D383]: each affected existing player sees a short, friendly notice once, the first time they reach the hub after the locks turn on, before they choose a raid. If the locks turn on while a player is in a raid, that raid finishes normally and the notice appears on return to the hub. Suggested text: **"Region access now follows the main questline. Forest Cabin and Rust Junction now open by completing the main questline. Your items and progress are safe. Check the main questline on the quest board to open them again."** The notice works with touch, controller and mouse, is saved as seen once per player, and is only for players who already had an existing save when the locks turned on and lost access to at least one region. The locked region card keeps showing the requirement and a pointer to the main questline. No compensation, item removal or progress reset comes with this change.
- The gates turn on only after the new main questline is live and claimable, so nobody is locked out of a region with no way to open it.
- A `date` lock stays a release switch for unreleased content. Whisperwood's date lock becomes its release date only; access after release follows D167.
- **Main quests unlock on claim** [fixed, D217]: the next region opens when the finale's reward is claimed, not when the last step is done. Main claims are **shown first** on the board.
- Region access never depends on faction rank, level, prestige rank or community goals.

### 4.1 Squad access

- **Until parties ship, every squad member needs region access** [fixed, D291]. Once parties ship, **only the squad leader** needs it [fixed, D215]. Friend invites and parties both come after launch (D220).
- The server checks access at launch and at each border crossing (D106). The Ready-Up panel shows which region card is unavailable and, before parties ship, how many members still need to unlock it. The first region of a released Realm is always offered as a fallback, and the squad is never moved silently.
- **Carried squadmates** (once parties ship and leader-only access applies): a squadmate carried into a locked region **earns quest progress but no region unlock** [fixed, D301]. If the leader leaves, carried members finish the raid.
- Carried progress cannot by itself grant an unlock: steps done while carried count toward the carried player's own quest progress, but a region opens for a player only when that player claims the finale of their own main questline (D217). The unlock check reads only the claimed finale of the player's own line, never another player's unlock.

### 4.2 Region tiers

- **Future higher-tier regions have higher spawn level caps and higher-tier loot, materials, gear and enemies.** Region tier is an extra layer of level scaling on top of level, and late-game regions should be almost impossible to delve without a few prestige ranks [fixed, D323].
- **Soft warning** [fixed, D324]: a higher region tier shows a soft warning with a recommended level and prestige rank. There are no hard locks by level or prestige rank. Region access still follows the personal main-questline unlock.
- **Mixed squads** [fixed, D325]: enemies are fixed by the region tier, with no squad scaling, except boss, quest boss and region boss health: **+10% per extra squad member** [fixed, D381].
- The scaling numbers are in spec 05 §11 (D332): rewards rise 12% per tier, and the recommended prestige rank rises from 1 at tier 5 to 5 at tier 11. Region cards and the warning use those recommended levels and prestige ranks.
- The warning shows the recommended level and prestige rank as text with an icon, never by color alone, and has a **Continue** choice. It appears once per launch for each region tier above the player's level band.
- The reward taper stays off on the highest live tier (D142).

## 5. The new multi-route main questline

- **An entirely new main questline with multiple routes to completion opens the first locked region. Rewards vary by route and stay inside the income caps** [fixed, D216].
- One new line per live Realm: **Lantern's Rest** opens Forest Cabin, and **Rust Lands** opens Rust Junction. Sundered Realm gets its own line when its place exists and a second region is planned. Existing lines (for example `lamplighters_round` and `water_for_dust_creek`) stay as optional side lines and no longer gate anything.
- *Lead decision under owner authority (D353):* each new line has a **shared opening step**, then a **choice of three routes**, then a **shared finale**.
  - **Opening step:** a short capture objective in the first region (hold an existing zone), which introduces the story.
  - **Route choice:** after the opening step, the player picks one route at the board. The choice can be changed until the first route step is done; progress on an abandoned route is dropped.
  - **Three routes,** each with two steps, all solo-completable, rank 1, with no time stage, event or rare drop required:
    - **Fight route:** defeat marked elites or boss knockdowns in the first region (eliminate objective, boss knockdowns only until §7 turns on mob kills for tagged quests).
    - **Stealth route:** capture objectives that reward staying unseen (hold a zone without being spotted, carry a bound quest item out).
    - **Scavenge route:** find and extract common materials and marked salvage (scavenge objective with 2 to 4 common alternatives).
  - **Shared finale:** carry a bound quest item out of the first region and extract, then claim.
- **Rewards vary by route [sim]:** each route step pays inside the contract caps, and the finale pays the route's own reward. Proposed finale rewards, before the genre multiplier: Fight route 250C, 10 Scrap Metal and 1 Uncommon to Rare item; Stealth route 200C, 12 of the region's main material and 1 Rare item; Scavenge route 150C, 15 of the region's main material and 2 Common to Uncommon items. Each route also gives the same existing once-per-profile keepsake. No route pays FP beyond the normal contract FP.
- Any route unlocks the same next region when the finale is claimed (D217).
- Main steps never expire, never require a time stage (D166 guardrail) and are never rank-gated.

## 6. Contracts and rewards

- **More contracts with smaller rewards** [fixed, D218], rather than one consolidated daily and weekly payout per faction. Research 13's consolidation proposal gives way to D218.
- ~~*Lead decision under owner authority (D354):* each open faction offers **3 daily and 2 weekly contracts** (today 1 and 1). Each daily contract pays about **half** of today's daily contract reward, and each weekly contract about **half** of today's weekly contract reward, in Credits, materials and FP. The existing caps stay: 3 contract payouts a day, 12 a week, 600 Credits and 120 FP a day, 3 held contracts. So a player claims more contracts over time but earns about the same per payout period [sim].~~ *(Superseded by D385.)*
- **Owner decision (D385, 2026-12-30): hub contract board.** Contracts are hosted at the hub on a **contract board with 10 listings** that **refresh on a timer of about 6 hours**. Listings range from **common to legendary**, with matching risk, tasks and rewards.
  - *Lead interpretation, lead default:* the board **replaces the per-faction daily and weekly contracts**. Each faction's own quest lists stay, including the Ashfall Union's shared rotation of 3 daily and 2 weekly quests (D347).
  - *Lead default, refresh:* every 6 hours at **00:00, 06:00, 12:00 and 18:00 UTC**. The period is `floor(server Unix time / 21600)`. The listings are seeded by the period, like today's daily and weekly rotation (`Quests.rotationPick`), so every server shows the same board for a period.
  - *Lead default, view:* one **shared schedule** with a **per-player view**. Listings for regions the player cannot reach are left out, and the view fills up to 10 from that period's ordered pool. Accepted state, progress and claims are per player.
  - *Lead default, rarity slots* on a full board of 10: **4 common, 3 uncommon, 2 rare, and 1 high slot** that is epic in 80% of periods and legendary in 20%. If no legendary listing rolled in the last 7 periods, the high slot is legendary, so one appears at least every 2 days.
  - *Lead default, risk and tasks:* common is one short objective in a reachable region; uncommon raises the count to about 1.5x; rare uses a harder objective or a higher reachable tier at about 2x; epic uses defend, escort or about 2.5x counts in the highest reachable tier; legendary uses the hardest available objective at about 3x, or the opt-in survive-while-hunted contract (D339). Each row shows its risk before acceptance. Region tier sets enemy levels (D323); contract rarity never changes enemy stats.
  - *Lead default, reward bands [sim],* before caps:

    | Rarity | Credits | Materials | FP | Item |
    | --- | --- | --- | --- | --- |
    | Common | 20 to 35 C | 2 to 4 | 8 to 12 | none |
    | Uncommon | 35 to 55 C | 4 to 6 | 12 to 18 | none |
    | Rare | 55 to 90 C | 6 to 9 | 18 to 28 | chance of 1 Common to Uncommon item |
    | Epic | 90 to 140 C | 8 to 12 | 28 to 40 | chance of 1 Uncommon to Rare item |
    | Legendary | 140 to 200 C | 10 to 15 | 40 to 60 | 1 item up to Rare; gear at most once a week |

  - **Legendary rewards need an economy simulation check before they go live.**
  - *Lead default, claim limits* stay: 3 held contracts, 3 payouts a UTC day, 12 a UTC week, 600 C and 120 FP a UTC day, 1 gear reward a week, 2 freelance payouts a day. Contract FP counts toward the weekly 600 FP cap per faction, which keeps faction progression slow.
  - *Lead default, refreshes and accepted contracts:* an accepted listing stays with that player across refreshes until it is completed, abandoned or expires. Completed contracts stay claimable for 7 days (D345). A listing can be accepted once per player per period. Contracts already accepted under the old per-faction offers stay until claimed or expired.
  - *Lead default, phone:* the 10 listings are **one scrolling list**. Each row shows rarity, the map or Realm it needs (PR #101, OT-400), risk and the reward range. No extra tabs or pop-ups.
  - *Existing code:* today each open faction offers 1 daily and 1 weekly contract from `Config.Quests.Offers`, rotated by UTC day and week in `shared/Quests/init.luau`, held in `QuestService`, shown by `client/ContractBoard.luau` and started by `places/hub/src/server/HubContractBoard.luau`. The board builds on these files and keeps the cap checks in the same save that pays.
- The D110 and D118 reward template (about 150 to 250C, 5 to 15 of one material, 1 Common to Rare item) stays the format for main, side and hidden quest rewards. Contract rewards are shown as a range line before acceptance.
- Rewards are rolled once by the server at claim and saved, so retries cannot reroll. A reward that does not fit in storage stays claimable; nothing is lost.
- Completed quests and contracts can be claimed for **7 days** (D345). Main steps never expire.
- Faction FP from contracts counts toward the weekly cap of 600 FP per faction (spec 07 §3). The merged Ashfall Union keeps its one shared rotation (D347).
- Only contracts for regions the player can reach are offered. Contracts may name a region as well as a map or genre.
- At most one active time-specific quest (D166). The squad leader's time-specific quest takes precedence, otherwise the first member holding one.

## 7. Mob kills in tagged quests

- **Mob kills count toward tagged quests after the quest rework** [fixed, D284]. Until then D143 holds: no quest credit for mob kills.
- The quest rework is this spec's build. Once the tagged quest builds ship, an eliminate objective that names a tag (for example a mob family or the `undead` tag, D283) counts matching mob kills. Each mob counts once per life, credited to the player who dealt the most damage, as `Eliminate.mobKill` already records.
- Mob kills never count toward main questline steps that gate a region unless the step names the tag, and mob loot caps stay (D143).

## 8. Hidden quests

- Hidden quests stay optional discoveries: a tell in about 1 raid in 40, a bound starter found by searching the marked container, started on extraction, at most one in progress, each paid once (`quests.md` 7.5).
- Hidden quests never unlock a region and never need an event or time stage. A hidden quest whose later steps need a locked region is offered only after that region is unlocked.
- Lore from hidden quests feeds the codex (spec 9, D213).
- The held listing for hidden quests part 1 (pure tell roll, starter and one-at-a-time rules) fits these rules and can be reopened after this spec.

## 9. Quest bosses

- **Quest bosses come later, as optional side-line finales** [fixed, D259]. Nothing for quest bosses is built in this spec's first builds.
- When they come, they keep D74, D100, D109 and D114: the quest boss spawns anywhere in its region while the contract is active, replaces only that region's region boss, and pays the normal contract reward plus 1 Rift Shard, with D105 loot. The first quest boss variants are the Trapper and the Hollow Knight (D68).

## 10. Guide quests and delayed hints

- **Later systems are taught by delaying hints, not access** [fixed, D270].
- **Advanced hints and refreshers are delivered as short optional guide quests framed as "filler" quests** [fixed, D271].
- Guide quests appear on the board under a **Filler** label, are never required, never expire and never block a main quest. Each is one or two short steps that use a system the player has reached (for example salvage, the materials tab, the Safe Pocket or a Rift Challenge).
- ~~*Lead decision under owner authority (D358):* guide quests **pay no Credits, materials, items, XP or FP**. Completing one marks the lesson as seen.~~ *(Superseded by D390.)*
- **Owner decision (D390, 2026-12-30):** guide quests give **small, encouraging rewards relevant to the guided task**; for example, a gathering guide pays a few of that material. *Lead default:* paid **once per guide quest**: a gathering or salvage guide pays 3 of that material; a station or crafting guide pays 2 of a material that station uses; a raid-system guide pays 15 C. No XP and no FP. Credit rewards count toward the daily income caps. Completing one also marks the lesson as seen.
- A read-only Guide in the hub keeps every lesson for rereading (research 16).

## 11. Tutorial

- The guided tutorial raid lasts about 5 minutes, is skippable from the start, cannot be failed, keeps found loot and the Camp Kit on the first completion, and is replayable from the hub [fixed, D94, D117]. The class pick follows it and stays mandatory (D65).
- **Players who skip the tutorial get the starter kit only** [fixed, D269]: Old Vesper's starter kit (crowbar, 2 bandages, 1 battery), granted once per profile (D23), and no tutorial loot.
- **Tutorial replays give loot once a day** [fixed, D268].
- *Lead decision under owner authority (D357):* the daily replay reward is a **small fixed bundle of common materials** from the tutorial's genre corners, once per UTC day, only when the replay is completed. It gives no Credits, XP or FP, and never rare or legendary items. The amount is set with the economy simulation [sim]; proposed start: 3 common material units.
- Existing players who skip the optional tutorial count as having done it (D146).
- The tutorial has no rare events, Rift Challenges or time-window caches (spec 06 §14). The 0.1% Legendary roll excludes the tutorial (D293).
- The tutorial lives in Rift Crossroads once the owner creates its place (§3).

## 12. Blood Moon and Rift Surge in raids

- Spec 06 §14 deferred wiring the rare events into raids to this spec. They follow D246 (one Rift Challenge may appear alongside a rare event), the shared mob limit (D235) and the removal of forced boss lures (D244).
- **Roll:** once at raid start, after the time of day is settled, with `RaidEvents.roll`. Blood Moon first (7.5% when eligible), then Rift Surge (1.5%). At most one event per raid. Maps with `events = false` and the tutorial never roll.
- **Blood Moon:** a red-orange moon overlay, the banner "Blood Moon rising" (Harvest Moon in the Rust Lands, Jelly Moon in Wacky World, Crimson Eclipse in Sundered Realm), mob spawn interval × 0.67 within the mob limit, mob loot chance × 0.67, and loot weight shifted toward the genre layer with value held. On horror maps with the day cycle, the effects apply only during dusk and night.
- **Blood Moon boss-lure rule:** Blood Moon's rule that boss lures happen about 20% more often (`lureFactor = 0.8`) has nothing to act on now that forced boss lures are removed (D244).
  - *Lead decision under owner authority (D352):* **drop the lure rule.** Blood Moon keeps its mob, loot and sky changes, and bosses are not drawn to players more often. The opt-in "survive while hunted" contract (D339) keeps its own limits and is unchanged by Blood Moon. `lureFactor` stays in the pure module unused, or is removed in the wiring build if nothing reads it.
- **Rift Surge:** 4 pulses every 90 s starting between raid minute 3 and 5, each bringing 3 to 5 loot-less visitors from another Realm by the tone table, only up to the room left under the shared mob limit, plus one surge cache with value-matched off-genre loot.
- **Encounter order:** one combat encounter at a time. A Rift Challenge may appear alongside a rare event (D246), but a pulse or challenge waits while a boss fight or quest encounter is running.
- Events give no direct FP, and event chances cannot be bought or rerolled. Events never gate a quest, region or boss.
- Events show no blood or gore and stay 13+. Sound cues stay unset until a real sound is uploaded; no asset ids are invented.

## 13. Regional and Realm materials

- **Regions and Realms each favour certain materials**, to encourage exploring several regions. **Each Realm also has rarer genre-specific materials, and even rarer materials tied to a particular region, mob or boss** [fixed, D184].
- The distribution is the one in spec 02 §10 (approved): favourites at 25% / 15% / 12%, a 4% floor for every other common material, Realm essences at 25% on a boss's final defeat, region materials at 2% on a non-empty container roll, mob materials at 1% of eligible drops, and boss materials as trophies or optional cosmetic finishes.
- Quest and contract material rewards draw from the region's favourite materials, so quests point players toward each region's strengths. Rare Realm, region, mob and boss materials stay mostly in exploration and drops.
- Region cards show the three favourite materials, the level band, the region tier warning and the unlock requirement.
- Higher region tiers add higher-tier materials (spec 05 §11, D332).

## 14. Queues and variants

- **Normal and variant versions of a map have separate queues** [fixed, D273]. Variants (corrupted, split, fusion, chaos) come later, inside existing places.
- **A partly filled queue launches manually only** (Launch Now); there is no automatic launch [fixed, D263]. This replaces D178's 15 to 20 s automatic "Launch Now" fallback for partly filled queues.
- *Lead interpretation in D294:* queue screens show how many players are waiting in each queue and keep Launch Now easy to find. After a wait, a variant queue can merge into the normal queue; players see that the merge happened, and merging never launches a partly filled queue on its own.
- *Lead decision under owner authority (D355):* the wait before a variant queue offers to merge into the normal queue is **90 seconds**. The merge happens only when the waiting players choose it, and the merged queue still launches only on Launch Now.
- Until variants exist, only the normal queue is shown.

## 15. Community counter

- **Community goals use a global counter with cosmetic rewards** [fixed, D272]. This needs cross-server storage. Community goals never gate a region (D167).
- The counter counts successful extractions across all servers (D125), batched from map servers into one global store, and a hub banner shows progress.
- *Lead decision under owner authority (D356):* the first global community goal's **target is set after a measured baseline** of server-wide extractions, and the owner approves the target and the storage before it goes live (D125, D272). The reward is **one cosmetic** (a title or hub banner trim) for every player who contributed at least one extraction during the goal, and it can return in a later cycle. The old D140 targets (25,000 and up) are not reused, because they were sized for region unlocks.
- No community reward gives Credits, materials, XP or FP.

## 16. Update cadence and retention

- **Planned updates ship every two weeks** [fixed, D274]. *Lead interpretation in D274:* four weeks is the fallback if quality slips. Fixes can ship sooner.
- Each update has a switch that returns players to normal content, and saved-data changes are checked for rollback safety (research 17).
- **No retention goals until measured** [fixed, D275]. Research 17's proposed D1, D7 and D30 targets stay unused until a baseline exists.
- Healthy engagement: no login streaks, no lost earned rewards, recurring cosmetics that return later, and quiet notifications (research 17). *(Changed by D392 for login rewards.)*
- **Owner request (D392, 2026-12-30): daily consecutive-login rewards**, like some mobile games, to encourage players to come back. *Lead defaults:* **free only, never Robux**, and **no FP boosters**. A **7-day cycle** with a bigger day-7 reward [sim]: day 1: 3 common materials; day 2: 25 C; day 3: 4 common materials; day 4: 40 C; day 5: 5 common materials; day 6: 50 C; day 7: 75 C and one cosmetic title. **Claimed by hand in the hub**, server-authoritative, on the UTC day boundary (00:00 UTC), the same reset as the dailies; at most one claim per UTC day. A **missed day restarts the cycle at day 1 and takes nothing away**; after day 7 the cycle starts again. Credit rewards count toward the daily income caps. Copy is calm, with no pressure or loss warnings, and suits 13+ players.

## 17. Saves, phone and Xbox

### 17.1 Saves

- New optional profile fields: the chosen route of each new main questline, the one-time region lock notice seen, guide quest lessons seen, the last UTC day a tutorial replay reward was given, and community goal contribution and cosmetic grants.
- `Config.Quests.MaxLines` (20) is raised before new lines push the saved line count near it. Any migration is versioned and never removes a claimed quest or an unlock a player earned under the rules in force when they earned it. Turning on the D214 locks is the one planned loss of access, and it is announced by the one-time notice.

### 17.2 Phone and Xbox

- The board uses tabs (Main, Today, This week, Filler, Hidden) with the current main step pinned at the top. Phone shows one column with large text; Xbox uses LB / RB to step tabs and the D-pad to move focus.
- Route choice, region lock notice, tier warning and queue merge offer are text with icons, never color alone, and need one clear confirm.
- Event banners sit inside the safe area and need no input. Reduced motion is respected (D262).

## 18. Open questions, with the answers applied

Under D327 the lead applied the recommended option (A) to each question. The owner can overturn any answer in the morning.

### Q1. What should happen to Blood Moon's boss-lure rule now that forced boss lures are removed?

- A. Drop the lure rule; Blood Moon keeps its mob, loot and sky changes, and bosses are not drawn to players more often (recommended, applied, D352).
- B. Replace it with bosses noticing players from farther away during Blood Moon.
- C. Make Blood Moon shorten the warning before the opt-in hunted contract's boss arrives.

### Q2. How should the new multi-route main questline be shaped?

- A. A shared opening step, a choice of three routes (fight, stealth, scavenge) with different rewards, then a shared finale; any route opens the same next region on claim (recommended, applied, D353).
- B. Three separate lines with no shared steps, one per route.
- C. One line where each step offers two ways to finish it.

### Q3. How many contracts, and how much smaller should their rewards be?

- ~~A. Each open faction offers 3 daily and 2 weekly contracts, each paying about half of today's reward, with the existing payout and Credit caps unchanged (recommended, applied, D354).~~ *(Superseded.)*
- **Owner answer (D385, 2026-12-30):** contracts are hosted at the hub on a contract board with 10 listings that refresh about every 6 hours, ranging from common to legendary with matching risk, tasks and rewards. See §6.
- B. Each open faction offers 2 daily and 2 weekly contracts, each paying about two thirds of today's reward.
- C. Keep today's offer counts and lower rewards only for newly added contract types.

### Q4. How long should a variant queue wait before it offers to merge into the normal queue?

- A. 90 seconds, and only if the waiting players choose to merge; launch stays manual (recommended, applied, D355).
- B. 45 seconds.
- C. Never merge; keep the queues fully separate.

### Q5. What should the first global community goal count, and what should it give?

- A. Server-wide extractions, with the target set after a measured baseline and approved by the owner, rewarding one cosmetic to each player who contributed (recommended, applied, D356).
- B. Reuse the old targets of 25,000, 75,000 and 150,000 extractions.
- C. Count boss defeats instead of extractions.

### Q6. What loot should a tutorial replay give once a day?

- A. A small fixed bundle of common materials, once per UTC day, only when the replay is completed, with no Credits, XP or FP (recommended, applied, D357).
- B. The same loot as the first completion.
- C. One random common item.

### Q7. Should guide quests pay a reward?

- ~~A. No reward; completing one marks the lesson as seen (recommended, applied, D358).~~ *(Superseded by the owner, D390: small rewards relevant to the guided task.)*
- B. A small Credits reward inside the income caps.
- C. A small common material reward.

## 19. Concerns

- **Existing players lose access to Forest Cabin and Rust Junction** when the locks turn on (D214, confirmed by the owner in D383). The one-time notice and a live main questline before the gates turn on soften this, but some returning players may be surprised.
- **The hub contract board shows 10 listings** (D385). A scrolling list keeps phone clutter low, but legendary rewards must pass the economy simulation before they go live, and playtests should check that common listings still feel worth taking.
- **Login rewards (D392)** encourage return visits, but a restart after a missed day can still feel like a lost streak. Keep the copy calm and the rewards small.
- **Separate variant queues split a small player pool**, more so with manual-only launch. The 90-second merge offer helps, but early variants may sit empty.
- **The global community counter needs cross-server storage** and an owner-approved target, so it cannot go live on this spec alone.
- **Sundered Realm and Rift Crossroads wait for the owner to create their places.** Tutorial builds can be written and tested offline, but not played, until the place exists.
- **Blood Moon without its lure rule is milder than designed.** Playtests should check that it still feels different.

## 20. Cross-check

| Decision | Where handled |
| --- | --- |
| D185 Sundered Realm and Rift Crossroads places | §3 |
| D167 personal unlocks; D214 and D383 locks for everyone | §4 |
| D215, D291 squad access; D301 carried squadmates | §4.1 |
| D323, D324, D325, D332 region tiers | §4.2 |
| D216 multi-route main questline | §5 |
| D217 main quests unlock on claim | §4, §5 |
| D218 more contracts, smaller rewards; D110, D118 template | §6 |
| D284 mob kills in tagged quests; D143 | §7 |
| D259 quest bosses later; D74, D100, D109 | §9 |
| D270 delayed hints; D271 guide quests | §10 |
| D268 replay loot; D269 skippers; D94, D117 tutorial | §11 |
| D246 one challenge beside a rare event; D244 forced lures removed; D339 hunted contracts | §12 |
| D184 regional and Realm materials | §13 |
| D273 separate queues; D263 manual launch; D294 merge | §14 |
| D272, D125, D167 community goals | §15 |
| D274 cadence; D275 retention | §16 |
| D327 overnight authority | Status, §18 |

No conflict with D1 to D351 was found. Research 13's consolidated rewards give way to D218. Research 12's proposal to keep existing players' access to second regions gives way to D214 and D383. Research 17's four-week cadence and local celebrations give way to D274 and D272.

## 21. Build listings

Each is Size S or M. Posted after this spec under D327, staged by dependency.

| # | Listing | Size | Scope | Depends on | Auto-merge |
| --- | --- | --- | --- | --- | --- |
| W1 | Region access rules: every member before parties, leader after, carried progress | M | §4, §4.1. | Spec 8 approved (D393) | no (access, saves) |
| W2 | Multi-route main questline data and route choice rules | M | §5. | W1 | no (quests) |
| W3 | Main quest claim unlocks the next region, locks for everyone, one-time notice | M | §4, §5. | W2 | no (access, saves) |
| W4 | ~~More contracts with smaller rewards~~ Superseded by D385; see the hub contract board listings | M | §6. | Spec 8 approved (D393) | no (economy) |
| W5 | Mob kills count toward tagged quests | S | §7. | W4, tag registry core | no (quests) |
| W6 | Guide quests as optional filler lessons | S | §10. | W4 | no (quests) |
| W7 | Tutorial skip and daily replay reward rules | S | §11. | Spec 8 approved (D393) | no (economy, saves) |
| W8 | Blood Moon and Rift Surge, part 1: raid-start roll and Blood Moon without the lure rule | M | §12. | Spec 06 rare event rules | no (raids) |
| W9 | Blood Moon and Rift Surge, part 2: Rift Surge pulses and event banners | M | §12. | W8 | no (raids) |
| W10 | Queue rules: separate variant queues, manual launch, merge offer after 90 s | M | §14. | Spec 8 approved (D393) | no (matchmaking) |
| W11 | Community counter: pure global goal and cosmetic reward rules | S | §15. | Spec 8 approved (D393) | no (saves) |
| W12 | Region cards: tier warning, favourite materials and unlock requirement | S | §4.2, §13. | W1 | yes (UI only) |
| W13 | Hidden quests, part 1 (held listing, reopened) | S | §8. | Spec 8 approved (D393) | yes (pure module) |

Checks skipped: economy simulation; phone and Xbox playtests; play in Sundered Realm and Rift Crossroads (places not created yet).
