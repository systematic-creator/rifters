# 14 — Phone and Xbox controls and UI: bindings, HUD, menus and accessibility

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D222 Phone layout.** The phone raid layout has **eight action buttons**, with **Character and View at the top right**.
> - **D223 Controller utility layer.** Extra controller actions go on **hold RB**; the camera toggle **stays on the D-pad** (D-pad Down). This is an exception to Bible 9's rule against world actions on the D-pad. Skills stay on hold LB (D45).
> - **D260 PC controls.** On PC, **left click hits**, **right-drag turns the camera** and **E is Use**. Replaces E as Hit and the earlier rule that mouse buttons stay free. The owner's first idea of right click to hit (t417u) is superseded by this answer.
> - **D261 Y in the hub.** In the hub, **Y opens the Character menu**.
> - **D262 Accessibility settings.** Add **text size** and **reduced motion** settings.

**Target file:** `docs/research/14-controls-and-ui-phone-xbox.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `1538e3d`, Game Bible rev 49, published reports 01–12 and report 13. This report responds to sys_owner's request for a full research pass. New features remain on hold until the pass ends and sys_owner signs off. All new numbers and layout changes below are proposals.

## Summary

- **Fix the phone layout first.** Three clients together register 11 touch actions. The right-handed layout has only 8 positions and throws an error when given all 11.
- Apply D45 and D58 in one change: flashlight on L3, Run on LT only, skills on hold-LB. Put utility actions on hold-RB and move the camera off the D-pad.
- Use one Character Menu in both the hub and raids. Keep vendor, stash and Ready-Up panels at their hub locations.
- Add text-size, reduced-motion and hold-or-toggle settings before full remapping.

## 1. What ships today versus what the docs say

| Area | Current main | Docs and decisions |
| --- | --- | --- |
| Controller | Flashlight LB; Run L3 or LT; skills hold-RB + A/X/B; Dodge B; camera D-pad Down | D45 and D58: flashlight L3, Run LT only, skills hold-LB. Bible 9 puts no world action on the D-pad [1, 2, 3] |
| Central binding table | Crouch, Vanish and map chords are defined in their own clients | `Controls.luau` is the single table for bindings, hints and tests [4, 5, 2] |
| Touch | 11 actions register through one shared layout. Invoked offline with those 11 names at 1024x473, the right-handed layout fails with an indexing error | D62 planned 7 buttons normally, 8 with contextual Use, counting jump [6, 7, 8, 9] |
| Skills | D175 movement slot is the direct Dodge input. Keyboard binds Q, R and Z; the fourth slot has no separate keyboard cast | D62 lists Q, R, Z and X; D175 makes slot 4 the Movement slot, which keeps the direct Dodge input [10, 3] |
| Touch skills | Holding 0.3 s opens a fan on release; the player taps another skill within 3 s | D62: hold about 0.25 s, slide and lift to cast [10, 3] |
| Menus | The hub has a four-tab Character Menu. Raids still open the separate Bag | D177: one tabbed Character Menu [11, 12, 7] |
| Accessibility | Subtitles, color-blind rarity palette, left-handed layout, size sliders and pop-up setting exist | No saved remapping, independent text-size or reduced-motion setting was found. Reduced motion currently follows low graphics quality [13, 14] |

## 2. Reference comparison: verified facts

| Reference | Verified fact | Use for Rifters |
| --- | --- | --- |
| **Diablo IV** | On Xbox, basic skills and other skills use face buttons, bumpers and triggers; B evades [15] | Keep urgent actions on one button. Rifters still uses its approved hold-LB skill layer because fewer controller buttons are free |
| **Diablo Immortal** | The main attack is the largest touch button, and other skills sit around it [16] | Put Hit and Dodge nearest the thumb |
| **Warframe** | Xbox RB opens an ability menu; controller mappings can be changed in game [17] | Use a modifier layer for secondary actions. For Rifters the owner chose the opposite bumper, LB |
| **Fortnite mobile** | Mobile players have a HUD Layout Tool with separate controls for fire, jump, crouch, minimap and other elements [18, 19] | Add free placement later; first use fixed safe presets |
| **Xbox Accessibility Guidelines** | Console text should be at least 26 px at 1080p; players should be able to scale text to 200%. Controls should be remappable, and remaps must update hints [20, 21] | Separate text size from HUD size and generate every hint from the same bindings |
| **Game Accessibility Guidelines** | Provide large controls, remapping, high contrast and cues that do not depend on color alone [22] | Use the checklist below |

## 3. Inventory: every current action and binding

"None" means no dedicated direct binding was found. Platform movement and jump remain Roblox controls.

| Action | Touch now | Xbox now | Keyboard now |
| --- | --- | --- | --- |
| Move; look | Left stick; drag camera | Left stick; right stick | WASD; mouse |
| Jump | Roblox Jump | A | Space |
| Hit | Hit | RT | E |
| Run | Run, hold | LT or L3, hold | Left Shift, hold |
| Dodge / Movement slot | Dodge | B | C |
| Skills 1, 2, 3 | Skills tap; hold opens fan | Hold RB + A / X / B | Q / R / Z |
| Skill 4 | Through Dodge | Through B | Through C |
| Flashlight | Light | LB | F |
| Use, pick up, open, repair, extract, activate Rift Challenge | Contextual world prompt or Use | X | E |
| Drop one selected item | Drop | R3 | G |
| Crouch | Crouch | RB + L3 | Left Ctrl |
| Vanish | Vanish | RB + Y | T |
| Camera view | View | D-pad Down | V; mouse wheel |
| Expand quest tracker; page | Tap tracker | Hold D-pad Left; LB / RB pages | None |
| Full map | Tap minimap | RB + R3 | M |
| Use or equip item | Open Bag and select item | Open Bag and select item | Open Bag and select item |
| Bag in raid | Bag | Y | B |
| Character in hub | Character tab | Y, then select Character | Click Character |
| Hub menu | Hub tabs | Y | Click hub tabs |
| Settings | Gear button | Through hub menu or Bag gear | Click gear |
| Menu select, back, tabs | Tap | A; B; LB / RB | Click; no dedicated keys found |
| Hub tutorial Next; skip or leave squad | On-screen buttons | A, which also jumps; B with no panel open | On-screen buttons |
| Drop Select: drop in, leave, change region | On-screen buttons | A; B; LB / RB | On-screen buttons |
| Personal Realm entry and return | World prompt | X | E |
| Roblox menus | Roblox top bar | Menu and View; never bound by Rifters | Roblox controls |

Sources: [1, 7, 10, 4, 5, 23, 24, 12]. No separate revive, player-ping or direct healing binding was found. Healing and equipment changes go through inventory.

## 4. Proposed control scheme

| Action | Touch | Xbox | Keyboard |
| --- | --- | --- | --- |
| Move; look; jump | Roblox stick; drag; Jump | Left stick; right stick; A | WASD; mouse; Space |
| Hit | Hit, nearest Jump | RT | **E**; see keyboard note |
| Run | Run | **LT only** | Left Shift |
| Dodge / Movement slot | Dodge | B | C |
| Skills 1–3 | Skills: tap for 1; hold about 0.25 s and slide to 2 or 3 | **LB + A / X / B** | Q / R / Z |
| Skill 4, Movement | Dodge, or fourth fan entry | **LB + Y** | X, as an alias for C |
| Flashlight | Light | **L3** | F |
| Use and every world prompt | Use, shown only near a prompt | X | **E**, only while a prompt is available |
| Crouch | Crouch | **RB + A** | Left Ctrl |
| Vanish | Vanish | **RB + X** | T |
| Camera view, raids only | View, top utility group | **RB + B** | V; mouse wheel |
| Full map | Tap minimap | **RB + Y** | M |
| Quest tracker expand; page | Tap tracker | Hold D-pad Left; LB / RB page | **J** |
| Character | Character, top utility group | Y: Inventory in a raid, Character in the hub | B |
| Hub services menu | Hub Menu | **RB + X in the hub** | **N** |
| Drop item | Inventory item details → Drop | R3, or Inventory item details | G |
| Use or equip item | Inventory item details | Inventory item details | Inventory item details |
| Settings | Character → gear | Character → gear | Character → gear, or **P** |
| Menu select, back, change tab | Tap; Close | A; B; LB / RB | Enter; **Backspace**; **]** / **[** |
| Hub tutorial Next | On-screen Next | A; consume A while it advances an information card | Enter while the card is focused |
| Leave squad | Ready-Up → Leave | Ready-Up → Leave; B in hub world asks for confirmation | Ready-Up → Leave |
| Decorate Personal Realm | Report 10's grid controls | Report 10's decorate controls | Arrow keys move; **R** rotates within decorate mode; Enter places; Backspace cancels |
| Extraction | Existing contextual Use prompt | X | E |

**Keyboard note.** E currently belongs to both Hit and Use. Make those two mutually exclusive: when a prompt is shown, E uses it; otherwise E hits. This preserves both familiar keys. A player who wants to swing beside a prompt can step away. If testing shows that this is a problem, use the separate-key option in question 2.

**Rules for every device**

1. Store every action, chord, context and device binding in `Controls.luau`. Generate client bindings, prompts, tutorial lines and hints from that table. Add a test that rejects duplicate bindings within the same context and layer.
2. **Priority:** Roblox system menus first, then the top Rifters panel, then the expanded quest tracker, then held skill or utility layers, then normal world actions. When a menu opens, cancel any held layer and stop running.
3. Releasing LB or RB without another button does nothing. If both bumpers are held, cancel both layers until both are released. Suppress world prompts while LB or RB is held so X cannot also open a container.
4. A panel's closing B press must not also dodge or leave a squad. Consume the close action through its release.
5. Keep D-pad Left only for the existing quest-tracker overlay, which Bible 9 explicitly lists. Move the camera, the one D-pad world action, to RB + B. Inside panels the whole D-pad moves focus.
6. In the hub, Y opens Character, consistent with D177's single Character button. The existing hub services menu remains one step away. The hub camera stays third person (D168).
7. Keep Vanish as its own action, as report 03 recommends. Keep Dodge immediate on one press.
8. Add the D62 opacity setting: **40–100%, default 70%**. Hide all gameplay touch buttons while a modal panel is open, and restore them when it closes.

## 5. HUD layout — proposal

### Phone, landscape 1024x473

Coordinates below are pixels within the area below Roblox's top bar. They ignore the small difference caused by individual notches; the implementation must use safe insets.

| Element | Proposed rectangle: x, y, width × height |
| --- | --- |
| Quest tracker, collapsed | 8, 8, **244 × 44**. One line: objective, progress and "+2" if more are active |
| Minimap | **888, 8, 128 × 128**. Tap to expand. Keep it semi-transparent |
| Character and View | **824, 8, 56 × 56** for Character; **824, 72, 56 × 56** for View |
| Timer and escalation | **412, 8, 200 × 36** |
| Priority banner | **330, 52, 430 × 36**. Chase > extraction > level-up > event > ordinary message |
| Extraction countdown | **412, 96, 200 × 40**, only while extracting |
| Center | Keep approximately **360–720 × 140–300** clear for the character and enemy telegraphs |
| Captions | **420, 312, 300 × 36** |
| Health, stamina, class resource, battery, weapon | **420, 356, 300 × 109**, as one compact meter group |
| Movement stick | Left **40%**, lower two thirds: x 0–410, y 158–473 |
| Jump | Existing Roblox area: **929, 383, 70 × 70** |

**Action cluster:** keep eight fixed positions, which the existing right-handed layout supports. At default 56 px, the offline layout places them within **x 737–992, y 255–446**:

- **Hit:** 865, 390.
- **Dodge:** 865, 319.
- **Skills:** 936, 319.
- **Use:** 801, 390. Show only near a prompt; other buttons do not move.
- **Run:** 801, 319.
- **Light:** 936, 255.
- **Crouch:** 737, 390.
- **Vanish:** 865, 255.

Each button lists its top-left corner. The skill fan opens upward and left from Skills, over free space above the cluster.

**Left-handed:** use the same eight actions in the existing two-column left grid, within **x 12–132, y 213–461**. Keep the minimap, Character and View at the top right, and keep meters in the center. Leave the Roblox movement zone's remaining space free.

Current phone minimap calculation at default scale gives a minimap at about **y 55**, height **95**, although the expanded tracker can reserve about **106 px** from the top. The shorter collapsed tracker above avoids that overlap. Expanding the tracker temporarily covers the nearby area; close it after selection or a second tap.

**Hub:** replace raid meters with one top-left Credits and level pill. Show Character and Hub Menu, one nearby prompt, and optional tutorial guidance. Put other hub shortcuts inside those menus to meet the existing limit of **five** hub HUD groups.

### TV

At **1920 × 1080**, the 5% safe area runs from **x 96 to 1824** and **y 54 to 1026**. Default HUD scale is 1.44.

- **Top left:** quest tracker, then a 200–240 px minimap below it. Order them vertically because the TV has more height.
- **Top center:** timer, with one banner beneath it.
- **Top right:** squad status for up to four players, shown only in a squad.
- **Bottom center:** meters, with captions above them.
- **Bottom right:** at most four contextual controller hints. Remove all touch buttons.
- Keep the center clear. Calculate positions from the safe area rather than fixed full-screen offsets.
- **Feedback on every device:** keep D96's 1.2-second level-up banner, at most 3 damage popups and at most 2 XP popups. Do not cover a boss telegraph. Show the selected controller, touch or keyboard hints as soon as the input device changes.

## 6. Menus — proposal

### Character Menu

**Phone:** while this modal is open, hide the gameplay touch controls and use a panel of about **864 × 449**, centered. This gives the four D177 tabs enough room without adding a second window.

- **Header, 48 px:** "Character", Credits, Settings gear, Close.
- **Tab row, 48 px:** Character | Loadout | Inventory | Skills, then Quests and Factions later. Short captions stay beside or below icons.
- **Body, about 345 px:** left half for stats or a grid; right half for details and actions. Each half scrolls independently.
- **Xbox:** use the same arrangement inside the TV safe area, up to **1,200 × 850** at 1080p, and add a footer with A Select, B Back, LB / RB Tabs.

| Tab | Contents |
| --- | --- |
| Character | Level and XP, attributes, combat power, class resource, class summary, stealth state |
| Loadout | Weapon, Armor and Relic; comparison with the selected item; quick raid loadout |
| Inventory | Gear, Consumables, Materials and Loot filters; weight; tap to inspect, then Equip, Use, Drop or, in the hub, Salvage or Bank |
| Skills | 3 skill slots, the locked Movement slot, 4 passive slots, skill and crafting progress |
| Later: Quests | Read-only active main quests and contracts; claiming and accepting remain at the hub contract board |
| Later: Factions | Read-only faction rank and FP; shops remain at hub vendors |

In a raid, opening Character does not pause play. Show a compact health bar and the chase warning along its top edge. Keep tapping as the alternative to every drag. Begin raids with Y on **Inventory** so the old Bag button still reaches the bag in one press.

### Remaining panels

| Panel | Proposed presentation |
| --- | --- |
| Hub services | Stash, Trader, Store, Factions and Settings. Keep vendor access at the matching booth |
| Ready-Up | D178 layout: regions and rifts on the left, party controls on the right. Keep launch button fixed at the bottom and explain why it is disabled |
| Contract board | Main, Today, This week, Discoveries and Journal, as proposed in report 13 |
| Blacksmith and salvage | Item grid, result comparison and material cost; confirm salvage of Rare or better items |
| Full map | Nearly full safe area, legend using words and shapes, borders and locked regions; B or Close returns |
| Settings | Controls, Display, Audio and Accessibility sections; preview changes immediately |
| Class selection and results | Keep separate one-time panels, using the same focus, close and safe-area rules |
| Personal Realm decoration | Side catalog plus bottom action strip; follow report 10 |

All panels use one focus stack. Focus starts on the first enabled item, returns to the previous item on close, and never lands on a hidden control. Confirm actions that leave a squad, salvage valuable gear or discard items, with Cancel selected first.

## 7. Accessibility checklist — proposal

- [ ] **Remapping, first step:** show a read-only control diagram for the current device in Settings, generated from `Controls.luau`.
- [ ] **Full remapping, later:** save separate keyboard and controller overrides. Detect conflicts in the same context and offer Swap or Cancel. Never allow Start, View/Select or the Roblox Escape menu to be reassigned. Always provide a controller-reachable Back action and **Reset to defaults**.
- [ ] **Hold or toggle:** add separate options for Run and the LB skill layer. In toggle mode, one LB press opens skills and the next press closes them.
- [ ] **Touch alternatives:** keep slide-to-cast, and keep the accessible tap-to-select fan as an option. Let players choose which applies.
- [ ] **Touch limits:** enforce at least **44 × 44 px after all scaling**, with **8 px** gaps. The current button-size setting can reduce a 56 px button to 44 px; preserve that floor.
- [ ] **Text size:** separate text from HUD scale. Proposed phone minimum: **14 px body, 12 px captions**. Default TV: raise essential text toward Xbox's **26 px at 1080p**; never go below the existing 18 px console floor.
- [ ] **Text scaling:** offer **100%, 125%, 150% and 200%**, respecting Roblox's preferred text size. At large sizes, wrap text and scroll panels; don't shrink essential text below its minimum.
- [ ] **Contrast:** use a proposed minimum of **4.5:1** for text and **3:1** for important icons. Add a high-contrast option with more opaque panels.
- [ ] **Color:** keep rarity names and shapes on every item, rift and marker, including when color-blind markers are off. Add word or shape cues to hazards.
- [ ] **Motion:** add **Full, Reduced and System** motion choices, using Roblox `ReducedMotionEnabled` for System [25]. Stop separating reduced motion from graphics quality. Reduced mode removes camera shake, screen movement and repeated flashing; replace the low-battery flicker with a steady warning icon and words.
- [ ] **Sound:** retain captions, default on. Add caption direction words such as "left" and "behind", and separate music, effects and interface volume controls.
- [ ] **Camera and haptics:** add camera sensitivity and invert options if Roblox platform settings are insufficient; keep the existing vibration setting.
- [ ] **Verification:** check right- and left-handed layouts at 1024 × 473, a smaller phone, and 1080p TV; test all size limits; test simultaneous movement and skills; confirm no action is possible only by dragging or holding.

## 8. Conflicts found

1. The controller code still uses LB for the flashlight, L3 as an additional Run button and hold-RB for skills, contrary to D45 and D58.
2. The right-handed touch layout supports 8 actions, while RaidHud, ClassKitClient and StealthClient register 11; calling the layout offline with 11 actions fails.
3. Camera switching uses D-pad Down, while Bible 9 says the D-pad has no world action.
4. Crouch, Vanish, map and camera bindings are split across client files, while Bible 9 names `Controls.luau` as the single binding table.
5. Keyboard E is both Hit and Use.
6. The hub's B button leaves a squad immediately when no panel is open; tutorial skipping, by contrast, asks for confirmation.
7. The touch Skills implementation opens a tap-based fan after 0.3 seconds, while D62 describes a 0.25-second hold followed by sliding and lifting.
8. D62's button opacity setting is absent from saved settings, and the Use touch button remains registered in the managed layout without a contextual visibility rule.
9. The hub has the unified Character Menu, but raids still open a separate Bag.
10. D62 lists level gates for active skills; D175 opens the starting kit and moves those gates only to passive slots.
11. Phone text can be as small as 10 px, and reduced motion depends on graphics quality rather than the player's motion preference.
12. Raid HUD and navigation comments still describe older flashlight, D-pad and sprint bindings.

## 9. Recommendations

| Priority | Change |
| --- | --- |
| **First** | Reduce the phone action cluster to eight positions and move Character and View to the utility group |
| **First** | Apply D45 and D58 together; move Crouch, Vanish, camera and map to the RB utility layer |
| **First** | Centralize bindings and resolve conflicts between E actions, menus and prompts |
| **First** | Make contextual Use and button opacity work; confirm leaving a squad |
| **Next** | Extend Character Menu to raids and apply the phone and TV layouts |
| **Next** | Add independent text size, contrast, reduced motion and hold-or-toggle settings |
| **Later** | Add full remapping and free touch-button placement |

## 10. Open questions for the owner

1. **Secondary controller actions:** A. Use the RB utility layer and retire camera on D-pad Down (recommended). B. Keep camera on D-pad Down and use RB only for Crouch, Vanish and map. C. Keep all current secondary chords and change only LB, L3 and skills. D. Keep the current hold-RB skills and LB flashlight; this would change D45 and D58.
2. **Keyboard E:** A. Context chooses Use near a prompt and Hit otherwise (recommended). B. Keep current shared behavior. C. Keep E for Use and add left mouse button as Hit; this changes D62's free mouse buttons. D. Move interaction prompts to another key and keep E for Hit.
3. **Phone layout:** A. Eight action buttons plus Character and View at top right (recommended). B. Expand the right-handed cluster to fit all 11 actions. C. Combine Crouch and Vanish into one fan button. D. Let each player place every button before the first fix.
4. **Hub Y:** A. Open Character and move hub services to a second shortcut (recommended). B. Keep hub Y opening the existing hub services menu. C. Keep both and let players choose the default in Settings. D. Open a small chooser every time.
5. **Text and motion:** A. Add separate text-size and reduced-motion settings now (recommended). B. Add text size only. C. Follow Roblox system preferences with no extra game settings. D. Keep current settings.

## Sources

1. games/extract/shared/src/shared/Controls.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/shared/Controls.luau> (checked 2026-12-29).
2. docs/bible/09-ui.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/bible/09-ui.md> (checked 2026-12-29).
3. games/extract/docs/DECISIONS.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/docs/DECISIONS.md> (checked 2026-12-29).
4. games/extract/shared/src/client/StealthClient.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/client/StealthClient.luau> (checked 2026-12-29).
5. games/extract/shared/src/client/MapClient.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/client/MapClient.luau> (checked 2026-12-29).
6. games/extract/shared/src/client/MobileControls.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/client/MobileControls.luau> (checked 2026-12-29).
7. games/extract/shared/src/client/RaidHud.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/client/RaidHud.luau> (checked 2026-12-29).
8. games/extract/shared/src/shared/InputMode.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/shared/InputMode.luau> (checked 2026-12-29).
9. games/extract/docs/controls.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/docs/controls.md> (checked 2026-12-29).
10. games/extract/shared/src/client/ClassKitClient.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/client/ClassKitClient.luau> (checked 2026-12-29).
11. games/extract/shared/src/shared/CharacterMenuModel.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/shared/CharacterMenuModel.luau> (checked 2026-12-29).
12. games/extract/shared/src/client/HubHud.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/client/HubHud.luau> (checked 2026-12-29).
13. games/extract/shared/src/shared/Settings.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/shared/Settings.luau> (checked 2026-12-29).
14. games/extract/shared/src/client/Ui.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/client/Ui.luau> (checked 2026-12-29).
15. Diablo IV controls — Keymap. <https://keymap.io/controls/diablo-4/> (checked 2026-12-29).
16. Diablo Immortal combat — Diablo Immortal Wiki. <https://diabloimmortal.wiki.fextralife.com/Combat> (checked 2026-12-29).
17. Xbox Button Assignments — WARFRAME Support. <https://support.warframe.com/hc/en-us/articles/203730040-Xbox-Button-Assignments> (checked 2026-12-29).
18. How do I customize my HUD in Fortnite on Mobile? — Epic Games. <https://www.epicgames.com/help/c-202300000001721/how-do-i-customize-my-hud-in-fortnite-on-mobile-a202300000016543> (checked 2026-12-29).
19. HUD Layout Tool — Fortnite Wiki. <https://fortnite.fandom.com/wiki/HUD_Layout_Tool> (checked 2026-12-29).
20. Xbox Accessibility Guideline 101: Text display — Microsoft. <https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/101> (checked 2026-12-29).
21. Xbox Accessibility Guideline 107: Input — Microsoft. <https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/107> (checked 2026-12-29).
22. Basic guidelines — Game Accessibility Guidelines. <https://gameaccessibilityguidelines.com/basic/> (checked 2026-12-29).
23. games/extract/shared/src/client/CameraMode.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/client/CameraMode.luau> (checked 2026-12-29).
24. games/extract/shared/src/client/QuestTracker.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/client/QuestTracker.luau> (checked 2026-12-29).
25. GuiService — Roblox Creator Documentation. <https://create.roblox.com/docs/reference/engine/classes/GuiService> (checked 2026-12-29).

Checks skipped: live testing on an Android phone or Xbox; rendered screenshot checks for overlap; controller tests for prompts and stick clicks.
