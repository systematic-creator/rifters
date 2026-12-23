# Rifters inventory icons

![All 75 item icons displayed at actual 48 pixels](preview.png)

One 256 × 256 RGBA PNG for each entry in
[ItemDb](../../shared/src/shared/ItemDb.luau). These are original, hand-authored
vector illustrations, rasterized with Inkscape and centered with Pillow. They
use simple colored silhouettes, a restrained highlight, and a transparent outer
margin of at least 12%. No third-party art, logos, words, baked-in rarity frame,
or background. The game draws the slot and rarity separately.

The preview uses each export at 48 px against a neutral dark tile. Its labels
are for review only; do not upload the preview.

## Rust Lands and fantasy packs uploaded (OT-157 and OT-174, 2026-12-20)

The contact sheet now shows 75 items: the 60 described below, five post-apocalyptic
collectibles for the Rust Lands (OT-157), and ten fantasy loot items (OT-174), in the
same 256 × 256 transparent format (dark navy outline, flat fills, one highlight, a
12 % margin). The Rust Lands icons were drawn as original vector shapes with Pillow
at 4× and downsampled; the fantasy icons were drawn the same way by the lead with
Pillow. All 15 were uploaded as Open Cloud **Image** assets by systemic_creator on
2026-12-20 and **Approved** by moderation the same afternoon; their ids are in the
numeric `icons` table in [`ItemIcons.luau`](../../shared/src/shared/ItemIcons.luau)
and in the table at the end of this file.

| Pack | New export names |
| --- | --- |
| Rust Lands | `fuel_can`, `spare_tyre`, `tin_can`, `shortwave_radio`, `scrap_toolkit` |
| Fantasy loot | `ritual_tallow_candle`, `silver_herald_token`, `moonleaf_resin`, `ward_scroll`, `wayfarer_runestone`, `oathsworn_crest_shield`, `astral_grimoire`, `gilded_relinquary_chalice`, `sunforged_astrolabe`, `sovereign_crown_relic` |

## Mob loot additions uploaded (2026-12-06, America/New_York)

The contact sheet shows all 60 items: 42 originals, 14 faction-shop items, and
these four mob loot illustrations. All four were uploaded as Open Cloud **Image**
assets by systemic_creator on 2026-12-06 and **Approved** by moderation the same
evening; their ids are in the numeric `icons` table in
[`ItemIcons.luau`](../../shared/src/shared/ItemIcons.luau) and in the table at
the end of this file.

| Pack | New export names |
| --- | --- |
| Mob loot | `bramble_knot`, `wisp_glass`, `gnawed_button`, `coyote_charm` |

## Faction-shop additions uploaded (2026-12-05, America/New_York)

The 14 faction-shop exports below use the existing 256 × 256 transparent format.
All 14 were uploaded as Open Cloud **Image** assets by systemic_creator on
2026-12-05 and **Approved** by moderation the same morning; their ids are in
the numeric `icons` table in [`ItemIcons.luau`](../../shared/src/shared/ItemIcons.luau)
and in the table at the end of this file.

| Pack | New export names |
| --- | --- |
| Supplies | `vigil_tonic`, `moonwell_draught`, `nano_patch`, `zip_soda`, `road_rations`, `trail_canteen`, `pocket_cell` |
| Weapons | `sexton_spade`, `oath_blade`, `arc_cutter`, `squeak_mallet`, `road_hook`, `prospectors_pick`, `neon_baton` |

## Original batch uploaded (2026-12-04, America/New_York)

The original 42 item PNGs were uploaded as Open Cloud **Image** assets by systemic_creator
(user 12118687553), the same creator as the TouchIcons, UI glyph, and procedural
sound uploads. Do not upload `preview.png`. Every image was **Approved** by
moderation the same evening; the ids are in the numeric `icons` table in
[`ItemIcons.luau`](../../shared/src/shared/ItemIcons.luau). The separate `files`
table still records each local source filename. Leave a future item's id unset
to keep the initials fallback. Never invent an id.

Re-upload or refresh moderation with `ROBLOX_API_KEY` set (never commit the key):

```sh
source ~/.secrets/roblox.env
python3 studio/tools/upload_item_icons.py
```

The same pack can also be run as `python3 studio/tools/upload_ui_icons.py items`.
The script is idempotent: [`upload-manifest.json`](upload-manifest.json) maps each
file's SHA-256 to its Image asset id, so unchanged files are skipped and only
have their moderation state refreshed.

When adding an ItemDb item, add its matching PNG and a registry entry in the
same change; the offline test checks both sides. Then run the uploader to fill
the approved id.

| File | Asset id |
| --- | --- |
| `scrap_metal.png` | 116550904458017 |
| `cloth.png` | 106764397978964 |
| `canned_food.png` | 91192591869823 |
| `battery.png` | 118539749113440 |
| `bandage.png` | 120519823703902 |
| `electronics.png` | 71923710248017 |
| `old_coin.png` | 73895846380411 |
| `medkit.png` | 125054174097833 |
| `gold_watch.png` | 134382405544116 |
| `data_drive.png` | 111679698167208 |
| `gemstone.png` | 105803572977465 |
| `strange_idol.png` | 109795307533243 |
| `duct_tape.png` | 102410849306311 |
| `gold_bar.png` | 75426989410551 |
| `cassette_tape.png` | 87168497471245 |
| `carnival_token.png` | 90362654741058 |
| `porcelain_doll.png` | 132182565689227 |
| `polaroid_photo.png` | 137204458938692 |
| `antique_locket.png` | 94697898788081 |
| `music_box.png` | 131515135912193 |
| `cracked_mask.png` | 108682358878363 |
| `cursed_film_reel.png` | 101139945750464 |
| `carnival_ticket_stub.png` | 87472198574593 |
| `faded_playbill.png` | 91727040893919 |
| `porcelain_fragment.png` | 80808453732440 |
| `unmarked_vhs_tape.png` | 120901804198830 |
| `cursed_charm.png` | 132377353863573 |
| `mourning_mirror.png` | 72928886027955 |
| `midnight_grandfather_clock.png` | 85438556248973 |
| `weathered_horseshoe.png` | 129104780289695 |
| `saloon_token.png` | 110196169866425 |
| `prospector_pan.png` | 110969298835843 |
| `trail_badge.png` | 80238480804490 |
| `mine_lantern.png` | 93047089138732 |
| `engraved_spurs.png` | 76209971555507 |
| `railroad_pocket_watch.png` | 133439946272909 |
| `sealed_assay_ledger.png` | 97554069511135 |
| `crowbar.png` | 117274656646258 |
| `nail_bat.png` | 122840630021045 |
| `machete.png` | 80549583632901 |
| `fire_axe.png` | 129482985658081 |
| `ritual_dagger.png` | 90744134591898 |
| `vigil_tonic.png` | 100918527446847 |
| `moonwell_draught.png` | 126510303909138 |
| `nano_patch.png` | 119486363852006 |
| `zip_soda.png` | 103186659881287 |
| `road_rations.png` | 85098146241575 |
| `trail_canteen.png` | 103708817400247 |
| `pocket_cell.png` | 75307830332507 |
| `sexton_spade.png` | 105121753753633 |
| `oath_blade.png` | 122184779291191 |
| `arc_cutter.png` | 71143969587589 |
| `squeak_mallet.png` | 131336966951045 |
| `road_hook.png` | 78539819170543 |
| `prospectors_pick.png` | 136712309309303 |
| `neon_baton.png` | 131271745876501 |
| `bramble_knot.png` | 104273304371660 |
| `wisp_glass.png` | 128529245632966 |
| `gnawed_button.png` | 128898818915215 |
| `coyote_charm.png` | 122641036161040 |
| `fuel_can.png` | 119461700410290 |
| `spare_tyre.png` | 100562983538667 |
| `tin_can.png` | 132850731720630 |
| `shortwave_radio.png` | 135916305312029 |
| `scrap_toolkit.png` | 75117769484367 |
| `ritual_tallow_candle.png` | 126696018562469 |
| `silver_herald_token.png` | 79307155364262 |
| `moonleaf_resin.png` | 124676351964182 |
| `ward_scroll.png` | 73169712982472 |
| `wayfarer_runestone.png` | 135943571754278 |
| `oathsworn_crest_shield.png` | 91118117209886 |
| `astral_grimoire.png` | 123502371398171 |
| `gilded_relinquary_chalice.png` | 74414432387368 |
| `sunforged_astrolabe.png` | 139447551006257 |
| `sovereign_crown_relic.png` | 97690796387130 |
