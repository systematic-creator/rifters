--!strict
-- Starts the Central Rift Portal and the party queue in the hub (OT-237, H7, D178), like
-- MinimapBoot does on the client, so Main.server stays untouched. Only with
-- Config.Hub.LayoutV2 on: with it off nothing changes in the hub. Guarded, so a failure can
-- never take the hub down.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ok, err = (pcall :: any)(function()
	local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any
	if not (Config.Hub and Config.Hub.LayoutV2 == true) then
		return -- the old hub: the gateways stay the way in
	end
	local framework = ServerScriptService:WaitForChild("Framework")
	local AntiCheat = require(framework:WaitForChild("AntiCheat")) :: any
	local PartyQueue = require(framework:WaitForChild("PartyQueue")) :: any
	local HubRiftPortal = require(script.Parent:WaitForChild("HubRiftPortal")) :: any
	-- the portal's own remotes (Net and Remotes belong to other listings)
	local folder = ReplicatedStorage:FindFirstChild("PartyQueue") or Instance.new("Folder")
	folder.Name = "PartyQueue"
	local function event(name: string): RemoteEvent
		local existing = folder:FindFirstChild(name)
		if existing and existing:IsA("RemoteEvent") then
			return existing
		end
		local ev = Instance.new("RemoteEvent")
		ev.Name = name
		ev.Parent = folder
		return ev
	end
	local request = event("Request")
	PartyQueue.start({ state = event("State"), open = event("Open") })
	-- every request is rate-limited and checked for shape and meaning in PartyQueue.onRequest
	request.OnServerEvent:Connect(PartyQueue.onRequest)
	folder.Parent = ReplicatedStorage -- last: the client boots once the remotes exist
	local world = workspace:WaitForChild("HubWorld", 120)
	local beacon = world and world:WaitForChild("Beacon", 120)
	local pillar = beacon and beacon:WaitForChild("RiftPillar", 60)
	if not (pillar and pillar:IsA("BasePart")) then
		error("no Rift pillar in HubWorld.Beacon")
	end
	HubRiftPortal.attach(pillar, function(player: Player)
		if AntiCheat.cooldown(player, "delve_prompt", Config.AntiCheat.PromptCooldown) then
			PartyQueue.open(player)
		end
	end)
end)
if not ok then
	warn(`[EX] central rift portal failed: {err}`)
end
