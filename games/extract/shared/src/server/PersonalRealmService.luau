--!strict
-- Server-validated Personal Realm entry and return (OT-467, spec 03 section 5). The server
-- owns both moves; the client only asks and renders the pocket.
--   * Asking: each Homestead pad gets a server "Enter Realm" prompt, and each occupied pocket's
--     server floor a "Return" prompt. Triggered reaches the server with the real Player, so
--     the client never names a slot or a target. The client hides other Rifters' prompts on
--     its own screen; the server checks every request anyway (PersonalRealmRules).
--   * Moving: the server moves the character and records who is inside which pocket. It sets
--     the player attribute `ex_realm_slot` while they are inside, which the client renders.
--   * Floors: each occupied pocket gets one server floor part (Rules.FloorParts), removed when
--     the last visitor leaves; with every slot occupied the hub stays in its 3,200 budget.
--   * Safety: a fall below the floor puts the player back at the pocket spawn; death,
--     respawn or a move out of the pocket ends the visit; a player who disconnects inside is
--     put back in the hub when they rejoin this server (a fresh server spawns them there).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlotState = require(Shared:WaitForChild("PlotState"))
local Rules = require(Shared:WaitForChild("PersonalRealmRules"))

local AntiCheat = require(script.Parent.AntiCheat)

local Service = {}

Service.InsideAttribute = "ex_realm_slot"
Service.EnterPromptName = "RealmEnter"
Service.ReturnPromptName = "RealmReturn"
Service.Cooldown = 0.5 -- seconds between requests per player

local book = Rules.newBook()
local pads: { [number]: BasePart } = {}
local floors: { [number]: BasePart } = {}
local folder: Folder? = nil
local started = false

local function originCFrame(slot: number): CFrame
	local x, y, z = Rules.origin(slot)
	return CFrame.new(x, y, z)
end

local function tierOf(slot: number): number
	local pad = pads[slot]
	local text = pad and pad:GetAttribute(PlotState.Attribute)
	local ok, state = pcall(PlotState.decode, text)
	return if ok and type(state) == "table" then state.pocketTier else 1
end

local function rootOf(player: Player): (BasePart?, Humanoid?)
	local character = player.Character
	if not character then
		return nil, nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return if root and root:IsA("BasePart") then root else nil, humanoid
end

local function alive(player: Player): boolean
	local root, humanoid = rootOf(player)
	return root ~= nil and humanoid ~= nil and humanoid.Health > 0
end

local function place(player: Player, target: CFrame)
	local character = player.Character
	local root = rootOf(player)
	if character and root then
		-- every server move tells AntiCheat first, as HubSafety does, so it is not undone
		AntiCheat.allowTeleport(player)
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		character:PivotTo(target)
	end
end

local function spawnFor(slot: number): CFrame
	local size = Rules.pocketSize(tierOf(slot))
	local x, y, z = Rules.spawnOffset(size)
	return originCFrame(slot) * CFrame.new(x, y, z)
end

local function homeFor(slot: number): CFrame?
	local pad = pads[slot]
	if not pad then
		return nil
	end
	return pad.CFrame * CFrame.new(0, pad.Size.Y / 2 + 3, 5)
end

local function message(player: Player, text: string)
	local ok, Remotes = pcall(function(): any
		return require(script.Parent.Remotes)
	end)
	if ok and Remotes then
		pcall(Remotes.fire, "Message", player, text)
	end
end

local function removeFloor(slot: number?)
	if not slot then
		return
	end
	local part = floors[slot]
	floors[slot] = nil
	if part then
		part:Destroy()
	end
end

local returnTo: (Player) -> ()

local function makeFloor(slot: number)
	if floors[slot] or not folder then
		return
	end
	local size = Rules.pocketSize(tierOf(slot))
	local part = Instance.new("Part")
	part.Name = string.format("RealmFloor_%02d", slot)
	part.Anchored = true
	part.CanCollide = true
	part.CanTouch = false
	part.CastShadow = false
	-- Opaque (no transparent-part cost) and a hair inside the client's clearing, so the
	-- drawn clearing covers it; it is what stops a fall on the server.
	part.Material = Enum.Material.Slate
	part.Color = Color3.fromRGB(70, 66, 60)
	part.Size = Vector3.new(size - Rules.FloorInset * 2, 2, size - Rules.FloorInset * 2)
	part.CFrame = originCFrame(slot) * CFrame.new(0, -1 - Rules.FloorInset, 0)
	local anchor = Instance.new("Attachment")
	anchor.Name = "Threshold"
	anchor.Position = Vector3.new(0, 1.5, size / 2 - 5)
	anchor.Parent = part
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = Service.ReturnPromptName
	prompt.ActionText = "Return"
	prompt.ObjectText = "Homestead Isle"
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX -- Controls.PromptGamepadKey
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 9
	prompt.Parent = anchor
	prompt.Triggered:Connect(function(player: Player)
		returnTo(player)
	end)
	part.Parent = folder
	floors[slot] = part
end

local function endVisit(player: Player)
	player:SetAttribute(Service.InsideAttribute, nil)
	removeFloor(Rules.leave(book, player.UserId))
end

-- Enter: the player's own slot only (the client never names one).
local function enter(player: Player)
	if not AntiCheat.cooldown(player, "realm_request", Service.Cooldown) then
		return
	end
	local slot = player:GetAttribute("ex_plot_slot")
	local pad = if type(slot) == "number" then pads[slot] else nil
	local root = rootOf(player)
	local seen: Rules.Seen = {
		userId = player.UserId,
		slot = if type(slot) == "number" then slot else nil,
		slotOwner = if pad then pad:GetAttribute("ex_plot_owner") :: any else nil,
		alive = alive(player),
		inHub = root ~= nil and root.Position.Y < Rules.PocketHeight / 2,
		distance = if root and pad then (root.Position - pad.Position).Magnitude else math.huge,
	}
	local ok, why = Rules.checkEnter(book, seen)
	if not ok then
		if why == "not_owner" then
			message(player, "Only the owner can enter this Realm.")
		elseif why == "too_far" then
			message(player, "Stand near your own Rift Anchor.")
		end
		return
	end
	local s = slot :: number
	if Rules.enter(book, player.UserId, s) then
		makeFloor(s)
	end
	player:SetAttribute(Service.InsideAttribute, s)
	place(player, spawnFor(s))
end

returnTo = function(player: Player)
	if not AntiCheat.cooldown(player, "realm_request", Service.Cooldown) then
		return
	end
	local ok = Rules.checkReturn(book, player.UserId, alive(player))
	if not ok then
		return
	end
	local slot = book.inside[player.UserId]
	local home = if slot then homeFor(slot) else nil
	endVisit(player)
	if home then
		place(player, home)
	end
end

local function wirePad(slot: number, pad: BasePart)
	pads[slot] = pad
	local anchor = Instance.new("Attachment")
	anchor.Name = "RealmEnter"
	anchor.Position = Vector3.new(0, pad.Size.Y / 2 + 2, 0)
	anchor.Parent = pad
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = Service.EnterPromptName
	prompt.ActionText = "Enter Realm"
	prompt.ObjectText = "Rift Anchor"
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX -- Controls.PromptGamepadKey
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 9
	prompt.Parent = anchor
	prompt.Triggered:Connect(enter)
end

-- Called once by the hub after PlotService has built the slots.
function Service.start()
	if started then
		return
	end
	started = true
	local world = workspace:WaitForChild("HubWorld", 60)
	local homestead = world and world:WaitForChild("Homestead", 60)
	local slots = homestead and homestead:WaitForChild("Slots", 60)
	if not slots then
		warn("[PersonalRealm] Homestead Isle not found; Realm entry is off")
		return
	end
	local f = Instance.new("Folder")
	f.Name = "PersonalRealmFloors"
	f.Parent = workspace
	folder = f
	for _, model in slots:GetChildren() do
		local slot = model:GetAttribute("ex_plot_slot")
		local pad = model:FindFirstChild("Base")
		if type(slot) == "number" and pad and pad:IsA("BasePart") then
			wirePad(slot, pad)
		end
	end

	local function watchCharacter(player: Player)
		player.CharacterAdded:Connect(function()
			-- a respawn lands in the hub: any visit is over
			endVisit(player)
		end)
	end
	local function joined(player: Player)
		watchCharacter(player)
		if Rules.rejoin(book, player.UserId) then
			-- left from inside: make sure they are back in the hub
			player:SetAttribute(Service.InsideAttribute, nil)
			player.CharacterAdded:Once(function(character: Model)
				task.defer(function()
					local root = character:FindFirstChild("HumanoidRootPart")
					local spawn = workspace:FindFirstChildOfClass("SpawnLocation")
					if root and root:IsA("BasePart") and root.Position.Y >= Rules.PocketHeight / 2 and spawn then
						place(player, spawn.CFrame * CFrame.new(0, 4, 0))
					end
				end)
			end)
		end
	end
	Players.PlayerAdded:Connect(joined)
	for _, player in Players:GetPlayers() do
		joined(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		removeFloor(Rules.disconnect(book, player.UserId))
	end)

	-- falls, deaths and moves out of the pocket (a Home teleport, for one)
	RunService.Heartbeat:Connect(function()
		for userId, slot in book.inside do
			local player = Players:GetPlayerByUserId(userId)
			if not player then
				continue
			end
			local root = rootOf(player)
			if not root or not alive(player) then
				endVisit(player)
				continue
			end
			local x, y, z = Rules.origin(slot)
			local rel = root.Position - Vector3.new(x, y, z)
			if rel.Magnitude > Rules.LeaveRadius then
				endVisit(player)
			elseif rel.Y < -Rules.FallDepth then
				place(player, spawnFor(slot))
			end
		end
	end)
end

-- Tests and debugging.
function Service.book(): Rules.Book
	return book
end

return Service
