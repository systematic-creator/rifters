--!strict
-- Cloud smoke check for an Extract Dev RAID map place (Roblox Open Cloud Luau Execution).
--
-- Read-only with respect to saved data: it never saves the place and never touches
-- DataStores. Map markers are created at server start by Map.Build, and Luau Execution does
-- not auto-run the place's scripts, so this runs the production MapLoader.load(Manifest,
-- Build) path inside the temporary task DataModel only (changes are never persisted).
-- MapLoader enforces the map contract; this script then checks the markers in Workspace.
--
-- Returns { ok, place, kind, checks = { { name, ok, detail } }, errors = { ... } }.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DEV_PLACES: { [number]: string } = {
	[101203462784230] = "slasher_town",
	[108261530688573] = "forest_cabin",
	[119437572634299] = "dust_creek",
}

type Check = { name: string, ok: boolean, detail: string }

local checks: { Check } = {}
local errors: { string } = {}

local function record(name: string, ok: boolean, detail: string?)
	local text = detail or ""
	table.insert(checks, { name = name, ok = ok, detail = text })
	if not ok then
		table.insert(errors, name .. ": " .. text)
	end
end

local function attempt(name: string, fn: () -> string?): boolean
	local ok, result = pcall(fn)
	if ok then
		record(name, true, if type(result) == "string" then result else "")
	else
		record(name, false, tostring(result))
	end
	return ok
end

local requireModule = require :: (ModuleScript) -> any

local function child(root: Instance?, name: string): Instance
	assert(root, "missing parent for " .. name)
	local found = (root :: Instance):FindFirstChild(name)
	assert(found, "missing " .. name .. " under " .. (root :: Instance):GetFullName())
	return found :: Instance
end

local label = DEV_PLACES[game.PlaceId] or ("place_" .. tostring(game.PlaceId))

attempt("place identity", function(): string?
	return ("placeId %d, universe %d"):format(game.PlaceId, game.GameId)
end)

local shared = ReplicatedStorage:FindFirstChild("Shared")
local framework = ServerScriptService:FindFirstChild("Framework")
local mapFolder = ServerScriptService:FindFirstChild("Map")
record("ReplicatedStorage.Shared folder", shared ~= nil, "")
record("ServerScriptService.Framework folder", framework ~= nil, "")
record("ServerScriptService.Map folder", mapFolder ~= nil, "")

local loaded: { [string]: any } = {}
for _, name in { "Config", "MapList", "PlaceIds", "Stash", "LootLayers", "LevelCurve", "Markers" } do
	local module = shared and shared:FindFirstChild(name)
	if module == nil then
		if name == "LevelCurve" then
			record("require Shared." .. name, true, "not present, skipped")
		else
			record("require Shared." .. name, false, "module missing")
		end
	elseif not module:IsA("ModuleScript") then
		record("require Shared." .. name, false, "not a ModuleScript")
	else
		attempt("require Shared." .. name, function(): string?
			loaded[name] = requireModule(module :: ModuleScript)
			return nil
		end)
	end
end

local manifest: any = nil
attempt("require Map.Manifest", function(): string?
	manifest = requireModule(child(mapFolder, "Manifest") :: ModuleScript)
	assert(type(manifest) == "table" and type(manifest.id) == "string", "manifest has no id")
	return manifest.id
end)

attempt("manifest matches this place and MapList", function(): string?
	assert(manifest, "manifest unavailable")
	local expected = DEV_PLACES[game.PlaceId]
	if expected then
		assert(manifest.id == expected, ("manifest %s but place is %s"):format(manifest.id, expected))
	end
	local maps = loaded.MapList
	assert(type(maps) == "table", "MapList unavailable")
	for _, m in maps do
		if m.id == manifest.id then
			return manifest.id
		end
	end
	error("manifest " .. manifest.id .. " is not registered in MapList")
end)

local markers: any = nil
attempt("MapLoader.load builds the map (contract check)", function(): string?
	assert(manifest, "manifest unavailable")
	local build = requireModule(child(mapFolder, "Build") :: ModuleScript)
	local loader = requireModule(child(framework, "MapLoader") :: ModuleScript)
	markers = loader.load(manifest, build)
	return nil
end)

local tags: { [string]: string } = if type(loaded.Markers) == "table" and type(loaded.Markers.Tags) == "table"
	then loaded.Markers.Tags
	else {
		RaidSpawn = "EX_RaidSpawn",
		LootSpawn = "EX_LootSpawn",
		Extract = "EX_Extract",
		KillerSpawn = "EX_KillerSpawn",
	}

local function taggedInWorkspace(tag: string): { BasePart }
	local found: { BasePart } = {}
	for _, inst in CollectionService:GetTagged(tag) do
		if inst:IsA("BasePart") and inst:IsDescendantOf(workspace) then
			table.insert(found, inst)
		end
	end
	return found
end

attempt("RaidSpawn marker in Workspace", function(): string?
	local spawns = taggedInWorkspace(tags.RaidSpawn)
	assert(#spawns >= 1, "needs at least 1 " .. tags.RaidSpawn)
	return ("%d"):format(#spawns)
end)

attempt("4+ LootSpawn markers in Workspace", function(): string?
	local loot = taggedInWorkspace(tags.LootSpawn)
	assert(#loot >= 4, ("needs at least 4 %s (has %d)"):format(tags.LootSpawn, #loot))
	return ("%d"):format(#loot)
end)

attempt("Extract marker with ExtractName", function(): string?
	local extracts = taggedInWorkspace(tags.Extract)
	assert(#extracts >= 1, "needs at least 1 " .. tags.Extract)
	for _, e in extracts do
		local name = e:GetAttribute("ExtractName")
		assert(type(name) == "string" and name ~= "", e.Name .. " has no ExtractName attribute")
	end
	return ("%d"):format(#extracts)
end)

attempt("KillerSpawn markers for manifest killers", function(): string?
	local killers = taggedInWorkspace(tags.KillerSpawn)
	assert(#killers >= 1, "needs at least 1 " .. tags.KillerSpawn)
	if manifest and type(manifest.killers) == "table" then
		for _, k in manifest.killers do
			if (k.count or 0) > 0 then
				local has = false
				for _, s in killers do
					local a = s:GetAttribute("Killer")
					has = has or a == nil or a == k.archetype
				end
				assert(has, "no " .. tags.KillerSpawn .. " allows killer " .. tostring(k.archetype))
			end
		end
	end
	return ("%d"):format(#killers)
end)

attempt("spawns have floor beneath them", function(): string?
	assert(markers and type(markers.spawns) == "table", "map was not loaded")
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	params.IgnoreWater = true
	for _, marker in markers.spawns do
		params.FilterDescendantsInstances = { marker }
		local hit = workspace:Raycast(marker.Position + Vector3.new(0, 0.05, 0), Vector3.new(0, -24, 0), params)
		assert(hit, "no supporting terrain/floor under " .. marker:GetFullName())
	end
	return ("%d spawn(s)"):format(#markers.spawns)
end)

local ok = #errors == 0
local summary = {
	ok = ok,
	place = if manifest and type(manifest.id) == "string" then manifest.id else label,
	kind = "raid",
	placeId = game.PlaceId,
	checks = checks,
	errors = errors,
}
print(
	("CLOUD_SMOKE %s raid: %s (%d checks, %d errors)"):format(
		summary.place,
		if ok then "OK" else "FAIL",
		#checks,
		#errors
	)
)
for _, e in errors do
	warn("CLOUD_SMOKE error: " .. e)
end
return summary
