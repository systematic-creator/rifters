# 23 — Codex: bestiary, glossary and lore journal

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D213 Codex.** Rifters gets a **codex** combining a **bestiary, glossary and lore journal**. *Lead interpretation, pending owner change:* bestiary entries unlock on first encounter and deepen with defeats; lore comes from hidden quests and bosses; entries start short and grow with each region. Details in research 23 stay proposals except where D285 to D288 decide them.
> - **D285 Codex tab.** The codex is a **fifth Codex tab** in the Character Menu (D177).
> - **D286 Codex progress on failure.** **Bestiary progress survives failed raids**; only lore needs extraction.
> - **D287 Glossary display.** The glossary shows **all public terms from the start**, with core terms pinned.
> - **D288 Codex rewards.** Codex completion gives **titles plus small Credits**, within the income caps and never FP.

**Target file:** `docs/research/23-codex-bestiary-glossary-lore.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `9519265`, Game Bible rev 50, decisions through D184, relevant research 01–21, and the submitted draft of research 22, the universal tag registry [1–3]. All new counts, thresholds, limits and rewards are proposals.

## Summary

- Add a **Codex** tab to the Character Menu with **Bestiary, Glossary and Lore** sections.
- Start with **59 short entries**, about **2,190 words** at the proposed planning lengths: 14 creatures, 30 glossary terms and 15 lore pages.
- Save only unlocks and capped counts. The complete starting codex is under **700 bytes** as JSON.
- Award optional cosmetic titles only. Codex completion never grants FP.

## 1. What ships today versus what the docs say

| Area | Built code | Documents |
| --- | --- | --- |
| Codex | No unified codex found | The owner's direction is one codex combining a bestiary, glossary and lore journal |
| Creatures | Bible 5 lists 6 mobs and 8 elites or bosses on the two registered maps. Four more creatures are data for unregistered Wacky World. The Training Dummy is not in a spawn pool | `docs/mobs.md`, `docs/bosses.md` and report 04 describe behavior and tiers (D67) |
| Glossary | No player glossary found | `docs/glossary.md` is a developer glossary, now checked against Bible rev 50; report 19 §7 lists naming cleanups |
| Lore | Contracts have `story` text; saved questlines record completed steps in `profile.quests.lines`. No separate lore journal found | Bible 1, 4 and 6, faction data and `docs/quests.md` §5 and §7.5 spread lore across the game. Research 19 §6 proposes one lore frame |
| Unlocks and credit | `Quests/objectives/eliminate.luau` shares elimination progress within a squad. `MobCredit.luau` gives mob loot to the player who dealt the most damage | Codex credit should be separate from loot ownership |
| Menu and saves | `CharacterMenuModel.luau` has Character, Loadout, Inventory and Skills tabs and pages of 6. Profile is v10 | D177 allows later Character Menu tabs; report 11 §5 sets profile size limits |

Code names in this report are under `games/extract/shared/src/shared/`; `docs/glossary.md`, `docs/mobs.md`, `docs/bosses.md` and `docs/quests.md` are under `games/extract/`.

## 2. Reference comparison: verified facts

| Game | Verified fact | Lesson for Rifters (opinion) |
| --- | --- | --- |
| The Witcher 3 | Reading certain books adds a bestiary entry with background and information about strengths and weaknesses [4] | Keep practical advice beside a short description |
| Monster Hunter: World | Research levels increase the detail shown in hunter's notes [5] | Add information in a few clear stages |
| Hades | The codex separates subjects into groups, and entries become more complete as the player encounters or defeats their subjects [6] | Use repeated encounters and defeats, with a consistent voice |

## 3. Structure

Call the feature **Codex** in Rifters (D112, D121). Create one static codex catalog linked to report 22's registry.

| Section | Entry key | Tags and links |
| --- | --- | --- |
| Bestiary | Content type plus existing mob or boss ID, such as mob `gremlin` or boss `thornmother` | Read `realm.*`, `creature.*` and `tier.*` tags from that content. Do not store a second copy of its tags |
| Glossary | A permanent new key in the glossary namespace, such as glossary `fp` | May link to one or more registry tags. For example, **Essence** links to `use.essence`, and **Wood** links to `material.wood` |
| Lore journal | A permanent new page key, such as `forest_cabin_lights`, in the lore namespace | Carries an existing Realm tag, such as `realm.lanterns_rest`, and references its source by content type and ID: a region, boss, faction or quest |

Every codex reference therefore has a namespace: **mob**, **boss**, **glossary** or **lore**. This keeps a creature entry distinct from the lore page about the same creature. The Trapper and its quest boss variant share one bestiary entry, `trapper`. Keep IDs permanent, following D15 and D167; use existing aliases when reading older saved item references.

**Bestiary fields:** name, tags, known regions, and three short text stages. Take names and descriptions from existing data where suitable.

**Glossary fields:** term, plain definition, optional related entries and linked tags. Write separate player wording; do not show developer notes or internal IDs.

**Lore fields:** title, source reference, Realm or hub grouping, text, and optional related creatures. Group pages as **Hub** and then by Realm.

Tags themselves remain public from the start, as report 22 specifies. The codex gradually reveals creatures and stories, not tags. Public tags shown in item details stay visible even if the related codex entry is still locked. Internal tags never appear in the codex.

## 4. Unlocks

### Bestiary

| Stage | Mob | Elite or boss | What the player gets |
| --- | --- | --- | --- |
| 1. Encounter | First encounter | First encounter | Name, Realm, public tags and a short description |
| 2. Behavior | 3 defeats | 1 final defeat | How the creature behaves and how to avoid its attacks |
| 3. Notes | 10 defeats | 3 final defeats | A short background note and links to related lore the player has unlocked |

The server records an encounter when a player can see the creature within a proposed **30 studs**, when the creature attacks or otherwise affects that player, or when the player damages it. Hearing a sound alone does not unlock an entry. Stealth players therefore fill entries by observing creatures without having to fight.

Count only final defeats. Boss knockdowns and revivals do not count (D67). A defeat by the player also records the encounter if none was recorded before. Exclude the Training Dummy through report 22's `internal.noncounting` tag. This codex credit does not change D143: mob kills still give no quest credit at launch.

Keep bestiary progress after a failed raid, because learning from a dangerous encounter is useful. Store it through normal server checkpoints and the end-of-raid save.

### Lore journal

- **Hub:** one introductory page available from the start.
- **Realms and regions:** unlock a Realm page and a region page the first time the player successfully extracts from a raid in which they entered that region. Record every region visited during that raid.
- **Bosses:** unlock one page per elite or boss after its final defeat and a successful extraction from that raid.
- **Hidden quests:** unlock a page when the player completes the hidden quest. If an existing hidden quest was already completed before the codex ships, grant its page from saved quest history where that history exists.
- **Questline notes:** show the existing story line of each completed questline step as a read-only note under its questline, derived from `profile.quests.lines`. Earlier quest research also proposed journal lines. Reusing those lines avoids rewriting and duplicating saved text.

Lore should never be required for region access. Hidden quests are rare: `docs/quests.md` §7.5 rolls their tell in about 1 raid in 40. Boss and hidden pages therefore stay outside any requirement for basic gameplay, and hidden pages are excluded from completion totals until unlocked so they do not spoil the secret or frustrate completion.

### Glossary

Make **core terms** the pinned group: Rifters, Realm, region, rift, extract, Credits, XP, FP, rarity, boss and elite. Make the whole public glossary available from the start, with core terms pinned at the top. It is a reference, saves no per-player data, and lets players read about a danger before meeting it. Keep hidden factions and unreleased features out of it until they are relevant and available.

## 5. Save size

Add one optional block, `profile.codex`, to the existing single player record. Do not save text, tags, timestamps, individual raid histories or glossary state.

- `b`: creature ID to **[defeats, unread]**. The presence of the key means encountered. Stop counting at the final threshold: 10 for mobs and 3 for bosses.
- `l`: lore page ID to **unread** (1 or 0). Presence means unlocked.
- `r`: earned reward IDs, so an earned title remains earned if a later update adds creatures.

These compact JSON measurements use the actual existing creature IDs and the proposed starting pages, with every entry unread. Roblox's own encoding may differ slightly.

| Case | Measured example size |
| --- | --- |
| Starting bestiary, 14 creatures | 272 bytes |
| Starting lore, 15 pages | 316 bytes |
| Complete starting codex, including four region reward IDs | 664 bytes, plus 9 bytes to add the block to the profile |
| Larger example: 100 creatures, 100 lore pages, 20 reward IDs | 5,419 bytes |
| Larger example: 200 creatures, 200 lore pages, 40 reward IDs | 10,819 bytes |

The larger examples use synthetic IDs of 17 or 18 characters. Set a proposed warning at **4 KB** and a codex ceiling of **6 KB**. At the warning, shorten new codex-only page keys or review the format; never rename existing content IDs.

Report 11 §5 proposes warning at a **32 KB** whole profile, stopping optional purchases that add data at **96 KB**, and a **128 KB** design ceiling [2]. Its largest synthetic weapon fixture, 400 plain weapons, was 46,946 bytes. Adding 664 bytes gives 47,610 bytes. The codex must never cause an extraction to fail to save. Add the sanitizer for this block in `Stash.sanitize`, which currently rebuilds profiles from known fields, and include it in the planned v11 migration or the next approved migration. Preserve entries for retired content rather than deleting them.

## 6. Phone and Xbox UI

**Opening:** add a fifth tab, **Codex**, after Skills in the D177 Character Menu. It opens from the same Character button in the hub and in raids, with no new HUD button. Reading during a multiplayer raid does not pause the game. The quest board's proposed Journal tab from report 13 can link to the Lore section, so both places show the same pages.

**Layout:**
- A single row of three section choices: **Bestiary**, **Glossary**, **Lore**.
- Below it, the filter row from report 22: **All**, up to three contextual chips and **More filters**. Same-family chips use OR; different families use AND; up to four chips total.
- Bestiary filters: Realm, creature and threat tags. Lore filters: Realm and source. Glossary: alphabetical pages, with no typed search, because Bible 10 disallows text input without approval.
- Show **6** entry rows per page, matching the current Character Menu page size. Selecting a row replaces the list with the detail view; Back returns to the same row.
- Detail view: title, up to two public tag chips, short text, and links to other unlocked entries. Use existing primitive-based visuals or existing icons only where available; text is sufficient if no image exists.
- Follow Bible 9: 1024 × 473 landscape, 44 px touch targets, console text of at least 18, and the 5% TV-safe margin.

**Locked entries:** show a plain **Not yet encountered** row for released creatures in regions the player can access, without revealing the creature's name. For unreleased regions, hide all entries. Never show hidden quest pages or count them before completion.

**Xbox:** LB and RB continue to switch Character Menu tabs. D-pad and stick move through sections, filters, list and page controls. A opens or toggles. B returns from detail to list, then from the list closes the panel according to the existing navigation. Keep focus inside the panel and restore it to the previous row. Provide page controls that can be reached with the D-pad.

**Unread markers:** show the word **New** on an unread row and a count on its section and on the Codex tab. Mark an entry read only when its detail view opens, and add **Mark all read**. Do not rely on color alone. During a raid, show no interrupting popup for a new entry; summarize new entries once on the results screen, within Bible 9's popup limits. Save read changes with the next normal save, not as a separate DataStore write. Prefer an existing action channel for acknowledging entries; any new remote needs the justification required by Bible 11.

## 7. Writing load and samples

| Section | Starting entries | Planned length | Estimated words |
| --- | ---: | ---: | ---: |
| Bestiary | 14 | 3 stages × 20 words | 840 |
| Glossary | 30 | 20 words | 600 |
| Lore journal | 15: hub 1, Realms 2, regions 4, elites and bosses 8 | 50 words | 750 |
| **Total** | **59** | | **2,190** |

Allow each bestiary stage up to 30 words, each glossary term up to 30, and each lore page up to 70. For each new region, plan at most **2 new mobs, 2 new elites or bosses, 1 region page, 4 boss lore pages and 1 hidden-quest page**: 10 entries, about **540 words** at the planning lengths. Add glossary terms only when a genuinely new mechanic ships. Do not duplicate a creature that appears in several regions.

**Writing order:** write the glossary and Lantern's Rest first, then Rust Lands. Prepare Wacky World's four existing creature entries only when that Realm is scheduled for release. Check every behavioral sentence against the current mob and boss data. Have one writer draft and another reviewer check names, facts and content rules.

### Bestiary sample — Gremlin (mob `gremlin`)

- **Encounter:** A grey-green scavenger with a sack of trinkets. Gremlins travel in small packs and dart toward anything worth taking.
- **Behavior, 3 defeats:** A Gremlin can snatch one item and run. Defeat it to get that item back.
- **Notes, 10 defeats:** The Lantern Wake ties its packs shut at night. By morning, the carnival stalls are often missing something shiny.

### Glossary sample — Extract

**Extract:** Leave a raid through an exit to bank your haul. Loot that has not been banked can still be lost.

### Lore sample — The cabin window (region `forest_cabin`)

The fog under the Forest Cabin pines keeps every sound close. Lantern Wake travelers leave a light in the cabin window, though nobody remembers who started the custom.

## 8. Tone

Write as short notes collected by Rifters at the hub camp. Keep the central rift's origin unexplained, following report 19 §6.

- **All Realms:** 13+, no alcohol, no gore, and no description of blood or body parts (D10, Bible 10). Use Rifters, Realm, Credits, XP and FP.
- **Lantern's Rest:** use fog, silence, distance and failing light for tension. Describe a defeat as the creature fading or disappearing. Keep the Hollowed as strange townsfolk, without suggesting a real medical condition.
- **Rust Lands:** dry, weathered and uneasy; the saloon remains a dry-goods and water stop.
- **Sundered Realm:** serious and mythic.
- **Wacky World:** light and playful. Example: "The Clockwork Chick wobbles down the toy route, gives one blunt peck, and hurries away. Nobody has ever seen it finish a parade in a straight line."
- **Neon Spire:** short, sharp observations about machines and city light, when that Realm is written.

## 9. Optional completion rewards

- Give one cosmetic title for completing a region's bestiary, meaning every creature reached its final stage. Example: **Forest Watcher** for Forest Cabin.
- Give one later cosmetic title for unlocking all public regional and boss lore in a Realm.
- Extend `Titles.luau`, whose titles are already cosmetic and grant no stats. Record each earned codex title once in the codex block.
- When new creatures are added, players who already earned a title keep it. Show a separate count for newly added entries.
- Exclude hidden quest pages and unreleased content from completion requirements.
- Do not add Credits at first. If sys_owner later wants Credits, make them a small one-time amount and run the economy simulation.
- No codex reward grants **FP**, faction progress, combat stats or paid items. Keep the cap of **600 FP per faction per week**.
- Preserve the codex and its titles through prestige.

## 10. Co-op

The launch game is co-op, including parties formed through Party Fill.

- **Encounters are personal.** Each player unlocks a creature when they see it or interact with it themselves.
- **Defeats are shared locally.** Give one defeat credit to every member of the same party who encountered that individual creature, damaged it, or supported a party member during that fight, for example by reviving them. This includes stealth and support players without rewarding someone across the whole map.
- **Boss lore** uses the same eligible players, but each must extract successfully.
- **Region lore** is personal: each player must enter the region and extract.
- **Hidden quest lore** stays with the player who completes that hidden quest, matching the personal hidden-quest rules.
- Deduplicate by creature instance during the raid, and save each player's own record. A disconnected player keeps bestiary progress already stored by the server but does not receive extraction-only lore for that raid.
- Codex sharing does not change loot ownership, quest credit or FP.

## 11. Conflicts found

1. **Quest credit:** `docs/quests.md` §2.1 and existing contracts describe mob-kill objectives, while D143 gives no quest credit for mob kills at launch. Codex counts are separate.
2. **Loot credit:** `MobCredit.luau` assigns mob loot to the top damager. Reusing it unchanged would deny most party members codex credit.
3. **Boss behavior:** report 04 says bosses still run the older D31 loop. Bestiary behavior text must describe current behavior and be updated when tiers change.
4. **Rust Junction:** Bible 5 and report 04 note that it has no region boss in the current data. Do not require a Rust Junction boss page for completion until one exists.
5. **Two journal locations:** reports 13 and 14 propose a Journal tab on the quest board. Make it a view of the same Lore data rather than a second collection.
6. **Character Menu:** D177 lists the four current tabs and names Quests, Factions or Stash as possible later tabs. Adding Codex needs approval.
7. **Lore canon:** report 19 §6 is a proposed lore frame. The lore sample above is also new proposed fiction.
8. **Saves:** the current sanitizer drops unknown fields according to report 11 §5, so the codex block must be added there explicitly.

## 12. Recommendations

| Order | Recommendation |
| --- | --- |
| First | Approve the structure and save block; write the starting glossary and the creature entries for the four registered regions |
| First | Ship the Codex tab with bestiary, glossary and region lore after the tag registry exists |
| Later | Add boss lore, hidden-quest lore and derived questline notes |
| Later | Add optional cosmetic titles after playtesting |
| With each region | Add a small reviewed set of entries before that region opens |

## 13. Open questions for sys_owner

1. **Where should the codex open?**
   - A. Add a fifth Codex tab to the Character Menu (recommended).
   - B. Put a Codex button inside the existing Character tab.
   - C. Put it only on the hub quest board.
   - D. Add a separate hub object for it.
2. **Should bestiary progress survive a failed raid?**
   - A. Keep bestiary progress; require extraction only for lore (recommended).
   - B. Require extraction for every unlock.
   - C. Keep every unlock immediately, including boss lore.
   - D. Keep encounters always, but count defeats only after extraction.
3. **How should the glossary appear?**
   - A. All public terms from the start, with core terms pinned (recommended).
   - B. Core terms from the start; other terms appear when first encountered.
   - C. Every term appears only when first encountered.
   - D. Core terms only at launch.
4. **Which completion rewards should exist?**
   - A. Cosmetic titles only (recommended).
   - B. No completion rewards.
   - C. Cosmetic Personal Realm decorations.
   - D. Small one-time Credits after an economy check.

## Sources

1. Rifters Game Bible, rev 50. <https://github.com/systematic-creator/rifters/blob/9519265a6c6d3a4f38c56b2bd853cb9eb89b61ff/docs/GAME_BIBLE.md> (checked 2026-12-29).
2. Rifters research 11 — Performance, saves and technical limits. <https://github.com/systematic-creator/rifters/blob/9519265a6c6d3a4f38c56b2bd853cb9eb89b61ff/docs/research/11-performance-saves-and-tech.md> (checked 2026-12-29).
3. Rifters research 19 — Art, audio, lore and identity. <https://github.com/systematic-creator/rifters/blob/9519265a6c6d3a4f38c56b2bd853cb9eb89b61ff/docs/research/19-art-audio-and-identity.md> (checked 2026-12-29).
4. Monster Tomes — Prima Games, The Witcher 3 guide. <https://primagames.com/eguides/the-witcher-3-wild-hunt-eguide/appendices-and-compendiums/extra-content/monster-tomes> (checked 2026-12-29).
5. Monster Hunter: World guide to research points and ecological research — Polygon. <https://www.polygon.com/monster-hunter-world-guide/2018/1/25/16923314/mhw-research-points-scoutfly-level/> (checked 2026-12-29).
6. Codex — Hades Wiki, Fandom. <https://hades.fandom.com/wiki/Codex> (checked 2026-12-29).

Checks skipped: live play on Android and Xbox, measuring saves with Roblox encoding, running game tests, and reading every historical lore document.
