--!strict
-- Server-authoritative hub stage replication. Geometry is owned by later hub tasks;
-- this service only computes standings and writes attributes.

local Players = game:GetService("Players")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local FactionRegistry = require(Shared:WaitForChild("FactionRegistry"))
local HubStages = require(Shared:WaitForChild("HubStages"))
local ProfileStore =
	require(game:GetService("ServerScriptService"):WaitForChild("Framework"):WaitForChild("ProfileStore"))

local HubStageService = {}

local hubConfig = Config.Hub

local settled: { [string]: HubStages.SettleState } = {}
local started = false
local refreshQueued = false

local function setAttributeIfChanged(instance: Instance, name: string, value: any)
	if instance:GetAttribute(name) ~= value then
		instance:SetAttribute(name, value)
	end
end

local function getOrCreateFolder(parent: Instance, name: string): Instance
	local existing = parent:FindFirstChild(name)
	if existing then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

local function refreshNow()
	local root = workspace:FindFirstChild("HubWorld")
	if not root then
		return
	end
	local factions = FactionRegistry.all()
	local standings = {}
	for _, player in Players:GetPlayers() do
		local profile = ProfileStore.get(player)
		if profile then
			table.insert(standings, { userId = player.UserId, name = player.DisplayName, factions = profile.factions })
		end
	end
	local now = os.clock()
	local targets = HubStages.compute(factions, standings, now)
	-- Shared wedges still have separate faction standings.
	local container = getOrCreateFolder(root, if hubConfig.LayoutV2 == true then "Districts" else "Islands")
	local applied = {}
	for _, target in targets do
		local state = HubStages.settle(settled[target.id], target.stage, now, hubConfig.StageDownDelay)
		settled[target.id] = state
		local folder = getOrCreateFolder(container, target.id)
		setAttributeIfChanged(folder, "Stage", state.stage)
		setAttributeIfChanged(folder, "TopName", target.topName)
		setAttributeIfChanged(folder, "Open", target.open)
		table.insert(applied, {
			id = target.id,
			open = target.open,
			stage = state.stage,
			topCp = target.topCp,
			topUserId = target.topUserId,
			topName = target.topName,
		})
	end
	local ready, missing = HubStages.evolutionReady(applied, hubConfig)
	setAttributeIfChanged(root, "ConvergenceReady", ready)
	setAttributeIfChanged(root, "MissingFactions", table.concat(missing, ","))
end

function HubStageService.refresh()
	if refreshQueued then
		return
	end
	refreshQueued = true
	task.defer(function()
		refreshQueued = false
		refreshNow()
	end)
end

function HubStageService.start()
	if started then
		return
	end
	started = true
	Players.PlayerAdded:Connect(function()
		HubStageService.refresh()
	end)
	Players.PlayerRemoving:Connect(function()
		HubStageService.refresh()
	end)
	task.spawn(function()
		while started do
			refreshNow()
			task.wait(hubConfig.RefreshSeconds)
		end
	end)
end

return HubStageService
