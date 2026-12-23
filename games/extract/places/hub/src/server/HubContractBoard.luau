--!strict
-- The contract board in the plaza (OT-138; docs/quests.md section 8, docs/hub_redesign.md
-- section 2). A wooden notice board with pinned contracts, south-east of the spawn pad, facing
-- the plaza. Its ProximityPrompt ("Contracts", X on a controller) opens the client's
-- ContractBoard panel through the existing OpenPanel remote, after the server sends the
-- player's QuestState.
-- This module also starts QuestService in the hub (the QuestAction remote), which nothing did
-- before the board existed (docs/quests.md, phase 1 status).
-- Primitives only, no lights, no Neon, no transparency: 16 parts (budget 40, tools/hub_budget).
-- build() only builds (the offline budget and clipping tools load it); the prompt is wired
-- when it runs in the game.
local HubContractBoard = {}

HubContractBoard.Position = { x = 22, z = 40 } -- hub world studs (docs/hub_redesign.md layout map)
HubContractBoard.Facing = "-z" -- toward the spawn pad (0, 30) and the plaza
HubContractBoard.Limits = { parts = 40, lights = 0, transparent = 0, neon = 0 }
HubContractBoard.PromptCooldown = 0.5 -- seconds between QuestState sends per player

local WOOD = Color3.fromRGB(92, 66, 44)
local DARK_WOOD = Color3.fromRGB(58, 42, 30)
local PAPER = Color3.fromRGB(226, 216, 190)
local INK = Color3.fromRGB(40, 32, 26)

-- One anchored part placed in the board's frame (`at` is relative to the board's base).
local function piece(
	parent: Instance,
	base: CFrame,
	name: string,
	size: Vector3,
	at: CFrame,
	color: Color3,
	material: Enum.Material,
	solid: boolean
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = base * at
	p.Color = color
	p.Material = material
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

-- Builds the board into `root` (the HubWorld folder) and returns the part that carries the
-- prompt (the board face).
function HubContractBoard.build(root: Instance): BasePart
	local model = Instance.new("Model")
	model.Name = "ContractBoard"
	local pos = HubContractBoard.Position
	-- local -z (a part's Front) faces world -z: toward the spawn pad and the plaza
	local base = CFrame.new(pos.x, 0.05, pos.z)

	for _, side in { -1, 1 } do
		piece(
			model,
			base,
			"Post",
			Vector3.new(0.8, 9.5, 0.8),
			CFrame.new(side * 4.2, 4.75, 0),
			WOOD,
			Enum.Material.Wood,
			true
		)
		piece(
			model,
			base,
			"Foot",
			Vector3.new(1.6, 0.4, 1.6),
			CFrame.new(side * 4.2, 0.2, 0),
			DARK_WOOD,
			Enum.Material.Wood,
			false
		)
	end
	local face = piece(
		model,
		base,
		"BoardFace",
		Vector3.new(7.6, 5, 0.4),
		CFrame.new(0, 5, 0),
		DARK_WOOD,
		Enum.Material.WoodPlanks,
		true
	)
	for _, y in { 2.3, 7.7 } do
		piece(model, base, "Trim", Vector3.new(9.2, 0.4, 0.6), CFrame.new(0, y, 0), WOOD, Enum.Material.Wood, false)
	end
	piece(
		model,
		base,
		"Roof",
		Vector3.new(10, 0.4, 2.6),
		CFrame.new(0, 9.75, -0.3) * CFrame.Angles(math.rad(-8), 0, 0),
		DARK_WOOD,
		Enum.Material.WoodPlanks,
		false
	)
	local header = piece(
		model,
		base,
		"Header",
		Vector3.new(6, 1, 0.3),
		CFrame.new(0, 8.4, -0.15),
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
	label.Text = "CONTRACTS"
	label.Parent = gui
	gui.Parent = header

	-- pinned contracts: six notes on the board face, two of them tinted like faction notices
	local notes: { { any } } = {
		{ -2.4, 6.2, PAPER },
		{ 0, 6.4, Color3.fromRGB(232, 196, 120) },
		{ 2.4, 6.1, PAPER },
		{ -2.3, 3.8, PAPER },
		{ 0.1, 3.7, PAPER },
		{ 2.5, 3.9, Color3.fromRGB(176, 206, 196) },
	}
	for i, n in notes do
		piece(
			model,
			base,
			"Note" .. i,
			Vector3.new(1.6, 1.9, 0.05),
			CFrame.new(n[1], n[2], -0.23) * CFrame.Angles(0, 0, math.rad((i % 3 - 1) * 4)),
			n[3],
			Enum.Material.SmoothPlastic,
			false
		)
	end
	piece(
		model,
		base,
		"Crate",
		Vector3.new(2, 1.6, 1.6),
		CFrame.new(3.2, 0.8, -1.6) * CFrame.Angles(0, math.rad(10), 0),
		WOOD,
		Enum.Material.WoodPlanks,
		true
	)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ContractPrompt"
	prompt.ActionText = "Contracts"
	prompt.ObjectText = "Contract board"
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX -- Controls.PromptGamepadKey
	prompt.ClickablePrompt = true -- touch: the prompt itself is the button
	prompt.HoldDuration = 0
	prompt.Parent = face

	model.PrimaryPart = face
	model.Parent = root
	if typeof(script) == "Instance" then
		HubContractBoard.wire(prompt) -- in the game only (the offline tools load build() bare)
	end
	return face
end

-- The prompt sends a fresh QuestState and opens the panel; QuestService takes the QuestAction
-- requests. A player who joins the hub gets their QuestState once their profile has loaded, so
-- a faction panel's link to the board has data before the board was visited.
function HubContractBoard.wire(prompt: ProximityPrompt)
	local Players = game:GetService("Players")
	local Framework = game:GetService("ServerScriptService"):WaitForChild("Framework")
	local AntiCheat = require(Framework:WaitForChild("AntiCheat"))
	local ProfileStore = require(Framework:WaitForChild("ProfileStore"))
	local QuestService = require(Framework:WaitForChild("QuestService"))
	local Remotes = require(Framework:WaitForChild("Remotes"))

	QuestService.start()
	prompt.Triggered:Connect(function(player: Player)
		if AntiCheat.cooldown(player, "contract_board", HubContractBoard.PromptCooldown) then
			QuestService.sendState(player)
			Remotes.fire("OpenPanel", player, "contracts")
		end
	end)
	local function greet(player: Player)
		task.spawn(function()
			for _ = 1, 30 do
				if not player.Parent then
					return
				end
				if ProfileStore.get(player) then
					QuestService.sendState(player)
					return
				end
				task.wait(1)
			end
		end)
	end
	Players.PlayerAdded:Connect(greet)
	for _, player in Players:GetPlayers() do
		greet(player)
	end
end

return HubContractBoard
