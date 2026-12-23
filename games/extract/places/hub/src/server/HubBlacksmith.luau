--!strict
-- The Hub Blacksmith station (OT-289; D169, D174, D180 pins it beside the salvage bench at
-- (58, 15)). A stone forge with a chimney, an anvil on a stump, a quench barrel and a tool rack,
-- facing the plaza like the bench. Its ProximityPrompt ("Blacksmith", X on a controller) opens
-- the client's BlacksmithPanel with the Rifter's gear. The panel's requests go through
-- `ReplicatedStorage.Blacksmith.Request`, which this module binds to the server Blacksmith (it
-- checks and applies every request; the client never sends a value).
-- Primitives only, no lights, no Neon, no transparency: Limits.parts or fewer. build() only
-- builds (offline tools and specs can load it); the remotes and the prompt are wired in the game.
local HubBlacksmith = {}

HubBlacksmith.Position = { x = 65, z = 15 } -- hub world studs, just behind the salvage bench
HubBlacksmith.Limits = { parts = 20, lights = 0, transparent = 0, neon = 0 }
HubBlacksmith.PromptDistance = 12
HubBlacksmith.UseDistance = 16 -- a request counts only this close to the anvil
HubBlacksmith.PromptCooldown = 0.5

local STONE = Color3.fromRGB(92, 88, 84)
local DARK_STONE = Color3.fromRGB(58, 56, 54)
local IRON = Color3.fromRGB(70, 72, 78)
local EMBER = Color3.fromRGB(196, 92, 40) -- opaque coals, not Neon
local WOOD = Color3.fromRGB(104, 76, 52)
local DARK_WOOD = Color3.fromRGB(62, 46, 34)

local function piece(
	parent: Instance,
	base: CFrame,
	name: string,
	size: Vector3,
	at: CFrame,
	color: Color3,
	material: Enum.Material,
	solid: boolean,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = base * at
	p.Color = color
	p.Material = material
	if shape then
		p.Shape = shape
	end
	p.Anchored = true
	p.CanCollide = solid
	p.CanTouch = false
	p.CanQuery = solid
	p.CastShadow = solid
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Builds the station into `root` (the HubWorld folder) and returns the anvil (the prompt's part).
function HubBlacksmith.build(root: Instance): BasePart
	local model = Instance.new("Model")
	model.Name = "Blacksmith"
	local pos = HubBlacksmith.Position
	-- the station's local -z (its front, where the player stands) faces world -x, like the bench
	local base = CFrame.new(pos.x, 0.05, pos.z) * CFrame.Angles(0, math.rad(90), 0)

	-- the forge: a stone hearth with coals, a hood and a chimney, at the back
	piece(model, base, "Hearth", Vector3.new(5, 3, 3), CFrame.new(0, 1.5, 2), STONE, Enum.Material.Cobblestone, true)
	piece(model, base, "Coals", Vector3.new(3.6, 0.3, 2), CFrame.new(0, 3.15, 2), EMBER, Enum.Material.Slate, false)
	piece(model, base, "Hood", Vector3.new(4, 1.2, 2.4), CFrame.new(0, 5.4, 2.4), DARK_STONE, Enum.Material.Slate, true)
	piece(
		model,
		base,
		"Chimney",
		Vector3.new(1.6, 5, 1.6),
		CFrame.new(0, 8.5, 2.6),
		DARK_STONE,
		Enum.Material.Slate,
		true
	)
	for _, x in { -1.9, 1.9 } do
		piece(
			model,
			base,
			"Pillar",
			Vector3.new(0.6, 1.8, 0.6),
			CFrame.new(x, 3.9, 2.9),
			STONE,
			Enum.Material.Cobblestone,
			true
		)
	end
	-- the anvil on a stump, in front of the forge
	local stump = piece(
		model,
		base,
		"Stump",
		Vector3.new(1.6, 1.8, 1.6),
		CFrame.new(0, 0.9, -1.2),
		DARK_WOOD,
		Enum.Material.Wood,
		true,
		Enum.PartType.Cylinder
	)
	stump.CFrame = base * CFrame.new(0, 0.9, -1.2) * CFrame.Angles(0, 0, math.rad(90))
	local anvil = piece(
		model,
		base,
		"Anvil",
		Vector3.new(2.2, 0.7, 1),
		CFrame.new(0, 2.15, -1.2),
		IRON,
		Enum.Material.Metal,
		true
	)
	piece(
		model,
		base,
		"AnvilHorn",
		Vector3.new(0.8, 0.4, 0.6),
		CFrame.new(-1.5, 2.25, -1.2),
		IRON,
		Enum.Material.Metal,
		true
	)
	piece(
		model,
		base,
		"AnvilFoot",
		Vector3.new(1.4, 0.4, 0.9),
		CFrame.new(0, 1.95, -1.2),
		IRON,
		Enum.Material.Metal,
		true
	)
	-- a hammer resting on the anvil
	piece(
		model,
		base,
		"HammerHead",
		Vector3.new(0.4, 0.4, 0.8),
		CFrame.new(0.5, 2.7, -1.2),
		IRON,
		Enum.Material.Metal,
		false
	)
	piece(
		model,
		base,
		"HammerHandle",
		Vector3.new(1.2, 0.15, 0.15),
		CFrame.new(1.1, 2.6, -1.2),
		WOOD,
		Enum.Material.Wood,
		false
	)
	-- the quench barrel and a tool rack at the sides
	local barrel = piece(
		model,
		base,
		"QuenchBarrel",
		Vector3.new(1.8, 1.6, 1.6),
		CFrame.new(3.4, 0.9, 0.4),
		DARK_WOOD,
		Enum.Material.WoodPlanks,
		true,
		Enum.PartType.Cylinder
	)
	barrel.CFrame = base * CFrame.new(3.4, 0.9, 0.4) * CFrame.Angles(0, 0, math.rad(90))
	piece(
		model,
		base,
		"RackPost",
		Vector3.new(0.3, 3.4, 0.3),
		CFrame.new(-3.4, 1.7, 0.2),
		WOOD,
		Enum.Material.Wood,
		true
	)
	piece(
		model,
		base,
		"RackPost",
		Vector3.new(0.3, 3.4, 0.3),
		CFrame.new(-3.4, 1.7, 1.8),
		WOOD,
		Enum.Material.Wood,
		true
	)
	piece(model, base, "RackBar", Vector3.new(0.25, 0.25, 1.9), CFrame.new(-3.4, 3, 1), WOOD, Enum.Material.Wood, false)
	piece(
		model,
		base,
		"Tongs",
		Vector3.new(0.15, 1.4, 0.15),
		CFrame.new(-3.25, 2.3, 0.7),
		IRON,
		Enum.Material.Metal,
		false
	)
	piece(
		model,
		base,
		"Rasp",
		Vector3.new(0.15, 1.2, 0.2),
		CFrame.new(-3.25, 2.4, 1.3),
		IRON,
		Enum.Material.Metal,
		false
	)
	-- the sign over the hood
	local sign = piece(
		model,
		base,
		"Sign",
		Vector3.new(3.4, 0.9, 0.2),
		CFrame.new(0, 6.5, 1.1),
		WOOD,
		Enum.Material.WoodPlanks,
		false
	)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = Color3.fromRGB(236, 226, 204)
	label.Text = "BLACKSMITH"
	label.Parent = gui
	gui.Parent = sign

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BlacksmithPrompt"
	prompt.ActionText = "Blacksmith"
	prompt.ObjectText = "Forge"
	prompt.MaxActivationDistance = HubBlacksmith.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX -- Controls.PromptGamepadKey
	prompt.ClickablePrompt = true -- touch: the prompt itself is the button
	prompt.HoldDuration = 0
	prompt.Parent = anvil

	model.PrimaryPart = anvil
	model.Parent = root
	return anvil
end

-- Makes the remotes, starts the server Blacksmith and wires the prompt (in the game only).
function HubBlacksmith.wire(anvil: BasePart)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Framework = game:GetService("ServerScriptService"):WaitForChild("Framework")
	local AntiCheat = require(Framework:WaitForChild("AntiCheat")) :: any
	local Blacksmith = require(Framework:WaitForChild("Blacksmith")) :: any
	local HubServer = require(Framework:WaitForChild("HubServer")) :: any
	local ProfileStore = require(Framework:WaitForChild("ProfileStore")) :: any
	local Remotes = require(Framework:WaitForChild("Remotes")) :: any

	local folder = Instance.new("Folder")
	folder.Name = "Blacksmith"
	local request = Instance.new("RemoteEvent")
	request.Name = "Request"
	request.Parent = folder
	local state = Instance.new("RemoteEvent")
	state.Name = "State"
	state.Parent = folder

	local random = Random.new()
	Blacksmith.start({
		getProfile = ProfileStore.get,
		save = function(player: Player)
			ProfileStore.save(player)
		end,
		refresh = function(player: Player)
			if HubServer.refresh then
				HubServer.refresh(player)
			end
		end,
		near = function(player: Player): boolean
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			return root ~= nil
				and root:IsA("BasePart")
				and (root.Position - anvil.Position).Magnitude <= HubBlacksmith.UseDistance
		end,
		send = function(player: Player, view: any)
			state:FireClient(player, view)
		end,
		message = function(player: Player, text: string)
			Remotes.fire("Message", player, text)
		end,
		now = os.clock,
		seed = function(): number
			return random:NextInteger(1, 2147483646)
		end,
	})
	request.OnServerEvent:Connect(Blacksmith.onRequest)
	folder.Parent = ReplicatedStorage -- last: the client panel boots when it appears

	local prompt = anvil:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.Triggered:Connect(function(player: Player)
			if AntiCheat.cooldown(player, "blacksmith", HubBlacksmith.PromptCooldown) then
				Blacksmith.open(player, true)
			end
		end)
	end
end

return HubBlacksmith
