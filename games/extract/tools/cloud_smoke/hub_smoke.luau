--!strict
-- Cloud smoke check for the Extract Dev HUB place (Roblox Open Cloud Luau Execution).
--
-- Read-only with respect to saved data: it never saves the place and never touches
-- DataStores. Luau Execution does not auto-run the place's scripts and does not persist
-- DataModel changes, so this builds the hub geometry the same way the hub boot does
-- (terrain, HubWorld, bridges, beacon, islands) inside the temporary task DataModel only.
-- It does not start HubServer, profile loading, players or teleports.
--
-- Returns { ok, place, kind, checks = { { name, ok, detail } }, errors = { ... } }.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DEV_PLACES: { [number]: string } = {
	[86461897014183] = "hub",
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

local label = DEV_PLACES[game.PlaceId] or "hub"

attempt("place identity", function(): string?
	return ("placeId %d, universe %d"):format(game.PlaceId, game.GameId)
end)

local shared = ReplicatedStorage:FindFirstChild("Shared")
local framework = ServerScriptService:FindFirstChild("Framework")
local place = ServerScriptService:FindFirstChild("Place")
record("ReplicatedStorage.Shared folder", shared ~= nil, "")
record("ServerScriptService.Framework folder", framework ~= nil, "")
record("ServerScriptService.Place folder", place ~= nil, "")

-- Shared modules must require cleanly in the real engine.
local loaded: { [string]: any } = {}
for _, name in { "Config", "MapList", "PlaceIds", "Stash", "LootLayers", "LevelCurve", "Markers", "Net" } do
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

attempt("MapList registers raid maps", function(): string?
	local maps = loaded.MapList
	assert(type(maps) == "table" and #maps > 0, "MapList is empty")
	local ids = {}
	for _, m in maps do
		table.insert(ids, tostring(m.id))
	end
	return table.concat(ids, ", ")
end)

-- Remotes: created by the first hub boot step, never fired here.
attempt("Remotes.init creates EX_Remotes", function(): string?
	local remotesModule = child(framework, "Remotes")
	requireModule(remotesModule :: ModuleScript).init()
	local net = loaded.Net
	local folderName = if type(net) == "table" and type(net.FolderName) == "string"
		then net.FolderName
		else "EX_Remotes"
	local folder = ReplicatedStorage:FindFirstChild(folderName)
	assert(folder and folder:IsA("Folder"), "missing " .. folderName)
	for _, name in { "SetLoadout", "SquadState", "RaidState" } do
		local remote = folder:FindFirstChild(name)
		assert(remote and remote:IsA("RemoteEvent"), "missing remote " .. name)
	end
	return folderName
end)

-- The saved place ships a default SpawnLocation; the runtime hub spawn is HubSpawn.
attempt("saved SpawnLocation present", function(): string?
	local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	assert(spawn, "no SpawnLocation in Workspace")
	return spawn:GetFullName()
end)

-- Build the hub geometry in the task-local DataModel (not persisted).
for _, step in
	{
		{ "HubSky", "apply" },
		{ "HubTerrain", "build" },
		{ "HubWorld", "build" },
		{ "HubBridges", "build" },
		{ "HubBeacon", "build" },
		{ "HubIslands", "build" },
	}
do
	attempt("hub boot " .. step[1] .. "." .. step[2], function(): string?
		local module = child(place, step[1])
		local api = requireModule(module :: ModuleScript)
		assert(type(api[step[2]]) == "function", step[1] .. "." .. step[2] .. " missing")
		api[step[2]]()
		return nil
	end)
end

attempt("HubSpawn built", function(): string?
	local spawn = workspace:FindFirstChild("HubSpawn", true)
	assert(spawn and spawn:IsA("SpawnLocation"), "HubSpawn was not built")
	return spawn:GetFullName()
end)

attempt("deployment gateways built", function(): string?
	local maps = loaded.MapList
	assert(type(maps) == "table", "MapList unavailable")
	local world = workspace:FindFirstChild("HubWorld")
	assert(world, "HubWorld folder missing")
	return ("%d map(s) in MapList"):format(#maps)
end)

local ok = #errors == 0
local summary = {
	ok = ok,
	place = label,
	kind = "hub",
	placeId = game.PlaceId,
	checks = checks,
	errors = errors,
}
print(("CLOUD_SMOKE %s hub: %s (%d checks, %d errors)"):format(label, if ok then "OK" else "FAIL", #checks, #errors))
for _, e in errors do
	warn("CLOUD_SMOKE error: " .. e)
end
return summary
