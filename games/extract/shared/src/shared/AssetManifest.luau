--!strict
-- The one place Rifters mesh and model asset IDs live. Follows the System Lands asset
-- manifest pattern; see games/extract/docs/asset-pipeline.md.
--
-- An empty id means the asset is not uploaded or not approved yet, and callers draw their
-- primitive fallback (PropBuilder, LootModels, PersonalRealmTemplates and so on).
-- games/extract/tools/assets/upload.py fills in ids returned by Open Cloud. Never type a
-- guessed id. Code elsewhere refers to assets by key, never by id.
-- Keep each entry in this layout: the uploader rewrites the id line.
--
-- This manifest is separate from the sound registry (Sounds.luau), which keeps its own
-- conventions.
--
-- Entry fields:
--   kind       "Model" (an FBX upload, loaded as a Model of MeshParts) or "Image"
--   id         uploaded Roblox asset id as digits, or "" when not uploaded/approved
--   size       intended bounding size in studs { x, y, z } (Roblox axes, Y up), used by
--              AssetLoader to undo import scale differences
--   fallback   the primitive builder that draws this asset until the mesh is available
--   source, author, license, url, licenseUrl, edits: provenance. Our own work uses
--              license "own"; CC0 library assets use "CC0-1.0" with a license link.

export type Entry = {
	kind: string,
	id: string,
	size: { number }?,
	fallback: string,
	source: string,
	author: string,
	license: string,
	url: string,
	licenseUrl: string,
	edits: string,
}

local AssetManifest = {}

AssetManifest.LICENSES = table.freeze({ own = true, ["CC0-1.0"] = true })

AssetManifest.list = {
	img_palette_rifters = {
		kind = "Image",
		id = "104276152851425",
		fallback = "none (texture embedded in the models)",
		source = "own",
		author = "Rifters team",
		license = "own",
		url = "https://github.com/systematic-creator/rifters/tree/main/games/extract/tools/assets",
		licenseUrl = "",
		edits = "None",
	},
	mdl_mat_stone = {
		kind = "Model",
		id = "79122278630385",
		size = { 1.72, 0.67, 1.18 },
		fallback = "LootModels material template",
		source = "own",
		author = "Rifters team",
		license = "own",
		url = "https://github.com/systematic-creator/rifters/tree/main/games/extract/tools/assets",
		licenseUrl = "",
		edits = "None",
	},
	mdl_mat_lumber = {
		kind = "Model",
		id = "138252387831896",
		size = { 2.14, 0.62, 1.05 },
		fallback = "LootModels material template",
		source = "own",
		author = "Rifters team",
		license = "own",
		url = "https://github.com/systematic-creator/rifters/tree/main/games/extract/tools/assets",
		licenseUrl = "",
		edits = "None",
	},
	mdl_mat_scrap_metal = {
		kind = "Model",
		id = "76595716036476",
		size = { 1.96, 0.37, 1.19 },
		fallback = "LootModels material template",
		source = "own",
		author = "Rifters team",
		license = "own",
		url = "https://github.com/systematic-creator/rifters/tree/main/games/extract/tools/assets",
		licenseUrl = "",
		edits = "None",
	},
	mdl_mat_mech_parts = {
		kind = "Model",
		id = "134338126405234",
		size = { 1.53, 0.2, 1.37 },
		fallback = "LootModels material template",
		source = "own",
		author = "Rifters team",
		license = "own",
		url = "https://github.com/systematic-creator/rifters/tree/main/games/extract/tools/assets",
		licenseUrl = "",
		edits = "None",
	},
	mdl_mat_cloth = {
		kind = "Model",
		id = "113924468115380",
		size = { 1.21, 0.4, 0.76 },
		fallback = "LootModels material template",
		source = "own",
		author = "Rifters team",
		license = "own",
		url = "https://github.com/systematic-creator/rifters/tree/main/games/extract/tools/assets",
		licenseUrl = "",
		edits = "None",
	},
	mdl_mat_leather = {
		kind = "Model",
		id = "84851833193931",
		size = { 1.42, 0.86, 0.84 },
		fallback = "LootModels material template",
		source = "own",
		author = "Rifters team",
		license = "own",
		url = "https://github.com/systematic-creator/rifters/tree/main/games/extract/tools/assets",
		licenseUrl = "",
		edits = "None",
	},
	mdl_wpn_machete = {
		kind = "Model",
		id = "88285132561565",
		size = { 2.54, 0.26, 0.3 },
		fallback = "LootModels weapon template",
		source = "own",
		author = "Rifters team",
		license = "own",
		url = "https://github.com/systematic-creator/rifters/tree/main/games/extract/tools/assets",
		licenseUrl = "",
		edits = "None",
	},
	mdl_wpn_fire_axe = {
		kind = "Model",
		id = "123434919474954",
		size = { 2.71, 0.21, 1.32 },
		fallback = "LootModels weapon template",
		source = "own",
		author = "Rifters team",
		license = "own",
		url = "https://github.com/systematic-creator/rifters/tree/main/games/extract/tools/assets",
		licenseUrl = "",
		edits = "None",
	},
	mdl_prop_stash_chest = {
		kind = "Model",
		id = "101524654654360",
		size = { 5.1, 3.25, 3.18 },
		fallback = "PersonalRealmTemplates Stash blocks",
		source = "own",
		author = "Rifters team",
		license = "own",
		url = "https://github.com/systematic-creator/rifters/tree/main/games/extract/tools/assets",
		licenseUrl = "",
		edits = "None",
	},
	mdl_prop_craft_bench = {
		kind = "Model",
		id = "136401716998757",
		size = { 6, 4.36, 3.08 },
		fallback = "PersonalRealmTemplates Craft blocks",
		source = "own",
		author = "Rifters team",
		license = "own",
		url = "https://github.com/systematic-creator/rifters/tree/main/games/extract/tools/assets",
		licenseUrl = "",
		edits = "None",
	},
	mdl_prop_trophy_pedestal = {
		kind = "Model",
		id = "83991024781441",
		size = { 2.6, 3.4, 2.6 },
		fallback = "PersonalRealmTemplates Pedestal blocks",
		source = "own",
		author = "Rifters team",
		license = "own",
		url = "https://github.com/systematic-creator/rifters/tree/main/games/extract/tools/assets",
		licenseUrl = "",
		edits = "None",
	},
	mdl_prop_resource_generator = {
		kind = "Model",
		id = "109244038624080",
		size = { 3.61, 3.38, 2.8 },
		fallback = "primitive blocks built by the Personal Realm generator job",
		source = "own",
		author = "Rifters team",
		license = "own",
		url = "https://github.com/systematic-creator/rifters/tree/main/games/extract/tools/assets",
		licenseUrl = "",
		edits = "None",
	},
} :: { [string]: Entry }

-- The uploaded id for a key, or nil when the fallback should be used.
function AssetManifest.id(key: string): string?
	local e = AssetManifest.list[key]
	if e and string.match(e.id, "^[1-9]%d*$") then
		return e.id
	end
	return nil
end

-- Uses the loaded mesh when there is one and builds the primitive fallback otherwise.
function AssetManifest.resolve<T>(key: string, loaded: { [string]: T }, fallback: () -> T): T
	local mesh = if AssetManifest.id(key) then loaded[key] else nil
	if mesh ~= nil then
		return mesh
	end
	return fallback()
end

return AssetManifest
