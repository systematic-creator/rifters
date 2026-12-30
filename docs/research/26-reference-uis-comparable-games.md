# 26 — Reference UIs from comparable Roblox and extraction games

**Target file:** `docs/research/26-reference-uis-comparable-games.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

## Summary

Six games point to the same useful pattern: keep gameplay information small, gather related menus under a few tabs, and show details only for the selected item. For Rifters, use tappable filter chips, a single item detail view, and a short post-raid summary with optional detail. Keep existing owner decisions on controls and menus. The design system should define shared components once and adapt layout and hints to the current input.

## 1. Basis

Compared against Rifters main `1feef6d`, Game Bible rev 67, its decisions and approved specifications [1, 2, 3]. Sections 2 and 3 report published descriptions, mostly from community wikis and guides; games can change after those pages were written. Platform details that those sources do not describe are marked unverified. Sections 4 onward are proposals.

## 2. Reference games

**DOORS (Roblox horror).** Its run inventory is a small strip of item icons showing quantity and, where relevant, remaining uses. Required progression items have a distinct visual treatment. Players tap items on mobile, use keys or the scroll wheel on PC, and use controller navigation on Xbox and PlayStation [4]. Its end screen gives a hint about avoiding the cause of death together with run statistics, and offers a return to the lobby or another run [5].

**Blox Fruits (Roblox action RPG).** One inventory groups equipment and collectibles into four tabs, with category filters inside each tab. It also offers sorting and text search. A favourite mark moves an item up the list; the source gives an example where favouriting prevents that item from being sold [6]. PC controls separate left-click attack from right-button camera rotation and use E to interact [7]. The same guide documents Xbox controls, confirming that this Roblox game supports console play.

**Deepwoken (Roblox action RPG).** One keyboard shortcut opens a combined journal and backpack. Attack uses the left mouse button and interaction uses E. Its console map uses many modified combinations, including a trigger held with the directional pad or face buttons, and some ability controls appear only after the player has that ability [8].

**ARC Raiders (extraction).** The in-round HUD groups health and shields at bottom left, weapons at bottom right, and direction and remaining time at the top. Five related views share one tabbed menu. Searching a container opens the inventory with available loot beside it. The map and logbook stay separate tabs, and communication and quick items use radial menus [9]. Its console and PC availability, and the exact controller layout of these menus, were not verified for this report.

**Monster Hunter: World (action RPG).** The smithy separates forging, upgrading and other services. Forging starts by choosing a weapon type, then a list or a tree of upgrade paths. A detail area on the right describes the selection, and upgrade previews show which attributes rise or fall. The control hints along the bottom change with the connected controller or keyboard [10].

**Diablo IV (action RPG).** Item details can be expanded through optional settings. An advanced comparison shows the properties a player would give up by equipping the selected item [11]. A second guide reports that holding Shift on PC, or Y on a controller, brings up a direct comparison [12]. The second report concerns PC and controller; the cited guides do not describe mobile use.

## 3. Patterns

| Pattern | What the references show |
|---|---|
| Navigation | DOORS uses direct device-specific actions for a small carry strip [4]. ARC Raiders opens the relevant inventory automatically when searching [9]. Deepwoken combines two related views behind one shortcut [8]. |
| Tabs | Blox Fruits uses a few top-level inventory tabs and nested categories [6]. It recently merged one tab into another [6]. Monster Hunter separates smithing tasks first [10]. |
| Grids and lists | DOORS uses a compact icon strip [4]. Blox Fruits uses a categorised collection [6]. Monster Hunter offers both a filtered list and a progression tree [10]. |
| Filters | Blox Fruits combines category choices, rarity sorting and typed search [6]. Monster Hunter narrows crafting by weapon type and marks available recipes [10]. |
| Tooltips and details | Monster Hunter keeps selected-item details in a stable side area [10]. Diablo IV makes deeper numbers optional [11]. |
| Results | DOORS pairs the outcome and statistics with one practical lesson and a route back to play [5]. |
| Controller focus | DOORS and Deepwoken provide separate controller actions [4, 8]. The pages reviewed do not document exact focus order within their menus; that remains unverified. Roblox recommends that every interactive element be reachable with directional movement, select and back, and that essential actions take few moves [13]. |
| Platform adaptation | DOORS changes interaction by device [4]. Monster Hunter changes its hint strip by input device [10]. Roblox advises responding to the player's preferred input as it changes [14]. |

The sources describe some differences between platforms, but I did not find reliable descriptions of separate phone and console menu layouts for every game. Roblox's console guidance fills that platform gap: use relative layouts, protect TV-safe areas, use scrolling to reduce clutter, and show the icons for the current device [13].

## 4. Fit for Rifters

**Suitable**

- **One Character Menu.** The combined views in Deepwoken and the tabbed inventories in Blox Fruits support D177. Keep Character, Loadout, Inventory, Skills and Codex (D285), and use category views below them rather than adding HUD buttons.
- **Icon grid with category filters.** Rifters already uses slot grids (D32). Add filter chips based on public tags from spec 1. Use no typed search field, because Bible 10 restricts text input.
- **Stable item details.** Reuse the idea of a fixed detail area. On a phone, selecting an item opens or replaces one detail view; on wider screens, the details can sit beside the grid. Touch selects by tap, Xbox by focus or A, and PC by hover or click.
- **Plain summary, optional numbers.** Diablo IV's optional depth matches D266 and D267. Class and skill views start with plain roles and effects. Put advanced numbers behind a toggle.
- **Separate crafting tasks.** Keep the Blacksmith's existing Salvage, Craft and Upgrade tabs. Show available recipes with words or icons as well as colour, and show upgrade gains and losses with signs.
- **Protect favourite items.** A visible lock or favourite marker before selling or salvaging would reduce accidental loss. This would be an interface and storage change for the lead to scope; no new economy rule is proposed here.
- **Useful results.** Add at most one short, specific tip to a failed raid's result, without gore. Keep D208's four required sections for extraction: XP by source, extracted loot, quest progress, and FP and skill gains, all from server-written results.
- **Adaptive hints.** Show hints for the input currently in use, including PC. Preserve the decided bindings: D45, D58 and D62 on controller and touch, D260 on PC, and D261 for hub Y.

**Not suitable**

- Deepwoken's large set of combination inputs would be hard for newer players and conflicts with the simpler Rifters control map.
- Typed inventory search conflicts with the current content rules.
- Full weapon trees need more screen space than a landscape phone offers. Show the selected item and its next upgrade instead.
- ARC Raiders-style radial communication menus add several choices at once. The existing Skills fan is enough for touch; do not add more radial menus now.
- Hiding the entire HUD, as ARC Raiders allows, is unnecessary for normal play. Keep essential warnings visible.
- Hover-only tooltips and drag-only item moves exclude touch or controller players.
- Animated previews for every visible skill would cost performance on phones. Play one preview at a time on inspection, stop it when reduced motion is on, and keep the text-and-icon fallback until animations are finished (D262, D267).
- Do not copy another game's art, layouts, names or darker content. All Rifters presentation stays 13+.

## 4a. Proposed example flows

These examples apply the selected patterns to Rifters. They are original proposals, not descriptions of the reference games.

| Flow | Phone | Xbox | PC |
|---|---|---|---|
| Inspect a material | Tap a category chip, then tap an item. The detail view names its rarity and shows its public tags. Back returns to the filtered grid. | LB / RB changes Character Menu tabs. Directional input moves through filters and items. A opens details; B closes details. | Click a filter. Hover shows a short summary; click keeps the detail view open. |
| Check a recipe | Choose the Blacksmith's Craft tab and select a recipe. The detail view lists each requirement as owned and needed, with words for anything missing. | Focus starts on the first recipe. Moving to another recipe updates the detail view. The Craft action remains next in focus order. | Click a recipe and use the same visible Craft action. |
| Choose a class | Choose a Realm chip and a class. Read the role and skills; tap a skill for its preview. Advanced stats stay off by default. | Use LB / RB for Realms and move focus between classes. Inspecting a skill shows the same preview. | Click a class and hover or click a skill. The advanced stats toggle matches the other platforms. |
| Review a raid | See the outcome first, then scroll through the required readout sections. The return action stays visible. | Focus starts on the readout or its first safe action. Directional input scrolls the content. | Use the mouse wheel to scroll and click to continue. |

For a first-time player, each flow exposes only the action needed next. The same information and the same actions remain available on every platform; only the arrangement and the input hints change. A controller player should never need a virtual cursor to reach an item, and a phone player should never need to hover.

## 5. Conflicts found

- Blox Fruits and Deepwoken put attack and interaction on left click and E, which agrees with D260. Current Rifters code still binds Hit to E, as recorded in research 25.
- Deepwoken and Blox Fruits use the D-pad for gameplay actions. Rifters reserves D-pad directions for menu navigation, apart from camera toggle on D-pad Down (D223). Rifters decisions win.
- Diablo IV's reported Y comparison shortcut would conflict with Y in Rifters, which opens the Character Menu in the hub and the bag in raids. Use an on-screen Compare action instead.
- Search boxes in reference inventories conflict with Rifters Bible 10. Use filter chips.
- None of the reference patterns requires changing specs 1 to 4. Approved specs remain the source for what each screen contains.

## 6. Recommendations and handoff to doc 27

| Priority | Pattern | Doc 27 should define |
|---|---|---|
| 1 | One tabbed menu shell | Header, tabs with short captions, content area, fixed action footer, Back behaviour |
| 2 | Category filter chips | Chip sizes, selected state, scrolling, reset action, empty result |
| 3 | Item grid plus detail view | Slot, rarity marker (D280), quality beside rarity (D248), quantity, comparison |
| 4 | Input-adaptive interaction | Tap, focus and hover behaviour; visible actions as alternatives to dragging |
| 5 | Crafting list plus detail | Recipe state, available and missing materials, upgrade differences |
| 6 | Results summary | Required D208 sections, scrolling, optional single tip, return action |
| 7 | Controller navigation | Initial focus, boundaries, restored focus, hints per input mode |

Do the existing-screen rework only after the system builds merge (D314).

## 7. Open questions for the owner

1. **Where should item details appear on a phone?** A (recommended): replace the grid with a full detail view and return to the same grid position. B: open a small popup over the grid. C: keep a permanent side-by-side detail pane. D: use an expandable row below the selected item.
2. **Should items have a protection marker?** A (recommended): add a marker that blocks selling and salvaging until removed. B: add only a favourite marker for sorting. C: add both. D: add neither.
3. **Should failed raids show a tip?** A (recommended): one short tip based on the recorded cause. B: a random general tip. C: tips only during the first raids. D: no tip.

## Sources

1. Rifters Game Bible, rev 67. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/docs/GAME_BIBLE.md> (checked 2026-12-30).
2. Rifters decision log. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/games/extract/docs/DECISIONS.md> (checked 2026-12-30).
3. Rifters specifications. <https://github.com/systematic-creator/rifters/tree/1feef6db1eb630449bed3de71cce6d52411e8930/docs/specs> (checked 2026-12-30).
4. DOORS official wiki, Inventory. <https://doorsgame.wiki/wiki/Inventory> (checked 2026-12-30).
5. DOORS official wiki, Death Screen. <https://doorsgame.wiki/wiki/Death_Screen> (checked 2026-12-30).
6. Blox Fruits Wiki, Inventory (secondary). <https://bffr.fr/wiki/en/mecaniques/inventory/> (checked 2026-12-30).
7. Deltia's Gaming, Blox Fruits controls for PC and console (secondary). <https://deltiasgaming.com/roblox-blox-fruits-controls-guide-for-pc-and-console/> (checked 2026-12-30).
8. Deepwoken Wiki, Controls (secondary). <https://deepwoken.fandom.com/wiki/Controls> (checked 2026-12-30).
9. ARC Raiders Wiki, Game UI (secondary). <https://arcraiders.wiki/wiki/Game_UI> (checked 2026-12-30).
10. Monster Hunter Wiki, Monster Hunter World: Iceborne Smithy (secondary). <https://monsterhunterwiki.org/wiki/MHWI/Smithy> (checked 2026-12-30).
11. IGN, Diablo 4 advanced tooltips (secondary). <https://www.ign.com/wikis/diablo-4/Advanced_Tooltips> (checked 2026-12-30).
12. Icy Veins, Diablo 4 settings (secondary). <https://www.icy-veins.com/d4/news/how-to-make-diablo-4-even-better-7-hidden-things-you-should-do/> (checked 2026-12-30).
13. Roblox Creator Hub, Console development guidelines. <https://create.roblox.com/docs/production/publishing/console-guidelines> (checked 2026-12-30).
14. Roblox Creator Hub, Cross-platform development. <https://create.roblox.com/docs/projects/cross-platform> (checked 2026-12-30).

Checks skipped: hands-on play of the reference games on phone, Xbox and PC; exact controller focus order and phone layouts not described by the cited sources; ARC Raiders platform-specific layouts.
