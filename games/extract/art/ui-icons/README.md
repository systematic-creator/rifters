# Rifters UI glyphs

Original monochrome UI art for the hub and raid, from the list in
[the UI style guide](../../docs/ui-style.md#4-toggle-and-button-art-spec).

![Preview with a close-up and actual 24-pixel samples of all 25 icons](preview.png)

All 25 marks are hand-authored SVGs on a 24 × 24 grid. Each uses a 2-unit white
stroke with rounded caps and joins; no glyph contains text, fonts, logos, third-party
art, or an external resource. Each PNG is a transparent 256 × 256 export, with the
outer 10% kept clear. Tint the artwork with Roblox `ImageColor3`; do not bake in
a button color.

## Visual key

| Area | Glyphs |
| --- | --- |
| Hub tabs | `tab_stash` chest, `tab_trader` opposing arrows, `tab_shop` storefront, `tab_factions` banner |
| Panel headers | `settings` sliders, `close` cross, `back` chevron |
| Chips | `coin` coin stamp, `level` stacked chevrons, `weight` carry weight, `slots` four cells |
| Meters | `battery` battery, `stamina` bolt |
| Squad | `squad` two silhouettes, `leave` exit door, `deploy` location pin |
| Raid status | `extract` circled exit arrow, `timer` stopwatch, `hunted` eye |
| Toggles | `toggle_on` check, `toggle_off` compact cross |
| Inventory | `pack` down-to-tray, `unpack` up-from-box, `sell` outbound arrow, `buy` cart |

To regenerate any PNG with Inkscape:

```sh
inkscape tab_stash.svg --export-width=256 --export-height=256 \
  --export-background-opacity=0 --export-filename=tab_stash.png
```

The contact sheet was composited with Pillow from those same exports. Its labels
and background are for review only. Do not upload `preview.png`.

## CP price chip uploaded (2026-12-05, America/New_York)

`cp.png` is a white outlined hexagonal token with a contribution chevron,
drawn at 2 px on the 24 × 24 design grid and exported as a transparent 256 × 256 PNG.
It is the 26th glyph and is not in the original 25-glyph preview. It has no SVG
source. It was uploaded as an Open Cloud **Image** asset by systemic_creator on
2026-12-05 and **Approved** by moderation the same morning (id 122629573099105).

## Uploaded (2026-12-04, America/New_York)

The original 25 glyph PNGs were uploaded as Open Cloud **Image** assets by systemic_creator
(user 12118687553), the same creator as the TouchIcons and procedural sound
uploads. Do not upload `preview.png`. Every image, including the later CP glyph,
was **Approved** by moderation; the ids are in
[`UiIcons.luau`](../../shared/src/shared/UiIcons.luau). Leave any future id at
`nil` to keep the text fallback. The raid touch buttons in `art/touch-icons/` are
not part of this set.

Re-upload or refresh moderation with `ROBLOX_API_KEY` set (never commit the key):

```sh
source ~/.secrets/roblox.env
python3 studio/tools/upload_ui_icons.py
```

The script is idempotent: [`upload-manifest.json`](upload-manifest.json) maps each
file's SHA-256 to its Image asset id, so unchanged files are skipped and only
have their moderation state refreshed.

| File | Asset id |
| --- | --- |
| `tab_stash.png` | 97435027691243 |
| `tab_trader.png` | 138920378958730 |
| `tab_shop.png` | 116814096183042 |
| `tab_factions.png` | 71015585158414 |
| `settings.png` | 92375492848000 |
| `close.png` | 114848032986835 |
| `back.png` | 88518997699115 |
| `coin.png` | 111267597474472 |
| `level.png` | 89159307948284 |
| `weight.png` | 140419569136419 |
| `slots.png` | 118129265924522 |
| `battery.png` | 96986528063200 |
| `stamina.png` | 104805415118536 |
| `squad.png` | 118906548422808 |
| `leave.png` | 127844404051160 |
| `deploy.png` | 103807372348306 |
| `extract.png` | 107594985413370 |
| `timer.png` | 103722202170972 |
| `hunted.png` | 108163598532407 |
| `toggle_on.png` | 70512638999875 |
| `toggle_off.png` | 71704063265898 |
| `pack.png` | 85485232882780 |
| `unpack.png` | 90911131247406 |
| `sell.png` | 122519182966562 |
| `buy.png` | 71552123525902 |
| `cp.png` | 122629573099105 |
