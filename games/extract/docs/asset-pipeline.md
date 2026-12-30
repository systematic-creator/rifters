# Rifters asset pipeline

How Rifters makes or sources, reviews, uploads and uses custom meshes. Ported from the
System Lands asset pipeline on 2026-12-29, after the owner allowed Rifters to generate new
assets or use the same sources. The sound registry (`shared/src/shared/Sounds.luau`) and
the image upload manifests under `art/` are separate and unchanged.

## 1. Style and budgets

- Low-poly, flat-shaded, readable silhouettes. Follow the art direction in the Game Bible
  section 7: textured stock materials and muted world colours, red only for danger, rarity
  colours only on loot.
- 13+, no gore and no alcohol, in any prop, material or weapon.
- Phone-friendly: small props, material pickups and weapons stay at or under 300 triangles
  and one MeshPart. Building pieces stay at or under 1,500 triangles.
- One shared 64x64 palette texture (`img_palette_rifters`). Each face maps to one swatch.
- Decorative models are anchored, with collision, touch, query and shadows off.

## 2. Naming

Keys are lowercase `<kind>_<group>_<name>` and never change once used.

| Prefix | Meaning | Example |
| --- | --- | --- |
| `mdl_mat_` | Material pickups | `mdl_mat_stone` |
| `mdl_wpn_` | Weapons and tools | `mdl_wpn_machete` |
| `mdl_prop_` | Props and stations | `mdl_prop_stash_chest` |
| `img_` | Textures | `img_palette_rifters` |

Files use the key as their name. The Roblox display name is `Rifters <key>`.

## 3. Making assets

- Generators live in `games/extract/tools/assets/` and run in headless Blender 4.2. They
  are seeded, so the same scripts give the same meshes.
- One Blender unit is one stud. Props stand on the origin; material pickups and weapons lie
  on the ground like the part-built loot models.
- Each asset is exported as FBX for upload and OBJ for inspection, with triangle counts and
  a preview sheet.

```sh
blender -b --python games/extract/tools/assets/build_batch.py -- /tmp/batch
python3 games/extract/tools/assets/compose_sheet.py /tmp/batch /tmp/sheet.png   # needs Pillow
python3 games/extract/tools/assets/upload.py games/extract/tools/assets/batch1 --keys all --dry-run
python3 games/extract/tools/assets/test_upload.py
```

### Sources and licenses

- Allowed: our own Blender work, and CC0 1.0 assets from libraries such as Quaternius and
  Kenney. Anything else, including CC-BY, is not allowed.
- Verify each pack's own page says CC0 before use, and record the page link.
- Every manifest entry records source, author, license, source URL, license link and edits.
- batch1 is entirely our own work (license `own`).

## 4. Uploading

The `upload-assets` workflow runs only by hand, only from `main`. It uploads through the
Open Cloud Assets API with the repo secret `ROBLOX_API_KEY`, owned by the Roblox user
`systemic_creator` (ID 12118687553), the same creator as the earlier Rifters sound uploads.

The workflow defaults to a dry run. A real upload needs the approval box ticked. It waits up
to ten minutes for moderation and writes only `Approved` ids into the manifest on a new
branch, then opens a pull request with them. An asset still `Reviewing` is left out, so the
game keeps its fallback. A `Rejected` asset is never used.

## 5. The manifest

`games/extract/shared/src/shared/AssetManifest.luau` is the only place mesh and model ids
are stored. An empty id means "not uploaded or not approved". Ids come only from an upload
result. Code refers to assets by key.

## 6. Fallback rule

Every use of a mesh has a primitive fallback.

- If the id is empty or invalid, or the model fails to load, the primitive version is drawn.
- `games/extract/shared/src/server/AssetLoader.luau` loads each Model once on the server
  with `InsertService:LoadAsset`, keeps only MeshParts and Parts (with their Texture, Decal and SurfaceAppearance children), scales the model to fit
  its manifest `size`, puts its pivot on the ground under its centre and caches it. `AssetLoader.build(key, fallback)`
  returns a clone, or the fallback marked with the attribute `AssetFallback = true`.
- Fallbacks keep the same footprint, pivot and gameplay meaning. Swapping mesh and fallback
  changes looks only.
- Nothing in gameplay uses the loader yet. Wiring is left to later build jobs, and the art
  rule that models are not replaced by meshes without owner approval still applies to those
  jobs.
