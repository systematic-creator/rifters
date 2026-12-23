# Rifters raid touch icons

![All six raid glyphs previewed on a dark background at 56 px and 84 px](preview.png)

| Action | Design |
| --- | --- |
| Hit | Hooked crowbar with a swing trail |
| Run | Running figure |
| Light | Flashlight with a beam |
| Use | Open hand |
| Drop | Down arrow over a ground line |
| Bag | Backpack |

The paths are original vector artwork authored for Rifters by (RW)dum. No third-party art was imported, traced, or copied. The glyphs contain no text, embedded fonts, logos, or external references.

Tools: hand-authored SVG, rasterized in Inkscape; PNG preview assembled with Pillow. Each upload PNG is 256 × 256 with a transparent background. Button circles and labels are preview-only. Use the supplied PNGs for upload; the SVGs are the editable sources.

## Upload checklist

1. Upload these transparent PNGs as Decal/Image assets for the Rifters experience. Wait for moderation approval and verify the experience can use each image before setting its ID.
2. In [TouchIcons.luau](../../shared/src/shared/TouchIcons.luau), replace each row with the pattern below, substituting the actual approved **image** ID for `<image ID>` (digits only, no quotes or `rbxassetid://` prefix). Do not use a decal container ID. Leave any pending image at `nil` to retain text.

| PNG | Replace the corresponding line with |
| --- | --- |
| `hit.png` | `EX_Swing = { file = "hit.png", id = <image ID> },` |
| `run.png` | `EX_Sprint = { file = "run.png", id = <image ID> },` |
| `light.png` | `EX_Flashlight = { file = "light.png", id = <image ID> },` |
| `use.png` | `EX_Interact = { file = "use.png", id = <image ID> },` |
| `drop.png` | `EX_Drop = { file = "drop.png", id = <image ID> },` |
| `bag.png` | `EX_Bag = { file = "bag.png", id = <image ID> },` |

3. In the icon coverage test in `tests/run.luau`, remove the staging-only nil assertion when wiring any real IDs. Keep the tests for PNGs and ID formatting. Verify that each image is legible on a phone and that buttons with pending IDs still show their original text.

## Uploaded (2026-12-04)

All six PNGs were uploaded as Open Cloud **Image** assets by systemic_creator and approved by moderation; the ids are in `TouchIcons.luau` (list in [`docs/audio-assets.md`](../../docs/audio-assets.md)). Step 3's staging-only assertion is replaced by a check that every id is a positive integer. Still open: the phone readability check.
