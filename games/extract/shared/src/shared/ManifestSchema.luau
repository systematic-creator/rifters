--!strict
-- Validates a map manifest (pure). Returns ok and a list of problems. Used by the map
-- place at startup and by the Lune tests for every map in the repo.
-- `killerIds` lists the archetypes in Shared/Killers; `sounds` is Shared/Sounds.
local ManifestSchema = {}

-- Level bands (OT-191, docs/enemy_levels.md section 2). Loaded where the module tree exists
-- (the game, and tests that pass one); a raw load has no `script`, so tier and levelBand are
-- not checked there.
local LevelBands = if script then require(script.Parent.LevelBands) :: any else nil

ManifestSchema.Themes = { "horror", "survival", "mystery", "adventure", "scifi", "fantasy", "other" }

local function contains(list: { string }, v: any): boolean
	for _, x in list do
		if x == v then
			return true
		end
	end
	return false
end

-- The optional sub-schema has its own case matrix; the base validator is unchanged.
local function validateMobs(mobs: any, mobIds: { string }?, report: (boolean, string) -> ())
	if mobs ~= nil then
		report(type(mobs) == "table", "mobs: expected table")
		if type(mobs) == "table" then
			for key in mobs do
				report(
					key == "cap" or key == "raidTotalCap" or key == "respawnSeconds" or key == "spawns",
					"mobs: unknown key " .. tostring(key)
				)
			end
			local function whole(v: any, limit: number): boolean
				return type(v) == "number" and v >= 1 and v <= limit and v % 1 == 0
			end
			report(whole(mobs.cap, 20), "mobs.cap: 1-20")
			report(whole(mobs.raidTotalCap, 80), "mobs.raidTotalCap: 1-80")
			local range = mobs.respawnSeconds
			local validRange = type(range) == "table"
				and #range == 2
				and type(range[1]) == "number"
				and type(range[2]) == "number"
				and range[1] >= 20
				and range[2] >= range[1]
				and range[2] < math.huge
			if type(range) == "table" then
				for key in range do
					validRange = validRange and (key == 1 or key == 2)
				end
			end
			report(validRange, "mobs.respawnSeconds: ordered finite pair, minimum 20")
			local spawns = mobs.spawns
			report(type(spawns) == "table" and #spawns > 0, "mobs.spawns: nonempty list")
			if type(spawns) == "table" then
				local count = 0
				local ids: { [string]: boolean } = {}
				for i, entry in spawns do
					count += 1
					report(type(i) == "number" and whole(i, #spawns), "mobs.spawns: array indices only")
					if type(entry) ~= "table" then
						report(false, "mobs.spawns: entry must be a table")
						continue
					end
					for key in entry do
						report(key == "mob" or key == "weight", "mobs.spawns: unknown entry key " .. tostring(key))
					end
					local id = entry.mob
					local known = type(id) == "string" and string.match(id, "^[a-z0-9_]+$") ~= nil
					report(
						known and (mobIds == nil or contains(mobIds, id)),
						"mobs.spawns: unknown mob " .. tostring(id)
					)
					if known then
						report(not ids[id], "mobs.spawns: duplicate mob " .. id)
						ids[id] = true
					end
					local weight = entry.weight
					report(
						type(weight) == "number" and weight >= 0 and weight < math.huge,
						"mobs.spawns: finite weight >= 0"
					)
				end
				report(count == #spawns, "mobs.spawns: list must not have holes")
			end
		end
	end
end

-- Regions (OT-141, docs/maps_genres.md section 2.1). A map is a list of regions; a manifest
-- without `regions` is a one-region map whose region id is the map id. The first region is
-- the default (entry) region and its id is the map id, so old queue keys and teleport data
-- that carry no region still resolve to it.
ManifestSchema.Genres = { "horror", "western", "postapoc", "cartoon", "fantasy" } -- = GenreTags.Genres
ManifestSchema.MaxRegions = 8
ManifestSchema.RegionIdMax = 32
ManifestSchema.UnlockKinds = { "open", "date", "community" }
ManifestSchema.UnlockMetrics = { "extractions" }
ManifestSchema.BudgetKeys = { "parts", "lights", "transparent", "neon" }
local REGION_KEYS = {
	"id",
	"name",
	"genre",
	"origin",
	"size",
	"neighbors",
	"entry",
	"raidSeconds",
	"budget",
	"unlock",
	"killers",
	"mobs",
	"tier",
	"levelBand",
	"rifts",
}

-- Rift points (OT-200; docs/rift_points.md section 3.1): regions[i].rifts lists 2-8 drop points
-- that are also exfils. Ids are unique across the whole map.
ManifestSchema.MinRifts = 2
ManifestSchema.MaxRifts = 8
ManifestSchema.RiftIdMax = 32
ManifestSchema.RiftNameMax = 32
ManifestSchema.RiftBlurbMax = 48
local RIFT_KEYS = { "id", "name", "blurb", "default" }
-- Bible 10: no alcohol anywhere. Whole words, case-insensitive.
ManifestSchema.AlcoholWords = {
	"ale",
	"bar",
	"bars",
	"beer",
	"booze",
	"bourbon",
	"brewery",
	"champagne",
	"cocktail",
	"drunk",
	"gin",
	"keg",
	"kegs",
	"liquor",
	"moonshine",
	"pub",
	"rum",
	"tavern",
	"tequila",
	"vodka",
	"whiskey",
	"whisky",
	"wine",
}

local function alcoholFree(text: string): boolean
	for word in string.gmatch(string.lower(text), "%a+") do
		if table.find(ManifestSchema.AlcoholWords, word) then
			return false
		end
	end
	return true
end

local function validateRifts(
	rifts: any,
	label: string,
	mapRiftIds: { [string]: string },
	report: (boolean, string) -> ()
)
	if type(rifts) ~= "table" then
		report(false, `{label}.rifts: list of {ManifestSchema.MinRifts}-{ManifestSchema.MaxRifts} rift points`)
		return
	end
	local n = #rifts
	local count = 0
	for _ in rifts do
		count += 1
	end
	report(
		count == n and n >= ManifestSchema.MinRifts and n <= ManifestSchema.MaxRifts,
		`{label}.rifts: list of {ManifestSchema.MinRifts}-{ManifestSchema.MaxRifts} rift points`
	)
	local defaults = 0
	for i = 1, n do
		local r = rifts[i]
		local at = `{label}.rifts[{i}]`
		if type(r) ~= "table" then
			report(false, at .. ": table")
			continue
		end
		for key in r do
			report(contains(RIFT_KEYS, key), `{at}: unknown key {tostring(key)}`)
		end
		local id = r.id
		local okId = type(id) == "string"
			and #id >= 1
			and #id <= ManifestSchema.RiftIdMax
			and string.match(id, "^[a-z0-9_]+$") ~= nil
		report(okId, `{at}.id: a-z0-9_, 1-{ManifestSchema.RiftIdMax}`)
		if okId then
			report(mapRiftIds[id] == nil, `{at}.id: {id} is already used on this map`)
			mapRiftIds[id] = label
		end
		local okName = type(r.name) == "string" and #r.name >= 1 and #r.name <= ManifestSchema.RiftNameMax
		report(okName, `{at}.name: 1-{ManifestSchema.RiftNameMax} characters`)
		if okName then
			report(alcoholFree(r.name), `{at}.name: no alcohol words (bible 10)`)
		end
		if r.blurb ~= nil then
			local okBlurb = type(r.blurb) == "string" and #r.blurb <= ManifestSchema.RiftBlurbMax
			report(okBlurb, `{at}.blurb: at most {ManifestSchema.RiftBlurbMax} characters`)
			if okBlurb then
				report(alcoholFree(r.blurb), `{at}.blurb: no alcohol words (bible 10)`)
			end
		end
		if r.default ~= nil then
			report(type(r.default) == "boolean", `{at}.default: true or nil`)
			if r.default == true then
				defaults += 1
			end
		end
	end
	report(defaults <= 1, `{label}.rifts: at most one default`)
end

local function finite(v: any): boolean
	return type(v) == "number" and v == v and v > -math.huge and v < math.huge
end

local function whole(v: any, lo: number, hi: number): boolean
	return finite(v) and v % 1 == 0 and v >= lo and v <= hi
end

-- An array of exactly n finite numbers.
local function numberList(v: any, n: number): boolean
	if type(v) ~= "table" or #v ~= n then
		return false
	end
	for k, x in v do
		if type(k) ~= "number" or k < 1 or k > n or k % 1 ~= 0 or not finite(x) then
			return false
		end
	end
	return true
end

local function validUnlock(u: any): boolean
	if type(u) ~= "table" or not contains(ManifestSchema.UnlockKinds, u.kind) then
		return false
	end
	for key in u do
		if not (key == "kind" or key == "utc" or key == "metric" or key == "target") then
			return false
		end
	end
	if u.kind == "open" then
		return u.utc == nil and u.metric == nil and u.target == nil
	elseif u.kind == "date" then
		local y, mo, d = string.match(if type(u.utc) == "string" then u.utc else "", "^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
		return y ~= nil
			and u.metric == nil
			and u.target == nil
			and whole(tonumber(mo), 1, 12)
			and whole(tonumber(d), 1, 31)
	end
	return u.utc == nil and contains(ManifestSchema.UnlockMetrics, u.metric) and whole(u.target, 1, 1e9)
end

local function validateKillerList(killers: any, killerIds: { string }, label: string, report: (boolean, string) -> ())
	report(type(killers) == "table", label .. ": table (may be empty)")
	if type(killers) == "table" then
		local total = 0
		for i, k in killers do
			report(type(k) == "table" and contains(killerIds, k.archetype), `{label}[{i}]: unknown archetype`)
			local okCount = type(k) == "table" and type(k.count) == "number" and k.count >= 0 and k.count <= 4
			report(okCount, `{label}[{i}]: count 0-4`)
			if okCount then
				total += k.count
			end
		end
		report(total <= 6, label .. ": at most 6 in total")
	end
end

local function validateRegions(m: any, killerIds: { string }, mobIds: { string }?, report: (boolean, string) -> ())
	report(m.rifts == nil, "rifts: rift points belong in regions[i].rifts (declare regions, one is fine)")
	local regions = m.regions
	if regions == nil then
		return
	end
	local riftIds: { [string]: string } = {}
	if type(regions) ~= "table" or #regions < 1 or #regions > ManifestSchema.MaxRegions then
		report(false, `regions: list of 1-{ManifestSchema.MaxRegions} regions`)
		return
	end
	local ids: { [string]: any } = {}
	local count = 0
	for i, r in regions do
		count += 1
		if type(i) ~= "number" or i < 1 or i > #regions or i % 1 ~= 0 then
			report(false, "regions: array indices only")
			continue
		end
		local label = `regions[{i}]`
		if type(r) ~= "table" then
			report(false, label .. ": table")
			continue
		end
		for key in r do
			report(contains(REGION_KEYS, key), `{label}: unknown key {tostring(key)}`)
		end
		local id = r.id
		local okId = type(id) == "string"
			and #id <= ManifestSchema.RegionIdMax
			and string.match(id, "^[a-z][a-z0-9_]*$") ~= nil
		report(okId, `{label}.id: lowercase a-z0-9_, at most {ManifestSchema.RegionIdMax}`)
		if okId then
			report(ids[id] == nil, `{label}.id: duplicate {id}`)
			ids[id] = r
			label = `regions.{id}`
		end
		if i == 1 then
			report(id == m.id, "regions[1].id: the first (default) region's id is the map id")
		end
		report(type(r.name) == "string" and #r.name > 0 and #r.name <= 40, label .. ".name: 1-40 characters")
		report(
			contains(ManifestSchema.Genres, r.genre),
			label .. ".genre: one of " .. table.concat(ManifestSchema.Genres, ", ")
		)
		report(numberList(r.origin, 3), label .. ".origin: { x, y, z } studs")
		local okSize = numberList(r.size, 2)
			and r.size[1] >= 64
			and r.size[1] <= 2048
			and r.size[2] >= 64
			and r.size[2] <= 2048
		report(okSize, label .. ".size: { x, z }, 64-2048 studs a side")
		if okSize and numberList(r.origin, 3) and type(m.size) == "table" and finite(m.size.x) and finite(m.size.z) then
			report(
				math.abs(r.origin[1]) + r.size[1] / 2 <= m.size.x / 2 + 0.01
					and math.abs(r.origin[3]) + r.size[2] / 2 <= m.size.z / 2 + 0.01,
				label .. ": footprint inside the map size"
			)
		end
		if r.entry ~= nil then
			report(okId and r.entry == "EX_RegionEntry:" .. id, label .. ".entry: EX_RegionEntry:<region id>")
		end
		if r.raidSeconds ~= nil then
			report(whole(r.raidSeconds, 120, 3600), label .. ".raidSeconds: 120-3600")
		end
		if r.budget ~= nil then
			local okBudget = type(r.budget) == "table"
			if okBudget then
				for key, v in r.budget do
					okBudget = okBudget and contains(ManifestSchema.BudgetKeys, key) and whole(v, 0, 1e6)
				end
			end
			report(okBudget, label .. ".budget: whole numbers for " .. table.concat(ManifestSchema.BudgetKeys, ", "))
		end
		report(
			validUnlock(r.unlock),
			label .. ".unlock: { kind = open | date (utc YYYY-MM-DD) | community (metric, target) }"
		)
		if r.killers ~= nil then
			validateKillerList(r.killers, killerIds, label .. ".killers", report)
		end
		if r.mobs ~= nil then
			validateMobs(r.mobs, mobIds, function(ok: boolean, msg: string)
				report(ok, label .. "." .. msg)
			end)
		end
		if r.rifts ~= nil then
			validateRifts(r.rifts, label, riftIds, report)
		end
	end
	report(count == #regions, "regions: list must not have holes")
	-- neighbours: other regions of this map, listed both ways, no repeats
	for id, r in ids do
		local n = r.neighbors
		if n == nil then
			continue
		end
		if type(n) ~= "table" or #n > ManifestSchema.MaxRegions then
			report(false, `regions.{id}.neighbors: list of region ids`)
			continue
		end
		local seen: { [any]: boolean } = {}
		for k, other in n do
			local okOther = type(k) == "number"
				and type(other) == "string"
				and other ~= id
				and ids[other] ~= nil
				and not seen[other]
			report(okOther, `regions.{id}.neighbors: unknown, repeated or own id {tostring(other)}`)
			seen[other] = true
			if okOther then
				local back = ids[other].neighbors
				report(
					type(back) == "table" and table.find(back, id) ~= nil,
					`regions.{id}.neighbors: {other} must list {id} back`
				)
			end
		end
	end
end

-- A region's (or a region-less map's) optional tier and levelBand (OT-191): a whole tier from 1
-- and a band of whole 1 <= min <= max, at most 14 wide, inside the tier's band +/- 2. Missing
-- means tier 1 and the tier's band.
local function validateLevels(m: any, report: (boolean, string) -> ())
	if not LevelBands then
		return
	end
	local function one(r: any, label: string)
		for _, e in LevelBands.validate(r) do
			report(false, `{label}: {e}`)
		end
	end
	if type(m.regions) == "table" then
		report(m.tier == nil and m.levelBand == nil, "tier, levelBand: set them on each region of a map with regions")
		for i, r in m.regions do
			if type(r) == "table" then
				one(r, if type(r.id) == "string" then `regions.{r.id}` else `regions[{i}]`)
			end
		end
	else
		one(m, "manifest")
	end
end

-- The map's regions: the manifest's list, or the one region a map without `regions` is.
function ManifestSchema.regions(m: any): { any }
	if type(m.regions) == "table" and #m.regions > 0 then
		return m.regions
	end
	return {
		{
			id = m.id,
			name = m.name,
			genre = nil,
			neighbors = {},
			raidSeconds = m.raidSeconds,
			unlock = { kind = "open" },
			tier = m.tier,
			levelBand = m.levelBand,
		},
	}
end

-- The map's entry tier (MapList.tier): the lowest tier among its open regions; 1 when none
-- sets one.
function ManifestSchema.entryTier(m: any): number
	local best: number? = nil
	for _, r in ManifestSchema.regions(m) do
		if type(r.unlock) == "table" and r.unlock.kind == "open" then
			local t = if type(r.tier) == "number" then r.tier else 1
			best = if best then math.min(best, t) else t
		end
	end
	return best or 1
end

-- The region a raid server uses for a player's teleport data (never trusted): the requested
-- region if it is an open region of this map, else the default region (the map id). Old
-- teleport data without a region, a hostile value or a locked region all give the default.
function ManifestSchema.resolveRegion(m: any, teleportData: any): string
	local regions = ManifestSchema.regions(m)
	local default = regions[1].id
	local want = if type(teleportData) == "table" then rawget(teleportData, "regionId") else nil
	if type(want) ~= "string" or #want > ManifestSchema.RegionIdMax then
		return default
	end
	for _, r in regions do
		if r.id == want then
			return if type(r.unlock) == "table" and r.unlock.kind == "open" then want else default
		end
	end
	return default
end

-- The rift point a raid server drops a squad at (OT-200; docs/rift_points.md section 5). The
-- teleport data is never trusted: its riftId counts only when it is a string rift id of
-- `regionId`; anything else (missing, wrong type, too long, unknown, another region's) gives
-- the region's default rift (the default = true one, else the first by id). Never random.
-- A region without rifts (or an unknown region) gives "".
function ManifestSchema.resolveRift(m: any, regionId: string, teleportData: any): string
	local region = nil
	for _, r in ManifestSchema.regions(m) do
		if type(r) == "table" and r.id == regionId then
			region = r
			break
		end
	end
	local rifts = if region then region.rifts else nil
	if type(rifts) ~= "table" then
		return ""
	end
	local want = if type(teleportData) == "table" then rawget(teleportData, "riftId") else nil
	if type(want) == "string" and #want <= ManifestSchema.RiftIdMax then
		for _, r in rifts do
			if type(r) == "table" and r.id == want then
				return want
			end
		end
	end
	local first: string? = nil
	for _, r in rifts do
		if type(r) == "table" and type(r.id) == "string" then
			if r.default == true then
				return r.id
			end
			if first == nil or r.id < first then
				first = r.id
			end
		end
	end
	return first or ""
end

function ManifestSchema.validate(
	m: any,
	itemDb: any,
	lootTables: any,
	lightingPresets: any,
	killerIds: { string },
	sounds: { [string]: any },
	mobIds: { string }?
): (boolean, { string })
	local errs = {}
	local function check(cond: boolean, msg: string)
		if not cond then
			table.insert(errs, msg)
		end
	end
	if type(m) ~= "table" then
		return false, { "manifest must be a table" }
	end
	check(type(m.id) == "string" and string.match(m.id, "^[a-z][a-z0-9_]*$") ~= nil, "id: lowercase a-z0-9_")
	check(type(m.name) == "string" and #m.name > 0 and #m.name <= 40, "name: 1-40 characters")
	check(contains(ManifestSchema.Themes, m.theme), "theme: one of " .. table.concat(ManifestSchema.Themes, ", "))
	check(type(m.author) == "string", "author: string")
	check(type(m.version) == "string", "version: string")
	check(
		type(m.size) == "table" and type(m.size.x) == "number" and type(m.size.z) == "number",
		"size: { x = studs, z = studs }"
	)
	if type(m.size) == "table" and type(m.size.x) == "number" and type(m.size.z) == "number" then
		check(m.size.x >= 64 and m.size.x <= 2048 and m.size.z >= 64 and m.size.z <= 2048, "size: 64-2048 studs a side")
	end
	check(type(m.playerCap) == "number" and m.playerCap >= 1 and m.playerCap <= 8, "playerCap: 1-8")
	check(type(m.raidSeconds) == "number" and m.raidSeconds >= 120 and m.raidSeconds <= 3600, "raidSeconds: 120-3600")
	if m.extractSeconds ~= nil then
		check(
			type(m.extractSeconds) == "number" and m.extractSeconds >= 3 and m.extractSeconds <= 60,
			"extractSeconds: 3-60"
		)
	end
	check(type(m.lighting) == "string" and lightingPresets[m.lighting] ~= nil, "lighting: a LightingPresets name")
	if m.lootLevel ~= nil then
		-- weapon rolls (OT-069, docs/weapon-scaling.md): world loot starts at this level
		check(
			type(m.lootLevel) == "number" and m.lootLevel % 1 == 0 and m.lootLevel >= 1 and m.lootLevel <= 50,
			"lootLevel: whole number 1-50"
		)
	end

	local tables = table.clone(lootTables)
	if m.lootTableOverrides ~= nil then
		check(type(m.lootTableOverrides) == "table", "lootTableOverrides: table")
		if type(m.lootTableOverrides) == "table" then
			for name, t in m.lootTableOverrides do
				tables[name] = t
				local okEntries = type(t) == "table" and type(t.entries) == "table" and #t.entries > 0
				check(okEntries, `lootTableOverrides.{name}: needs entries`)
				if okEntries then
					for i, e in t.entries do
						check(
							type(e.weight) == "number" and e.weight >= 0,
							`lootTableOverrides.{name}[{i}]: weight >= 0`
						)
						check(
							e.item == nil or itemDb.get(e.item) ~= nil,
							`lootTableOverrides.{name}[{i}]: unknown item {e.item}`
						)
					end
				end
			end
		end
	end
	if m.defaultLootTable ~= nil then
		check(tables[m.defaultLootTable] ~= nil, "defaultLootTable: unknown table")
	end
	check(m.threats == nil, "threats: renamed to killers = { { archetype = <id>, count = n } }")
	check(m.ambientSoundId == nil, "ambientSoundId: use ambience = { <Sounds name>, ... }")
	if m.ambience ~= nil then
		check(type(m.ambience) == "table", "ambience: list of Sounds names")
		if type(m.ambience) == "table" then
			for _, name in m.ambience do
				check(sounds[name] ~= nil, `ambience: unknown sound {name}`)
			end
		end
	end
	check(type(m.killers) == "table", "killers: table (may be empty)")
	if type(m.killers) == "table" then
		local total = 0
		for i, k in m.killers do
			check(type(k) == "table" and contains(killerIds, k.archetype), `killers[{i}]: unknown archetype`)
			local okCount = type(k) == "table" and type(k.count) == "number" and k.count >= 0 and k.count <= 4
			check(okCount, `killers[{i}]: count 0-4`)
			if okCount then
				total += k.count
			end
		end
		check(total <= 6, "killers: at most 6 in total")
	end

	validateMobs(m.mobs, mobIds, check)
	validateRegions(m, killerIds, mobIds, check)
	validateLevels(m, check)

	return #errs == 0, errs
end

-- OT-140: the capture markers a built map may carry (Markers.QuestTags: Zone and Item).
-- They are ground Attachments, not manifest fields, so they are checked from their attributes: zones is a
-- list of each EX_QuestZone's attributes, items the number of EX_QuestItem markers. The limits
-- match Shared/Quests/objectives/capture (tested). Returns ok and the problems.
ManifestSchema.QuestMarkers = table.freeze({ maxZones = 3, maxItems = 1, minRadius = 6, maxRadius = 14 })

function ManifestSchema.questMarkers(zones: { any }, items: number): (boolean, { string })
	local limits = ManifestSchema.QuestMarkers
	local problems: { string } = {}
	local function report(ok: boolean, msg: string)
		if not ok then
			table.insert(problems, msg)
		end
	end
	report(#zones <= limits.maxZones, `EX_QuestZone: at most {limits.maxZones}`)
	report(items <= limits.maxItems, `EX_QuestItem: at most {limits.maxItems}`)
	local seen: { [string]: boolean } = {}
	for i, attrs in zones do
		local id = if type(attrs) == "table" then attrs.ZoneId else nil
		local radius = if type(attrs) == "table" then attrs.Radius else nil
		local okId = type(id) == "string" and #id <= 24 and string.match(id, "^[a-z][a-z0-9_]*$") ~= nil
		report(okId, `EX_QuestZone {i}: ZoneId must be a lower_snake_case id`)
		if okId then
			report(not seen[id], `EX_QuestZone {i}: duplicate ZoneId {id}`)
			seen[id] = true
		end
		report(
			type(radius) == "number" and radius >= limits.minRadius and radius <= limits.maxRadius,
			`EX_QuestZone {i}: Radius must be {limits.minRadius} to {limits.maxRadius}`
		)
	end
	return #problems == 0, problems
end

return ManifestSchema
