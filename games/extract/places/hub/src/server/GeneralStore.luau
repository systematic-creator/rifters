--!strict
-- Neutral general-store stall and clerk. The returned counter is the HubServer prompt target.
local FactionBooths = require(script.Parent:WaitForChild("FactionBooths"))

local GeneralStore = {}

local WOOD = Color3.fromRGB(126, 86, 52)
local DARK_WOOD = Color3.fromRGB(74, 48, 32)
local CANVAS = Color3.fromRGB(220, 190, 135)
local METAL = Color3.fromRGB(92, 98, 104)
local GLASS = Color3.fromRGB(135, 205, 210)
local BUS_YELLOW = Color3.fromRGB(196, 164, 62)
local BUS_RUST = Color3.fromRGB(128, 74, 44)
local BUS_BLACK = Color3.fromRGB(24, 26, 30)
local BUS_STRIPE = Color3.fromRGB(178, 62, 48)

-- OT-235 (H5): the V2 bus footprint (docs/hub_redesign.md section 2), centre (-60, -6).
GeneralStore.BusCentre = { x = -60, z = -6 }
GeneralStore.BusFootprint = { minX = -64, maxX = -52, minZ = -20, maxZ = 8 }
GeneralStore.BusLimits = { parts = 70, neon = 2, transparent = 4 }

local function isLayoutV2(): boolean
	local ok, result = pcall(function(): boolean
		local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
		local config = require(shared:WaitForChild("Config")) :: any
		return config ~= nil and config.Hub ~= nil and config.Hub.LayoutV2 == true
	end)
	return ok and result == true
end
GeneralStore.isLayoutV2 = isLayoutV2

local function v2Block(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function block(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.Parent = parent
	return p
end

local function sign(part: BasePart, text: string)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = Color3.fromRGB(255, 240, 195)
	label.Text = text
	label.Parent = gui
	gui.Parent = part
end

local function shelf(parent: Instance, base: CFrame, x: number, z: number, name: string)
	block(
		parent,
		name .. "Back",
		Vector3.new(3.2, 4.4, 0.25),
		base * CFrame.new(x, 2.4, z),
		DARK_WOOD,
		Enum.Material.WoodPlanks
	)
	block(
		parent,
		name .. "ShelfLow",
		Vector3.new(3.6, 0.22, 1.15),
		base * CFrame.new(x, 1.25, z + 0.15),
		WOOD,
		Enum.Material.Wood
	)
	block(
		parent,
		name .. "ShelfHigh",
		Vector3.new(3.6, 0.22, 1.15),
		base * CFrame.new(x, 3.35, z + 0.15),
		WOOD,
		Enum.Material.Wood
	)
end

-- OT-235 (H5): converted rusty school bus at (-60, -6), long axis along z, serving
-- side facing +x toward the rift. The Counter is the world.shop prompt part.
function GeneralStore.buildBus(root: Instance): BasePart
	local existing = root:FindFirstChild("GeneralStoreBus")
	if existing then
		local found = existing:FindFirstChild("Counter", true)
		if found and found:IsA("BasePart") then
			return found
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "GeneralStoreBus"
	folder.Parent = root
	local base = CFrame.new(-60, 0.05, -6)
	-- body in two segments, leaving the serving hatch gap at local z -3 to 3
	for _, seg in { -8.2, 8.2 } do
		v2Block(
			folder,
			"BusBody",
			Vector3.new(5.2, 4.8, 10.5),
			base * CFrame.new(0, 3.5, seg),
			BUS_YELLOW,
			Enum.Material.Metal
		)
		for _, side in { -1, 1 } do
			v2Block(
				folder,
				"WindowBand",
				Vector3.new(0.12, 1.25, 9.5),
				base * CFrame.new(side * 2.66, 4.6, seg),
				BUS_BLACK,
				Enum.Material.SmoothPlastic
			)
		end
	end
	v2Block(
		folder,
		"BusRoof",
		Vector3.new(5.4, 0.35, 27.5),
		base * CFrame.new(0, 6.05, 0),
		BUS_YELLOW,
		Enum.Material.Metal
	)
	v2Block(
		folder,
		"BusNose",
		Vector3.new(4.6, 1.8, 0.9),
		base * CFrame.new(0, 2, 13.5),
		BUS_YELLOW,
		Enum.Material.Metal
	)
	v2Block(folder, "Windshield", Vector3.new(4.4, 1.6, 0.15), base * CFrame.new(0, 4.8, 13.55), BUS_BLACK)
	for _, z in { -8.5, 5, 9.5 } do
		local window = v2Block(
			folder,
			"BusWindow",
			Vector3.new(0.1, 1.1, 3),
			base * CFrame.new(2.74, 4.6, z),
			GLASS,
			Enum.Material.Glass
		)
		window.Transparency = 0.35
	end
	for _, patch in { { 2.68, 2.2, -11 }, { -2.68, 1.8, 4 }, { 2.68, 2.6, 12 }, { -2.68, 3, -4 } } do
		v2Block(
			folder,
			"RustPatch",
			Vector3.new(0.08, 0.9, 1.5),
			base * CFrame.new(patch[1], patch[2], patch[3]),
			BUS_RUST,
			Enum.Material.CorrodedMetal
		)
	end
	for _, z in { -9, 9 } do
		for _, side in { -1, 1 } do
			local tyre = v2Block(
				folder,
				"FlatTyre",
				Vector3.new(0.7, 2.1, 2.1),
				base * CFrame.new(side * 2.3, 1.05, z),
				BUS_BLACK,
				Enum.Material.SmoothPlastic
			)
			tyre.Shape = Enum.PartType.Cylinder
			v2Block(
				folder,
				"TyreBlock",
				Vector3.new(1.1, 0.55, 2.4),
				base * CFrame.new(side * 2.3, 0.28, z),
				DARK_WOOD,
				Enum.Material.Wood
			)
		end
	end
	-- striped awning off the serving (+x) side, over the hatch
	for i, z in { -2.85, 0, 2.85 } do
		v2Block(
			folder,
			"AwningStripe",
			Vector3.new(4.4, 0.18, 2.7),
			base * CFrame.new(4.85, 5.15, z),
			if i % 2 == 1 then CANVAS else BUS_STRIPE,
			Enum.Material.Fabric
		)
	end
	for _, z in { -3.8, 3.8 } do
		v2Block(
			folder,
			"AwningPole",
			Vector3.new(0.18, 5.1, 0.18),
			base * CFrame.new(6.8, 2.55, z),
			METAL,
			Enum.Material.Metal
		)
	end
	local counter = v2Block(
		folder,
		"Counter",
		Vector3.new(1.1, 2.3, 7.5),
		base * CFrame.new(3.5, 1.55, 0),
		WOOD,
		Enum.Material.Wood
	)
	counter:SetAttribute("PromptId", "world.shop")
	v2Block(
		folder,
		"CounterTop",
		Vector3.new(1.7, 0.22, 7.9),
		base * CFrame.new(3.55, 2.82, 0),
		CANVAS,
		Enum.Material.Wood
	)
	v2Block(
		folder,
		"HatchPanel",
		Vector3.new(0.15, 1.4, 6),
		base * CFrame.new(2.7, 5.6, 0),
		BUS_YELLOW,
		Enum.Material.Metal
	)
	v2Block(
		folder,
		"SupplyCrate",
		Vector3.new(1.1, 1, 1.1),
		base * CFrame.new(-1.5, 0.6, -1.6),
		WOOD,
		Enum.Material.WoodPlanks
	)
	v2Block(
		folder,
		"SupplyBox",
		Vector3.new(0.9, 0.7, 0.9),
		base * CFrame.new(-1.5, 0.45, 1.4),
		CANVAS,
		Enum.Material.Fabric
	)
	v2Block(
		folder,
		"CounterStep",
		Vector3.new(1.4, 0.3, 3),
		base * CFrame.new(3.5, 0.15, 0),
		METAL,
		Enum.Material.Metal
	)
	local signBoard = v2Block(
		folder,
		"GeneralStoreSign",
		Vector3.new(0.22, 1.5, 9),
		base * CFrame.new(2.75, 6.95, 0) * CFrame.Angles(0, -math.pi / 2, 0),
		DARK_WOOD,
		Enum.Material.WoodPlanks
	)
	sign(signBoard, "GENERAL STORE")
	for _, side in { -1, 1 } do
		v2Block(folder, "Headlight", Vector3.new(0.7, 0.7, 0.15), base * CFrame.new(side * 1.5, 2.2, 13.9), CANVAS)
		v2Block(folder, "Mirror", Vector3.new(0.15, 0.8, 0.5), base * CFrame.new(side * 2.8, 4.8, 13), BUS_BLACK)
	end
	v2Block(
		folder,
		"FrontBumper",
		Vector3.new(5, 0.5, 0.3),
		base * CFrame.new(0, 0.9, 13.8),
		METAL,
		Enum.Material.Metal
	)
	v2Block(
		folder,
		"RearBumper",
		Vector3.new(5, 0.5, 0.3),
		base * CFrame.new(0, 0.9, -13.8),
		METAL,
		Enum.Material.Metal
	)
	v2Block(
		folder,
		"ExhaustPipe",
		Vector3.new(0.25, 0.25, 2),
		base * CFrame.new(-2, 0.7, -12),
		METAL,
		Enum.Material.Metal
	)
	local hollis = {
		name = "Hollis (Store Clerk)",
		body = { 76, 92, 82 },
		head = { 214, 190, 160 },
		accent = { 205, 160, 82 },
		hat = "cap",
	}
	FactionBooths.npcFigure(
		folder,
		hollis,
		base * CFrame.new(0.4, 0.1, 0) * CFrame.Angles(0, -math.pi / 2, 0),
		{ light = false }
	)
	local clerk = folder:FindFirstChild("NPC_Hollis (Store Clerk)", true)
	if clerk then
		for _, node in clerk:GetDescendants() do
			if node:IsA("BasePart") then
				node.CanCollide = false
				node.CanTouch = false
				node.CanQuery = false
				node.CastShadow = false
			end
		end
	end
	return counter
end

function GeneralStore.build(root: Instance): BasePart
	if isLayoutV2() then
		return GeneralStore.buildBus(root)
	end
	local folder = Instance.new("Folder")
	folder.Name = "GeneralStore"
	folder.Parent = root
	local base = CFrame.new(0, 0, -21)

	block(folder, "Floor", Vector3.new(16, 0.35, 8), base * CFrame.new(0, 0.2, 0), DARK_WOOD, Enum.Material.WoodPlanks)
	block(
		folder,
		"BackWall",
		Vector3.new(16, 8, 0.35),
		base * CFrame.new(0, 4, -3.8),
		DARK_WOOD,
		Enum.Material.WoodPlanks
	)
	block(folder, "PostL", Vector3.new(0.45, 8.5, 0.45), base * CFrame.new(-7.7, 4.25, 3.4), WOOD, Enum.Material.Wood)
	block(folder, "PostR", Vector3.new(0.45, 8.5, 0.45), base * CFrame.new(7.7, 4.25, 3.4), WOOD, Enum.Material.Wood)
	block(folder, "Awning", Vector3.new(16.5, 0.35, 3.2), base * CFrame.new(0, 8.35, 1.9), CANVAS, Enum.Material.Fabric)

	local counter =
		block(folder, "Counter", Vector3.new(13, 3.2, 1.6), base * CFrame.new(0, 1.8, 2.25), WOOD, Enum.Material.Wood)
	block(
		folder,
		"CounterTop",
		Vector3.new(13.4, 0.3, 1.9),
		base * CFrame.new(0, 3.55, 2.25),
		CANVAS,
		Enum.Material.Wood
	)

	local signBoard = block(
		folder,
		"GeneralStoreSign",
		Vector3.new(10, 1.7, 0.25),
		base * CFrame.new(0, 6.9, 3.63) * CFrame.Angles(0, math.pi, 0),
		DARK_WOOD,
		Enum.Material.WoodPlanks
	)
	sign(signBoard, "GENERAL STORE")

	shelf(folder, base, -5.2, -1.7, "CrateShelf")
	local crate = block(
		folder,
		"Crate",
		Vector3.new(1.2, 1.1, 1.1),
		base * CFrame.new(-5.2, 1.9, -1.35),
		WOOD,
		Enum.Material.WoodPlanks
	)
	crate.CanCollide = false
	for i = -1, 1 do
		local jar = block(
			folder,
			"Jar",
			Vector3.new(0.42, 0.72, 0.42),
			base * CFrame.new(-5.2 + i * 0.75, 3.9, -1.35),
			GLASS,
			Enum.Material.Glass
		)
		jar.CanCollide = false
	end

	shelf(folder, base, 0, -1.7, "SupplyShelf")
	for i = -1, 1 do
		local box = block(
			folder,
			"SupplyBox",
			Vector3.new(0.8, 0.65, 0.7),
			base * CFrame.new(i * 0.85, 1.75, -1.35),
			CANVAS,
			Enum.Material.Fabric
		)
		box.CanCollide = false
	end

	shelf(folder, base, 5.2, -1.7, "GearRack")
	for side = -1, 1, 2 do
		block(
			folder,
			"RackPost",
			Vector3.new(0.18, 4.7, 0.18),
			base * CFrame.new(5.2 + side * 1.55, 2.7, -1.35),
			METAL,
			Enum.Material.Metal
		)
	end
	block(
		folder,
		"CrowbarGrip",
		Vector3.new(0.25, 2.5, 0.25),
		base * CFrame.new(5.2, 2.35, -1.55) * CFrame.Angles(0, 0, math.rad(-18)),
		DARK_WOOD,
		Enum.Material.Wood
	)
	local hook = block(
		folder,
		"CrowbarHook",
		Vector3.new(0.3, 0.9, 0.3),
		base * CFrame.new(5.58, 3.55, -1.55) * CFrame.Angles(0, 0, math.rad(35)),
		METAL,
		Enum.Material.Metal
	)
	hook.CanCollide = false

	local hollis = {
		name = "Hollis (Store Clerk)",
		body = { 76, 92, 82 },
		head = { 214, 190, 160 },
		accent = { 205, 160, 82 },
		hat = "cap",
	}
	FactionBooths.npcFigure(folder, hollis, base * CFrame.new(0, 0.4, -0.8), { light = false })
	return counter
end

return GeneralStore
