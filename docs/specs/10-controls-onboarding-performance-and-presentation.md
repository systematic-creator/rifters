# Rifters spec 10: Controls, onboarding, performance and presentation

**Status:** Approved by the owner on 2026-12-30, 6:58 AM AKST (D408, Game Bible rev 70), with the D404 UI defaults. The owner answered O1 to O3: Quick Search gets a different PC key and a different controller button, and the phone button shows only next to a searchable container. The lead defaults are hold **Left Alt** on PC and **hold RB + X** on controller (D408).
**Date:** 2026-12-30 · **Checked against:** Game Bible rev 68 on main, decisions D1 to D397, plus D398 to D408
**Scope:** The final control map for PC, controller and touch, including Quick Search; the Settings menu with control and UI preferences; the shared results record and readout entry points; layout breakpoints, safe areas, text and touch minimums, contrast and markers; gamepad focus and Back; the component kit; the screen inventory and navigation for specs 1 to 9 and 11; the 18 UI issues from research 25 as fix items; onboarding presentation; UI performance budgets; and acceptance checks.

*Sources: D25, D26, D32, D36, D45, D58, D62, D65, D81, D94, D96, D169, D177, D208, D219, D222, D223, D243, D248, D249, D254, D255, D260, D261, D262, D265 to D271, D280, D285, D314, D360, D377, D379, D388, D392, D398 to D404; [spec 04](04-progression.md) §12; [spec 06](06-combat-raids-and-loss-protection.md) §22; [spec 09](09-extraction-readout-and-codex.md) §3; [research 14](../research/14-controls-and-ui-phone-xbox.md); [research 16](../research/16-onboarding.md); [research 25](../research/25-ui-audit-phone-xbox-pc.md); [research 26](../research/26-reference-uis-comparable-games.md); [research 27](../research/27-cross-platform-ui-design-system.md); [research 28](../research/28-screen-inventory-specs-1-9.md).*

## Reading guide

- **[fixed, Dnnn]** marks an owner decision. **Lead default** marks a recommended answer the owner accepted by not objecting (D404), which the owner can still change at sign-off.
- **Open** marked an item that needed the owner's answer at sign-off. All are answered in D408.
- Research 25 to 28 are proposals. They apply only where a decision adopts them.
- Sizes are final logical screen pixels after every scale is applied, unless a line says otherwise.

## 1. Goals and scope

Spec 10 ties together controls, onboarding, performance and presentation so phone, Xbox and PC players get the same information and the same actions, with only the layout and hints changing. It fixes the control map, the Settings menu, the results screens and the shared UI rules that the later visual rework follows (D314).

**Out of scope:** XP formulas (spec 04), loot and gear rules (spec 05), raid and loss rules (spec 06), factions (spec 07), quests (spec 08), readout and codex content (spec 09), Robux products (spec 11), Dungeon Rifts and the economy redesign, which get their own specs.

## 2. Controls today and the problems found

- **PC:** `RaidHud.luau` still binds Hit to **E**, and container prompts also use E. D260 says left click hits, right-drag turns the camera and E is Use. `Controls.luau` still lists Hit as E.
- **Controller:** the flashlight is still on LB and skills on hold RB, contrary to D45 and D58. Hub Y still opens the top menu row instead of the Character Menu (D261).
- **Touch:** D222 sets eight raid action buttons with Character and View at the top right. Current code registers 11 touch actions for eight right-hand cells, so three get no position, depending on registration order.
- **Quick Search** (spec 06 §22.2, lead default D379) used hold **C** on keyboard and hold **D-pad Down** on controller. C is Dodge, and D-pad Down is the camera toggle (D223), so both clashed (research 28 §7).

## 3. Control map

### 3.1 Bindings by input

| Action | PC | Controller | Touch |
|---|---|---|---|
| Hit | Left click (D260) | RT | Hit button |
| Use / Search | E, hold (D260) | X, hold | Tap and hold the prompt |
| **Quick Search** | Hold **Left Alt** (lead default, D408) | **Hold RB + X** (lead default, D408) | Separate **Quick Search** touch button, shown only next to a searchable container in the Use button's place (D399, D408) |
| Run | Left Shift | LT (hold); L3 also runs today | Run control |
| Light | F | LB today; planned L3 (D58) | Light button |
| Dodge | C | B in the world | Dodge button |
| Drop | G | RS click | Drop action in the bag |
| Bag / Character Menu | B | Y (hub: Character Menu, D261) | Character button, top right (D222) |
| Skills | Q / R / Z / X (D62) | Hold LB layer, planned (D45); today hold RB | One Skills button and fan (D62) |
| Map | M | Map action | Map tap |
| Crouch / Vanish | Left Ctrl / T | Stealth controls | Stealth buttons |
| Camera toggle | V or wheel | D-pad Down (D223) | View button, top right (D222) |
| Quest tracker | Tracker card | D-pad Left held | Compact card |

The Quick Search bindings replace C and D-pad Down from spec 06 §22.2 (D399), and D408 replaces D399's F and D-pad Left.

### 3.2 Binding items (resolved at sign-off, D408)

- **O1. F is already the flashlight on PC.** `Controls.luau` and `RaidHud.luau` bind Light to F, and a test (`47-store-panel-overscan.spec.luau`) checks that binding. Holding F for Quick Search would clash with the flashlight. *Resolved (D408):* the owner keeps F as the flashlight and gives Quick Search a different key. *Lead default:* hold **Left Alt**. It is unbound in the live code, sits next to the Space bar for the left thumb, and no planned system or Settings option reserves it.
- **O2. D-pad Left is already the raid quest tracker on controller.** `QuestTracker.luau` expands the tracker while D-pad Left is held, and LB / RB page it while held. Research 28 lists keeping that expansion. Holding D-pad Left for Quick Search would clash. *Resolved (D408):* the owner keeps D-pad Left as the quest tracker and gives Quick Search a different button. *Lead default:* **hold RB + X**, on the hold-RB utility layer (D223). RB + L3 is crouch, RB + Y is Vanish and RB + R3 is the map; RB + X is unused. X alone stays Search. D-pad Right and D-pad Up are avoided because earlier Xbox playtests showed D-pad directions clashing with console UI navigation. D-pad world actions are also an exception to Bible 9's rule that the D-pad has no world action, as D223 already allows for the camera toggle.
- **O3. The phone Quick Search button and the eight-button layout.** D399 adds a separate Quick Search touch button, which replaces spec 06 §22.2's "no new phone action button". The cluster already has 11 registered actions for eight cells (issue 2). *Resolved (D408, owner chose A):* the Quick Search button appears only while the player is next to a searchable container, in the place of the Use prompt's touch button, so it does not take a permanent cell. If sys_owner wants it always visible, the layout fix for issue 2 must free a cell.

### 3.3 Rebinding (D403)

- Settings lets players rebind actions **per platform**: keyboard keys on PC, controller buttons on console, and touch button positions and sizes on phone.
- A rebind cannot use Start or Select, which belong to the Roblox menu. A rebind that would put two actions that are active at the same time on one input is refused with a short message.
- **Reset to defaults** restores the map in §3.1 for that platform.
- Rebinds are saved per player through the existing settings remote. Older profiles get the defaults.

## 4. Settings menu (D403)

Settings opens from the hub Character Menu, the raid bag's gear and the gear button, as today. It gains control and UI preferences, grouped into tabs: **Controls**, **Display**, **Touch**, **Camera** and **Accessibility**. Every change previews at once.

| Setting | Options | Rule |
|---|---|---|
| Rebinding | Per platform (§3.3) | D403 |
| Text size | Standard, Large, Extra Large (multipliers 1, 1.15, 1.3) | D262, D403; three presets (research 27 Q3 A). Rows grow with text; text never shrinks back. |
| HUD size | Existing scale | On consoles the Bible range of 1.25 to 1.5 stays the floor; players can only make the HUD larger (D403, research 25 Q2 A). Fixes issue 18. |
| Touch button size | Existing `buttonScale` | Never below the 44 px touch floor after scaling |
| Touch layout | Right-handed or left-handed (existing) | Mirrors the control reservations too |
| Button opacity | 40 to 100%, default 70% | D62 |
| Camera sensitivity | Low to high, separate for touch, mouse and controller | D403; new setting, default matches today's camera |
| Reduced motion | Off or On, default Off | D262; separate from graphics. Minimal graphics still reduces motion. |
| Existing settings | Popups, vibration, button hints, brightness, subtitles, colour-blind markers | Kept as they are |

- Older profiles get defaults for new settings. Settings save through the existing settings remote, with no extra DataStore writes.
- Phone rows are at least 44 px high after scaling, and the whole toggle row activates the toggle (issue 5).

## 5. Results screens and the shared record (D398)

- **One shared record.** The server writes one raid result record per player when a raid ends. It holds the latest raid result, success or failure, and the latest successful extraction. Both are kept until a newer result of the same kind replaces them.
- **Latest raid, including failures:** opened from the Character Menu (spec 04 §12). A failure shows what was lost and any skill XP kept, with no character XP.
- **Last successful raid:** opened from the hub **Last Raid** button (spec 09 §3, D360). A failed raid never replaces it.
- **Codex unlocks** from the raid show in the readout through the shared record (spec 09 §3), which settles spec 04 §12's "not repeated here".
- The readout opens once automatically on hub return when there is an unviewed result, as D360 says. It reads server-written results only.
- *Lead default (D404):* a failed raid's result shows **one short tip based on the recorded cause**, without gore (research 26 Q3 A).
- Save size: the shared record stays within about twice spec 04's 600 bytes for one result, and the codex keys stay within spec 09's caps.

## 6. Layout, safe areas and sizes (research 27)

### 6.1 Breakpoints

| Layout | Condition, usable area after insets | Arrangement |
|---|---|---|
| Compact landscape | Height below 500 px or width below 800 px; base case 1024×473 phone | One content column; item details replace the list and return to it |
| Medium | Width 800 to 1279 px, height at least 500 px | List with details beside it when the content area is at least 640 px wide; otherwise compact |
| Wide | Width at least 1280 px, height at least 500 px, not a TV | Two panes; menu at most 1120 px wide and centred |
| TV | Ten-foot interface; takes priority | Two panes if both fit at console text sizes; otherwise one pane |

Layout follows available space; input behaviour follows the current input mode.

### 6.2 Safe areas

- Every interactive layer uses `CoreUISafeInsets`. Only non-interactive full-screen effects may extend beyond it.
- **Phone:** also keep clear of the jump button, the move-stick zone and the action cluster during play, mirrored for left-handed mode, with an 8 px gap between touch targets.
- **Phone full menus (D400):** while a full menu is open, the touch controls are hidden and the menu may widen into the central safe area, up to 80% of screen height. This amends the rule that panels never overlap touch controls; during play that rule still holds.
- **Xbox:** every panel, label and overlay stays inside the 5% title-safe margin, including the class cooldown strip, stealth status and Rift Challenge line (issue 8).
- **Raid HUD zones:** top left minimap and quests; top centre timer and notices; top right Character, View and settings; bottom centre meters, class resource and cooldowns. When notices compete: danger, then extraction, then other warnings, then ordinary messages. One caption at a time.

### 6.3 Text and touch minimums

| Text role | Phone and PC | Xbox |
|---|---|---|
| Title | 18 to 24 | 26 to 32 |
| Body, buttons, item names | 14 to 18 | 20 to 24 |
| Caption, counts | 12 to 14 | 18 to 20 |
| Big moment | 24 to 40 | 32 to 48 |

- Touch targets are at least 44×44 on phone after scaling. Console text keeps the 18 floor.
- Prefer wrapping or taller rows over shrinking text. A long name may truncate to two lines only if the detail view shows it in full.

### 6.4 Contrast and markers

- *Lead default (D404):* **reading panels and dialogs are opaque** (research 27 Q2 A). Decorative HUD surfaces may stay partly transparent, but essential text sits on an opaque backing. Target 4.5:1 for normal text and 3:1 for control edges and focus outlines.
- Rarity markers follow spec 09: Common dot, Uncommon diamond, Rare triangle, Epic star, Legendary hex or crown. Quality shows beside rarity (D248). Selected tabs get an underline, selected chips a check mark, locked items a lock and reason, unread items the word New or a count.
- *Lead default (D404):* items get a **protection marker** that blocks selling and salvaging until removed (research 26 Q2 A).

## 7. Gamepad focus and Back

| Event | Behaviour |
|---|---|
| Open a menu | Focus the first visible, usable item. A destructive confirmation focuses Cancel, except where an approved spec says otherwise (spec 03 §12 prestige keeps its confirm-step focus). |
| Move | D-pad or stick moves in reading order through tabs, filters, content and footer, inside the active panel |
| Tabs | LB / RB moves to the next tab and wraps, restoring that tab's last item |
| Select | A activates. Disabled controls that explain a lock stay focusable. |
| Back | B closes the top layer only: dialog, then detail view, then menu |
| Close | Restore focus to the opener, or the nearest remaining item |

The green focus outline is 3 px on TV and 2 px elsewhere. World actions freeze while a menu is open. Hints follow the current input, including PC keys, and come from `shared/Controls.luau`. PC panels have a visible Close button.

## 8. Component kit

| Component | Phone | Xbox | PC |
|---|---|---|---|
| Tabs | 44 high | 56 high | 44 high |
| Buttons | 44×44 minimum; primary 48 high | 56 high, at least 56 wide | 40 high minimum |
| Toggle row | 44 high | 56 high | 40 high |
| List row | 44 to 64 high | 56 to 72 high | 40 to 56 high |
| Item grid slot | 64 | 88 | 72 |
| Filter chip | 44 high hit area | 48 high | 36 high |
| Dialog | up to 360 wide | up to 560 wide | up to 440 wide |

- One tabbed menu shell: header, tabs, one scrolling content area, fixed footer. One main panel at a time, plus at most one confirmation.
- Filter chips use public tags only, with Clear. No typed search (Bible 10).
- *Lead default (D404):* on phone, item details open as a **full detail view** that replaces the grid and returns to the same position (research 26 Q1 A). Wider screens show details beside the grid.
- Gear inspection scrolls when its content is long (issue 12).
- Every action works without hover or dragging.

## 9. Screen inventory (research 28)

| Screen | State | Entry | Notes |
|---|---|---|---|
| Loading | Existing | Automatic | Keep safe content and backdrop |
| Hub HUD | Changed | Automatic | Xbox Y opens the Character Menu (D261) |
| Tutorial and skip confirmation | Changed | Automatic or replay | Hints match input; initial focus on "Keep going" (issue 17) |
| Class pick | Changed | Dais or after tutorial | Advanced stats behind a toggle (D266); hints match input |
| Stash and Materials tab | New tab | Hub stash or Personal Realm Stash | *Lead default (D404):* separate Materials tab inside the shared stash (D249) |
| Trader and general shop | Changed | Hub menu or stations | Quality and rarity on gear |
| Faction panel | Changed | Faction menu or booth | One column on phone |
| Blacksmith | Changed | Hub Blacksmith | Salvage, Craft, Upgrade |
| Quality enhancement confirmation | New | Blacksmith | All outcomes as words and numbers |
| Alchemy | New | Hub Alchemy table | Reuses the recipe layout |
| Personal Realm and management | New | Rift Anchor | Visitors read-only |
| Personal Realm Craft station | New | Craft station | Shows why a recipe is locked |
| Prestige | New | Personal Realm or Character Menu | Preview, bonus, confirm as separate steps |
| Salvage bench and exchange | Changed | Hub bench | Visible confirmation |
| Quest and contract board | Changed | Hub board | 10 contracts (D385) |
| Convergence | Changed | Hub prompt | Own-FP unlock (D382) |
| Ready-Up and Drop Select | Changed | Central Rift Portal | Deferred party controls stay hidden until parties ship (D220) |
| Region lock, tier and queue notices | New | Hub return, region or queue | One at a time |
| Free Rewards and daily login | Reserved entry | Hub | D388, D392; no new HUD buttons |
| Settings | Changed | Hub menu, raid bag, gear | §4 |
| Character Menu: Character, Loadout, Inventory, Skills, Codex | Changed or new | Character button, hub Y | *Lead default (D404):* stash, loadout and bags merge into the Character Menu |
| Raid HUD and touch controls | Changed | Automatic | Eight buttons, Character and View top right (D222) |
| Container search and loot | Changed | Near a container | Search and Quick Search (§3) |
| Minimap and full map | Changed | Map action | Locked borders shown |
| Quest tracker | Existing | Automatic | D-pad Left held (D408) |
| Raid result and extraction readout | Changed or new | Automatic, Character Menu, Last Raid | §5 |
| Level-up and title notices | Existing | Automatic | Inside safe areas |

**Character Menu in raids** (*lead default*, D404): the raid bag opens the same Character Menu on Inventory, with hub-only actions disabled (research 25 Q2 A).

**Hub return notice order:** region lock notice, then the readout, then ordinary notices.

## 10. UI issues from research 25, as fix items

| # | Severity | Issue | Fix |
|---|---|---|---|
| 1 | High | PC Hit still on E, shared with prompts | Left click hits, E is Use (D260) |
| 2 | High | 11 touch actions for eight cells; Character and View not top right | Fit D222's eight buttons; the Quick Search button shows only next to a container (D408) |
| 3 | High | Old controller flashlight on LB and skill layer | L3 flashlight (D58), hold LB skills (D45) |
| 4 | High | Results lack the extraction readout | Shared record and readout (§5, D398) |
| 5 | High | HUD scaling shrinks some buttons below 44 px | Touch floors after scaling (§6.3) |
| 6 | Medium | No text-size, reduced-motion or button-opacity settings | Settings (§4) |
| 7 | Medium | Small text shrinks further with HUD scale | Text floors after scaling |
| 8 | Medium | Raid overlays outside the TV-safe layout | Shared safe-area helper (§6.2) |
| 9 | Medium | Translucent panels lose contrast | Opaque reading panels (§6.4) |
| 10 | Medium | Hub Y opens the top menu row | Y opens the Character Menu (D261) |
| 11 | Medium | Stash and raid bag separate from the Character Menu | Merge (§9) |
| 12 | Medium | Gear inspection popup does not scroll | Scrolling detail view |
| 13 | Medium | Slots rely on rarity colour | Rarity markers (D280) |
| 14 | Medium | Deferred party controls drawn in Ready-Up | Hide until parties ship (D220); check server gates |
| 15 | Low | Class pick title shows "LB / RB" on every platform | Hints match input |
| 16 | Low | Hint fallback glyphs below the console floor | Text constraint on hints |
| 17 | Low | Skip confirmation starts on "Yes, skip" | Start on "Keep going" |
| 18 | Medium | HUD setting lowers console scale below 1.25 | Console floor kept, larger only (§4) |

The visual rework of existing screens starts only after the system builds merge (D314). New screens built before then still meet the safe-area, touch, focus and text rules.

## 11. Onboarding presentation

- The hub tour stays shorter (D265). The tutorial raid comes before the mandatory class pick (D65), which waits for the new hub (D219).
- Later systems are taught by delayed hints, not locked access (D270); optional guide quests give refreshers (D271).
- Tutorial and hint text follows the current input on each platform, including PC keys.
- Skipping the tutorial gives the starter kit only (D269); replays give loot once a day (D268).

## 12. Performance

Proposed initial phone budgets from research 27, to be confirmed on a baseline device (D255):

| Measure | Proposed phone target |
|---|---|
| UI instances across the active HUD | 400 or fewer |
| UI instances in one open menu | 600 or fewer |
| Total UI instances, including hidden | 1,200 or fewer |
| Item slot | 10 instances or fewer |
| Menu opening | Under 150 ms at Medium graphics |
| Skill preview | One animated preview at a time; none on minimal graphics |

Build menus on first open, reuse rows and slots, and destroy closed heavy previews. Keep the popup caps (D96). Phone graphics default to Medium (D254).

## 13. Open questions, answered at sign-off (D408)

1. **O1, Quick Search on F:** F is the PC flashlight. A (recommended): move the flashlight to another key and keep Quick Search on F. B: keep the flashlight on F and give Quick Search another key (owner, applied; lead default Left Alt, D408). C: keep F for both, with Quick Search only while a container prompt shows.
2. **O2, Quick Search on D-pad Left:** D-pad Left held expands the quest tracker. A (recommended): move the tracker expansion to another input and keep Quick Search on D-pad Left. B: keep the tracker on D-pad Left and give Quick Search another button (owner, applied; lead default hold RB + X, D408). C: Quick Search on D-pad Left only while a container prompt shows, tracker otherwise.
3. **O3, phone Quick Search button:** A (recommended): shown only next to a searchable container, in the Use prompt's place (owner, applied, D408). B: always visible, which needs a freed cell in the eight-button layout.
4. **Lead defaults (D404):** confirm or change the opaque panels, Materials tab, merged Character Menu, phone detail view, protection marker, failure tip and in-raid Character Menu.

## 14. Concerns

- **Binding clashes:** resolved by D408 (§3.2).
- **Controller dependency:** hold RB is the skill layer in today's code. Hold RB + X for Quick Search works only after skills move to hold LB and the flashlight to L3 (D45, D58; issue 3), so the controller binding builds after that move. Vanish on RB + Y stays until the Vanish slot version ships (D243).
- **Touch crowding:** adding a Quick Search button to a cluster that already overflows needs the layout fix first.
- **Save growth:** the shared results record stores two results; keep it bounded (§5).
- **Device checks:** no phone, Xbox or PC device test was run for this draft. Sizes are calculated, not measured.

## 15. Cross-check

| Decision | Where handled |
|---|---|
| D222 eight phone buttons; D62 touch skills | §2, §3, §10 |
| D260 PC controls; D261 hub Y | §3, §10 |
| D45, D58, D223 controller layers and camera | §3 |
| D262 text size and reduced motion | §4 |
| D398 results record | §5 |
| D399 Quick Search bindings | §3 |
| D400 phone full menus | §6.2 |
| D403 Settings preferences | §3.3, §4 |
| D404 UI lead defaults | §5 to §9 |
| D208, D360 readout | §5 |
| D314 rework after system builds | §10 |

Research 29's final encounter and research 30's example popup belong to the Dungeon Rifts spec, not this one; D405 records that the elite ending wins, and D407 sets dungeon XP.

## 16. Build listings

Posted after the owner's sign-off (D408).

Checks skipped: phone, Xbox and PC device tests; measured UI instance counts and memory; economy simulation (no economy change).
