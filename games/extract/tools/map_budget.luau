--!strict
-- OT-096: measure static Build geometry, not the runtime raid.
-- First pass (parts / lights / transparent / neon):
-- Dust Creek 2054 / 10 / 47 / 10; Forest Cabin 527 / 1 / 41 / 1;
-- Slasher Town 774 / 18 / 114 / 25. Soft counts use the current worst case
-- plus ~15% headroom (rounded up); keep the hard map contract limits unchanged.
-- Lootable containers (t57u) are added from each manifest before measuring.
-- CLI: lune run games/extract/tools/map_budget.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local MAPS = "games/extract/places/maps"
local MapBudget = {}

MapBudget.limits = table.freeze({
	parts = 4999, -- checklist requires fewer than 5000
	lights = 21,
	transparent = 132,
	neon = 29,
	unanchored = 0,
	unions = 0,
	assets = 0,
	minY = -50,
	edgeApron = 16, -- the documented map contract permits boundary padding
})

-- OT-141 (docs/maps_genres.md section 2.1): the same caps per region, and a streamed-window
-- cap for what a phone loads at once (a region plus its neighbours, plus anything outside the
-- region folders) at 1.5x the single-map cap. A map without `regions` is one region (the whole
-- map). A region's manifest `budget` may only lower its caps. Proposed in OT-141; the lead
-- confirms or lowers them, and no agent raises one to make work fit.
MapBudget.regionLimits = table.freeze({
	parts = 4999,
	lights = 21,
	transparent = 132,
	neon = 29,
})
MapBudget.windowFactor = 1.5
MapBudget.windowLimits = table.freeze({
	parts = math.floor(MapBudget.limits.parts * MapBudget.windowFactor),
	lights = math.floor(MapBudget.limits.lights * MapBudget.windowFactor),
	transparent = math.floor(MapBudget.limits.transparent * MapBudget.windowFactor),
	neon = math.floor(MapBudget.limits.neon * MapBudget.windowFactor),
})
local BUDGET_KEYS = { "parts", "lights", "transparent", "neon" }

export type Stats = {
	parts: number,
	unanchored: number,
	pointLights: number,
	spotLights: number,
	surfaceLights: number,
	lights: number,
	transparent: number,
	neon: number,
	emitters: number,
	unions: number,
	meshes: number,
	assets: number,
	minY: number?,
	outsideNominal: number,
	outside: number,
}

local buildEnv = {
	Instance = roblox.Instance,
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	CFrame = roblox.CFrame,
	Color3 = roblox.Color3,
	BrickColor = roblox.BrickColor,
	UDim = roblox.UDim,
	UDim2 = roblox.UDim2,
	NumberRange = roblox.NumberRange,
	NumberSequence = roblox.NumberSequence,
	ColorSequence = roblox.ColorSequence,
	Enum = roblox.Enum,
}

local reflection = roblox.getReflectionDatabase()
local reflectedNames: { [string]: { string } } = {}
local function propertyNames(className: string): { string }
	local known = reflectedNames[className]
	if known then
		return known
	end
	local names: { string } = {}
	local seen: { [string]: boolean } = {}
	local class: any = reflection:GetClass(className)
	while class do
		for name, property in class.Properties do
			if not seen[name] then
				seen[name] = true
				if property.Scriptability == "Read" or property.Scriptability == "ReadWrite" then
					table.insert(names, name)
				end
			end
		end
		local parent = class.Superclass
		class = if parent then reflection:GetClass(parent) else nil
	end
	reflectedNames[className] = names
	return names
end

local function hasAssetUri(value: any): boolean
	if typeof(value) == "Content" then
		value = value.Uri
	end
	return type(value) == "string" and string.find(string.lower(value), "rbxassetid://", 1, true) ~= nil
end

local function assetProperties(inst: any): number
	local count = 0
	for _, name in propertyNames(inst.ClassName) do
		-- The reflection database includes properties the offline Instance bridge
		-- cannot read. Skip those; inspect readable strings and Content URIs.
		local ok, value = pcall(function()
			return inst[name]
		end)
		if ok and hasAssetUri(value) then
			count += 1
		end
	end
	for _, attr in inst:GetAttributes() do
		if hasAssetUri(attr) then
			count += 1
		end
	end
	return count
end

function MapBudget.measure(root: any, size: { x: number, z: number }): Stats
	local stats: Stats = {
		parts = 0,
		unanchored = 0,
		pointLights = 0,
		spotLights = 0,
		surfaceLights = 0,
		lights = 0,
		transparent = 0,
		neon = 0,
		emitters = 0,
		unions = 0,
		meshes = 0,
		assets = 0,
		minY = nil,
		outsideNominal = 0,
		outside = 0,
	}
	local halfX, halfZ = size.x / 2, size.z / 2
	for _, inst in root:GetDescendants() do
		if inst:IsA("BasePart") then
			stats.parts += 1
			stats.unanchored += if inst.Anchored then 0 else 1
			stats.transparent += if inst.Transparency > 0 then 1 else 0
			stats.neon += if inst.Material == roblox.Enum.Material.Neon then 1 else 0
			stats.unions += if inst:IsA("PartOperation") then 1 else 0
			stats.meshes += if inst:IsA("MeshPart") then 1 else 0
			local cf, half = inst.CFrame, inst.Size / 2
			-- World extents of the part's rotated local box, not just its center.
			local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
			local x = math.abs(cf.X) + math.abs(r.X) * half.X + math.abs(u.X) * half.Y + math.abs(l.X) * half.Z
			local z = math.abs(cf.Z) + math.abs(r.Z) * half.X + math.abs(u.Z) * half.Y + math.abs(l.Z) * half.Z
			local y = cf.Y - math.abs(r.Y) * half.X - math.abs(u.Y) * half.Y - math.abs(l.Y) * half.Z
			stats.minY = math.min(stats.minY or y, y)
			local over = math.max(x - halfX, z - halfZ)
			stats.outsideNominal += if over > 0.01 then 1 else 0
			stats.outside += if over > MapBudget.limits.edgeApron + 0.01 then 1 else 0
		elseif inst:IsA("Light") then
			stats.lights += 1
			stats.pointLights += if inst:IsA("PointLight") then 1 else 0
			stats.spotLights += if inst:IsA("SpotLight") then 1 else 0
			stats.surfaceLights += if inst:IsA("SurfaceLight") then 1 else 0
		elseif inst:IsA("ParticleEmitter") then
			stats.emitters += 1
		end
		stats.assets += assetProperties(inst)
	end
	return stats
end

function MapBudget.violations(s: Stats): { string }
	local issues: { string } = {}
	local function limit(label: string, actual: number, maximum: number)
		if actual > maximum then
			table.insert(issues, `{label} {actual} > {maximum}`)
		end
	end
	local limits = MapBudget.limits
	limit("parts", s.parts, limits.parts)
	limit("lights", s.lights, limits.lights)
	limit("transparent", s.transparent, limits.transparent)
	limit("neon", s.neon, limits.neon)
	limit("unanchored", s.unanchored, limits.unanchored)
	limit("unions", s.unions, limits.unions)
	limit("asset references", s.assets, limits.assets)
	limit("outside map bounds", s.outside, 0)
	if s.minY and s.minY < limits.minY then
		table.insert(issues, `lowest Y {s.minY} < {limits.minY}`)
	end
	return issues
end

function MapBudget.discover(root: string?): { string }
	local maps = root or MAPS
	local names = {}
	for _, name in fs.readDir(maps) do
		if fs.isDir(maps .. "/" .. name) then
			table.insert(names, name)
		end
	end
	table.sort(names)
	return names
end

-- Lootable containers (t57u) are built by the server from the manifest, on loot spots. Count
-- them with the map: each matched placement adds its type's parts (no lights, no Neon).
-- Returns how many containers were added.
local SHARED = "games/extract/shared/src/shared/"
local function sharedModule(name: string): any
	local path = SHARED .. name .. ".luau"
	return luau.load(fs.readFile(path), { debugName = path, environment = buildEnv })()
end

function MapBudget.addContainers(map: any, manifest: any): number
	local placements = manifest.containers
	if type(placements) ~= "table" or #placements == 0 then
		return 0
	end
	local Rules = sharedModule("ContainerRules")
	local Types = sharedModule("ContainerTypes")
	local Builder = sharedModule("PropBuilder")
	local markers, spots = {}, {}
	for _, inst in map:GetDescendants() do
		if inst:HasTag("EX_LootSpawn") then
			local p = inst.CFrame.Position
			table.insert(markers, inst)
			table.insert(spots, { x = p.X, y = p.Y, z = p.Z })
		end
	end
	local matched = Rules.match(placements, spots)
	local folder = roblox.Instance.new("Folder")
	folder.Name = "Containers"
	folder.Parent = map
	local added = 0
	for i, placement in placements do
		local spot = matched[i]
		local def = Types.Types[placement.type]
		if spot and def then
			local p = markers[spot].CFrame.Position
			-- markers float about a stud over their surface; the server raycasts the real floor
			local origin = roblox.CFrame.new(p.X, p.Y - 1, p.Z)
				* roblox.CFrame.Angles(0, math.rad(placement.yaw or 0), 0)
			Builder.build(folder, def.parts, origin, def.colors, { collide = true, query = true })
			added += 1
		end
	end
	return added
end

-- Build a map folder offline (with its containers); the caller destroys it.
function MapBudget.buildMap(name: string, root: string?): (any, any)
	local dir = (root or MAPS) .. "/" .. name .. "/src/map/"
	local manifest = luau.load(fs.readFile(dir .. "Manifest.luau"), { debugName = dir .. "Manifest.luau" })()
	local build =
		luau.load(fs.readFile(dir .. "Build.luau"), { debugName = dir .. "Build.luau", environment = buildEnv })()
	local map = roblox.Instance.new("Folder")
	build(map, manifest)
	MapBudget.addContainers(map, manifest)
	return map, manifest
end

function MapBudget.build(name: string, root: string?): Stats
	local map, manifest = MapBudget.buildMap(name, root)
	local stats = MapBudget.measure(map, manifest.size)
	map:Destroy()
	return stats
end

export type RegionRow = {
	id: string,
	stats: { [string]: number }, -- the region's own parts, lights, transparent, neon
	window: { [string]: number }, -- region + neighbours + shared (outside every region folder)
	caps: { [string]: number }, -- regionLimits, lowered by the manifest's budget
	issues: { string },
}

local function pick(s: Stats): { [string]: number }
	return { parts = s.parts, lights = s.lights, transparent = s.transparent, neon = s.neon }
end

-- Per-region and streamed-window numbers of a built map. Regions are the manifest's list (or
-- the whole map as one region); a region's parts are those under `Regions/<id>`, and anything
-- outside the region folders counts toward every region and every window.
function MapBudget.regions(map: any, manifest: any): { RegionRow }
	local list = manifest.regions
	if type(list) ~= "table" or #list == 0 then
		list = { { id = manifest.id, neighbors = {} } }
	end
	local whole = pick(MapBudget.measure(map, manifest.size))
	local folder = map:FindFirstChild("Regions")
	local own: { [string]: { [string]: number } } = {}
	local shared = table.clone(whole)
	if #list == 1 and not folder then
		own[list[1].id] = whole
		for _, key in BUDGET_KEYS do
			shared[key] = 0
		end
	else
		for _, r in list do
			local sub = if folder then folder:FindFirstChild(r.id) else nil
			own[r.id] = if sub
				then pick(MapBudget.measure(sub, manifest.size))
				else { parts = 0, lights = 0, transparent = 0, neon = 0 }
			for _, key in BUDGET_KEYS do
				shared[key] -= own[r.id][key]
			end
		end
	end
	local rows: { RegionRow } = {}
	for _, r in list do
		local caps: { [string]: number } = {}
		local issues: { string } = {}
		for _, key in BUDGET_KEYS do
			local declared = if type(r.budget) == "table" then r.budget[key] else nil
			caps[key] = MapBudget.regionLimits[key]
			if declared ~= nil then
				if declared > MapBudget.regionLimits[key] then
					table.insert(issues, `budget.{key} {declared} > region cap {MapBudget.regionLimits[key]}`)
				else
					caps[key] = declared
				end
			end
		end
		local stats: { [string]: number } = {}
		local window: { [string]: number } = {}
		for _, key in BUDGET_KEYS do
			stats[key] = own[r.id][key] + shared[key]
			window[key] = stats[key]
			for _, n in (if type(r.neighbors) == "table" then r.neighbors else {}) :: { string } do
				window[key] += if own[n] then own[n][key] else 0
			end
			if stats[key] > caps[key] then
				table.insert(issues, `region {key} {stats[key]} > {caps[key]}`)
			end
			if window[key] > MapBudget.windowLimits[key] then
				table.insert(issues, `window {key} {window[key]} > {MapBudget.windowLimits[key]}`)
			end
		end
		table.insert(rows, { id = r.id, stats = stats, window = window, caps = caps, issues = issues })
	end
	return rows
end

function MapBudget.report(root: string?): (string, boolean)
	local lines = {
		"| Map | Parts | Anchored | Unanchored | Lights (point/spot/surface) | Transparent | Neon | Emitters | Unions | MeshParts | Asset references | Lowest Y | Outside nominal / contract | Budget |",
		"|---|---:|---:|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---|",
	}
	local ok = true
	local maps = MapBudget.discover(root)
	assert(#maps > 0, "no raid map folders discovered")
	local regionLines = {
		"",
		"| Map | Region | Parts | Lights | Transparent | Neon | Window parts / lights / transparent / neon | Region budget |",
		"|---|---|---:|---:|---:|---:|---|---|",
	}
	for _, name in maps do
		local map, manifest = MapBudget.buildMap(name, root)
		local stats = MapBudget.measure(map, manifest.size)
		local regionRows = MapBudget.regions(map, manifest)
		map:Destroy()
		for _, row in regionRows do
			ok = ok and #row.issues == 0
			local s, w = row.stats, row.window
			table.insert(
				regionLines,
				`| {name} | {row.id} | {s.parts} | {s.lights} | {s.transparent} | {s.neon} | {w.parts} / {w.lights} / {w.transparent} / {w.neon} | {if #row.issues
						== 0
					then "pass"
					else table.concat(row.issues, "; ")} |`
			)
		end
		local issues = MapBudget.violations(stats)
		ok = ok and #issues == 0
		local status = if #issues == 0 then "pass" else table.concat(issues, "; ")
		local anchored = (stats.parts - stats.unanchored) / math.max(1, stats.parts)
		local y = if stats.minY then string.format("%.2f", stats.minY) else "-"
		table.insert(
			lines,
			string.format(
				"| %s | %d | %.1f%% | %d | %d (%d/%d/%d) | %d | %d | %d | %d | %d | %d | %s | %d / %d | %s |",
				name,
				stats.parts,
				100 * anchored,
				stats.unanchored,
				stats.lights,
				stats.pointLights,
				stats.spotLights,
				stats.surfaceLights,
				stats.transparent,
				stats.neon,
				stats.emitters,
				stats.unions,
				stats.meshes,
				stats.assets,
				y,
				stats.outsideNominal,
				stats.outside,
				status
			)
		)
	end
	for _, line in regionLines do
		table.insert(lines, line)
	end
	return table.concat(lines, "\n"), ok
end

if (...) == "module" then
	return MapBudget
end

local tableText, withinBudget = MapBudget.report()
print(tableText)
if not withinBudget then
	process.exit(1)
end
return nil
