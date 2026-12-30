# 27 — Cross-platform UI design system

**Target file:** `docs/research/27-cross-platform-ui-design-system.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

## Summary

Extend the existing dark, icon-first Rifters style rather than replacing it. Define one set of components in `UiTheme.luau` and `client/Ui.luau`, and measure minimum text and touch sizes after all scaling. Use the same navigation on phone, Xbox and PC, with layout and hints changing to fit the screen and input. Start reworking existing screens only after the system builds merge (D314).

## 1. Current foundation

Checked against Rifters main `1feef6d`, Game Bible rev 67 [1, 2, 3]. D32 puts palette, type, radius and spacing tokens in `shared/UiTheme.luau`. The style guide defines a dark palette, 4/8/12/16 spacing, 10 px panel corners, 8 px control corners and slot sizes of 64 on phones, 72 on tablets and PC, and 88 on TV [4]. `client/Device.luau` applies safe areas and scale; `client/Nav.luau` manages controller focus.

Research 25 found that some text and controls shrink below their intended minimum after scaling, several raid overlays sit outside the shared safe frame, and a few controls differ in behaviour [5]. This report also uses the reference patterns in research 26 [5]. Keep the existing palette and shape tokens. All new values below are proposals.

## 2. Layout rules and breakpoints

Choose layout from available space and input behaviour from the current input mode. A PC player can connect a controller, and a tablet can be wider than a small laptop window. Roblox recommends responding when the preferred input changes [6].

| Layout | Proposed condition, using usable area after insets | Arrangement |
|---|---|---|
| Compact landscape | Height below 500 px or width below 800 px. Base case: the Bible's 1024×473 phone | One content column. Item details replace the list or grid and return to it. |
| Medium | Width 800–1279 px and height at least 500 px | List or grid with details beside it when the content area is at least 640 px wide; otherwise compact arrangement. |
| Wide | Width at least 1280 px and height at least 500 px, on a non-TV display | Two panes, with the menu capped at 1120 px wide and centred. |
| TV | `GuiService` reports a ten-foot interface; takes priority over the other layouts | Two panes if both fit at console text sizes; otherwise one pane. Larger type and focus outlines. |

Console scale remains 1.25–1.5× before any player adjustment, as Bible 9 requires. Keep the existing phone HUD scaling, but stop it from reducing text or interactive targets below their floors.

- **Phone:** landscape first. Keep portrait unsupported unless a later decision adds it. Put Character and View at the top right of the raid HUD and use the eight action buttons of D222. Vanish occupies a skill slot (D243).
- **Xbox:** reserve space for the gear button and controller hints. Use directional focus for every action.
- **PC:** allow hover previews, right-side panels and scrolling with the wheel. Keep menus readable at narrower window sizes by switching to the corresponding smaller layout. Follow D260: left click hits, right-drag turns the camera, E is Use. Do not let clicks on UI pass through to an attack.

Every menu has a header, optional tabs, one scrolling content area and an optional fixed footer. One main panel is open at a time. A confirmation dialog may sit above it as the only additional panel.

## 3. Safe areas

Use `CoreUISafeInsets` for every interactive layer. Roblox recommends this setting for interactive UI because it avoids top-bar controls and screen cutouts [7]. Only non-interactive full-screen effects, such as the loading backdrop and damage edge, may extend beyond it.

- **Phone:** additionally exclude the Roblox jump button, the move-stick zone and the action cluster from HUD elements. Mirror HUD control reservations in left-handed mode. Keep an 8 px gap between neighbouring touch targets.
- **Phone modal menus:** hide the touch cluster while a full modal menu is open, and let the menu use the central safe area, up to 80% of screen height as in the current style guide. If the owner prefers to keep today's rule, preserve the narrower rectangle between the controls; see question 1.
- **Xbox:** keep every panel, label and overlay inside a 5% title-safe margin on each side. Apply the same margin when a PC player uses a controller, matching current `InputMode.safeMarginFor`.
- **All layers:** create every HUD and menu through the shared device helper. Recalculate on viewport, input, settings and handedness changes.
- **Shared raid HUD zones:** top left for minimap and quest information; top centre for timer and notices; top right for Character, View and settings access; bottom centre for meters, class resource and cooldowns. If two notices compete, danger wins over extraction, extraction over other warnings, and other warnings over ordinary messages. Keep one caption at a time.

## 4. Text and accessibility

The following proposed sizes are final logical screen pixels after scaling.

| Text role | Phone and PC | Xbox |
|---|---|---|
| Title | 18–24 | 26–32 |
| Body, buttons, item names | 14–18 | 20–24 |
| Caption, counts | 12–14 | 18–20 |
| Big moment | 24–40 | 32–48 |

Prefer fixed sizes that wrap or expand over repeatedly shrinking text. Long names may truncate to two lines only when the full name is available in the detail view.

**Text size (D262).** Offer Standard, Large and Extra Large, proposed multipliers 1, 1.15 and 1.3. Preserve the minimums above. Increase row heights and scrolling with text; never shrink text back down to preserve a fixed row count. The Character Menu and Codex keep six entries per page (spec 9); with larger text, allow that page to scroll.

**Reduced motion (D262).** Offer Off and On, default Off, as a player setting separate from graphics. Automatic reduction on minimal graphics remains active even when this setting is Off. When either applies, remove slides, squash, pulsing, camera shake and looping skill previews. Show a static preview image or the existing text-and-icon fallback (D267). Keep warnings understandable through words, shapes and captions.

Save both settings through the existing settings remote, with defaults for older profiles. Keep subtitles on by default, the existing vibration setting and Popups Full / Reduced / Off. Add the D62 button-opacity control, 40–100%, default 70%. Keep Medium as the phone graphics default (D254).

**Contrast.** Use 4.5:1 as the target for normal text and 3:1 for essential control boundaries and focus indicators [8, 9]. Current Text on opaque Ink is 16.41:1 and dim Text on Ink is 6.80:1. With the current 0.35 panel transparency, dim text over an illustrative white background falls to 2.12:1 under an sRGB blend. Proposed change: make reading panels and dialogs opaque. Allow decorative HUD surfaces to remain partly transparent, but put essential text on an opaque backing. On opaque Surface, dim text is 5.84:1.

**Markers beyond colour.** Adopt spec 9 exactly: Common dot (C), Uncommon diamond (U), Rare triangle (R), Epic star (E), Legendary hex/crown (L) [3]. Show quality beside rarity in gear details and extraction readout (D248). Mark selected tabs with an underline, selected chips with a check mark, locked items with a lock and a reason, and unread items with the word New or a count. Show upgrades with + and − signs.

## 5. Gamepad focus and Back

| Event | Proposed behaviour |
|---|---|
| Open a menu | Focus the first visible, usable content item. For a destructive confirmation, focus Cancel. |
| Move within a menu | D-pad or stick moves in reading order through four regions: tabs, filters, content, footer. Stay inside the active panel. |
| Switch tabs | LB / RB moves to the adjacent tab and wraps. Restore that tab's last selected item, or choose its first item. |
| Select | A activates. Disabled controls that explain a locked feature remain focusable so the player can read the reason. |
| Back | B closes the top layer only: tooltip or dialog, then detail view, then the main menu. |
| Close | Restore focus to the opener. If it no longer exists, focus the nearest remaining item. |
| Scroll | Focused items scroll fully into view, including their focus outline. |

Use the existing green focus outline, proposed at 3 px on TV and 2 px elsewhere, and distinguish it from an equipped or selected item by an outer ring. Remove hidden panels from the focus stack. Freeze world actions while a menu is open and restore them when it closes, as Bible 9 already requires.

Hub Y opens the Character Menu (D261). Raid Y opens the Character Menu's Inventory view once the bag is unified; until then it opens the bag. Preserve Start and Select for Roblox. Show hints for the current input, including keyboard and mouse hints for PC, and take every hint from `shared/Controls.luau`. PC panels also need a visible Back or Close button.

## 6. Component kit

Sizes are proposed minimum rendered pixels unless noted. Existing values are retained where they already meet the rules. Build components from existing tokens; icons keep text fallbacks.

| Component | Phone | Xbox | PC | Behaviour |
|---|---|---|---|---|
| Panel | 12 px padding | 16 px padding | 12–16 px padding | Header, scrolling body, fixed footer; dividers instead of nested boxes |
| Tabs | 44 px high, scroll if needed | 56 px high | 44 px high | Icon and short caption; selected underline |
| Buttons | 44×44 minimum; primary 48 high | 56 high, at least 56 wide | 40 high minimum; 44 when the layout is shared | One primary action per view; state shown by words or icon |
| Toggle | Whole row at least 44 high | Whole row at least 56 high | Whole row at least 40 high | Keep 48×28 visual track on phone; the entire row activates it |
| List row | 44–64 high | 56–72 high | 40–56 high | Grows with text; descriptor on left, value or action on right |
| Item grid | 64 slots | 88 slots | 72 slots | Keep existing 6 px gap between separate slots; each slot is itself a full-size target |
| Filter chip | 44 high hit area | 48 high | 36 high | Public tags only; multiple filters combine as specified by the feature; include Clear |
| Status chip | 28 high, grows with text | 36 high, grows with text | 28 high | Non-interactive; icon and value |
| Tooltip / detail | Tap to open detail view | Focus or A shows details | Hover after 0.3 s; click pins | Never require hover; hide advanced stats by default where D266 applies |
| Toast | One line, up to two at large text | Same | Same | Proposed 3 s for ordinary messages; queue up to three; preserve critical warnings |
| Progress bar | Keep 6 px track | 8 px track | Keep 6 px track | Icon or label plus numeric value; never colour alone for danger |
| Dialog | Up to 360 wide | Up to 560 wide | Up to 440 wide | Plain consequence, Cancel and a verb naming the action; B cancels |

The grid gap is a small exception to the main spacing scale and can remain because existing grids use it. If the renderer cannot enlarge hit areas independently, use the larger gap.

## 7. Performance

Roblox recommends testing on a low-end baseline device [10]. Rifters memory targets must come from baseline device tests (D255). The following are proposed initial budgets, not measured current usage.

| Measure | Proposed phone target |
|---|---|
| UI instances across the active HUD | 400 or fewer |
| UI instances in one open menu | 600 or fewer |
| Total UI instances, including hidden ones | 1,200 or fewer |
| Item slot | 10 instances or fewer, including rarity marker and count |
| Additional UI memory | Record open-versus-closed memory on the baseline phone; set the limit from that baseline |
| Menu opening | Under 150 ms at Medium graphics |
| Animated skill preview | One at a time; none on minimal graphics |

For example, 24 item slots at 10 instances each use 240 instances. Build menus when first opened, reuse rows and slots when pages change, and destroy closed heavy previews. Keep popup limits from `shared/PopupRules.luau`: in Full mode, three damage popups and two XP popups; in Reduced mode, one of each. Update HUD values on change or through existing timers, without rebuilding whole trees every frame. Avoid large transparent overlapping layers.

Test by opening and closing each menu repeatedly on a low-end Android phone and recording instance counts and memory. A count that keeps growing indicates retained instances or connections.

## 8. Conflicts found

- The style guide says the whole toggle row is a 44 px target; current settings code attaches activation to the 48×28 toggle itself.
- The style guide lists typography minimums of 10 and 12, while `UiTheme.luau` contains caption 9 and body 11. Neither set accounts fully for phone HUD downscaling.
- The style guide and D32 say panels never overlap touch controls. Letting full modal menus use more space would change that presentation rule and needs owner approval. The recommended option preserves those areas during gameplay.
- Spec 9 specifies six entry rows per page. Larger text may require scrolling within a page; keep the page's data and let the content scroll unless the owner chooses another pagination rule.
- The style guide still describes six raid action buttons; D222 sets eight. D222 wins.
- Current reduced motion depends on graphics quality. D262 requires a separate accessibility setting.
- Research 25 proposed panel transparency of 0.15 or less. This report recommends opaque reading panels, which simplifies contrast checks. The stricter proposal here supersedes that earlier proposal only if adopted.
- Bible 9's older Y description is superseded by D261.

## 9. Recommendations and handoff

| Priority | Recommendation |
|---|---|
| 1 | Adopt post-scaling text and touch minimums and extend existing shared tokens. |
| 2 | Move all layers into one safe-area and layout helper. |
| 3 | Add saved text-size and reduced-motion settings. |
| 4 | Standardise panel, tab, item and dialog components, including focus behaviour. |
| 5 | Migrate screens after system builds merge, measuring performance before and after. |

Spec 10 should adopt the breakpoint table, safe-area rules, final-size minimums, accessibility settings, focus and Back rules, component sizes and performance checks. It should verify each screen at 1024×473 and at smaller phone sizes, on Xbox within the TV-safe area, and on PC at narrow and wide windows, at every text-size setting.

## 10. Open questions for the owner

1. **Phone modal width:** A (recommended): hide touch controls while a full menu is open and widen the menu. B: keep current menus between touch controls. C: widen only Character Menu. D: let the player choose.
2. **Panel opacity:** A (recommended): opaque reading panels and dialogs. B: mostly opaque panels at 0.10 transparency. C: keep current transparency and add an optional contrast setting. D: keep current appearance.
3. **Text-size options:** A (recommended): three presets. B: two presets. C: a continuous slider. D: follow Roblox accessibility preferences where available, with a manual override.

## Sources

1. Rifters Game Bible, rev 67. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/docs/GAME_BIBLE.md> (checked 2026-12-30).
2. Rifters decision log. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/games/extract/docs/DECISIONS.md> (checked 2026-12-30).
3. Rifters specifications. <https://github.com/systematic-creator/rifters/tree/1feef6db1eb630449bed3de71cce6d52411e8930/docs/specs> (checked 2026-12-30).
4. Rifters UI style guide. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/games/extract/docs/ui-style.md> (checked 2026-12-30).
5. Rifters research directory; reports 25 and 26 are companion proposals prepared for this directory. <https://github.com/systematic-creator/rifters/tree/main/docs/research> (checked 2026-12-30).
6. Roblox Creator Hub, Cross-platform development. <https://create.roblox.com/docs/projects/cross-platform> (checked 2026-12-30).
7. Roblox Creator Hub, On-screen UI containers. <https://create.roblox.com/docs/ui/on-screen-containers> (checked 2026-12-30).
8. W3C, Understanding Contrast (Minimum). <https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html> (checked 2026-12-30).
9. W3C, Understanding Non-text Contrast. <https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html> (checked 2026-12-30).
10. Roblox Creator Hub, Design for performance. <https://create.roblox.com/docs/performance-optimization/design> (checked 2026-12-30).

Checks skipped: on-device checks on phone, Xbox and PC; live UI instance, memory and opening-time measurements; rendered contrast over actual game scenes.
