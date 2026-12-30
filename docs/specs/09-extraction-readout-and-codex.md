# Rifters spec 09: Extraction readout and codex

**Status:** Approved by the owner on 2026-12-30 (D393, Game Bible rev 63)
**Provisional approval:** 2026-12-29 evening AKST, under the owner's overnight authority (D327). The lead's recommended answer is applied to each open question in [§12](#12-open-questions-with-the-answers-applied). The owner can overturn any of them in the morning. Build listings follow the split in §15.
**Date:** 2026-12-29 · **Checked against:** Game Bible rev 61, decisions D1 to D373 · **Updated:** 2026-12-30, approved by the owner with D391 (Game Bible rev 63, D393)
**Scope:** Server-written post-extraction readout (XP by source, extracted loot with quality and rarity, quest progress, FP and skill gains, new codex unlocks), the fifth Character Menu Codex tab (bestiary, glossary, lore journal and learned knowledge), bestiary survival on failed raids and lore extraction requirement, undead tag coverage for horror spirits (Phantom Bride and Glimmer), codex completion rewards (titles and small Credits inside income caps), item quality beside rarity with small rarity shape markers, and the text-and-icon skill preview fallback.

*Sources: D15, D25, D26, D44, D49, D67, D112, D121, D143, D167, D177, D208, D212, D213, D248, D279, D280, D283, D285, D286, D287, D288, D297, D302, D327; [spec 01](01-tag-registry.md) (approved); [spec 04](04-progression.md) (approved); [spec 05](05-loot-gear-and-economy.md) (provisional); [spec 08](08-quests-regions-and-live-ops.md) (provisional); [research 22](../research/22-universal-tag-registry.md); [research 23](../research/23-codex-bestiary-glossary-lore.md); [research 24](../research/24-owner-decisions-consistency-check.md); [`games/extract/docs/glossary.md`](../../games/extract/docs/glossary.md).*

## Reading guide

- **What changes for players:** after a successful extraction, returning to the hub opens a clear readout showing XP by source, extracted loot (with quality and rarity markers), quest progress, FP and skill gains, and newly unlocked codex entries; the Character Menu gains a fifth **Codex** tab holding the Bestiary, Glossary, Lore journal and Learned knowledge; bestiary encounters and defeats survive failed raids while lore pages require extraction; the glossary shows all public terms from the start; codex milestones award cosmetic titles and small Credits inside the income caps; item panels display item quality beside compact rarity shape markers; and the Skills tab shows a text-and-icon skill preview until animations exist.
- **Numbers:** every amount below is a proposal unless marked **[fixed]**. Amounts marked **[sim]** must be checked by the economy simulation before release (D297).
- **Lead decision under owner authority** marks an answer the lead applied under D327. It stands until the owner changes it.
- Player-facing text says **Realm**, **Credits** and **FP** (Faction Points). Internal fields and keys stay unchanged.
- Code paths are relative to `games/extract/`. `shared/` means `shared/src/shared/`.
- No asset IDs are introduced.

## 1. Goals and scope

**In scope:** the items in the scope line above.

**Out of scope:** the universal tag registry itself (spec 01, approved), XP source formulas and skill curve numbers (spec 04, approved), gear conversion and quality stat caps (spec 05, provisional), hidden-quest spawning and questline data (spec 08, provisional), full cross-platform UI redesign and animation production (spec 10, waiting on the UI research pass), and paid items of any kind (spec 11, provisional).

## 2. Readout, codex and item display today

- **Post-extraction readout:** `server/RaidManager.luau` fires `RaidResult` with `{ result, value }`, and `client/CombatPopups.luau` / `client/RaidHud.luau` show only a brief `+N XP` popup on extraction. There is no structured breakdown of XP by source, extracted loot, quest progress, FP or skill gains, and no saved server snapshot for the hub.
- **Codex:** no unified codex exists. Creatures are listed across `docs/mobs.md`, `docs/bosses.md` and Bible 5 (6 mobs and 8 elites/bosses across the registered maps, plus 4 unregistered Wacky World creatures; Training Dummy is non-counting). `docs/glossary.md` is a developer glossary, not player-facing copy. Lore is scattered across contracts and questline text.
- **Character Menu:** `shared/CharacterMenuModel.luau` has four tabs (Character, Loadout, Inventory, Skills) with 6 rows per page.
- **Item panels and skill preview:** item panels rely mostly on colour for rarity and do not consistently show 7-step quality beside a non-colour rarity marker. Skill entries have no preview fallback.

## 3. Post-extraction readout (D208)

- **Server-written source of truth** [fixed, D208]: when a player successfully extracts from a raid, the map server writes a compact `lastExtract` snapshot into the player's saved profile (in the same save as the extraction payout). Teleport data is **never** trusted for payout, XP, loot, quest or codex values.
- **Contents shown** [fixed, D208]:
  1. **XP by source and amount:** character XP broken down by source (combat, extraction, objectives, quest/contract, bonus) plus total character XP gained.
  2. **Extracted loot:** items and gear brought out, each row displaying item name, stack count (where applicable), **quality** (for gear) and **rarity** (marker + label).
  3. **Quest progress:** active contracts and main/faction/hidden quest steps progressed or completed during the raid.
  4. **FP and skill gains:** faction points gained (respecting the weekly cap) and skill XP / level-ups by skill.
  5. **New codex unlocks:** a single compact count/list of new bestiary stages or lore pages unlocked during the raid, avoiding mid-raid popup spam.
- **Display and lifetime** (*Lead decision under owner authority, D360*): the readout opens once automatically when the player returns to the hub and has an unviewed `lastExtract` record. Dismissing it marks it viewed (saved on the next normal profile save), and a manual **Last Raid** button in the hub lets the player reopen that session's snapshot until the next extraction replaces it. Failed raids do not overwrite `lastExtract` with an extraction payout, though bestiary progress saved during the raid still appears in the Codex.
- *Addendum (2026-12-30, D398, rev 69):* the hub Last Raid button keeps showing the last successful raid, and the Character Menu shows the latest raid, including failures (spec 04 §12). Both read one shared server-written record, and Codex unlocks show in the readout through it.
- **Size and safety:** cap `lastExtract` to a bounded payload (at most 24 loot rows, 10 quest rows, 8 XP/skill rows, 12 codex unlock keys) so profile size stays well inside Bible 11 limits.

## 4. Codex structure and Character Menu tab (D213, D285)

- **Fifth Character Menu tab** [fixed, D285]: add **Codex** as the fifth tab in `CharacterMenuModel.luau` (order: Character, Loadout, Inventory, Skills, **Codex**).
- **Four sections inside Codex** [fixed, D213; *Lead decision under owner authority, D363*]:
  1. **Bestiary** (namespace `mob` and `boss`): creatures of released Realms, keyed by existing permanent mob/boss IDs (for example `mob:gremlin`, `boss:thornmother`). Quest-boss variants share their base creature entry (for example `trapper`).
  2. **Glossary** (namespace `glossary`): permanent keys (for example `glossary:fp`) with plain player-facing definitions, linked public tags and related entries. Developer notes and internal IDs never appear.
  3. **Lore journal** (namespace `lore`): permanent page keys grouped as **Hub** and then by **Realm**, following the short shared lore frame where the rift origin stays unknown (D279). Any future Quest Board Journal view reads this same Lore data rather than a second collection.
  4. **Learned knowledge** (*D363*): derived live from the player's already-saved unlocked recipes, discovered affixes and completed questline notes, adding **zero extra save bytes**.
- **Tag registry integration (spec 01, D212, D283):**
  - Bestiary and Glossary entries read public tags directly from the universal tag registry (`realm.*`, `creature.*`, `tier.*`, `material.*`, `use.*`) without storing a second copy.
  - Internal tags (`internal.*`) never appear in the Codex. The Training Dummy is excluded via `internal.noncounting`.
  - **Undead tag** [fixed, D283]: `creature.undead` covers creatures designed as undead **plus horror spirits**, explicitly including **Phantom Bride** and **Glimmer**.
- **Save footprint:** store only unlock bit/stage flags, capped defeat counts, lore unlock keys and read flags in `profile.codex` (explicitly whitelisted in the profile sanitizer). Starting codex save data stays under **700 bytes** as JSON.

## 5. Bestiary unlocks and survival on failure (D286)

- **Survives failed raids** [fixed, D286]: bestiary encounters and defeat counts are saved on normal raid checkpoints and end-of-raid saves, whether the player extracts or fails.
- **Three unlock stages** (*Lead decision under owner authority, D361*):

| Stage | Mob | Elite or boss | Shown to player |
| --- | --- | --- | --- |
| 1. Encounter | First encounter | First encounter | Name, Realm, up to 2 public tags and a short description |
| 2. Behavior | 3 defeats | 1 final defeat | How the creature behaves and how to avoid its attacks |
| 3. Notes | 10 defeats | 3 final defeats | Short background note and links to unlocked related lore |

- **Encounter rule:** recorded server-side when the player has line of sight within **30 studs**, the creature attacks or affects the player, or the player damages it. Hearing a sound alone does not unlock an entry.
- **Final defeats only:** boss knockdowns and revivals do not count (D67). A defeat also records Stage 1 if not already recorded.
- **Squad credit** (*Lead decision under owner authority, D364*): any squadmate who sighted, damaged, or was within **40 studs** of a defeated creature receives encounter and defeat credit, separate from loot ownership.
- **Locked rows:** released creatures in regions the player can access show as a plain **Not yet encountered** row without revealing the name. Unreleased regions (such as unregistered Wacky World) are hidden completely.

## 6. Glossary display (D287)

- **All public terms from the start** [fixed, D287]: every public glossary term (starting set of ~30 terms covering Realm, Credits, FP, Rift, Extraction, Safe Pocket, Camp Kit, Quality, Rarity, Prestige, Personal Realm, Convergence, Essence, Materials, Affixes and public tags) is readable immediately with no unlock grind.
- **Core terms pinned** [fixed, D287]: the 6–8 core survival and currency terms stay pinned at the top of the glossary list; remaining terms sort alphabetically and filter by public tag.
- **Player-facing copy only:** uses **Realm**, **Credits**, **FP**; 13+ and alcohol-free; never exposes internal IDs or developer jargon.

## 7. Lore journal (D286)

- **Extraction required** [fixed, D286]: lore pages earned during a raid (region visits, boss final defeats, hidden-quest discoveries) are held as pending for that raid and committed to `profile.codex.lore` **only on successful extraction**.
- **Sources:**
  - **Hub:** one introductory page unlocked from the start.
  - **Realms and regions:** unlocked on first successful extraction after entering that region.
  - **Elites and bosses:** one page per elite or boss after its final defeat and successful extraction.
  - **Hidden quests:** unlocked when a hidden quest completes and extracts; hidden pages are **never** listed or counted before unlock.
- **Rust Junction note:** Rust Junction has no region boss in current data, so its boss lore page is excluded from completion math until a boss exists.

## 8. Codex completion rewards (D288)

- **Titles plus small Credits, never FP** [fixed, D288]: codex completion never grants FP, gear or combat stats.
- **Milestone schedule** (*Lead decision under owner authority, D362*):
  - Per-Realm Bestiary milestones at **25%**, **50%** and **100%** (counting Stage 2+ or Stage 3 for 100% of released creatures in that Realm).
  - Per-Realm Lore milestones at **50%** and **100%** (excluding hidden-quest pages and unreleased bosses from the denominator).
  - Each milestone awards a one-time cosmetic **title** (integrated with `shared/Titles.luau` and `TitleNotice.luau`) plus **50 to 150 Credits [sim]** (50 C at 25%, 100 C at 50%, 150 C at 100%).
  - ~~Credit payouts count inside the player's existing daily Credit income caps and must be checked in the economy simulation (D297).~~ *(Superseded by D391.)*
  - **Owner decision (D391, 2026-12-30):** codex milestone rewards are **not affected by daily or economy caps**. They are paid in full, stay one-time and never give FP.

## 9. Item quality beside rarity and rarity markers (D248, D280)

- **Quality beside rarity** [fixed, D248]: every gear item panel, item detail card, and post-extraction readout loot row shows the 7-step **quality** label (`Terrible`, `Bad`, `Poor`, `Average`, `Decent`, `Good`, `Great`; missing quality displays as `Average`, D44) directly beside rarity.
- **Small rarity markers** [fixed, D280; *Lead decision under owner authority, D365*]: item panels display a compact geometric shape marker plus 1–2 character rarity tag alongside colour so rarity is readable without relying on colour alone:
  - Common: dot (`C`)
  - Uncommon: diamond (`U`)
  - Rare: triangle (`R`)
  - Epic: star (`E`)
  - Legendary: hex/crown (`L`)
- Rendered with Roblox UI primitives/text (no external image asset IDs required), readable at 1024×473 phone landscape and 10-foot Xbox TV distance (console text >= 18).

## 10. Skill preview fallback

- Until custom skill animations exist, the Character Menu **Skills** tab (and any codex link to a skill) displays a **text-and-icon preview fallback**:
  - Uses existing UI icons or simple primitive badges (no invented asset IDs).
  - Shows skill name, short 1–2 line plain-text description of what it does, class resource cost, cooldown, range/area, and next unlock milestone.
  - Fits the 6-row Character Menu detail layout on phone and Xbox without requiring a viewport 3D rig or animation asset.

## 11. Phone, Xbox and unread rules (D25, D26)

- **Layout:** 1024×473 landscape, 44 px minimum touch targets, **6 entry rows per page** matching `CharacterMenuModel.luau`, 5% TV-safe margin and >= 18 text floor on consoles.
- **Navigation:** LB/RB switches Character Menu tabs (including Codex); D-pad/stick navigates sections, filters, rows and page controls; A opens detail view; B returns from detail to the same row, then closes the menu.
- **Unread markers:** show the word **New** on unread rows and a numeric count on the section and Codex tab (never colour alone). Opening a row's detail view marks it read; a **Mark all read** button clears all unread flags. Read-state changes piggyback on the next normal profile save (no extra DataStore write).

## 12. Open questions with the answers applied

Under the owner's overnight authority (D327), the lead applied the recommended answer (option A) to each question below. The owner reviews these in the morning and may overturn any of them.

### Q1. Where should the post-extraction readout appear, and how long does the server keep its snapshot?

- A. Show once on return to the hub from the player's server-written `lastExtract` profile record, cleared when dismissed or replaced by the next extraction, with a manual "Last Raid" button in the hub to reopen it during that session (recommended, applied, D360).
- B. Show only on the map server during the 5-second extract fade before teleporting to the hub.
- C. Keep a rolling history of the last 10 extractions in the profile.

### Q2. What thresholds unlock the three bestiary stages?

- A. Stage 1 (Encounter): first sight within 30 studs, attack, or damage; Stage 2 (Behavior): 3 mob defeats or 1 boss final defeat; Stage 3 (Notes): 10 mob defeats or 3 boss final defeats (recommended, applied, D361).
- B. Stage 1 on first defeat only; Stage 2 at 5 defeats; Stage 3 at 15 defeats.
- C. Unlock all three stages on the first defeat.

### Q3. How is codex completion rewarded with titles and small Credits inside the income caps?

- A. One-time milestone rewards per Realm bestiary (25%, 50%, 100%) and lore set (50%, 100%) granting a cosmetic title plus 50–150 Credits [sim], counted toward the daily Credit cap and never granting FP (recommended, applied, D362). *(Cap counting superseded by the owner, D391: codex milestone rewards are exempt from caps.)*
- B. Titles only at 100% completion, and 10 Credits per individual entry unlocked.
- C. One-time reward only when the entire game's codex reaches 100%.

### Q4. How does the "Learned knowledge" section work inside the Codex tab?

- A. A fourth Codex section (beside Bestiary, Glossary and Lore) derived live from the player's already-saved unlocked recipes, discovered affixes and completed questline notes, adding zero extra save bytes (recommended, applied, D363).
- B. A separate saved list of learned tips copied whenever the player unlocks a recipe or affix.
- C. Merge learned recipes and affixes into the Glossary instead of a fourth section.

### Q5. How should squadmates share bestiary credit in a raid?

- A. Any squadmate who sighted, damaged, or was within 40 studs of a defeated creature gets encounter and defeat credit, separate from loot ownership (recommended, applied, D364).
- B. Only the player who dealt the killing blow gets defeat credit.
- C. Every player on the map server gets credit regardless of distance.

### Q6. What shape markers should item panels use for rarity beside quality text?

- A. Compact geometric badge + short text tag beside the quality label (Common dot, Uncommon diamond, Rare triangle, Epic star, Legendary hex/crown; 1–2 chars + shape, no external image asset needed) (recommended, applied, D365).
- B. Coloured border thickness only (1 px to 5 px).
- C. Full rarity word spelled out on every grid cell without a shape marker.

## 13. Concerns

- **Tag registry dependency:** the codex catalog reads public tags directly from spec 01's tag registry, so the codex catalog build stays staged until the tag registry core merges.
- **Writing load:** starting with ~59 entries (14 creatures × 3 stages, 30 glossary terms, 15 lore pages) is roughly 2,200 words of player-facing copy that must stay 13+, alcohol-free, and consistent with the shared lore frame.
- **Rust Junction boss gap:** Rust Junction currently has no region boss, so its 100% lore milestone must exclude a boss page until one is added, and must not break saved completion when a boss arrives later.
- ~~**Small Credit milestones vs. daily cap:** if a player hits a codex milestone on the same day they already capped contract Credits, the daily Credit cap could clip the milestone payout unless the UI clearly warns or queues it; the economy simulation should check the 50–150 C amounts.~~ *(Resolved by D391: codex milestone rewards are exempt from caps.)*
- **UI polish timing:** full visual polish of the Codex tab and readout screens will be harmonized in spec 10 once the cross-platform UI research finishes.

## 14. Cross-check

| Decision | Where handled |
| --- | --- |
| D208 server-written post-extraction readout | §3 |
| D212 tag registry (spec 01); D283 undead includes horror spirits | §4 |
| D213 codex (bestiary, glossary, lore journal); D285 fifth Character Menu tab | §4 |
| D286 bestiary survives failed raids; lore needs extraction | §5, §7 |
| D287 glossary shows all public terms, core pinned | §6 |
| D288 codex rewards: titles + small Credits inside income caps, never FP | §8 |
| D248 quality beside rarity; D44, D49, D302 quality scale | §9 |
| D280 small rarity markers in item panels | §9 |
| D25, D26 phone and Xbox navigation and text floor | §11 |
| D279 shared lore frame, rift origin unknown | §4, §7 |
| D327 overnight authority | Status, §12 |

No conflict with D1 to D359 was found. Research 23's cosmetic-titles-only proposal gives way to D288 (titles plus small Credits inside income caps).

## 15. Build listings

Each is Size S or M. Posted after this spec under D327, staged by dependency.

| # | Listing | Size | Scope | Depends on | Auto-merge |
| --- | --- | --- | --- | --- | --- |
| X1 | Pure post-extraction readout formatter and validator (server-written only) | M | §3, §9. | Spec 9 approved (D393) | no (payouts) |
| X2 | Server-written `lastExtract` snapshot on extraction and profile sanitizer field | M | §3. | X1 | no (saves, raids) |
| X3 | Pure codex catalog and save model (bestiary, glossary, lore, learned knowledge) | M | §4, §6. | Tag registry core (spec 01) | no (saves, data) |
| X4 | Bestiary encounter/defeat tracking, squad credit, lore extraction commit, unread state | M | §5, §7, §11. | X3 | no (saves, raids) |
| X5 | Codex completion milestone rewards (titles + small Credits inside daily cap, never FP) | S | §8. | X4 | no (economy) |
| X6 | Fifth Character Menu tab (Codex) view model and phone/Xbox panel | M | §4, §11. | X3 | yes (UI only) |
| X7 | Item panel quality-beside-rarity formatter and compact rarity shape markers | S | §9. | Spec 9 approved (D393) | yes (UI only) |
| X8 | Skill preview text-and-icon fallback model | S | §10. | Spec 9 approved (D393) | yes (UI only) |

Checks skipped: economy simulation; phone and Xbox playtests; live extraction teleport round-trip in Roblox.
