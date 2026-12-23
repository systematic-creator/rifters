--!strict
local Client = {}
local started = false

-- A distinct position per pad also separates replicated avatars. The prompt's local +Z
-- faces the commons. Cache the landing before the pad can stream out or redraw.
function Client.route(slot: number, owner: number, userId: number, anchor: CFrame): { origin: CFrame, home: CFrame }?
	if owner ~= userId then
		return nil
	end
	return { origin = CFrame.new(slot * 1024, 4096, 0), home = anchor * CFrame.new(0, 0, 5) }
end

local function move(character: Model, target: CFrame)
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		character:PivotTo(target)
	end
end

function Client.start()
	if started then
		return
	end
	started = true
	local player = game:GetService("Players").LocalPlayer
	local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local state = require(shared:WaitForChild("PlotState"))
	local templates = require(shared:WaitForChild("PersonalRealmTemplates"))
	local renderer = require(script.Parent:WaitForChild("PlotRenderer"))
	local heartbeat = game:GetService("RunService").Heartbeat
	local slots = workspace:WaitForChild("HubWorld"):WaitForChild("Homestead"):WaitForChild("Slots")
	local active: Model? = nil
	renderer.setStepHandler(function(slot: number, owner: number, isOwner: boolean, anchor: BasePart)
		local character = player.Character
		if active or not isOwner or not character then
			return
		end
		local route = Client.route(slot, owner, player.UserId, anchor.CFrame)
		local pad = slots:FindFirstChild(string.format("Slot_%02d", slot))
		local base = pad and pad:FindFirstChild("Base")
		if not route or not base or base:GetAttribute(renderer.OwnerAttribute) ~= owner then
			return
		end
		local plan = templates.layout(state, renderer.Palettes, base:GetAttribute(state.Attribute))
		local island = Instance.new("Model")
		island.Name = "PersonalRealm"
		for _, b in plan.parts do
			local part = Instance.new("Part")
			part.Name = b.name
			part.Size = Vector3.new(b.w, b.h, b.d)
			part.CFrame = route.origin * CFrame.new(b.x, b.y, b.z)
			part.Color = Color3.fromHex(b.color)
			part.Material = (Enum.Material :: any)[b.material]
			part.Anchored = true
			part.CanTouch = false
			part.CastShadow = false
			part.Parent = island
		end
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Return"
		prompt.ObjectText = "Homestead Isle"
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
		prompt.RequiresLineOfSight = false
		prompt.MaxActivationDistance = 9
		prompt.Parent = island:FindFirstChild("Threshold")
		local spawnAt = route.origin * CFrame.new(0, 4, plan.riftZ - 11)
		local watch: RBXScriptConnection
		local function leave(returnHome: boolean)
			if active ~= island then
				return
			end
			watch:Disconnect()
			if returnHome and player.Character == character then
				move(character, route.home)
			end
			island:Destroy()
			active = nil
		end
		prompt.Triggered:Connect(function()
			leave(true)
		end)
		active = island
		island.Parent = workspace
		move(character, spawnAt)
		-- Recover a fall and release the island on respawn or an external Home move.
		watch = heartbeat:Connect(function()
			if player.Character ~= character or not character.Parent then
				leave(false)
				return
			end
			local pos = route.origin:PointToObjectSpace(character:GetPivot().Position)
			if pos.Magnitude > 128 then
				leave(false)
			elseif pos.Y < -10 then
				move(character, spawnAt)
			end
		end)
	end)
end
return Client
