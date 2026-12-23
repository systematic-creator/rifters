--!strict
-- OT-201: rift point checks (docs/rift_points.md sections 3.2 and 8). Builds every raid map
-- offline (map_budget's builder, containers included) and checks each region's EX_RiftPoint
-- markers against the manifest's regions[i].rifts and the placement rules:
--   * markers and manifest entries match both ways (RiftId once each, RiftName equal), and a
--     region with rifts has 2 or more (a map with rifts needs them in every region);
--   * footprint 14-24 studs a side, height 8-14; ExtractSeconds (optional) 6-12;
--   * centre at least 20 studs from the region's edge, and the footprint inside the region;
--   * flat distance (zone centre to marker centre) to every other rift of the region (60),
--     EX_KillerSpawn (60), EX_PatrolPoint and EX_MobSpawn (40), quest markers (30) and loot
--     spots (12); no overlap with an EX_Hazard;
--   * the floor: 8 landing slots (RiftRules.slots) plus the centre each stand on solid floor
--     with no solid part in the body (clip_scan's standing test), and the floor is flat.
-- A map without any rifts passes with a note, so the tool lands before the retrofits
-- (OT-208 to OT-210). Exits nonzero on any finding, one line per finding.
-- CLI (from the repo root): lune run games/extract/tools/rift_check.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local GAME = "games/extract"
local SHARED = GAME .. "/shared/src/shared/"
local Vector3 = roblox.Vector3

local function shared(name: string): any
	local path = SHARED .. name .. ".luau"
	return luau.load(fs.readFile(path), {
		debugName = path,
		environment = {
			script = { Parent = {} },
			require = function(_: any): any
				return error(`{name}: require is stubbed in rift_check`)
			end,
		},
	})()
end
local Config = shared("Config")
local Markers = shared("Markers")
local RiftRules = luau.load(fs.readFile(SHARED .. "RiftRules.luau"), {
	debugName = SHARED .. "RiftRules.luau",
	environment = {
		script = { Parent = { Config = "Config" } },
		require = function(_: any): any
			return Config
		end,
	},
})()

local RiftCheck = {}

-- Every distance and size rule, in one place. The rift-to-rift distance is Config's
-- RiftMinSeparation (OT-200); the slot ring and its count come from RiftRules.
RiftCheck.limits = table.freeze({
	rift = Config.RiftMinSeparation, -- 60: other rift points of the region
	killer = 60, -- EX_KillerSpawn
	patrol = 40, -- EX_PatrolPoint
	mob = 40, -- EX_MobSpawn
	quest = 30, -- EX_QuestZone, EX_QuestItem, EX_QuestEscortEnd
	loot = 12, -- EX_LootSpawn
	edge = 20, -- from the zone centre to the region's edge
	sideMin = 14,
	sideMax = 24,
	heightMin = 8,
	heightMax = 14,
	extractMin = 6,
	extractMax = 12,
	floorGap = 2, -- the zone's bottom is at most this far above its floor
	floorStep = 1, -- the floor under the slots varies by at most this much
})
local L = RiftCheck.limits

local T = Markers.Tags
local RIFT_TAG = T.RiftPoint
local A = Markers.RiftAttributes
-- tag -> { limit key, label }; quest tags are literal (they land with their objectives)
local CLEARANCES = {
	{ tag = T.KillerSpawn, key = "killer", label = "KillerSpawn" },
	{ tag = T.PatrolPoint, key = "patrol", label = "PatrolPoint" },
	{ tag = T.MobSpawn, key = "mob", label = "MobSpawn" },
	{ tag = "EX_QuestZone", key = "quest", label = "QuestZone" },
	{ tag = "EX_QuestItem", key = "quest", label = "QuestItem" },
	{ tag = "EX_QuestEscortEnd", key = "quest", label = "QuestEscortEnd" },
	{ tag = T.LootSpawn, key = "loot", label = "LootSpawn" },
}

-- Geometry (the standing and floor tests are clip_scan's, trimmed to what a zone needs) ------

type Box = { inst: any, pos: any, axes: { any }, half: { number }, lo: any, hi: any }

local function makeBox(inst: any): Box
	local cf, size = inst.CFrame, inst.Size
	local axes = { cf.RightVector, cf.UpVector, cf.LookVector }
	local half = { size.X / 2, size.Y / 2, size.Z / 2 }
	local ex, ey, ez = 0, 0, 0
	for k = 1, 3 do
		ex += math.abs(axes[k].X) * half[k]
		ey += math.abs(axes[k].Y) * half[k]
		ez += math.abs(axes[k].Z) * half[k]
	end
	local p = cf.Position
	return {
		inst = inst,
		pos = p,
		axes = axes,
		half = half,
		lo = Vector3.new(p.X - ex, p.Y - ey, p.Z - ez),
		hi = Vector3.new(p.X + ex, p.Y + ey, p.Z + ez),
	}
end

local function pointIn(b: Box, p: any): boolean
	local rel = p - b.pos
	for k = 1, 3 do
		if math.abs(rel:Dot(b.axes[k])) > b.half[k] then
			return false
		end
	end
	return true
end

local function isWedge(inst: any): boolean
	return inst.ClassName == "WedgePart" or inst.ClassName == "CornerWedgePart"
end

-- Highest solid top under (x, z) at or below y; nil if none.
local function surfaceBelow(boxes: { Box }, x: number, y: number, z: number): number?
	local best: number? = nil
	for _, b in boxes do
		if x >= b.lo.X and x <= b.hi.X and z >= b.lo.Z and z <= b.hi.Z and b.lo.Y <= y + 0.05 then
			local top: number? = nil
			if math.abs(b.axes[2].Y) > 0.999 then
				local rel = Vector3.new(x - b.pos.X, 0, z - b.pos.Z)
				if math.abs(rel:Dot(b.axes[1])) <= b.half[1] and math.abs(rel:Dot(b.axes[3])) <= b.half[3] then
					top = b.pos.Y + b.half[2] * math.sign(b.axes[2].Y)
				end
			else
				local yy = math.min(y + 0.05, b.hi.Y)
				while yy >= b.lo.Y do
					if pointIn(b, Vector3.new(x, yy, z)) then
						top = yy
						break
					end
					yy -= 0.25
				end
			end
			if top and top <= y + 0.05 and (best == nil or top > best) then
				best = top
			end
		end
	end
	return best
end

local function solidAt(boxes: { Box }, p: any): Box?
	for _, b in boxes do
		if
			p.X >= b.lo.X
			and p.X <= b.hi.X
			and p.Y >= b.lo.Y
			and p.Y <= b.hi.Y
			and p.Z >= b.lo.Z
			and p.Z <= b.hi.Z
			and pointIn(b, p)
		then
			return b
		end
	end
	return nil
end

local CHAR_ROOT, CHAR_FEET, CHAR_HEAD = 3, 3, 2.5 -- as clip_scan and RaidManager

local function flat(a: any, b: any): number
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

local function isMarker(inst: any): boolean
	for _, tag in T do
		if inst:HasTag(tag) then
			return true
		end
	end
	for _, c in CLEARANCES do
		if inst:HasTag(c.tag) then
			return true
		end
	end
	return false
end

-- The region footprints: the manifest's list, or the whole map as one region.
local function regionsOf(manifest: any): { any }
	if type(manifest.regions) == "table" and #manifest.regions > 0 then
		return manifest.regions
	end
	local size = manifest.size or {}
	return { { id = manifest.id, origin = { 0, 0, 0 }, size = { size.x or 0, size.z or 0 } } }
end

export type Result = {
	findings: { string },
	notes: { string },
	rows: { { map: string, region: string, rifts: number, markers: number } },
}

-- Check one built map folder against its manifest. Pure apart from reading the instances.
function RiftCheck.checkMap(map: any, manifest: any): Result
	local mapId = tostring(manifest.id)
	local result: Result = { findings = {}, notes = {}, rows = {} }
	local function find(region: string, rift: string, text: string)
		table.insert(result.findings, `{mapId}/{region}/{rift}: {text}`)
	end

	local regions = regionsOf(manifest)
	local entryOf: { [string]: { region: any, entry: any } } = {}
	local anyRifts = false
	for _, r in regions do
		if type(r.rifts) == "table" then
			anyRifts = true
			for _, e in r.rifts do
				if type(e) == "table" and type(e.id) == "string" then
					entryOf[e.id] = { region = r, entry = e }
				end
			end
		end
	end

	-- collect markers and solids
	local rifts: { any } = {}
	local byTag: { [string]: { any } } = {}
	local hazards: { Box } = {}
	local solids: { Box } = {}
	for _, inst in map:GetDescendants() do
		if not inst:IsA("BasePart") then
			continue
		end
		if inst:HasTag(RIFT_TAG) then
			table.insert(rifts, inst)
		end
		for _, c in CLEARANCES do
			if inst:HasTag(c.tag) then
				byTag[c.tag] = byTag[c.tag] or {}
				table.insert(byTag[c.tag], inst)
			end
		end
		if inst:HasTag(T.Hazard) then
			table.insert(hazards, makeBox(inst))
		end
		if inst.CanCollide and not isWedge(inst) and not isMarker(inst) then
			table.insert(solids, makeBox(inst))
		end
	end

	if not anyRifts and #rifts == 0 then
		table.insert(result.notes, `{mapId}: no rift points yet (passes until its retrofit adds them)`)
		for _, r in regions do
			table.insert(result.rows, { map = mapId, region = tostring(r.id), rifts = 0, markers = 0 })
		end
		return result
	end

	-- markers <-> manifest, both ways
	local markerOf: { [string]: any } = {}
	local perRegion: { [string]: { any } } = {}
	for _, inst in rifts do
		local id = inst:GetAttribute(A.RiftId)
		local name = inst:GetAttribute(A.RiftName)
		if type(id) ~= "string" then
			find("?", inst.Name, `EX_RiftPoint without a RiftId attribute`)
			continue
		end
		local known = entryOf[id]
		if not known then
			find("?", id, "marker has no manifest entry in any region's rifts")
			continue
		end
		local regionId = tostring(known.region.id)
		if markerOf[id] then
			find(regionId, id, "more than one EX_RiftPoint marker")
			continue
		end
		markerOf[id] = inst
		if name ~= known.entry.name then
			find(regionId, id, `RiftName {tostring(name)} does not match the manifest name {known.entry.name}`)
		end
		perRegion[regionId] = perRegion[regionId] or {}
		table.insert(perRegion[regionId], inst)
	end

	for _, r in regions do
		local regionId = tostring(r.id)
		local list = perRegion[regionId] or {}
		local declared = if type(r.rifts) == "table" then #r.rifts else 0
		table.insert(result.rows, { map = mapId, region = regionId, rifts = declared, markers = #list })
		if declared < 2 then
			find(regionId, "-", `region has {declared} rift points in the manifest (needs 2 or more)`)
		end
		if type(r.rifts) == "table" then
			for _, e in r.rifts do
				if type(e) == "table" and type(e.id) == "string" and not markerOf[e.id] then
					find(regionId, e.id, "manifest rift has no EX_RiftPoint marker")
				end
			end
		end
		local origin = if type(r.origin) == "table" then r.origin else { 0, 0, 0 }
		local size = if type(r.size) == "table" then r.size else { 0, 0 }
		local halfX, halfZ = (size[1] or 0) / 2, (size[2] or 0) / 2
		for _, inst in list do
			local id = inst:GetAttribute(A.RiftId)
			local box = makeBox(inst)
			local s = inst.Size
			local c = box.pos
			-- footprint and countdown
			for _, side in { s.X, s.Z } do
				if side < L.sideMin or side > L.sideMax then
					find(regionId, id, `footprint side {side} outside {L.sideMin}-{L.sideMax}`)
				end
			end
			if s.Y < L.heightMin or s.Y > L.heightMax then
				find(regionId, id, `height {s.Y} outside {L.heightMin}-{L.heightMax}`)
			end
			local secs = inst:GetAttribute(A.ExtractSeconds)
			if secs ~= nil and (type(secs) ~= "number" or secs < L.extractMin or secs > L.extractMax) then
				find(regionId, id, `ExtractSeconds {tostring(secs)} outside {L.extractMin}-{L.extractMax}`)
			end
			-- region edge
			local dx, dz = math.abs(c.X - origin[1]), math.abs(c.Z - origin[3])
			local edge = math.min(halfX - dx, halfZ - dz)
			if edge < L.edge then
				find(regionId, id, `{string.format("%.1f", edge)} studs from the region edge (needs {L.edge})`)
			end
			local ox = math.max(math.abs(box.lo.X - origin[1]), math.abs(box.hi.X - origin[1]))
			local oz = math.max(math.abs(box.lo.Z - origin[3]), math.abs(box.hi.Z - origin[3]))
			if ox > halfX + 0.01 or oz > halfZ + 0.01 then
				find(regionId, id, "footprint reaches outside the region")
			end
			-- other rifts of the region
			for _, other in list do
				if other ~= inst then
					local d = flat(c, other.CFrame.Position)
					local otherId = other:GetAttribute(A.RiftId)
					if d < L.rift and tostring(id) < tostring(otherId) then
						find(regionId, id, `{string.format("%.1f", d)} studs from rift {otherId} (needs {L.rift})`)
					end
				end
			end
			-- clearances
			for _, rule in CLEARANCES do
				for _, m in byTag[rule.tag] or {} do
					local d = flat(c, m.CFrame.Position)
					local need = L[rule.key]
					if d < need then
						find(regionId, id, `{string.format("%.1f", d)} studs from {rule.label} {m.Name} (needs {need})`)
					end
				end
			end
			for _, h in hazards do
				local overlap = box.lo.X < h.hi.X
					and box.hi.X > h.lo.X
					and box.lo.Y < h.hi.Y
					and box.hi.Y > h.lo.Y
					and box.lo.Z < h.hi.Z
					and box.hi.Z > h.lo.Z
				if overlap then
					find(regionId, id, `overlaps EX_Hazard {h.inst.Name}`)
				end
			end
			-- the floor: 8 slots and the centre
			local bottom = box.lo.Y
			local points = RiftRules.slots({ x = c.X, y = bottom, z = c.Z }, RiftRules.MaxSlots)
			table.insert(points, { x = c.X, y = bottom, z = c.Z })
			local lo, hi = math.huge, -math.huge
			for i, p in points do
				local label = if i > RiftRules.MaxSlots then "centre" else `slot {i}`
				local floor = surfaceBelow(solids, p.x, bottom + L.floorGap, p.z)
				if not floor then
					find(regionId, id, `{label}: no floor under it`)
					continue
				end
				if bottom - floor > L.floorGap then
					find(
						regionId,
						id,
						`{label}: zone bottom {string.format("%.1f", bottom - floor)} studs above the floor`
					)
				end
				lo, hi = math.min(lo, floor), math.max(hi, floor)
				local root = Vector3.new(p.x, floor + CHAR_ROOT, p.z)
				for _, q in
					{ root, root + Vector3.new(0, CHAR_HEAD - 0.1, 0), root - Vector3.new(0, CHAR_FEET - 0.3, 0) }
				do
					local hit = solidAt(solids, q)
					if hit then
						find(regionId, id, `{label}: a player would stand inside {hit.inst.Name}`)
						break
					end
				end
			end
			if hi > lo and hi - lo > L.floorStep then
				find(
					regionId,
					id,
					`floor varies {string.format("%.1f", hi - lo)} studs across the slots (needs {L.floorStep})`
				)
			end
		end
	end
	return result
end

function RiftCheck.discover(root: string?): { string }
	local maps = root or (GAME .. "/places/maps")
	local names = {}
	for _, name in fs.readDir(maps) do
		if fs.isDir(maps .. "/" .. name) and fs.isFile(maps .. "/" .. name .. "/src/map/Build.luau") then
			table.insert(names, name)
		end
	end
	table.sort(names)
	return names
end

-- Build every map (map_budget's builder) and check it. Returns the report and whether it passed.
function RiftCheck.report(root: string?): (string, boolean)
	local MapBudget = luau.load(fs.readFile(GAME .. "/tools/map_budget.luau"))("module")
	local lines = { "| Map | Region | Manifest rifts | Markers |", "|---|---|---:|---:|" }
	local findings, notes = {}, {}
	for _, name in RiftCheck.discover(root) do
		local map, manifest = MapBudget.buildMap(name, root)
		local result = RiftCheck.checkMap(map, manifest)
		map:Destroy()
		for _, row in result.rows do
			table.insert(lines, `| {row.map} | {row.region} | {row.rifts} | {row.markers} |`)
		end
		table.move(result.findings, 1, #result.findings, #findings + 1, findings)
		table.move(result.notes, 1, #result.notes, #notes + 1, notes)
	end
	table.insert(lines, "")
	for _, n in notes do
		table.insert(lines, "note " .. n)
	end
	for _, f in findings do
		table.insert(lines, "FAIL " .. f)
	end
	table.insert(lines, `rift check: {#findings} finding(s)`)
	return table.concat(lines, "\n"), #findings == 0
end

if (...) == "module" then
	return RiftCheck
end

local text, ok = RiftCheck.report()
print(text)
if not ok then
	process.exit(1)
end
return nil
