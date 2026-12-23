--!strict
-- Paste into the Studio Command Bar in a fresh, unpublished Rojo review copy.
-- Do not add this as a Script or run it inside a live/Play session.
local mode: string = "spawn" -- "spawn" or "stage"
local factionId = "horror" -- used only in "stage" mode
local stage = 1 -- 1 through 5

local runService = game:GetService("RunService")
assert(runService:IsStudio() and not runService:IsRunning(), "Use Studio Edit mode (not Play/Run)")
assert(game.PlaceId == 0 and game.GameId == 0, "Use an unpublished local .rbxlx review copy")
assert(mode == "spawn" or mode == "stage", "Unknown visual review mode")

local server = game:GetService("ServerScriptService")
local shared = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
local framework = server:FindFirstChild("Framework")
local place = server:FindFirstChild("Place")
local map = server:FindFirstChild("Map")
assert(shared and framework and place, "Open an Extract review copy")
assert(mode ~= "stage" or map == nil, "Stages are in the hub, not a raid map")

-- This helper is deliberately not part of any Rojo project.
local callRequire = require :: (ModuleScript) -> any
local function moduleOf(parent: Instance, name: string): any
	local child = parent:FindFirstChild(name)
	assert(child and child:IsA("ModuleScript"), "Missing module " .. name)
	return callRequire(child)
end

local function view(target: Vector3, offset: Vector3)
	local camera = workspace.CurrentCamera
	assert(camera, "Missing Studio viewport camera")
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 60
	camera.CFrame = CFrame.lookAt(target + offset, target)
	camera.Focus = CFrame.new(target)
end

if map then
	local manifest = moduleOf(map, "Manifest")
	local markers = workspace:FindFirstChild("Map")
	local spawns: { BasePart } = {}
	if markers then
		for _, part in markers:GetDescendants() do
			if part:IsA("BasePart") and part:HasTag("EX_RaidSpawn") then
				table.insert(spawns, part)
			end
		end
	else
		spawns = moduleOf(framework, "MapLoader").load(manifest, moduleOf(map, "Build")).spawns
	end
	-- Fix the representative marker order across sessions, without a player.
	table.sort(spawns, function(a, b)
		local p, q = a.Position, b.Position
		if p.X ~= q.X then
			return p.X < q.X
		elseif p.Z ~= q.Z then
			return p.Z < q.Z
		end
		return p.Y < q.Y
	end)
	assert(spawns[1], "Missing EX_RaidSpawn")
	view(spawns[1].Position + Vector3.new(0, 1, 0), Vector3.new(18, 16, 24))
	print("Visual review: " .. manifest.id .. " spawn-01")
	return
end

if not workspace:FindFirstChild("HubWorld") then
	moduleOf(place, "HubSky").apply()
	moduleOf(place, "HubTerrain").build()
	moduleOf(place, "HubWorld").build()
	moduleOf(place, "HubBridges").build()
	moduleOf(place, "HubBeacon").build()
	moduleOf(place, "HubIslands").build()
end
local world = workspace:FindFirstChild("HubWorld")
assert(world, "Hub geometry did not build")

if mode == "spawn" then
	local spawn = world:FindFirstChild("HubSpawn", true)
	assert(spawn and spawn:IsA("SpawnLocation"), "Missing HubSpawn")
	view(spawn.Position + Vector3.new(0, 1, 0), Vector3.new(20, 14, 24))
	print("Visual review: hub spawn-01")
else
	assert(stage >= 1 and stage <= 5 and stage % 1 == 0, "Expected a stage from 1 through 5")
	local layout = moduleOf(shared, "HubLayout")
	local location = layout.ByFaction[factionId]
	local islands = world:FindFirstChild("Islands")
	local island = if islands then islands:FindFirstChild(factionId) else nil
	assert(location and island, "Unknown or missing faction island: " .. factionId)
	island:SetAttribute("Stage", stage)
	view(Vector3.new(location.x, location.y + 6, location.z), Vector3.new(56, 54, 80))
	print(string.format("Visual review: hub %s stage-%02d (wait for geometry to settle)", factionId, stage))
end
