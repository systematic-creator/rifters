--!strict
-- Region level bands for the server and the UI (OT-191; docs/enemy_levels.md section 2). Pure.
--   Regions.bandOf(mapId, regionId, manifest?) -> { min, max }?
-- With the map's manifest (the raid server has it) the region's own tier and levelBand count.
-- Without it (the hub, which has only MapList) the map's entry tier gives the band, which is
-- the band of every region of today's one-tier maps. An unknown map gives nil; an unknown
-- region of a known map falls back to the map's default region (as ManifestSchema.resolveRegion
-- does for teleport data).
local LevelBands = require(script.Parent.LevelBands)
local ManifestSchema = require(script.Parent.ManifestSchema)
local MapList = require(script.Parent.MapList)

local Regions = {}

local function entryOf(mapId: string): any
	for _, m in MapList do
		if m.id == mapId then
			return m
		end
	end
	return nil
end

function Regions.bandOf(mapId: string, regionId: string?, manifest: any?): LevelBands.Band?
	if manifest ~= nil and type(manifest) == "table" and manifest.id == mapId then
		local regions = ManifestSchema.regions(manifest)
		local pick = regions[1]
		for _, r in regions do
			if r.id == regionId then
				pick = r
			end
		end
		return LevelBands.regionBand(pick)
	end
	local entry = entryOf(mapId)
	if not entry then
		return nil
	end
	return LevelBands.bandFor(if type(entry.tier) == "number" then entry.tier else 1)
end

return Regions
