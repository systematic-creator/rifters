--!strict
-- The leader's last drop per map (profile v10 `lastDrop`; docs/rift_points.md section 7.1).
-- Pure: no Roblox state, no requires. Stash.sanitize calls `clean`; the map server calls `set`
-- after a successful landing; the hub calls `openingPick` to open Drop Select. Nothing here is
-- ever filled from a client remote.
--   lastDrop = { [mapId] = { region = regionId, rift = riftId } }
-- Ids are ^[a-z][a-z0-9_]*$, 1 to 32 characters. At most MaxMaps maps (extra keys dropped,
-- stable by id). A missing or hostile block is {}. `rift` may be absent for a map without rifts.
local LastDrop = {}

export type Entry = { region: string, rift: string? }
export type Block = { [string]: Entry }

LastDrop.MaxMaps = 16
LastDrop.MaxIdLength = 32

-- A safe id: a string, 1 to 32 characters of a-z 0-9 _, starting with a letter.
function LastDrop.validId(v: any): boolean
	return type(v) == "string"
		and #v >= 1
		and #v <= LastDrop.MaxIdLength
		and string.match(v, "^[a-z][a-z0-9_]*$") ~= nil
end

function LastDrop.empty(): Block
	return {}
end

local function cleanEntry(raw: any): Entry?
	if type(raw) ~= "table" or not LastDrop.validId(raw.region) then
		return nil
	end
	local entry: Entry = { region = raw.region }
	if raw.rift ~= nil then
		if not LastDrop.validId(raw.rift) then
			return nil
		end
		entry.rift = raw.rift
	end
	return entry
end

-- Sanitize a stored block: unknown keys and bad entries dropped, at most MaxMaps maps (the
-- first MaxMaps ids in sorted order are kept, so the result does not depend on table order).
function LastDrop.clean(raw: any): Block
	local out: Block = {}
	if type(raw) ~= "table" then
		return out
	end
	local ids: { string } = {}
	for key, value in raw do
		if LastDrop.validId(key) and cleanEntry(value) ~= nil then
			table.insert(ids, key)
		end
	end
	table.sort(ids)
	for i = 1, math.min(#ids, LastDrop.MaxMaps) do
		local id = ids[i]
		out[id] = cleanEntry(raw[id]) :: Entry
	end
	return out
end

-- The entry for a map (a copy), or nil.
function LastDrop.get(block: any, mapId: string): Entry?
	if type(block) ~= "table" or not LastDrop.validId(mapId) then
		return nil
	end
	local entry = cleanEntry(block[mapId])
	return entry
end

-- Remember a drop. Returns false (and changes nothing) on a bad id. When a new map would go
-- over MaxMaps, another map is evicted: the last id in sorted order (stable, by id).
function LastDrop.set(block: Block, mapId: string, region: string, rift: string?): boolean
	if not LastDrop.validId(mapId) or not LastDrop.validId(region) then
		return false
	end
	if rift ~= nil and not LastDrop.validId(rift) then
		return false
	end
	if block[mapId] == nil then
		local ids: { string } = {}
		for id in block do
			table.insert(ids, id)
		end
		if #ids >= LastDrop.MaxMaps then
			table.sort(ids)
			for i = #ids, LastDrop.MaxMaps, -1 do
				block[ids[i]] = nil
			end
		end
	end
	block[mapId] = { region = region, rift = rift }
	return true
end

-- Is a manifest region unlocked at `nowUtc` ("YYYY-MM-DD")? `open` (or no unlock: a legacy
-- single-region map) is open; `date` opens on its day; anything else (community) is closed.
local function regionOpen(region: any, nowUtc: string): boolean
	local u = region.unlock
	if u == nil then
		return true
	end
	if type(u) ~= "table" then
		return false
	end
	if u.kind == "open" then
		return true
	end
	if u.kind == "date" and type(u.utc) == "string" and string.match(u.utc, "^%d%d%d%d%-%d%d%-%d%d$") then
		return nowUtc >= u.utc
	end
	return false
end

-- A region's default rift: the one marked default = true, else the first by id; nil without.
local function defaultRift(region: any): string?
	local first: string? = nil
	if type(region.rifts) ~= "table" then
		return nil
	end
	for _, r in region.rifts do
		if type(r) == "table" and type(r.id) == "string" then
			if r.default == true then
				return r.id
			end
			if first == nil or r.id < first then
				first = r.id
			end
		end
	end
	return first
end

local function hasRift(region: any, riftId: string): boolean
	if type(region.rifts) ~= "table" then
		return false
	end
	for _, r in region.rifts do
		if type(r) == "table" and r.id == riftId then
			return true
		end
	end
	return false
end

-- Where Drop Select opens. `lastForMap` is the leader's entry for this map (or nil);
-- `regions` the map's manifest regions ({ id, unlock?, rifts? }, the first is the default);
-- `nowUtc` today's UTC date. Returns region, rift (nil: no rifts) and "last" or "default".
-- The last pick is used only when its region is one of `regions`, unlocked now, and its rift
-- still belongs to it (or, for a region without rifts, it names none). Anything else fails
-- closed to the standard default: the first region and its default rift.
function LastDrop.openingPick(lastForMap: any, regions: { any }, nowUtc: string): (string?, string?, string)
	local first = regions[1]
	local last = cleanEntry(lastForMap)
	if last then
		for _, region in regions do
			if type(region) == "table" and region.id == last.region then
				local riftOk = if last.rift ~= nil then hasRift(region, last.rift) else defaultRift(region) == nil
				if regionOpen(region, nowUtc) and riftOk then
					return last.region, last.rift, "last"
				end
				break
			end
		end
	end
	if type(first) ~= "table" or type(first.id) ~= "string" then
		return nil, nil, "default"
	end
	return first.id, defaultRift(first), "default"
end

return LastDrop
