--!strict
-- The salvage bench in the plaza (OT-178; docs/loot_layers.md section 3). A scrap-wood workbench
-- with a vise and a few parts on it, beside the trader's wagon spot (docs/hub_redesign.md layout
-- map: the wagon is x 52 to 64, z -19 to 7; the bench stands just south of it), facing the
-- plaza. Its ProximityPrompt ("Salvage", X on a controller) opens the client's SalvagePanel
-- through the existing OpenPanel remote; the panel's requests go through BaseAction, which
-- HubServer checks and applies (HubServer.salvage).
-- Primitives only, no lights, no Neon, no transparency: 15 parts (budget 20, tools/hub_budget).
-- build() only builds (the offline budget and clipping tools load it); the prompt is wired
-- when it runs in the game.
local HubSalvageBench = {}

HubSalvageBench.Position = { x = 58, z = 15 } -- hub world studs, south of the wagon
HubSalvageBench.Facing = "-x" -- toward the plaza and the rift
HubSalvageBench.Limits = { parts = 20, lights = 0, transparent = 0, neon = 0 }
HubSalvageBench.PromptCooldown = 0.5 -- seconds between panel opens per player

local WOOD = Color3.fromRGB(104, 76, 52)
local DARK_WOOD = Color3.fromRGB(62, 46, 34)
local IRON = Color3.fromRGB(78, 80, 86)
local RUST = Color3.fromRGB(140, 82, 48)
local PAPER = Color3.fromRGB(226, 216, 190)
local INK = Color3.fromRGB(40, 32, 26)

-- One anchored part placed in the bench's frame (`at` is relative to the bench's base).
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

-- Builds the bench into `root` (the HubWorld folder) and returns the part that carries the
-- prompt (the bench top).
function HubSalvageBench.build(root: Instance): BasePart
	local model = Instance.new("Model")
	model.Name = "SalvageBench"
	local pos = HubSalvageBench.Position
	-- turned 90 degrees: the bench's local -z (its front, where the player stands) faces world -x
	local base = CFrame.new(pos.x, 0.05, pos.z) * CFrame.Angles(0, math.rad(90), 0)

	local top =
		piece(model, base, "Top", Vector3.new(6, 0.5, 3), CFrame.new(0, 3.25, 0), WOOD, Enum.Material.WoodPlanks, true)
	for _, x in { -2.6, 2.6 } do
		for _, z in { -1.1, 1.1 } do
			piece(
				model,
				base,
				"Leg",
				Vector3.new(0.5, 3, 0.5),
				CFrame.new(x, 1.5, z),
				DARK_WOOD,
				Enum.Material.Wood,
				true
			)
		end
	end
	piece(
		model,
		base,
		"Shelf",
		Vector3.new(5.4, 0.3, 2.4),
		CFrame.new(0, 0.9, 0),
		DARK_WOOD,
		Enum.Material.WoodPlanks,
		false
	)
	-- a bench vise on the right-hand end, with its screw handle
	piece(
		model,
		base,
		"ViseBase",
		Vector3.new(1, 0.6, 0.8),
		CFrame.new(2.2, 3.8, -0.9),
		IRON,
		Enum.Material.Metal,
		false
	)
	piece(
		model,
		base,
		"ViseJaw",
		Vector3.new(0.3, 0.8, 0.8),
		CFrame.new(1.55, 3.9, -0.9),
		IRON,
		Enum.Material.Metal,
		false
	)
	piece(
		model,
		base,
		"ViseHandle",
		Vector3.new(1.4, 0.15, 0.15),
		CFrame.new(1.2, 3.75, -0.9),
		IRON,
		Enum.Material.Metal,
		false,
		Enum.PartType.Cylinder
	)
	-- scrap on the top and the shelf: a gear, a pipe and a crate of parts
	piece(
		model,
		base,
		"Gear",
		Vector3.new(0.25, 1.2, 1.2),
		CFrame.new(-1.6, 3.62, 0.2) * CFrame.Angles(0, 0, math.rad(90)),
		RUST,
		Enum.Material.CorrodedMetal,
		false,
		Enum.PartType.Cylinder
	)
	piece(
		model,
		base,
		"Pipe",
		Vector3.new(2.2, 0.35, 0.35),
		CFrame.new(0, 3.68, 0.6) * CFrame.Angles(0, math.rad(15), 0),
		IRON,
		Enum.Material.Metal,
		false,
		Enum.PartType.Cylinder
	)
	piece(
		model,
		base,
		"PartsCrate",
		Vector3.new(1.6, 1, 1.4),
		CFrame.new(-1.4, 1.55, 0),
		WOOD,
		Enum.Material.Wood,
		false
	)
	-- the sign behind the bench, on two posts, facing the player
	for _, x in { -2.6, 2.6 } do
		piece(
			model,
			base,
			"SignPost",
			Vector3.new(0.4, 6, 0.4),
			CFrame.new(x, 3, 1.7),
			DARK_WOOD,
			Enum.Material.Wood,
			true
		)
	end
	local sign = piece(
		model,
		base,
		"Sign",
		Vector3.new(5, 1.2, 0.2),
		CFrame.new(0, 5.4, 1.7),
		PAPER,
		Enum.Material.SmoothPlastic,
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
	label.TextColor3 = INK
	label.Text = "SALVAGE"
	label.Parent = gui
	gui.Parent = sign

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "SalvagePrompt"
	prompt.ActionText = "Salvage"
	prompt.ObjectText = "Salvage bench"
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX -- Controls.PromptGamepadKey
	prompt.ClickablePrompt = true -- touch: the prompt itself is the button
	prompt.HoldDuration = 0
	prompt.Parent = top

	model.PrimaryPart = top
	model.Parent = root
	if typeof(script) == "Instance" then
		HubSalvageBench.wire(prompt) -- in the game only (the offline tools load build() bare)
	end
	return top
end

-- The prompt sends the player's fresh HubState (the stash the panel lists) and opens the panel.
function HubSalvageBench.wire(prompt: ProximityPrompt)
	local Framework = game:GetService("ServerScriptService"):WaitForChild("Framework")
	local AntiCheat = require(Framework:WaitForChild("AntiCheat"))
	local HubServer = require(Framework:WaitForChild("HubServer"))
	local Remotes = require(Framework:WaitForChild("Remotes"))

	prompt.Triggered:Connect(function(player: Player)
		if AntiCheat.cooldown(player, "salvage_bench", HubSalvageBench.PromptCooldown) then
			if HubServer.refresh then
				HubServer.refresh(player)
			end
			Remotes.fire("OpenPanel", player, "salvage")
		end
	end)
end

return HubSalvageBench
