--!strict
-- Personal Realm pocket, client side (OT-188; server-validated since OT-467, spec 03 section 5).
-- The client only asks and renders: the server's "Enter Realm" prompt on the player's own pad
-- and its "Return" prompt in the pocket are the requests, and PersonalRealmService checks and
-- moves the character. While the server marks the player inside (`ex_realm_slot`), this draws
-- the pocket's clearing, cabin and rift over the server floor. Other Rifters' Enter prompts are
-- hidden on this screen only (the server refuses them anyway).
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

local InsideAttribute = "ex_realm_slot" -- PersonalRealmService.InsideAttribute
local EnterPromptName = "RealmEnter" -- PersonalRealmService.EnterPromptName
local OwnerAttribute = "ex_plot_owner"

function Client.start()
	if started then
		return
	end
	started = true
	local player = game:GetService("Players").LocalPlayer
	local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local state = require(shared:WaitForChild("PlotState"))
	local templates = require(shared:WaitForChild("PersonalRealmTemplates"))
	local realmRules = require(shared:WaitForChild("PersonalRealmRules"))
	local renderer = require(script.Parent:WaitForChild("PlotRenderer"))
	local slots = workspace:WaitForChild("HubWorld"):WaitForChild("Homestead"):WaitForChild("Slots")
	local active: Model? = nil

	local function baseOf(slot: number): BasePart?
		local pad = slots:FindFirstChild(string.format("Slot_%02d", slot))
		local base = pad and pad:FindFirstChild("Base")
		return if base and base:IsA("BasePart") then base else nil
	end

	-- the server's Enter prompt shows only on the local player's own pad
	local function showOwnPrompt(base: BasePart)
		local anchor = base:FindFirstChild(EnterPromptName)
		local prompt = anchor and anchor:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			prompt.Enabled = base:GetAttribute(OwnerAttribute) == player.UserId
		end
	end
	local function watchPad(pad: Instance)
		local base = pad:WaitForChild("Base", 10)
		if not (base and base:IsA("BasePart")) then
			return
		end
		base:GetAttributeChangedSignal(OwnerAttribute):Connect(function()
			showOwnPrompt(base)
		end)
		base.DescendantAdded:Connect(function(d: Instance)
			if d:IsA("ProximityPrompt") then
				task.defer(showOwnPrompt, base)
			end
		end)
		showOwnPrompt(base)
	end
	for _, pad in slots:GetChildren() do
		task.spawn(watchPad, pad)
	end
	slots.ChildAdded:Connect(function(pad: Instance)
		task.spawn(watchPad, pad)
	end)

	local function clear()
		if active then
			active:Destroy()
			active = nil
		end
	end
	local function render()
		clear()
		local slot = player:GetAttribute(InsideAttribute)
		if type(slot) ~= "number" then
			return
		end
		local base = baseOf(slot)
		if not base or base:GetAttribute(renderer.OwnerAttribute) ~= player.UserId then
			return
		end
		local x, y, z = realmRules.origin(slot)
		local origin = CFrame.new(x, y, z)
		local plan = templates.layout(state, renderer.Palettes, base:GetAttribute(state.Attribute))
		local island = Instance.new("Model")
		island.Name = "PersonalRealm"
		for _, b in plan.parts do
			local part = Instance.new("Part")
			part.Name = b.name
			part.Size = Vector3.new(b.w, b.h, b.d)
			part.CFrame = origin * CFrame.new(b.x, b.y, b.z)
			part.Color = Color3.fromHex(b.color)
			part.Material = (Enum.Material :: any)[b.material]
			part.Anchored = true
			part.CanTouch = false
			part.CastShadow = false
			part.Parent = island
		end
		active = island
		island.Parent = workspace
	end
	player:GetAttributeChangedSignal(InsideAttribute):Connect(render)
	render()
end
return Client
