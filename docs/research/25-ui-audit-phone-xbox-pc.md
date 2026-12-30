# 25 — UI audit: current Rifters screens on phone, Xbox and PC

**Target file:** `docs/research/25-ui-audit-phone-xbox-pc.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

## Summary

The shared UI foundation works well: dark tokens, slot grids, shared safe-area handling and a controller focus stack. Several newer overlays and older bindings sit outside that foundation. The biggest gaps are the old PC and controller bindings, the raid results screen, and small text and controls on phones. Keep the shared foundation and fix these in the later UI rework, after the system builds merge (D314).

## 1. Basis

This is a static audit of Rifters main `1feef6d`, Game Bible rev 67 [1, 2, 3]. Calculated sizes multiply source dimensions by HUD scale. They are estimates, not device measurements. Contrast calculations use an illustrative sRGB blend of the panel colour over a background; actual Roblox blending should be checked on screen. Everything under recommendations is a proposal.

Paths below refer to `games/extract/`. `client/` and `shared/` are under `shared/src/`.

## 2. Current screens and HUD elements

| Area | Screen or element | Built by |
|---|---|---|
| Loading | Map loading card; full-screen backdrop | `client/LoadingScreen.luau` |
| Hub | Credits and level pills, squad status, toasts, top menu row | `client/HubHud.luau` |
| Hub | Stash, loadout and last-raid summary; trader; general shop | `client/HubHud.luau`, `client/InventoryGrid.luau` |
| Hub | Item grids, gear inspection popup, drag preview | `client/InventoryGrid.luau` |
| Hub | Character Menu: Character, Loadout, Inventory, Skills | `client/CharacterSheet.luau`, `shared/CharacterMenuModel.luau` |
| Hub | Faction shop, faction selling and faction quests | `client/FactionPanel.luau` |
| Hub | Blacksmith: Salvage, Craft, Upgrade | `client/BlacksmithPanel.luau` |
| Hub | Separate salvage bench | `client/SalvagePanel.luau` |
| Hub | Contract board | `client/ContractBoard.luau` |
| Hub | Convergence | `client/EvolutionPanel.luau` |
| Hub | Class pick | `client/ClassPickPanel.luau` |
| Queue | Delve / Ready-Up, party roster, invites, fill queue | `places/hub/src/client/ReadyUpPanel.luau`, started by `ReadyUpBoot.client.luau` in the same folder |
| Queue | Squad Drop Select | `client/DropSelect.luau` |
| Hub and raid | Settings | `client/SettingsPanel.luau` |
| Hub and raid | Tutorial card, skip confirmation, raid tips, guidance markers | `client/Guide.luau` |
| Hub and raid | Controller hints | `client/Hints.luau`, `client/Nav.luau` |
| Hub and raid | Level-up banner, hub level card, title notice | `client/LevelBanner.luau`, `places/hub/src/client/HubLevelCard.client.luau`, `client/TitleNoticeBoot.client.luau` |
| Raid | Timer, weapon, battery and stamina meters, chase warning, shared status line, extraction countdown | `client/RaidHud.luau` |
| Raid | Nearest-exit chip and rift markers | `client/RiftFx.luau` |
| Raid | Rift escalation | `client/EscalationHudBoot.client.luau` |
| Raid | Backpack and item popup | `client/RaidHud.luau`, `client/InventoryGrid.luau` |
| Raid | Touch action cluster | `client/MobileControls.luau` |
| Raid | Class resource, skill cooldowns and skill fan | `client/ClassKitClient.luau` |
| Raid | Crouch and Vanish controls and status | `client/StealthClient.luau` |
| Raid | Minimap and full map | `client/MapClient.luau`, started by `client/MinimapBoot.client.luau` |
| Raid | Quest tracker | `client/QuestTracker.luau` |
| Raid | Rift Challenge line and world visuals | `client/RiftChallengeClient.luau`, started by `client/RiftChallengeBoot.client.luau` |
| Raid | Captions | `client/CaptionsHud.luau` |
| Raid | Boss level labels | `client/BossLevelLabels.client.luau` |
| Raid | Damage and XP popups; hit and damage feedback | `client/CombatPopups.luau`, `client/HitFx.luau` |
| Raid | Result screen | `client/RaidHud.luau` |
| World | Personal Realm entrance and return prompts | `client/PlotRenderer.luau`, `client/PersonalRealmClient.luau` |
| World | Hub signs, booth, store and station signs and prompts | `places/hub/src/server/` (including `HubWorld.luau`, `FactionBooths.luau`, `GeneralStore.luau`, `HubBlacksmith.luau`, `HubContractBoard.luau`); local labels in `places/hub/src/client/PillarPromptLabels.client.luau` and `DaisPromptHide.client.luau` |
| World | Loot cues, objective markers and map signs | `client/LootFx.luau`, `server/QuestObjectives/`, `server/MapLoader.luau`, map `Build.luau` files |

The five map client entry points start the shared raid presentation. I found no current Codex tab, full extraction readout or standalone Personal Realm upgrade panel in the client files. Approved specs 3 and 9 cover those future screens [1, 4].

## 3. Platform findings

**Shared foundation.** `client/Device.luau` applies `CoreUISafeInsets` and a scaled safe frame. Roblox documents this inset as keeping content below the top bar [5]. A console or a player using a gamepad gets a 5% margin. `client/Nav.luau` keeps a focus stack, traps selection in modal panels, restores the previous selection on close and swaps hints. These are sound.

**Phone.** The Bible sizes against a 1024×473 landscape screen. Ignoring the top-bar inset for a simple calculation, `InputMode.hudScale` gives 473/560 = 0.845 at the default setting. Removing any top bar lowers it further, toward the 0.8 minimum. At 0.845:

- Body text with theme limits of 11–16 renders at about 9.3–13.5 px; a 9 px caption minimum becomes 7.6 px. These lower limits describe how far scaled text can shrink, not the size of every label.
- An uncompensated 44 px button becomes 37.2 px. `client/SettingsPanel.luau` still uses fixed 44 px rows and a 44 px close button, inheriting the HUD scale. Its shared toggle is 48×28 before scaling, or about 40.5×23.6 px.
- Newer panels compensate: the Character Menu and class pick counter-scale their contents. The Blacksmith and Ready-Up panels also document minimum touch sizes.
- The main touch cluster is separate from HUD scaling. It starts at 56 px on small screens and bottoms out at 44 px. Left-handed layout mirrors the controls.

D222 specifies eight phone raid action buttons, with Character and View at the top right. Current raid code registers 11 touch actions: seven from `RaidHud.luau`, two from `ClassKitClient.luau` and two from `StealthClient.luau`. The layout has only eight cells for right-handed players, so three registered actions receive no position. Which three depends on registration order. The Character Menu is mounted only by `HubHud.luau`; raids open a separate backpack. D243's replacement of separate Vanish by a skill is also still pending.

**Xbox.** Most panels dock through `shared/SafeArea.luau`. Three independent overlays use fixed offsets: the class cooldown strip is 8 px above the bottom, stealth status is 68 px above the bottom, and the Rift Challenge line is 96 px below the top. On a 1080 px TV, 5% is 54 px, so the cooldown strip sits inside the excluded bottom margin.

The console text floor is 18 before HUD scaling (D32 tokens and `InputMode.minText`), so scaled body text is reasonable by default. At 1920×1080, the player's 0.75 HUD setting lowers console scale from 1.44 to 1.08, below the Bible's 1.25–1.5 range. Hint fallback glyphs use fixed size 16 without a text constraint. The class pick title always says "LB / RB", including on touch and PC.

Hub Y still opens the top menu row instead of the Character Menu (D261). LB and RB in the hub's main panel cycle stash, trader, shop and factions. In raids the flashlight remains on LB and skills on hold RB, contrary to D45 and D58; hold RB is also the utility layer under D223. The skip-tutorial confirmation starts focus on "Yes, skip" (D25/D36 require the first visible button, so this follows current code rules, but "Keep going" would be a safer default).

**PC.** `RaidHud.luau` still binds Hit to E. Container prompts also use E, so the bindings overlap. I found no custom left-click attack or right-drag camera binding; Roblox's default camera may still respond to the mouse, which was not tested on a device. This falls short of D260. The persistent controller hint column is gamepad-only, and PC has no equivalent persistent key hints.

**Screens shared across platforms.**

- `ClassPickPanel.luau` matches D266: it shows the plain role first and hides advanced stats until toggled. Skill previews are text and icon fallbacks, consistent with the lead interpretation of D267.
- Phone graphics default to Medium on automatic quality in `shared/VisualQuality.luau`, matching D254.
- `shared/Settings.luau` saves HUD size, button size, handedness, vibration, hints, brightness, subtitles, colour-blind colours and popups. It has no separate text-size or reduced-motion setting and no button-opacity setting. Reduced motion currently means the minimal graphics tier only (D62, D262).
- The result screen says "EXTRACTED" and the loot value, or states the failure and loot loss. It does not show XP by source, individual loot, quest progress, or FP and skill gains (D208). Gear inspection names rarity in words, but ordinary grid slots mainly use rarity-coloured borders (D280).
- Ready-Up contains invite, kick and promote controls. D220 defers friend invites and parties and their kick/promote actions until after launch. Check the server gates before launch; this audit only confirms that the client can draw these controls.
- The gear inspection popup is centred on its own layer and grows with its content, without a scroll area in the inspected code. Long affix lists may clip, especially on console at larger HUD scales.

**Contrast.** Primary Text on opaque Ink is 16.41:1, and dim text is 6.80:1. Both exceed the 4.5:1 reference for normal text [6]. Panels have 0.35 transparency. Over an illustrative white background, primary text falls to 5.11:1 and dim text to 2.12:1. HUD chips have 0.50 transparency: over white, primary text is 2.80:1 and warning text is 2.08:1. Bright scenes are therefore the contrast case to test.

## 4. Problems

Severity is my assessment. High affects core play or readability across a common flow; medium affects a specific screen or setting; low is consistency.

| # | Severity | Platform | Screen | Issue | Rule or decision |
|---|---|---|---|---|---|
| 1 | High | PC | Raid HUD, prompts | E still hits, and prompts also use E | D260 |
| 2 | High | Phone | Raid touch cluster | 11 actions registered; eight right-hand cells; Character and View not at top right | D222, D62, D243 |
| 3 | High | Xbox | Raid controls | Old flashlight and skill layer | D45, D58, D223 |
| 4 | High | All | Results | Missing the extraction readout | D208 |
| 5 | High | Phone | Settings, shared controls | HUD scaling reduces some buttons below 44 px | Bible 9, D32 |
| 6 | Medium | All | Settings | No text-size, reduced-motion or button-opacity settings | D262, D62 |
| 7 | Medium | Phone | All shared text | Small minimum text sizes shrink further with HUD scale | Bible 9, D32 |
| 8 | Medium | Xbox | Class, stealth, challenge overlays | Fixed offsets outside the shared TV-safe layout | Bible 9 |
| 9 | Medium | All | Panels, chips | Translucent backgrounds can lose contrast over bright scenes | Bible 9, D32 |
| 10 | Medium | Xbox | Hub menu | Y opens the top menu row | D261, D177 |
| 11 | Medium | All | Character Menu, bags | Hub stash and raid bag remain separate from the unified menu | D177 |
| 12 | Medium | All, phone and Xbox first | Gear inspection | Fixed, non-scrolling popup | Bible 9 |
| 13 | Medium | All | Inventory, item panels | Ordinary slots rely mainly on rarity colour | D280, D248 |
| 14 | Medium | All | Ready-Up | Deferred party controls exist in the client | D220, D178 |
| 15 | Low | Phone, PC | Class pick | Controller-only hint in the title | Bible 9 |
| 16 | Low | Xbox | Controller hints | Fallback glyph text is below the console floor before scaling | Bible 9 |
| 17 | Low | Xbox | Tutorial confirmation | Initial focus is the destructive choice | Bible 9, proposed safety rule |
| 18 | Medium | Xbox | All scaled HUD | User HUD setting can reduce console scale below 1.25 | Bible 9 |

## 5. Keep or change

- **Keep as they are:** the loading screen's separation of full-screen backdrop and safe content; class explanations and their advanced-stat toggle; Medium phone graphics; controller focus restoration; the shared raid status line; subtitles and capped combat popups. The Ready-Up layout also deserves to stay: two columns on wide screens, one scrolling list on phones, and a pinned footer.
- **Keep and extend:** InventoryGrid's tap-to-inspect and tap actions, adding rarity markers beside colour; Blacksmith, contract board and map panels, using the same components; the Character Menu shell, adding the Codex tab.
- **Change:** raid controls and bindings, settings, result screen, independent raid overlays, and the gear inspection popup. Do not start the visual rework before the system builds merge (D314).

## 6. Conflicts found

- Bible 9 still annotates the Y row with older text and describes some controls as planned. Its later decision sections are more current. D261 and the other owner decisions win.
- Bible 9 says every scaled label has a text constraint. Most shared labels do, but the controller hint fallback uses fixed text size.
- The Bible's phone statement that a layout working at 1024×473 works everywhere is a useful starting point, but smaller screens and top-bar insets reduce available space. Spec 10 should test several sizes.
- Current code and approved decisions differ on PC controls, hub Y, touch layout, results and accessibility, as listed above. Specs 1 to 4 introduce tag displays, crafting and further Character Menu content that the current screens only partly support [4].

## 7. Recommendations

| Priority | Recommendation |
|---|---|
| 1 | Bring all bindings and hints into one mapping that matches D45, D58, D62, D223, D260 and D261. |
| 2 | Build the extraction readout and Codex tab from approved spec 9, preserving server-written results. |
| 3 | Enforce minimum text and touch sizes after all scaling; keep larger player text settings independent of HUD size. |
| 4 | Put every raid overlay into shared reserved HUD areas and coordinate notices there. |
| 5 | Increase panel and chip opacity where text is essential. Proposed starting values: panel transparency 0.15 or less and chip transparency 0.20 or less; verify on bright scenes. |
| 6 | Fix the smaller hint and confirmation issues during the rework. |

**Handoff to spec 10.** Specify the final control map for each input mode; a single inventory of screen states; safe-area rules for every layer; minimum rendered text and touch sizes; the settings migration; and component rules for scrolling, item inspection and translucent backgrounds. Include an acceptance pass on phone, Xbox and PC at default and extreme HUD sizes, with left-handed touch, bright backgrounds, long item text and every controller panel opened and closed.

## 8. Open questions for the owner

1. **How should phone menus get enough space?** A (recommended): hide the touch action cluster while a modal menu is open and allow a larger menu within safe areas. B: keep menus between the touch controls. C: use a larger menu only for the Character Menu. D: decide separately for each screen.
2. **Should console players be allowed to reduce HUD size below the Bible range?** A (recommended): keep the console floor and offer larger sizes only. B: allow smaller HUD elements but enforce a text floor. C: keep current settings. D: remove the HUD-size setting on consoles.
3. **How should existing duplicate menus be retired?** A (recommended): move stash, loadout and bags into the Character Menu as the world stations' entry points. B: retain world-station shortcuts with the same content. C: keep all current menus. D: replace only the raid backpack first.

## Sources

1. Rifters Game Bible, rev 67. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/docs/GAME_BIBLE.md> (checked 2026-12-30).
2. Rifters Bible 9, UI rules. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/docs/bible/09-ui.md> (checked 2026-12-30).
3. Rifters client code. <https://github.com/systematic-creator/rifters/tree/1feef6db1eb630449bed3de71cce6d52411e8930/games/extract/shared/src/client> (checked 2026-12-30).
4. Rifters specifications. <https://github.com/systematic-creator/rifters/tree/1feef6db1eb630449bed3de71cce6d52411e8930/docs/specs> (checked 2026-12-30).
5. Roblox Creator Hub, ScreenGui. <https://create.roblox.com/docs/reference/engine/classes/ScreenGui> (checked 2026-12-30).
6. W3C, Understanding Contrast (Minimum). <https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html> (checked 2026-12-30).

Checks skipped: on-device checks on phone, Xbox and PC, including actual rendering, clipping, contrast blending and default mouse camera behaviour; server-side gates for deferred party controls; every decorative world sign.
