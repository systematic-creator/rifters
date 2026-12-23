--!strict
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local ClassProfile = require(Shared:WaitForChild("ClassProfile"))
local Dais = {}

-- Call for every squad member at regular deployment, never for Rift Crossroads.
function Dais.canDeploy(profile: any): boolean
	return not Config.Hub.LayoutV2 or (type(profile) == "table" and ClassProfile.isPicked(profile))
end

-- The old hub tour ends on deployment, so its "done" step cannot prove a return.
function Dais.canPick(profile: any, returned: boolean): boolean
	if not Config.Hub.LayoutV2 or type(profile) ~= "table" or ClassProfile.isPicked(profile) then
		return false
	end
	local stats = profile.stats
	return returned == true or (type(stats) == "table" and type(stats.raids) == "number" and stats.raids > 0)
end

-- Supply the registered event, ProfileStore and authoritative tutorial completion/skip
-- lookup at hub boot. Only a recent prompt interaction authorizes a first pick.
function Dais.bind(stone: BasePart, remote: RemoteEvent, store: any, finished: (Player) -> boolean): ProximityPrompt?
	if not Config.Hub.LayoutV2 then
		return nil
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.ActionText = "Choose class"
	prompt.ObjectText = "Rift dais"
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 10
	prompt.Parent = stone
	local expires: { [Player]: number } = {}
	local nextTry: { [Player]: number } = {}
	local function eligible(player: Player): boolean
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		return root ~= nil
			and root:IsA("BasePart")
			and (root.Position - stone.Position).Magnitude <= prompt.MaxActivationDistance
			and Dais.canPick(store.get(player), finished(player))
	end
	prompt.Triggered:Connect(function(player)
		if eligible(player) then
			expires[player] = os.clock() + 120
			remote:FireClient(player, "open")
		end
	end)
	local request = remote.OnServerEvent:Connect(function(player: Player, ...: any)
		local now = os.clock()
		if now < (nextTry[player] or 0) then
			return
		end
		nextTry[player] = now + 0.75
		local id = ClassProfile.sanitize(...)
		if select("#", ...) ~= 1 or not id or now >= (expires[player] or 0) or not eligible(player) then
			remote:FireClient(player, "retry")
			return
		end
		expires[player] = nil
		if not store.setClass(player, id) then
			remote:FireClient(player, "retry")
		end
	end)
	local leaving = game:GetService("Players").PlayerRemoving:Connect(function(player)
		expires[player] = nil
		nextTry[player] = nil
	end)
	prompt.Destroying:Connect(function()
		request:Disconnect()
		leaving:Disconnect()
	end)
	return prompt
end
return Dais
