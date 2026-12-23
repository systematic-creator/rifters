--!strict
-- Runs only inside a temporary Extract (Dev) Luau Execution DataModel.
-- Scripts and physics do not run automatically. This uses the safe geometry and
-- registration steps of the real boot paths, not the profile-writing lifecycle.
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DEV_UNIVERSE_ID = 10781154263
local DEV_PLACES: { [number]: string } = {
	[86461897014183] = "hub",
	[101203462784230] = "slasher_town",
	[108261530688573] = "forest_cabin",
	[119437572634299] = "dust_creek",
}
local label = DEV_PLACES[game.PlaceId]
assert(game.GameId == DEV_UNIVERSE_ID and label ~= nil, "smoke only supports Extract Dev places")
local framework = ServerScriptService:WaitForChild("Framework", 10)
local place = ServerScriptService:WaitForChild("Place", 10)
local shared = ReplicatedStorage:WaitForChild("Shared", 10)
assert(framework and place and shared, "missing Extract boot folders")

-- The Open Cloud script is not mapped by Rojo; resolve these modules in its DataModel.
local requireModule = require :: (ModuleScript) -> any
local function loadModule(root: Instance, name: string): any
	local module = root:WaitForChild(name, 10)
	assert(module and module:IsA("ModuleScript"), "missing boot module " .. name)
	return requireModule(module)
end

local function verifyFloor(marker: BasePart)
	-- A short query below the marker rejects the void. Exclude the marker
	-- itself and ignore non-collidable guides/pads.
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { marker }
	params.RespectCanCollide = true
	params.IgnoreWater = true
	local hit = workspace:Raycast(marker.Position + Vector3.new(0, 0.05, 0), Vector3.new(0, -24, 0), params)
	assert(hit and hit.Position.Y <= marker.Position.Y + 0.05, "no supporting terrain/floor at " .. marker.Name)
end

-- Match the real hub's remotes-first ordering. No RemoteEvent is fired.
loadModule(framework, "Remotes").init()
local remotes = ReplicatedStorage:WaitForChild("EX_Remotes", 10)
assert(remotes and remotes:IsA("Folder"), "missing EX_Remotes")
-- Deployment is a world board, not a RemoteEvent. Check the actual hub and
-- raid events and the map route below without firing anything.
for _, name in { "SetLoadout", "SquadState", "RaidState" } do
	local remote = remotes:FindFirstChild(name)
	assert(remote and remote:IsA("RemoteEvent"), "missing remote " .. name)
end
local raid = loadModule(framework, "RaidManager")
assert(type(raid.start) == "function", "raid entry did not load")
local maps = loadModule(shared, "MapList")
local function registered(id: string): boolean
	for _, mapInfo in maps do
		if mapInfo.id == id then
			return true
		end
	end
	return false
end

local numberOfSpawns = 0
if label == "hub" then
	loadModule(place, "HubSky").apply()
	loadModule(place, "HubTerrain").build()
	local world = loadModule(place, "HubWorld").build()
	loadModule(place, "HubBridges").build()
	loadModule(place, "HubBeacon").build()
	loadModule(place, "HubIslands").build()
	assert(registered("slasher_town") and world.deployBoards.slasher_town, "no known deployment board")
	local spawn = workspace:FindFirstChild("HubSpawn", true)
	assert(spawn and spawn:IsA("SpawnLocation"), "missing hub spawn")
	verifyFloor(spawn)
	numberOfSpawns = 1
	-- As in the real entry, set readiness only after the scripted geometry boot.
	workspace:SetAttribute("EX_HubReady", true)
	assert(workspace:GetAttribute("EX_HubReady") == true, "headless hub did not become ready")
else
	local map = ServerScriptService:WaitForChild("Map", 10)
	assert(map, "missing Map folder")
	local manifest = loadModule(map, "Manifest")
	assert(manifest.id == label and registered(label), "unregistered or incorrect place manifest")
	local build = loadModule(map, "Build")
	local markers = loadModule(framework, "MapLoader").load(manifest, build)
	for _, marker in markers.spawns do
		verifyFloor(marker)
		numberOfSpawns += 1
	end
	assert(numberOfSpawns > 0, "no raid spawns")
end

print("EXTRACT_SMOKE_OK " .. label)
return "EXTRACT_SMOKE_OK", label, numberOfSpawns
