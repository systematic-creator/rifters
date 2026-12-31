# 28 — Screen inventory, including new screens from specs 1 to 9

**Target file:** `docs/research/28-screen-inventory-specs-1-9.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

## Summary

Most new features can extend existing screens instead of adding HUD buttons. The main new screens are the separate Materials tab, Alchemy and Personal Realm crafting, Personal Realm management, prestige, Codex and the extraction readout. Build the minimum interface each system needs with that system. Apply the shared visual rework after the system builds merge (D314).

## 1. Basis and common behaviour

Checked against Rifters main `1feef6d`, Game Bible rev 67, its decisions and approved specs 1 to 9 [1, 2, 3]. Current client files are listed in research 25. **Existing** means keep the current screen's role; **changed** means an existing screen gains or changes content; **new** means no equivalent screen was found. Entry points that the specs leave open are proposals here.

Unless a row says otherwise, every panel follows these proposed platform rules from research 27:

- **Phone:** one scrolling column at 1024×473, tap targets at least 44 px, and details that replace the current list and return to the same position.
- **Xbox:** panels inside the 5% TV-safe margin, directional focus, A to select, B to go back and LB / RB to change tabs. Restore focus when returning.
- **PC:** click actions, optional hover previews and side-by-side details when wide. Every action also works without hover or dragging.
- **All:** large text and reduced motion (D262). Use the player's current input for hints; Roblox recommends adapting UI to the preferred input [4]. Server-owned actions send requests and display the server's result.

## 2. Hub screens

| Screen | State | Purpose and entry | Main content and actions | Platform notes |
|---|---|---|---|---|
| Loading | Existing | Cover entry or travel; automatic | Map card and loading state | Keep safe content and full-screen backdrop. |
| Hub HUD | Changed | Start point after joining; automatic | Credits, level, squad status, notices, community goal progress (spec 8 §15) | Group community progress into existing world or status areas; Xbox Y opens Character Menu (D261). |
| Tutorial and skip confirmation | Changed | Teach first steps; automatic, or replay from hub | Current step, markers, Next, Skip; replay availability (spec 8 §11) | Phone and Xbox hints match input; PC shows keyboard and mouse keys. |
| Class pick | Changed | Choose a class; class dais or after tutorial | Realm choices, plain roles, skills, base, cost when changing class | Keep advanced stats behind a toggle (D266); make its hints match the current input. |
| Stash and materials tab | New separate tab beside existing stash | Store and retrieve items; hub stash or Personal Realm Stash | General items, separate stored Materials (D249), filters, capacity and overflow; move, claim free Camp Kit | Phone switches between storage views; Xbox moves selected items with visible actions; PC also allows drag. Show withdraw-only state after prestige. |
| Trader and general shop | Changed | Sell loot and buy supplies; hub menu or stations | Offers, quantities, prices in Credits, owned items | Keep slot grids; show quality and rarity on gear. Phone uses list then detail. |
| Faction panel | Changed | Faction services; hub faction menu or booth | Shop, selling, quests, rank, lifetime FP, weekly FP remaining, local reset time, rank rewards | One column on phone (spec 7 §13). Hidden factions stay absent until revealed. |
| Blacksmith | Changed | Craft and improve gear; hub Blacksmith | Hub crafting of Common recipes, Salvage, level upgrades, rerolls, repair, quality enhancement | Phone shows recipe or gear list, then details. Xbox focuses Cancel first in risky confirmations. |
| Quality enhancement confirmation | New view | Confirm an enhancement; Blacksmith | Item, current and target quality, cost, success, no-change, degrade and break chances; confirm or cancel | Show all outcomes as words and numbers on every platform. Never show a guaranteed result. |
| Alchemy | New | Make Common consumables; new hub Alchemy table | Three Common recipes at tier 1, ingredients, result; craft | Reuse the Blacksmith recipe layout on all platforms. |
| Personal Realm and its management | New | Build and personalise home; Rift Anchor, then an in-Realm prompt | Builds, themes, preset colours, storage upgrades, generator, later wings and visibility | Phone: scrolling list. Xbox: directional movement between build cards. Visitors get a read-only view. |
| Personal Realm Craft station | New | Craft Uncommon and higher recipes; Craft station | Recipes by gear slot or Alchemy, chosen base piece, rarity, materials, result | Same layout as hub crafting; show why a recipe is locked. |
| Prestige | New | Review and perform general prestige; Personal Realm or Character Menu | Count, bonuses, gate, reset and retention preview, refunds, six bonuses; choose, confirm again | Keep preview, bonus choice and confirmation as separate steps. Phone scrolls; Xbox uses safe initial focus; PC requires the same second confirmation. |
| Salvage bench and exchange | Changed | Salvage items and exchange materials; hub bench | Salvage list and yields; fixed exchange presets with exact amounts | Both need a visible confirmation; no typed quantities. |
| Researcher | Existing | Research blueprints and affix discovery; hub Researcher | Current prompt only shows a short message; retain this entry for the existing service | If a research panel is built later, reuse the recipe list. |
| Quest and contract board | Changed | Choose objectives; hub board or faction panel | Main, Today, This week, Filler and Hidden tabs; 10 contracts; route choices; accept, track, claim | Phone: one scrolling contract list. Xbox: LB / RB. PC: click tabs. |
| Convergence | Changed | Track and start Convergence; hub prompt | Three-faction requirement, chapters, map count, solo or group ritual; start | Show requirements as text; controller focus starts on the first available action. |
| Ready-Up and Drop Select | Changed | Choose destination and squad; Central Rift Portal, later Squad Delve Mirror | Realm and region cards, tiers, favourite materials, lock reasons, protection badge, queue counts; Ready, Launch Now, merge choice, Leave | Keep phone stacked layout and pinned footer. Keep Launch Now easy to reach on Xbox. |
| Region lock, tier and queue notices | New views | Explain changed access or risk; hub return, region selection or queue | One-time region lock notice, tier warning, queue merge offer; acknowledge or choose | Queue notices so only one appears at a time; Xbox focus stays within the notice. |
| Settings | Changed | Adjust controls and accessibility; hub menu, raid bag or gear | Existing settings plus text size, reduced motion, button opacity | Phone rows at least 44 px; preview changes immediately on all platforms. |

## 3. Character Menu

Open from the Character button, or Y in the hub (D261). Raids currently open a separate bag; proposed later unification opens the Inventory tab there.

| Screen | State | Purpose and entry | Main content and actions | Platform notes |
|---|---|---|---|---|
| Character | Changed | Review the character; first tab | Level, XP, attributes, stat points, combat power, resource, class, last-raid and Prestige entries | Points need visible + controls on touch and controller. PC may also use keyboard navigation. |
| Loadout | Changed | Prepare gear; Character tab | Weapon, Armor and Relic, comparison, quality beside rarity, Safe Pocket | Phone: select slot, then compare. Xbox: A inspects. PC: hover or click compares. |
| Inventory | Changed | Manage carried items; Character tab or raid bag | Gear, Consumables, Materials, Loot, Safe Pocket; Equip, Use, Salvage, Bank, move to Safe Pocket | Safe Pocket shows one full stack (D389). Keep visible actions as alternatives to dragging. |
| Tag filters and item details | New shared views | Find and inspect items; Inventory, Materials, board, Codex | All, up to three suggested chips, More filters; public tags, rarity marker, quality | Spec 1: at most four selected chips; More filters replaces the list. Xbox B returns from More filters to its button. |
| Skills and skill preview | Changed | Equip and learn skills; Character tab | Four active and four passive slots, movement slot, skill and crafting progress, preview | Phone tap inspects; Xbox focus previews; PC hover or click previews. Text and icons until animations exist (D267); reduced motion uses a still view. |
| Codex | New | Read collected knowledge; fifth Character tab (D285) | Bestiary, Glossary, Lore journal, Learned knowledge; milestones; read and claim where specified | Six entries per page as spec 9; show New and counts. Back returns to the same row. |

## 4. Raid screens

| Screen | State | Purpose and entry | Main content and actions | Platform notes |
|---|---|---|---|---|
| Raid HUD and touch controls | Changed | Play the raid; automatic after loading | Timer, meters, weapon, class resource, cooldowns, nearest exit, escalation, events | Phone: eight action buttons, Character and View at top right (D222). Xbox: LB skills and L3 flashlight. PC: D260 controls. |
| Container search and loot | Changed | Search and collect; approach a container | Search time, Search and Quick Search prompts, noise labels, personal loot; take or leave | Touch uses the prompts themselves. Xbox and PC show their own keys. Reduced motion stops ring pulsing. |
| Minimap and full map | Changed | Navigate; minimap or map action | Local layout, extraction points, quests, enemy pings, locked borders | Phone opens full map by tap; Xbox uses directional focus and B to close; PC clicks. |
| Quest tracker | Existing | Follow objectives during raid; automatic | Active contracts and progress; expand or page | Keep Xbox D-pad Left expansion; keep phone card compact. |
| Rift Challenge and world cues | Changed | Show objectives and threats; automatic or nearby | Challenge line, boss labels, searching-enemy markers, noise rings | Always pair colour with words or shapes. |
| Captions, popups and warnings | Existing | Communicate events; automatic | Subtitles, damage and XP, chase and extraction warnings, hit feedback | Keep existing popup caps and Popups setting. |
| Lure use | Changed view | Throw a Noise Lure; raid bag | Select lure, Use | No new phone button (spec 6 §22.5). |
| Help Up prompt | New, later test | Help a downed squadmate; nearby teammate | Hold Use; downed player's status | Use the normal Use input on each platform. Only when the later test is enabled. |
| Raid result | Changed | Show immediate outcome; automatic at raid end | Extracted outcome or loss screen showing lost and kept items | One scrolling column on phone; clear return path on Xbox. |
| Extraction readout | New | Review a successful raid; automatic on hub return, or Last Raid | Outcome, XP by source, loot with quality and rarity, quests, FP, skills, compact Codex unlocks | One scrolling column; server-written data only. Show unavailable state if no saved result arrives. |
| Level-up and title notices | Existing | Celebrate progress; automatic | Raid banner, hub level card, title notice | Keep short and inside safe areas; respect reduced motion. |

Spec 11 is outside this inventory's requested range, but D388 and D392 add manual hub rewards. Spec 10 should reserve an entry for Free Rewards and daily login rewards without adding several HUD buttons. Paid products remain disabled until sys_owner approves them.

## 5. Proposed navigation

**Hub**

- Hub HUD → Character Menu → Character, Loadout, Inventory, Skills or Codex → item or entry detail → Back to the same tab.
- Character → Prestige, or Character → last raid readout.
- Hub HUD or world prompt → stash, trader, shop, faction panel, Blacksmith, Alchemy, salvage bench, quest board or Convergence.
- Rift Anchor → Personal Realm → management, shared stash, Craft station or Prestige → return rift → hub.
- Central Rift Portal → Ready-Up → queue or Drop Select → loading → raid.

**Raid**

- Raid HUD → bag or Character Menu → item detail → Back to raid.
- Raid HUD → minimap → full map → Back to raid.
- Raid HUD → nearby container → search → personal loot → raid.
- Raid HUD → bag settings → Back to bag.
- Extraction or failure → immediate result → loading → hub.
- Hub → pending notices and extraction readout, one at a time → hub.

Present the one-time region lock notice before the player chooses a raid, as spec 8 requires. Proposed order on hub return: region lock notice first, then extraction readout, then ordinary notices.

## 6. Order

The Bible starts with the tag registry core, followed by crafting, Personal Realm and progression as dependencies merge. Protection, clearer raids, Sundered Realm and premium foundations may proceed in parallel under D186 [1]. Research 24 records the spec order, which is a planning order rather than a requirement to build strictly one after another [5].

| Phase | Work |
|---|---|
| 1. System builds: tags and crafting | Public tag details, filter chips, Materials tab, Blacksmith services, Alchemy, exchange |
| 2. System builds: home and progression | Personal Realm management, Craft station, prestige, skill and Vanish changes |
| 3. System builds: loot and raids | Quality and rarity displays, Safe Pocket, Camp Kit, protection notices, container search feedback |
| 4. System builds: factions and quests | Faction and Convergence updates, quest and contract board, region and queue notices |
| 5. System builds: returns | Extraction readout and Codex; these depend on the earlier systems' saved data |
| 6. After system builds merge | Rework existing hub and raid HUDs, unify raid and hub character navigation, consolidate overlays, update settings and class-pick hints (D314) |

New screens in phases 1 to 5 should still meet current safety rules: safe areas, touch sizes, controller focus and readable text. Waiting for the visual rework does not justify shipping an unusable screen.

## 7. Conflicts found

- D285 defines Codex as the fifth Character Menu tab. D249 separately requires a Materials tab. Specs 2 and 5 do not state whether Materials is a sixth Character tab or a stash view. This report proposes putting it in the stash to preserve the five established Character tabs.
- Spec 4 §12 reopens the last result from the Character Menu; spec 9 §3 uses a hub Last Raid button. Support both through one saved readout.
- Spec 4 §12 replaces the last result after failure and includes a failure readout. Spec 9 §3 preserves the last successful extraction when a raid fails. Decide which saved records the shared screen reads before building it.
- Spec 4 does not list Codex unlocks in the readout; spec 9 adds a compact count or list and says Codex unlocks are gathered there. Spec 4 §12 says they are shown by the Codex and not repeated. The owner-required D208 content is the same in both.
- Spec 6 §22.2 uses C for Quick Search and D-pad Down on controller. Current Rifters code uses C for Dodge, and D223 keeps camera toggle on D-pad Down. This is a lead default that spec 10 may rebind.
- Spec 3 §12 says controller focus goes on the confirm step for prestige. Research 27 proposes initial focus on Cancel for destructive confirmations. Follow the approved spec unless the owner changes it, or place focus on a safe control within that confirmation step.
- Current class-pick and hub Y behaviour still need the changes recorded in research 25. D395 and D396 leave Dungeon Rifts and economy redesign as research; no screens for those are added here.

## 8. Recommendations and handoff

| Priority | Recommendation |
|---|---|
| 1 | Adopt this inventory as the screen checklist for spec 10 and assign every new view to a system build. |
| 2 | Settle where Materials lives and how successful and failed results are stored. |
| 3 | Reuse shared filters, item details, recipe lists and confirmation dialogs. |
| 4 | Coordinate automatic hub notices and the extraction readout. |
| 5 | Do the full visual rework after system builds merge. |

Spec 10 needs a final entry point for each screen, the Character Menu tab list, raid availability of each tab, focus and Back rules, the hub notice order, and acceptance checks for phone, Xbox and PC. It should also record which minimal functional screens ship before the later rework.

## 9. Open questions for the owner

1. **Materials tab location:** A (recommended): separate tab inside the shared stash. B: additional Character Menu tab. C: both entries showing the same storage. D: separate tab only in the Personal Realm.
2. **Character Menu during raids:** A (recommended): open the same Character Menu on Inventory, with hub-only actions disabled. B: keep the separate raid bag. C: allow only Inventory and Skills during raids. D: allow only Inventory during raids.
3. **Last-result history:** A (recommended): keep the latest failure and the latest successful extraction separately. B: keep only the latest result, whether success or failure. C: keep only successful extractions. D: keep a short history of several raids.

## Sources

1. Rifters Game Bible, rev 67. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/docs/GAME_BIBLE.md> (checked 2026-12-30).
2. Rifters decision log. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/games/extract/docs/DECISIONS.md> (checked 2026-12-30).
3. Rifters specifications. <https://github.com/systematic-creator/rifters/tree/1feef6db1eb630449bed3de71cce6d52411e8930/docs/specs> (checked 2026-12-30).
4. Roblox Creator Hub, Cross-platform development. <https://create.roblox.com/docs/projects/cross-platform> (checked 2026-12-30).
5. Rifters research 24, owner decisions and spec order. <https://github.com/systematic-creator/rifters/tree/main/docs/research> (checked 2026-12-30).

Checks skipped: on-device checks on phone, Xbox and PC; unbuilt system screens, which were reviewed only from specifications; detailed inventory of spec 11 purchase screens.
