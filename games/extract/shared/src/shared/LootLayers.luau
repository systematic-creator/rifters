--!strict
-- OT-179: loot layers (docs/loot_layers.md section 1). Pure: builds a map's loot table from the
-- named base table (LootTables, or the manifest's lootTableOverrides) and the world layers:
--
--   general  items tagged genres = { "all" }, and every component (category "component")
--   genre    items tagged with the map's genre
--   map      items whose new optional `maps` field names the map ("dust_creek") or one of its
--            regions ("dust_creek:dust_creek"); they drop only there
--
-- What compose does, in order:
--   1. A map with no genre (no MapList entry, or no `genre`) gets the base table unchanged.
--   2. Map-layer rows for another map are dropped.
--   3. In a general table (table-level genres { "all" }): an off-genre item (tagged only with
--      other genres) becomes the nearest-value item of the same rarity and kind from the map's
--      genre; then the genre share of the non-empty weight is moved to 30 % when it is outside
--      22-38 % (section 1.1).
--   4. The map's own items join any table with general rows, 8 % of its non-empty weight.
--   5. A container's `affinity` (ContainerTypes) tilts the general rows it names.
--
-- Every move in 3-5 is value-matched: the weight a row gains is taken from donor rows whose
-- weight-averaged value equals the gained value, so a composed table keeps today's expected
-- value per roll and total weight. The empty weight and the roll count never change, so a
-- container never rolls more (bible 3.5). Composed weights may be fractional (Weighted.pick
-- uses a float draw).
local ItemDb = require(script.Parent.ItemDb)
local LootTables = require(script.Parent.LootTables)
local MapList = require(script.Parent.MapList)
local ContainerTypes = require(script.Parent.ContainerTypes)

local LootLayers = {}

LootLayers.GenreTarget = 0.30
LootLayers.GenreRange = { 0.22, 0.38 }
LootLayers.MapTarget = 0.08
LootLayers.MapRange = { 0.04, 0.12 }
LootLayers.GeneralRange = { 0.45, 0.65 }
-- How many genre items a general table with none gets (the cheapest of the table's rarities).
LootLayers.GenreFill = 4

export type Row = { item: string?, weight: number, min: number?, max: number?, genres: { string }? }
export type Table = { rolls: number?, genres: { string }?, entries: { Row } }
-- `tier`: the region tier T (enemy_levels.md section 5; default 1). OT-195: the composed table's
-- value per roll is RF(T) = 1 + 0.10 * (T - 1) times tier 1's (at most 1.60), the extra in the
-- general and component layers (LootLayers.scaleValue).
export type Options = { tables: { [string]: any }?, container: string?, genre: string?, tier: number? }

local function contains(list: { string }?, v: string): boolean
	return list ~= nil and table.find(list, v) ~= nil
end

local function itemOf(id: string?): any
	return if id then ItemDb.get(id) else nil
end

-- The map's genre: the options' override, else its MapList entry.
function LootLayers.genreOf(mapId: string): string?
	for _, entry in MapList do
		if entry.id == mapId then
			return entry.genre
		end
	end
	return nil
end

-- The id of the manifest region whose footprint (origin, size) holds (x, z), as
-- EnemyLevelService.regionAt reads it; nil for a map without regions or outside them.
function LootLayers.regionAt(manifest: any, x: number, z: number): string?
	for _, r in (manifest and manifest.regions) or {} do
		local o, size = r.origin, r.size
		if type(o) == "table" and type(size) == "table" then
			if math.abs(x - o[1]) <= size[1] / 2 and math.abs(z - o[3]) <= size[2] / 2 then
				return r.id
			end
		end
	end
	return nil
end

-- Whether an item's `maps` names this map or region.
function LootLayers.onMap(item: any, mapId: string, regionId: string?): boolean
	if item == nil or item.maps == nil then
		return false
	end
	for _, m in item.maps do
		if m == mapId or (regionId ~= nil and m == mapId .. ":" .. regionId) then
			return true
		end
	end
	return false
end

-- The layer of one row: "empty", "map", "foreign" (another map's item), "general", "genre"
-- or "off" (tagged only with other genres).
function LootLayers.layerOf(row: Row, genre: string, mapId: string, regionId: string?): string
	local item = itemOf(row.item)
	if row.item == nil then
		return "empty"
	end
	if item == nil then
		return "general"
	end
	if item.maps ~= nil then
		return if LootLayers.onMap(item, mapId, regionId) then "map" else "foreign"
	end
	if contains(item.genres, "all") or item.category == "component" then
		return "general"
	end
	if contains(item.genres, genre) then
		return "genre"
	end
	return "off"
end

-- Coins one roll of a row gives on average.
local function rowValue(row: Row): number
	local item = itemOf(row.item)
	if item == nil then
		return 0
	end
	local lo = row.min or 1
	local hi = row.max or lo
	return item.value * (lo + hi) / 2
end

-- Expected coins per roll of a table and its total weight.
function LootLayers.expectedValue(t: any): number
	local total, value = 0, 0
	for _, row in t.entries do
		total += row.weight
		value += row.weight * rowValue(row)
	end
	return if total > 0 then (t.rolls or 1) * value / total else 0
end

-- Value-matched move: give each gains[i] weight to rows[i] and take the same total weight,
-- and the same value, from `donors` (row indices). Donors split into a high and a low group
-- around the gained average value; each group gives in proportion to its rows' weights. When
-- the donors cannot match (all above or all below, or too little weight), the rest of the
-- gain is taken from every donor by weight. Returns the weight actually moved.
local function moveWeight(rows: { Row }, gains: { [number]: number }, donors: { number }): number
	local gain, gainValue = 0, 0
	for i, g in gains do
		gain += g
		gainValue += g * rowValue(rows[i])
	end
	if gain <= 0 or #donors == 0 then
		return 0
	end
	local target = gainValue / gain
	local high, low = {}, {}
	local wh, vh, wl, vl = 0, 0, 0, 0
	for _, d in donors do
		local r = rows[d]
		local v = rowValue(r)
		if v >= target then
			table.insert(high, d)
			wh += r.weight
			vh += r.weight * v
		else
			table.insert(low, d)
			wl += r.weight
			vl += r.weight * v
		end
	end
	local fromHigh, fromLow
	if wh > 0 and wl > 0 then
		local ah, al = vh / wh, vl / wl
		-- x from high, gain - x from low: x * ah + (gain - x) * al = gain * target
		local share = if ah > al then (target - al) / (ah - al) else 1
		-- the most weight both groups can give at this mix
		local scale = 1
		if share > 0 and gain * share > wh then
			scale = math.min(scale, wh / (gain * share))
		end
		if share < 1 and gain * (1 - share) > wl then
			scale = math.min(scale, wl / (gain * (1 - share)))
		end
		scale *= 0.999 -- never empty a donor row completely
		fromHigh, fromLow = gain * scale * share, gain * scale * (1 - share)
	elseif wh > 0 then
		-- every donor is worth at least the gain: only exact when they are worth the same
		fromHigh, fromLow = math.min(gain, wh * 0.999), 0
	else
		fromHigh, fromLow = 0, math.min(gain, wl * 0.999)
	end
	for _, d in high do
		rows[d].weight -= fromHigh * rows[d].weight / wh
	end
	for _, d in low do
		rows[d].weight -= fromLow * rows[d].weight / wl
	end
	-- what the matched mix could not give comes from every donor by weight; compose's last
	-- step (settle) puts the value back
	local moved = fromHigh + fromLow
	local left = 0
	for _, d in donors do
		left += rows[d].weight
	end
	local rest = math.min(gain - moved, left * 0.999)
	if rest > 0 then
		for _, d in donors do
			rows[d].weight -= rest * rows[d].weight / left
		end
		moved += rest
	end
	if moved <= 0 then
		return 0
	end
	local k = moved / gain
	for i, g in gains do
		rows[i].weight += g * k
	end
	return moved
end

local function indicesOf(rows: { Row }, layers: { string }, layer: string): { number }
	local out = {}
	for i in rows do
		if layers[i] == layer then
			table.insert(out, i)
		end
	end
	return out
end

local function weightOf(rows: { Row }, idx: { number }): number
	local w = 0
	for _, i in idx do
		w += rows[i].weight
	end
	return w
end

local RarityOrder = { common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5 }

-- Loot-eligible items of a genre (not general, not a component, not faction or quest stock,
-- not a map item), sorted by value then id.
local function genrePool(genre: string): { any }
	local pool = {}
	for _, item in ItemDb.ById do
		if
			contains(item.genres, genre)
			and not contains(item.genres, "all")
			and item.category ~= "component"
			and item.exclusiveTo == nil
			and item.maps == nil
		then
			table.insert(pool, item)
		end
	end
	table.sort(pool, function(a, b)
		if a.value ~= b.value then
			return a.value < b.value
		end
		return a.id < b.id
	end)
	return pool
end

local function isWeapon(item: any): boolean
	return item ~= nil and item.category == "weapon"
end

-- The nearest-value same-rarity, same-kind (weapon or not) genre item for an off-genre one.
local function substitute(item: any, pool: { any }): any?
	local best, bestGap = nil, math.huge
	for _, cand in pool do
		if cand.rarity == item.rarity and isWeapon(cand) == isWeapon(item) then
			local gap = math.abs(cand.value - item.value)
			if gap < bestGap then
				best, bestGap = cand, gap
			end
		end
	end
	return best
end

local function nonEmptyWeight(rows: { Row }, layers: { string }): number
	local w = 0
	for i, r in rows do
		if layers[i] ~= "empty" then
			w += r.weight
		end
	end
	return w
end

-- Tilts the weights of one layer's rows towards higher (or lower) values, keeping the layer's
-- total weight, until the layer's value sum is `target` or the nearest it can reach.
local function tilt(rows: { Row }, idx: { number }, target: number)
	local total, vmax = 0, 0
	for _, i in idx do
		total += rows[i].weight
		vmax = math.max(vmax, rowValue(rows[i]))
	end
	if total <= 0 or vmax <= 0 then
		return
	end
	local base: { [number]: number } = {}
	for _, i in idx do
		base[i] = rows[i].weight
	end
	local function apply(lambda: number): number
		local z = 0
		for _, i in idx do
			z += base[i] * math.exp(lambda * rowValue(rows[i]) / vmax)
		end
		local value = 0
		for _, i in idx do
			rows[i].weight = total * base[i] * math.exp(lambda * rowValue(rows[i]) / vmax) / z
			value += rows[i].weight * rowValue(rows[i])
		end
		return value
	end
	local lo, hi = -40, 40
	if apply(lo) >= target then
		return
	end
	if apply(hi) <= target then
		return
	end
	for _ = 1, 80 do
		local mid = (lo + hi) / 2
		if apply(mid) < target then
			lo = mid
		else
			hi = mid
		end
	end
	apply((lo + hi) / 2)
end

-- The last step of compose: the non-empty weight back to the base table's (dropped rows) and
-- the value per roll back to the base's, absorbed inside the general layer first, then the
-- genre and map layers, so the layer shares stay where steps 3-5 put them.
local function settle(rows: { Row }, layers: { string }, nonEmpty: number, value: number)
	local now = nonEmptyWeight(rows, layers)
	if now <= 0 then
		return
	end
	for i, row in rows do
		if layers[i] ~= "empty" then
			row.weight *= nonEmpty / now
		end
	end
	for _, layer in { "general", "genre", "map", "off" } do
		local current = 0
		for _, row in rows do
			current += row.weight * rowValue(row)
		end
		local gap = value - current
		if math.abs(gap) <= 1e-6 * math.max(value, 1) then
			return
		end
		local idx = indicesOf(rows, layers, layer)
		local layerValue = 0
		for _, i in idx do
			layerValue += rows[i].weight * rowValue(rows[i])
		end
		tilt(rows, idx, layerValue + gap)
	end
end

-- The weight share of each layer among a table's non-empty rows.
function LootLayers.shares(t: any, mapId: string, regionId: string?, genre: string?): { [string]: number }
	local g = genre or LootLayers.genreOf(mapId) or ""
	local out: { [string]: number } = { general = 0, genre = 0, map = 0, off = 0, foreign = 0 }
	local total = 0
	for _, row in t.entries do
		local layer = LootLayers.layerOf(row, g, mapId, regionId)
		if layer ~= "empty" then
			out[layer] = (out[layer] or 0) + row.weight
			total += row.weight
		end
	end
	if total > 0 then
		for k, v in out do
			out[k] = v / total
		end
	end
	return out
end

-- OT-195 (enemy_levels.md section 5, loot_layers.md section 1.3): level and tier factors.
-- RF(T) scales a region's containers and loot spots; the loot-tier factor scales mob pools.
LootLayers.RegionFactorStep = 0.10
LootLayers.RegionFactorMax = 1.60
LootLayers.LootTierFactorStep = 0.08
LootLayers.LootTierFactorMax = 1.40
LootLayers.MaxLootTier = 6
-- At least this share of a table's empty weight stays empty when a higher tier fills it.
LootLayers.EmptyKeep = 0.5

-- RF(T) = 1 + 0.10 * (T - 1), at most 1.60; 1 for tier 1 or no tier.
function LootLayers.regionFactor(tier: number?): number
	local t = math.max(1, math.floor(tier or 1))
	return math.min(1 + LootLayers.RegionFactorStep * (t - 1), LootLayers.RegionFactorMax)
end

-- The loot tier's value factor 1 + 0.08 * (t - 1), at most 1.40; 1 for tier 1 or no tier.
function LootLayers.lootTierFactor(lootTier: number?): number
	local t = math.max(1, math.floor(lootTier or 1))
	return math.min(1 + LootLayers.LootTierFactorStep * (t - 1), LootLayers.LootTierFactorMax)
end

-- Whether a row's layer takes a higher tier's extra value: general items and components.
-- Every other layer (genre, map, off-genre, another map's item) is held at its tier-1 value.
local function scales(layer: string): boolean
	return layer == "general"
end

local function stackOf(row: Row): number
	local item = itemOf(row.item)
	return if item and type(item.stack) == "number" then item.stack else 1
end

-- Coins per roll of each layer: { [layer] = value }, from rows weighted over the whole table
-- (the empty weight included), times the roll count.
function LootLayers.layerValues(t: any, genre: string?, mapId: string?, regionId: string?): { [string]: number }
	local total = 0
	for _, row in t.entries do
		total += row.weight
	end
	local out: { [string]: number } = {}
	if total <= 0 then
		return out
	end
	for _, row in t.entries do
		local layer = LootLayers.layerOf(row, genre or "", mapId or "", regionId)
		out[layer] = (out[layer] or 0) + (t.rolls or 1) * row.weight * rowValue(row) / total
	end
	return out
end

-- A copy of `t` whose expected value per roll is `factor` times `base`'s (default `t` itself),
-- with every layer but the general one held at `base`'s value per roll. Weight never moves
-- into or out of the table and the roll count never changes, so a spot never rolls more:
--   0. rows `base` lacks (tier rows) dilute the held layers; their weights are raised back;
--   1. up to half the empty weight becomes general rows (higher tiers are empty less often);
--   2. the rest comes from more of the same: each general row is split into itself and a copy
--      with a larger count, stackable rows (components) first; items' values never change.
-- A table with no general rows keeps its value (nothing may carry the extra). When `t`'s own
-- rows are worth more than the target (rich tier rows), general weight goes empty instead.
function LootLayers.scaleValue(
	t: any,
	factor: number,
	base: any?,
	genre: string?,
	mapId: string?,
	regionId: string?
): any
	local ref = base or t
	if factor == 1 and ref == t then
		return t
	end
	local g, m = genre or "", mapId or ""
	local refTotal, refValue, refHeld = 0, 0, 0
	for _, row in ref.entries do
		refTotal += row.weight
		local v = row.weight * rowValue(row)
		refValue += v
		if not scales(LootLayers.layerOf(row, g, m, regionId)) then
			refHeld += v
		end
	end
	if refTotal <= 0 then
		return t
	end
	refValue /= refTotal -- per roll
	refHeld /= refTotal

	local rows: { Row } = {}
	local layers: { string } = {}
	for _, row in t.entries do
		table.insert(rows, table.clone(row))
		table.insert(layers, LootLayers.layerOf(row, g, m, regionId))
	end
	local function sums(): (number, number, number, number, number, number)
		local total, value, heldW, heldV, genW, genV = 0, 0, 0, 0, 0, 0
		for i, row in rows do
			total += row.weight
			local v = row.weight * rowValue(row)
			value += v
			if layers[i] == "empty" then
				continue
			elseif scales(layers[i]) then
				genW += row.weight
				genV += v
			else
				heldW += row.weight
				heldV += v
			end
		end
		return total, value, heldW, heldV, genW, genV
	end

	-- 0. the held layers back at the reference value per roll: scale their weights by k, where
	--    k * heldV / (total + (k - 1) * heldW) = refHeld
	local total, _, heldW, heldV = sums()
	if ref ~= t and heldV > 0 then
		local denom = heldV - refHeld * heldW
		if denom > 0 then
			local k = refHeld * (total - heldW) / denom
			for i, row in rows do
				if layers[i] ~= "empty" and not scales(layers[i]) then
					row.weight *= k
				end
			end
		end
	end

	local value, genW, genV
	total, value, _, _, genW, genV = sums()
	local need = factor * refValue * total - value -- in weight x coins
	if genW <= 0 or math.abs(need) <= 1e-9 * math.max(value, 1) then
		return { rolls = t.rolls, genres = t.genres, entries = rows }
	end

	if need < 0 then
		-- rows richer than the target: general weight goes empty, keeping the total weight
		local keep = math.max(0, (genV + need) / genV)
		local freed = 0
		for i, row in rows do
			if scales(layers[i]) then
				freed += row.weight * (1 - keep)
				row.weight *= keep
			end
		end
		local emptyRow: Row? = nil
		for i, row in rows do
			if layers[i] == "empty" then
				emptyRow = row
				break
			end
		end
		if emptyRow then
			emptyRow.weight += freed
		else
			table.insert(rows, { weight = freed })
			table.insert(layers, "empty")
		end
		return { rolls = t.rolls, genres = t.genres, entries = rows }
	end

	-- 1. empty weight into the general rows (in proportion to their weights)
	local emptyW = 0
	for i, row in rows do
		if layers[i] == "empty" then
			emptyW += row.weight
		end
	end
	local avg = genV / genW
	if emptyW > 0 and avg > 0 then
		local move = math.min(emptyW * (1 - LootLayers.EmptyKeep), need / avg)
		for i, row in rows do
			if layers[i] == "empty" then
				row.weight -= move * row.weight / emptyW
			end
		end
		for i, row in rows do
			if scales(layers[i]) then
				row.weight += move * row.weight / genW
			end
		end
		need -= move * avg
	end

	-- 2. more of the same: split rows so their expected count rises by the factor k
	if need > 1e-9 then
		local stackV = 0
		for i, row in rows do
			if scales(layers[i]) and stackOf(row) > 1 then
				stackV += row.weight * rowValue(row)
			end
		end
		local stackOnly = stackV > 0
		local pool = stackV
		if not stackOnly then
			for i, row in rows do
				if scales(layers[i]) then
					pool += row.weight * rowValue(row)
				end
			end
		end
		if pool > 0 then
			local k = 1 + need / pool
			local n = #rows
			for i = 1, n do
				local row = rows[i]
				if scales(layers[i]) and (not stackOnly or stackOf(row) > 1) and row.weight > 0 then
					local lo = row.min or 1
					local hi = row.max or lo
					local extra = (lo + hi) / 2 * (k - 1) -- the extra count each roll of this row needs
					local step = math.max(1, math.ceil(extra))
					local share = extra / step
					local copy = table.clone(row)
					copy.min, copy.max = lo + step, hi + step
					copy.weight = row.weight * share
					row.weight *= 1 - share
					table.insert(rows, copy)
					table.insert(layers, layers[i])
				end
			end
		end
	end

	local out = {}
	for _, row in rows do
		if row.weight > 1e-9 then
			table.insert(out, row)
		end
	end
	return { rolls = t.rolls, genres = t.genres, entries = out }
end

-- A mob pool at loot tier `lootTier` (enemy_levels.md section 5): the rows with `minTier` above
-- the tier are left out, and the value per roll is the loot-tier factor times tier 1's, the
-- extra in components and general items. The rows come back without `minTier`, so the drop roll
-- (MobRules.tierTable at tier 1) keeps every one of them. Tier 1 (or none) returns the pool
-- itself when it has no tier rows.
function LootLayers.levelTable(lootTable: any, lootTier: number?): any
	local tier = math.clamp(math.floor(lootTier or 1), 1, LootLayers.MaxLootTier)
	local function at(t: number): any
		local entries = {}
		local held = false
		for _, e in lootTable.entries do
			if type(e.minTier) == "number" then
				held = true
				if e.minTier > t then
					continue
				end
			end
			local row = table.clone(e)
			row.minTier = nil
			table.insert(entries, row)
		end
		if not held then
			return lootTable
		end
		local out = table.clone(lootTable)
		out.entries = entries
		return out
	end
	local base = at(1)
	if tier == 1 then
		return base
	end
	return LootLayers.scaleValue(at(tier), LootLayers.lootTierFactor(tier), base)
end

function LootLayers.isGeneralTable(t: any): boolean
	return contains(t.genres, "all")
end

local memo: { [any]: { [string]: any } } = setmetatable({}, { __mode = "k" }) :: any
local DEFAULT_KEY = {}

-- Builds the composed table for one map (and region) from the named base table. `options`:
-- `tables` (the map's tables, LootTables plus manifest overrides; default LootTables),
-- `container` (a ContainerTypes id whose affinity applies), `genre` (override the map genre).
-- Returns nil when the table does not exist. Composed tables are cached per tables object.
function LootLayers.compose(mapId: string, regionId: string?, tableName: string, options: Options?): any
	local o: Options = options or {}
	local tables = o.tables or LootTables
	local base = tables[tableName]
	if base == nil then
		return nil
	end
	local genre = o.genre or LootLayers.genreOf(mapId)
	local tier = math.max(1, math.floor(o.tier or 1))
	if genre == nil then
		-- no genre layer to hold: tier 1 is the base table, a higher tier scales its general rows
		return if tier > 1
			then LootLayers.scaleValue(base, LootLayers.regionFactor(tier), nil, "", mapId, regionId)
			else base
	end
	local cacheKey = `{mapId}|{regionId or ""}|{tableName}|{o.container or ""}|{genre}|{tier}`
	local bucket = memo[o.tables or DEFAULT_KEY]
	if bucket == nil then
		bucket = {}
		memo[o.tables or DEFAULT_KEY] = bucket
	end
	local cached = bucket[cacheKey]
	if cached then
		return cached
	end

	local baseNonEmpty, baseValue = 0, 0
	for _, row in base.entries do
		if row.item ~= nil then
			baseNonEmpty += row.weight
			baseValue += row.weight * rowValue(row)
		end
	end
	-- Steps 2-6 for one genre-share target. Returns the rows, their layers, the genre share
	-- before step 3 moved it (nil: not moved) and whether the value per roll held.
	local function build(genreTarget: number): ({ Row }, { string }, number?, boolean)
		local startShare: number? = nil
		local rows: { Row } = {}
		local layers: { string } = {}
		for _, row in base.entries do
			local layer = LootLayers.layerOf(row, genre, mapId, regionId)
			if layer ~= "foreign" then
				table.insert(rows, table.clone(row))
				table.insert(layers, layer)
			end
		end
		local pool = genrePool(genre)

		if LootLayers.isGeneralTable(base) then
			-- off-genre items become the map genre's nearest equivalent
			for i, row in rows do
				if layers[i] == "off" then
					local swap = substitute(itemOf(row.item), pool)
					if swap then
						row.item = swap.id
						layers[i] = "genre"
					end
				end
			end
			-- genre share into range: fill a table with no genre rows from the pool, at the
			-- table's lowest rarity
			local nonEmpty = nonEmptyWeight(rows, layers)
			local genreIdx = indicesOf(rows, layers, "genre")
			local share = if nonEmpty > 0 then weightOf(rows, genreIdx) / nonEmpty else 0
			if nonEmpty > 0 and (share < LootLayers.GenreRange[1] or share > LootLayers.GenreRange[2]) then
				startShare = share
				if #genreIdx == 0 then
					local lowest = math.huge
					for i, row in rows do
						local item = itemOf(row.item)
						if layers[i] == "general" and item and RarityOrder[item.rarity] then
							lowest = math.min(lowest, RarityOrder[item.rarity])
						end
					end
					local added = 0
					for _, item in pool do
						if added >= LootLayers.GenreFill then
							break
						end
						if RarityOrder[item.rarity] == lowest and not isWeapon(item) then
							table.insert(rows, { item = item.id, weight = 0, genres = item.genres })
							table.insert(layers, "genre")
							added += 1
						end
					end
					genreIdx = indicesOf(rows, layers, "genre")
				end
				local generalIdx = indicesOf(rows, layers, "general")
				local want = genreTarget * nonEmpty - weightOf(rows, genreIdx)
				if want > 0 and #genreIdx > 0 then
					-- new rows share the gain inversely to value; existing rows by weight
					local gains: { [number]: number } = {}
					local current = weightOf(rows, genreIdx)
					local inv = 0
					for _, i in genreIdx do
						inv += 1 / math.max(rowValue(rows[i]), 1)
					end
					for _, i in genreIdx do
						gains[i] = if current > 0
							then want * rows[i].weight / current
							else want * (1 / math.max(rowValue(rows[i]), 1)) / inv
					end
					moveWeight(rows, gains, generalIdx)
				elseif want < 0 and #generalIdx > 0 then
					local gains: { [number]: number } = {}
					local current = weightOf(rows, generalIdx)
					for _, i in generalIdx do
						gains[i] = -want * rows[i].weight / current
					end
					moveWeight(rows, gains, genreIdx)
				end
			end
		end

		-- the map's own items: 8 % of the non-empty weight, taken from the general rows
		local generalIdx = indicesOf(rows, layers, "general")
		if #generalIdx > 0 then
			local present: { [string]: boolean } = {}
			for i, row in rows do
				if layers[i] == "map" and row.item then
					present[row.item] = true
				end
			end
			local mapItems = {}
			for _, item in ItemDb.ById do
				if LootLayers.onMap(item, mapId, regionId) and not present[item.id] and item.exclusiveTo == nil then
					table.insert(mapItems, item)
				end
			end
			table.sort(mapItems, function(a, b)
				return a.id < b.id
			end)
			local nonEmpty = nonEmptyWeight(rows, layers)
			local want = LootLayers.MapTarget * nonEmpty - weightOf(rows, indicesOf(rows, layers, "map"))
			if #mapItems > 0 and want > 0 then
				local inv = 0
				for _, item in mapItems do
					inv += 1 / item.value
				end
				local gains: { [number]: number } = {}
				for _, item in mapItems do
					table.insert(rows, { item = item.id, weight = 0, genres = item.genres })
					table.insert(layers, "map")
					gains[#rows] = want * (1 / item.value) / inv
				end
				moveWeight(rows, gains, generalIdx)
			end
		end

		-- container affinity: favoured general rows gain, the other general rows give
		local def = if o.container then ContainerTypes.Types[o.container] else nil
		local affinity = if def then (def :: any).affinity else nil
		if affinity then
			local gains: { [number]: number } = {}
			local donors = {}
			local any = false
			for _, i in indicesOf(rows, layers, "general") do
				local factor = rows[i].item and affinity[rows[i].item :: string]
				if factor and factor > 1 then
					gains[i] = rows[i].weight * (factor - 1)
					any = true
				else
					table.insert(donors, i)
				end
			end
			if any then
				moveWeight(rows, gains, donors)
			end
		end

		settle(rows, layers, baseNonEmpty, baseValue)
		local value = 0
		for _, row in rows do
			value += row.weight * rowValue(row)
		end
		return rows, layers, startShare, math.abs(value - baseValue) <= 1e-4 * math.max(baseValue, 1)
	end

	local rows, _, startShare, held = build(LootLayers.GenreTarget)
	if not held and startShare ~= nil then
		-- the value per roll comes first: the genre share goes as near the target as it can
		-- while the table keeps today's value (a rich genre cache keeps more genre rows)
		local good, bad = startShare, LootLayers.GenreTarget
		for _ = 1, 24 do
			local mid = (good + bad) / 2
			local _, _, _, ok = build(mid)
			if ok then
				good = mid
			else
				bad = mid
			end
		end
		rows = build(good)
	end

	local out: Table = { rolls = base.rolls, genres = base.genres, entries = {} }
	for _, row in rows do
		if row.weight > 1e-9 then
			table.insert(out.entries, row)
		end
	end
	if tier > 1 then
		-- OT-195: RF(T) on the composed table, the genre and map layers held at tier 1's value
		out = LootLayers.scaleValue(out, LootLayers.regionFactor(tier), nil, genre, mapId, regionId)
	end
	bucket[cacheKey] = out
	return out
end

return LootLayers
