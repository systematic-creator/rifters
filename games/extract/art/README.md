# Rifters asset provenance

[asset-record.json](asset-record.json) records the Roblox IDs currently assigned
in `UiIcons`, `ItemIcons`, `TouchIcons`, `Sounds` and `VisualPresets` (skybox faces). It preserves the distinction
between the runtime image ID and the upload asset ID. Source paths are relative
to `games/extract/`; the Roblox library audio points to its registry because
the project does not ship those third-party audio files.

- **Original artwork:** the lead uploaded the UI, item and touch images, and the
  OT-109 skybox faces. UI and item hashes, asset/image IDs and upload times come
  from the existing [UI upload manifest](ui-icons/upload-manifest.json) and
  [item upload manifest](item-icons/upload-manifest.json). Sky hashes and IDs come
  from the [sky upload manifest](skies/upload-manifest.json). Keep those manifests
  for the upload tools; this record does not replace them.
- **Audio:** the dates, licenses and source keys are from
  [the audio asset notes](../docs/audio-assets.md) and the header of
  [the sound registry](../shared/src/shared/Sounds.luau). The generated files are
  CC0; the Pro Sound Effects entries are Roblox Creator Store audio, not
  original Rifters uploads.
- **Not recorded yet:** nil entries, including the unuploaded mob SFX and any
  pending images, do not have an ID to record. Preview sheets are not uploads.

When wiring an approved upload, add the numeric runtime ID, type, provenance,
license, and source path with the registry name and key. Use the existing upload
manifest for the upload asset ID, SHA-256 and timestamp when available. Never
guess these fields. An entry for a retired registry key can remain as history; the checker warns
when no current registry entry references it.

Run from the repository root:

```sh
lune run studio/tools/check_asset_record.luau
```

To test the failure without touching the canonical record, use a temporary copy,
remove any one assigned row (for example `UiIcons.back`), and pass its path as
the first argument. The checker prints the registry key and missing ID and exits
nonzero. No Roblox credentials or network access are required. The owner or lead
must copy `studio/ci/studio-ci.yml` into `.github/workflows/studio-ci.yml` to enable
the hosted check.
