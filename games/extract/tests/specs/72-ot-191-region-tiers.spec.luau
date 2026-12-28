-- Tests: OT-191 region tiers
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local ItemDb = _ExtractTestCtx.ItemDb
	local LightingPresets = _ExtractTestCtx.LightingPresets
	local LootTables = _ExtractTestCtx.LootTables
	local MAPS_DIR = _ExtractTestCtx.MAPS_DIR
	local ManifestSchema = _ExtractTestCtx.ManifestSchema
	local MapList = _ExtractTestCtx.MapList
	local SHARED = _ExtractTestCtx.SHARED
	local Sounds = _ExtractTestCtx.Sounds
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local killerIds = _ExtractTestCtx.killerIds
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	-- OT-191: region tier and levelBand, MapList tier, Regions.bandOf (enemy_levels.md section 2) ----
	local function ot191Tests()
		local function withTree(): (any, any, any)
			local mods: { [string]: any } = { Config = Config, MapList = MapList }
			local env = table.clone(buildEnv)
			env.script = {
				Parent = {
					Config = "Config",
					LevelBands = "LevelBands",
					ManifestSchema = "ManifestSchema",
					MapList = "MapList",
				},
			}
			env.require = function(name: string): any
				return mods[name] or error("unexpected require " .. tostring(name))
			end
			mods.LevelBands = loadModule(SHARED .. "LevelBands.luau", env)
			mods.ManifestSchema = loadModule(SHARED .. "ManifestSchema.luau", env)
			local regions = loadModule(SHARED .. "Regions.luau", env)
			return mods.ManifestSchema, mods.LevelBands, regions
		end
		local function deep(t: any): any
			if type(t) ~= "table" then
				return t
			end
			local out = {}
			for k, v in t do
				out[k] = deep(v)
			end
			return out
		end
		local function manifestOf(id: string): any
			return loadModule(MAPS_DIR .. "/" .. id .. "/src/map/Manifest.luau")
		end

		test("OT-191 region levels: defaults, the entry tier, and a map with no regions block", function()
			local Schema, LB, Regions = withTree()
			local band = LB.regionBand({ id = "x" })
			eq(band.min, 1, "no tier: the tier-1 band min")
			eq(band.max, 8, "no tier: the tier-1 band max")
			-- a map without `regions` is one region, tier 1 unless the manifest says otherwise
			-- OT-210 gave Dust Creek a `regions` block, so the region-less fixture is a
			-- synthetic copy of it with `regions` removed.
			local bare = deep(manifestOf("dust_creek"))
			bare.regions = nil
			bare.tier = nil
			eq(bare.regions, nil, "the synthetic fixture has no regions block")
			eq(Schema.entryTier(bare), 1, "no tier anywhere: entry tier 1")
			eq(Schema.regions(bare)[1].tier, nil, "the implicit region carries no tier")
			eq(Regions.bandOf("dust_creek", "dust_creek", bare).max, 8, "and resolves to band 1 to 8")
			bare.tier = 2
			eq(Schema.entryTier(bare), 2, "a region-less map's own tier")
			eq(Regions.bandOf("dust_creek", nil, bare).min, 7, "its band is the tier's")
			-- regions: the lowest tier among the open ones
			local multi = deep(manifestOf("slasher_town"))
			-- OT-334: the entry tier is the lowest tier among the open regions, so raise every region.
			for _, region in multi.regions do
				region.tier = 2
			end
			eq(Schema.entryTier(multi), 2, "every region tier 2")
			eq(Schema.resolveRegion(multi, nil), "slasher_town", "regions still resolve")
			-- the raw (script-less) schema is unchanged: it still validates every real manifest
			for _, m in MapList do
				local ok, errs =
					ManifestSchema.validate(manifestOf(m.id), ItemDb, LootTables, LightingPresets, killerIds, Sounds)
				check(ok, m.id .. ": " .. table.concat(errs, "; "))
			end
		end)

		test("OT-191 region levels: bad tiers and bands are rejected by the manifest schema", function()
			local Schema = withTree()
			local function errsOf(m: any): { string }
				local _, errs = Schema.validate(m, ItemDb, LootTables, LightingPresets, killerIds, Sounds)
				return errs
			end
			local function rejects(edit: (any) -> (), base: string, want: string)
				local m = deep(manifestOf(base))
				edit(m)
				local errs = errsOf(m)
				local hit = false
				for _, e in errs do
					hit = hit or string.find(e, want, 1, true) ~= nil
				end
				check(hit, `{want}: got {table.concat(errs, "; ")}`)
			end
			eq(#errsOf(manifestOf("slasher_town")), 0, "slasher_town validates with levels")
			rejects(function(m)
				m.regions[1].levelBand = { 6, 3 }
			end, "slasher_town", "regions.slasher_town: levelBand needs 1 <= min <= max")
			rejects(function(m)
				m.regions[1].levelBand = { 0, 4 }
			end, "slasher_town", "levelBand needs 1 <= min <= max")
			rejects(function(m)
				m.regions[1].tier = 3
				m.regions[1].levelBand = { 13, 28 }
			end, "slasher_town", "levelBand spans more than 14 levels")
			rejects(function(m)
				m.regions[1].levelBand = { 1, 11 }
			end, "slasher_town", "levelBand must lie inside tier 1's band")
			rejects(function(m)
				m.regions[1].tier = 0
			end, "slasher_town", "tier must be a whole number from 1")
			rejects(function(m)
				m.regions[1].levelBand = { 1, "8" }
			end, "slasher_town", "levelBand must be { min, max } whole numbers")
			rejects(function(m)
				m.tier = 1
			end, "slasher_town", "set them on each region of a map with regions")
			rejects(function(m)
				m.regions = nil -- OT-210: a synthetic region-less map (Dust Creek now has regions)
				m.levelBand = { 2, 3, 4 }
			end, "forest_cabin", "manifest: levelBand must be { min, max } whole numbers")
			rejects(function(m)
				m.regions = nil -- OT-209: a synthetic region-less map (Forest Cabin now has regions)
				m.tier = 1.5
			end, "forest_cabin", "manifest: tier must be a whole number from 1")
			-- inside the slack of 2 is fine
			local ok = deep(manifestOf("slasher_town"))
			ok.regions[1].levelBand = { 1, 10 }
			eq(#errsOf(ok), 0, "a band inside the tier +/- 2 validates")
		end)

		test("OT-191 region levels: every registered map has a valid band and a matching tier", function()
			local Schema, LB, Regions = withTree()
			for _, entry in MapList do
				local m = manifestOf(entry.id)
				local ok, errs = Schema.validate(m, ItemDb, LootTables, LightingPresets, killerIds, Sounds)
				check(ok, entry.id .. ": " .. table.concat(errs, "; "))
				check(type(entry.tier) == "number", entry.id .. ": MapList has a tier")
				eq(entry.tier, Schema.entryTier(m), entry.id .. ": MapList tier is the manifest's entry tier")
				local band = Regions.bandOf(entry.id, nil)
				check(band ~= nil, entry.id .. ": the hub resolves a band")
				eq(
					#LB.validate({ tier = entry.tier, levelBand = { band.min, band.max } }),
					0,
					entry.id .. ": a valid band"
				)
				for _, r in Schema.regions(m) do
					local own = Regions.bandOf(entry.id, r.id, m)
					eq(own.min, band.min, `{entry.id}.{r.id}: the raid server agrees with the hub (min)`)
					eq(own.max, band.max, `{entry.id}.{r.id}: the raid server agrees with the hub (max)`)
				end
				eq(Regions.bandOf(entry.id, "no_such_region", m).min, band.min, "an unknown region: the default's band")
			end
			eq(Regions.bandOf("no_such_map", nil), nil, "an unknown map has no band")
		end)
	end
	ot191Tests()
end
