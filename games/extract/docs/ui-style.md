# Rifters UI style guide (mobile first)

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D208 Post-extraction readout.** After extraction a readout shows **XP by source and amount, extracted loot, quest progress, and FP and skill gains**. It reads **server-written results** only; teleport data is never trusted for value.
> - **D213 Codex.** Rifters gets a **codex** combining a **bestiary, glossary and lore journal**. *Lead interpretation, pending owner change:* bestiary entries unlock on first encounter and deepen with defeats; lore comes from hidden quests and bosses; entries start short and grow with each region. Details in research 23 stay proposals except where D285 to D288 decide them.
> - **D222 Phone layout.** The phone raid layout has **eight action buttons**, with **Character and View at the top right**.
> - **D248 Quality beside rarity.** Item quality stays and is **shown beside rarity**.
> - **D262 Accessibility settings.** Add **text size** and **reduced motion** settings.
> - **D266 Class explanation.** The class pick explains each class by **plain role and skills, with stats hidden by default**. A **toggle shows advanced stat summaries**.
> - **D267 Skill previews.** Inspecting or hovering a skill shows a **looping preview animation** in the style of Warframe. *Lead interpretation, pending owner change:* previews arrive with finished skill animations, with a text-and-icon fallback until then.
> - **D280 Rarity markers.** Add **small rarity markers in item panels**, beyond colour.
> - **D285 Codex tab.** The codex is a **fifth Codex tab** in the Character Menu (D177).

Owner playtest of the dev build (2026-12-04, Android phone, 1024 x 473 landscape): "needs a lot of
visual work, but fine as a placeholder", things clip, the UI needs styling, toggles have no art, fewer
boxes and less clutter. Decision D32. Every UI task on the board links here.

The tokens in section 2 live in `shared/src/shared/UiTheme.luau` (pure data, tested; added with the grid inventory PR, OT-063) and are consumed by
`client/Ui.luau`. Do not hard-code colours, sizes or fonts in a panel.

## 1. Principles

1. **Phone first.** Design for a 1024 x 473 landscape screen at the HUD scale `Device.applyScale` gives
   (0.8-1.15). If it works there, it works on a tablet, PC and TV.
2. **Minimal chrome.** The world is the background. One panel at a time, transparent, no box inside a
   box. Prefer a slot grid, an icon or a plain label with a thin divider over a bordered rectangle.
3. **Icon first.** Tabs, toggles and action buttons are icons with at most a short caption. Words are for
   names, numbers and rare actions.
4. **Never overlap, never cover thumbs.** Every element lives in a safe zone (section 5). Panels never sit
   under the touch cluster or the move-stick zone.
5. **Text always fits.** No label uses `TextScaled` without a `UITextSizeConstraint` (min and max). Sizes
   come from the type scale; long names truncate (`TextTruncate = AtEnd`), they never wrap into the next row.
6. **One thing at a time.** Tutorial card, toasts and panels share a single status area and a priority
   (panel > toast > tutorial). A panel opening hides the tutorial card.

## 2. Tokens

### Palette (RGB)

| Token | RGB | Use |
|---|---|---|
| `Ink` | 16, 18, 24 | panel base (transparency 0.35, none behind a grid) |
| `Surface` | 30, 33, 42 | slots, buttons, pills |
| `SurfaceHi` | 46, 50, 63 | pressed / selected surface |
| `Line` | 78, 84, 102 | 1 px dividers (use sparingly) |
| `Text` | 238, 240, 244 | primary text |
| `TextDim` | 150, 156, 170 | captions, hints |
| `Go` | 120, 255, 140 | primary action, extract, selection ring |
| `Info` | 110, 190, 255 | stamina, neutral info |
| `Warn` | 255, 200, 90 | flashlight, low battery, Credits |
| `Danger` | 255, 90, 90 | chase, damage |
| Rarity | from `ItemDb.Rarities` | common 200/200/200, uncommon 90/200/90, rare 80/140/255, epic 180/90/255, legendary 255/170/40 |

Contrast: `Text` on `Ink` is above 12:1; rarity colours are only used for strokes, name text and glows,
never as large fills (fills are `Surface` tinted 12 % toward the rarity colour).

### Typography (Roblox fonts)

| Role | Font | Size (min - max, at HUD scale 1) |
|---|---|---|
| Title | `GothamBold` | 16 - 20 |
| Body / row | `Gotham` | 12 - 16 |
| Caption / hint | `Gotham` | 10 - 12 |
| Numbers (Credits, timer, counts) | `GothamBold` | 12 - 18 (timer up to 26) |
| Big moment (extract count, result) | `GothamBlack` | up to 40 |

Rules: never below 10 px; primary text is at least 12; stroke (`TextStrokeTransparency` 0.4) only on text over
the world, not inside panels. Tab and button labels are a caption (max 12). Item names inside a slot are a
caption (max 11, two lines, truncate).

### Shape and spacing

| Token | Value |
|---|---|
| Panel radius | 10 |
| Slot / button radius | 8 |
| Pill / chip radius | full (`UDim.new(1, 0)`) |
| Spacing scale | 4, 8, 12, 16 (panel padding 12, grid gap 6) |
| Touch target | at least 44 x 44 (the visible art may be smaller; the button is not) |
| Inventory slot | 64 (phone), 72 (tablet/PC), 88 (TV); columns = floor(width / (slot + gap)) |
| Stroke | 1.5 px on selected or rarity slots only; panels have no stroke |

## 3. Components

- **Panel:** `Ink` at 0.35 transparency, radius 10, padding 12, no stroke, no title bar fill. Title is a
  `Title` label with a close icon button (44 x 44) at the top right. One panel open at a time.
- **Tab (icon first):** a 44 x 44 icon button, `Surface` at 0.4 transparency, caption under it (max 11).
  Selected: `Go` icon tint and a 2 px `Go` underline. Hub tabs: a horizontal row at the top left
  (below the Roblox top bar), not a column of 96 x 44 text buttons.
- **Slot (inventory grid):** square, `Surface` tinted toward the rarity colour, 1.5 px rarity stroke, icon
  (or the item's initials until the icon exists) centred at 60 %, count badge bottom right (caption bold),
  a small marker top left for "in loadout" / "equipped". Empty slots: `Surface` at 0.7 transparency, no stroke.
- **Button:** `Surface`, radius 8, 44 high, caption or icon. The primary action on a screen uses `Go`
  fill with `Ink` text; there is at most one.
- **Chip / pill:** Credits, level, weight, slots: icon + number, `Surface` at 0.5, radius full, never wider than
  its content.
- **Meter (flashlight, stamina):** an icon, then a 6 px bar on a `Surface` track; the number is shown only
  when low or on tap. No text on the bar.
- **Toggle (settings):** 48 x 28 track, 22 knob; off = `Surface` track, on = `Go` track with an icon in the
  knob (see section 4). The whole row is the 44 px target.
- **Toast:** one line, no box, text with stroke, in the status area; replaces itself.

### Motion

Tokens live in `UiTheme.Motion` (seconds) and `UiTheme.MotionStyle`; helpers are in `client/Ui.luau`.
Every duration stays between 0.05 and 0.4 s. Motion is tweens only, never yields and never adds asset ids.

| Helper | What it does | Timing |
|---|---|---|
| `Ui.pressFeel` (on every `Ui.button`, `Ui.tab`, `Ui.toggle`) | `UIScale` squashes to 0.94 while held, springs back with `Back` easing; the border stroke brightens toward `Text` on hover or gamepad selection | 0.06 in, 0.12 back, 0.1 hover |
| `Ui.showPanel(panel, show)` | fade + slide 12 px up on show, back down on hide; the panel takes input from the first frame of showing and stops the moment hiding starts | 0.15 in, 0.1 out |
| `Ui.rarityGlow(object, color)` | 2 px rarity stroke with a soft vertical `UIGradient`; opt-in, no caller uses it yet | none |

Reduced motion: when the Roblox graphics level is 1-2 (`VisualQuality.tier` returns `"minimal"`), every
helper sets the final value at once (no squash, no slide, no fade).

## 4. Toggle and button art spec

All icons are single-colour **white glyphs on transparent 256 x 256 PNG** (a 24 x 24 design grid at 2 px
stroke, 10 % safe margin), uploaded as Open Cloud `Image` assets and tinted in code with `ImageColor3`. The
ids live in `shared/src/shared/UiIcons.luau` (created by OT-064; same pattern as `TouchIcons.luau`, `nil` falls back to text).
Display sizes: tab 28, panel header 24, chip 16, meter 18, action button 60 % of the button.

| Icon id | Where | Display |
|---|---|---|
| `tab_stash`, `tab_trader`, `tab_shop`, `tab_factions` | hub tabs | 28 in a 44 target |
| `settings`, `close`, `back` | panel headers | 24 in a 44 target |
| `coin`, `level`, `weight`, `slots` | chips (hub bar, bag header) | 16 |
| `battery`, `stamina` | raid meters | 18 |
| `squad`, `leave`, `deploy` | hub squad status | 24 |
| `extract`, `timer`, `hunted` | raid status | 24 |
| `toggle_on`, `toggle_off` | settings knobs (check / cross) | 18 on a 22 knob |
| `pack`, `unpack`, `sell`, `buy` | inventory detail bar | 24 |
| existing `EX_Swing`, `EX_Sprint`, `EX_Flashlight`, `EX_Interact`, `EX_Drop`, `EX_Bag` | raid touch buttons (`TouchIcons.luau`, already uploaded) | 60 % of 56-72 |

Raid touch buttons: a 56-72 px circle, `Surface` at 0.25 transparency, 1.5 px `Line` ring, the icon centred
at 60 %, no title text once an icon loaded, pressed scale 0.92. The icon is drawn by `MobileControls` in its
own `ImageLabel` (not only through `ContextActionService:SetImage`) so a loading failure is visible and the
text title stays as the fallback.

## 5. Safe zones (1024 x 473 landscape; all in screen fractions of the area below the top bar)

| Zone | Rule |
|---|---|
| Top-left, 0-18 % x, top bar | Roblox menu, chat and emotes. Nothing of ours. Our tabs start below the top bar. |
| Left 40 % x lower two thirds | the dynamic move stick. No tappable HUD; non-interactive meters only, and prefer not to. |
| Bottom-right: jump plus the six action buttons (`InputMode.layout`) | reserved. Nothing else may overlap `InputMode.jumpRect` or a button rect. |
| Top-centre, 36-64 % x | timer, status line, toast |
| Centre column, 40-72 % x | panels, backpack grid, tutorial card (not at the same time) |
| Right-top | compact info only (never a panel taller than the space above the cluster) |

Insets: `ScreenGui.ScreenInsets = CoreUISafeInsets` on every HUD gui (notches and the Roblox top-left
buttons), plus `GuiService:GetGuiInset()` for the top bar. `InputMode.panelRect` (pure, tested) returns the
rectangle a modal panel may use so it never overlaps the touch cluster or the stick zone.

## 6. HUD declutter rules

1. At most **five** things on screen outside a panel in the hub (Credits/level pill, tabs, status line,
   prompt, tutorial card) and **six** in a raid (timer, flashlight meter, stamina meter, weapon chip, status
   line, touch cluster).
2. The map name shows for the first 5 s of a raid, then only the timer.
3. Squad status, toast and tutorial share one status line; the newest message with the highest priority wins.
4. Meters are bars with icons; numbers appear when low (< 25 %) or on tap.
5. The backpack is a modal grid opened with the Bag button (touch/gamepad) or always shown as a narrow
   grid at the right on keyboard. It never sits under the touch cluster.
6. A panel opening hides the tutorial card and the squad leave button; closing restores them.
7. No panel is taller than 80 % of the screen; long lists scroll inside the grid.

## 7. Before and after (read from the client code, 2026-12-04)

### Hub HUD and panels (`HubHud.luau`, `Ui.luau`, `Guide.luau`)

| Element | Before | After |
|---|---|---|
| Top bar | 360 x 48 `Ui.panel` with one text line `"{coins}C · level {n} · raids {n} · last raid: x"`, 8 px padding | slim pill row: Credit icon + Credits, level chip; raids and last raid move into the Stash header |
| Squad status | 420 x 30 label at y 62, a 160 x 44 "Leave squad" button at y 96, a toast at y 144 (three stacked items) | one status line (top centre) with an inline leave icon; the toast replaces the status text |
| Tabs | four 96 x 44 text buttons in a column; `TextScaled` with no size cap, so oversized labels | four 44 x 44 icon buttons in a row, caption max 11 |
| Panel | 340 wide x 60 % tall, `Ink` 0.25, title, subtitle, 44 px X, scrolling list | transparent right sheet inside the panel safe zone, title + close icon, grid or short list |
| Stash and loadout | a text row per item `"Battery 0/2"` with "-" and "+" boxes (44 x 30), overflows under the tutorial | slot grid; tap selects and shows a detail bar with Pack / Unpack; drag a slot onto the loadout strip |
| Trader | a row per item with "Sell 1" and "All" boxes | slot grid; the detail bar has Sell 1 and Sell all |
| Shop | a row per offer with a "Buy" box | grid of offer cards (icon, name, price chip) |
| Tutorial card | 400 x 176 panel at top (y 170); step counter placed at the card's right edge so it spilled onto the Stash panel; Next and Skip are full-height text buttons | slim card docked bottom-centre, counter inside the card, hidden while a panel is open |
| Text | `TextScaled` with `MaxTextSize` 64 everywhere | `UITextSizeConstraint` from the type scale on every label and button |

### Raid HUD (`RaidHud.luau`, `MobileControls.luau`)

| Element | Before | After |
|---|---|---|
| Top | 260 x 56 panel: map name and timer | timer pill; map name for the first 5 s |
| Backpack | 250 x 50 % panel at the top right with a long header `"Backpack 2.0/20 kg · 3/8 slots · 282C"` and a list of 44 px `TextScaled` rows (huge text) that, when opened with the Bag button, sat under the touch buttons | modal slot grid inside `InputMode.panelRect`, header = weight / slots / Credits chips, tap opens the item popup |
| Flashlight | 200 x 34 yellow filled pill with the label inside an 8 px padded panel (label larger than the bar) | icon + 6 px bar, number only when low |
| Stamina | 200 x 22 panel with 8 px padding (6 px of room) holding a 12 px "STAMINA" label that overflowed the bar | icon + 6 px bar, no text |
| Placement | meters bottom left, in the move-stick zone | bottom centre, outside the stick zone and the touch cluster |
| Weapon | a 260 x 24 text label above the meters | a chip next to the meters, icon + short name |
| Touch buttons | six blank grey CAS circles (icons only through `SetImage`) | circle with its icon drawn in an own `ImageLabel`, text fallback |
| Item popup | 300 x 190 panel with three 44 px buttons | same, with the type scale; opens beside the grid, not over the cluster. Instanced weapons (D33) use the pure `WeaponAffix.display` helper: title like "Keen Fire Axe", instance rarity colour, a level chip and stat/prefix lines (`docs/weapon-scaling.md`) |
| Chase | red vignette plus a 440 x 40 banner | keep (it is the one loud element), banner max 20 |

## 8. Implementation order (board)

1. Shared UI theme module and restyled hub HUD and panels (OT-062): `UiTheme.luau`, `Ui.luau` constraints,
   HubHud, FactionPanel, SettingsPanel, Guide.
2. Grid backpack and stash (OT-063).
3. Button and toggle icon art (OT-064), then item icons (OT-065).
4. Raid HUD declutter (OT-066).

## 9. Accessibility: captions and colour-blind markers (OT-158)

Two settings in the settings panel (toggle rows like the others: 44 px targets, inside the safe area, A / the D-pad on a controller):

- **Subtitles** (`subtitles`, default **on**): one short caption at a time for the critical cues only. Rules in `shared/Captions.luau`; drawn by `client/CaptionsHud.luau`.

  | Cue (Sounds key) | Caption |
  |---|---|
  | `chase_stinger` | [Chase] Something is after you |
  | `extract_beep` | [Beeping] Extracting, stay in the zone |
  | `extract_done` | [Chime] Extracted |
  | `trap_snap` | [Snap] A trap closes nearby |
  | `battery_low` | [Click] Flashlight battery low |
  | `door_slam` | [Slam] A door is forced open |

  - **How it triggers:** a caption shows only for a sound the player already hears, read from the `Sound` instances themselves (no new remote). A 3D sound is captioned only inside its roll-off.
  - **Timing:** each line stays 1.5 to 2.5 s. The same cue again extends it, and a new cue replaces it.
  - **Text:** at most 40 characters, a bracketed sound word and plain words, never gore or pain.
  - **Placement:** centred just above the meters row (`Captions.rect`), no wider than it, and below the extract countdown. It stays inside `Device.safeArea()`, clear of the timer, the hint column and the touch cluster. The text floor is 16, and 18 on consoles.
- **Colour-blind markers** (`colorblindMarkers`, default **off**): loot rarity glows and beams use `ItemDb.RaritiesColorblind`.
  - **The palette:** grey, sky blue, yellow, reddish purple and orange, from the Okabe-Ito hues. It does not rely on green against red, and its brightness differs too.
  - **Shape still matters:** uncommon and rare glow while epic and legendary send up a beam, so colour is never the only cue.
  - **Off:** the default palette (`ItemDb.Rarities`) is unchanged.
- **Extracts and hazards are never told apart by colour alone.**
  - Extract zones carry the countdown text.
  - Rift points use shape and words (a closed or broken ring, "Sealed", "Open", "Closing").
  - Hazards have no colour marker of their own today: they are scenery plus damage.

  Any future marker for an extract, a hazard or an objective needs a shape or a word difference as well as a colour one.
