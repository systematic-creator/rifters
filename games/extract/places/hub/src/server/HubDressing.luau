--!strict
-- OT-103: plaza and main-island dressing (docs/hub-world.md section 7). Banners in faction
-- colours at every bridge, flower beds, lanterns on posts, benches, a notice board, crystal
-- clusters around the spawn and stepping-stone paths from the plaza edge to each bridge.
-- Primitives only: no lights, no asset ids, no transparency, at most 10 Neon parts (the
-- lantern lamps and a few petals). Everything is anchored, CanQuery = false and
-- CastShadow = false; only bench seats and backs collide. build() is idempotent.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local FactionRegistry = require(Shared:WaitForChild("FactionRegistry"))
local HubLayout = require(Shared:WaitForChild("HubLayout"))
local HubTerrainShape = require(Shared:WaitForChild("HubTerrainShape"))

local HubDressing = {}

-- Hub palette (studio/docs/visual-direction.md section 3): warm practical light, cool fill,
-- faction accents. No red here: the horror faction's own accent is amber.
local WARM = Color3.fromRGB(255, 200, 140)
local POLE = Color3.fromRGB(58, 62, 74)
local WOOD = Color3.fromRGB(118, 86, 60)
local STONE = Color3.fromRGB(150, 154, 168)
local PATH = Color3.fromRGB(126, 132, 150)
local SOIL = Color3.fromRGB(84, 66, 50)
local LEAF = Color3.fromRGB(86, 168, 92)
local PAPER = Color3.fromRGB(236, 230, 210)
local PETALS = {
	Color3.fromRGB(255, 214, 102),
	Color3.fromRGB(176, 120, 255),
	Color3.fromRGB(255, 150, 200),
	Color3.fromRGB(110, 190, 255),
}
local CRYSTALS = { Color3.fromRGB(96, 232, 255), Color3.fromRGB(176, 120, 255), Color3.fromRGB(236, 244, 255) }

HubDressing.Limits = { parts = 220, neon = 10, lights = 0, transparent = 0 }
HubDressing.StonesPerPath = 7

-- OT-235 (H5): the V2 plaza camp (docs/hub_redesign.md sections 2 and 3.2, hub.md
-- section 7). Coordinates unchanged from OT-134; built only behind Config.Hub.LayoutV2.
HubDressing.WagonCentre = { x = 60, z = -6 }
HubDressing.WagonFootprint = { minX = 52, maxX = 64, minZ = -19, maxZ = 7 }
HubDressing.VaultCentre = { x = 0, z = 44.5 }
HubDressing.VaultFootprint = { minX = -10, maxX = 10, minZ = 40.5, maxZ = 48.5 }
HubDressing.CampLimits = { parts = 110, neon = 2, transparent = 0, lights = 0 }

local function isLayoutV2(): boolean
	local ok, result = pcall(function(): boolean
		local config = require(Shared:WaitForChild("Config")) :: any
		return config ~= nil and config.Hub ~= nil and config.Hub.LayoutV2 == true
	end)
	return ok and result == true
end
HubDressing.isLayoutV2 = isLayoutV2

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

-- Plaza props, all inside the paved disc and clear of HubLayout.Structures (tests check it).
-- x, z and a yaw in degrees (0 faces -z, toward the spawn and the stalls).
HubDressing.Lanterns = {
	{ x = -18, z = 16 },
	{ x = 18, z = 16 },
	{ x = -48, z = 8 },
	{ x = 48, z = 8 },
	{ x = -48, z = 40 },
	{ x = 48, z = 40 },
}
HubDressing.Beds = {
	{ x = -26, z = 30, petals = true },
	{ x = 26, z = 30, petals = true },
	{ x = -60, z = -36, petals = true },
	{ x = 60, z = -48, petals = true },
	{ x = -60, z = 60, petals = false },
	{ x = 60, z = 60, petals = false },
}
HubDressing.Benches = {
	{ x = -36, z = 22, yaw = -90 }, -- inner pair faces the spawn
	{ x = 36, z = 22, yaw = 90 },
	{ x = -56, z = 24, yaw = 90 }, -- outer pair faces the booths
	{ x = 56, z = 24, yaw = -90 },
}
HubDressing.NoticeBoard = { x = 14, z = 44, yaw = 0 } -- notes face the spawn
HubDressing.CrystalRing =
	{ x = HubLayout.Spawn.x, z = HubLayout.Spawn.z, radius = 12, angles = { 0, 45, 135, 180, 225, 315 } }

local function groundAt(x: number, z: number): number
	local p = HubLayout.Plaza
	if (x - p.x) ^ 2 + (z - p.z) ^ 2 <= p.radius * p.radius then
		return p.top
	end
	return HubTerrainShape.topY(HubLayout.Main, x, z) or 0
end
HubDressing.groundAt = groundAt

-- Highest ground under a flat part's footprint (3x3 samples in its local XZ), so a
-- slab on a slope sits on the uphill edge instead of burying it.
local function groundUnder(cf: CFrame, hx: number, hz: number): number
	local y = -math.huge
	for _, sx in { -hx, 0, hx } do
		for _, sz in { -hz, 0, hz } do
			local p = cf * Vector3.new(sx, 0, sz)
			y = math.max(y, groundAt(p.X, p.Z))
		end
	end
	return y
end

local function block(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	solid: boolean?,
	class: string?
): BasePart
	local p = Instance.new(class or "Part") :: BasePart
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function rgb(c: { number }?, fallback: Color3): Color3
	return if c then Color3.fromRGB(c[1], c[2], c[3]) else fallback
end

local function model(parent: Instance, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- Two banner poles flank each bridge's main-island end (inside its flat landing pad).
local function banners(folder: Folder)
	for _, bridge in HubLayout.Bridges do
		local faction = FactionRegistry.get(bridge.faction)
		local booth = if faction then faction.booth else nil
		local cloth = rgb(booth and booth.accent, STONE)
		local trim = rgb(booth and booth.color, POLE)
		local from = Vector3.new(bridge.from.x, 0, bridge.from.z)
		local along = Vector3.new(bridge.to.x - bridge.from.x, 0, bridge.to.z - bridge.from.z).Unit
		local side = along:Cross(Vector3.yAxis)
		local m = model(folder, "Banners_" .. bridge.faction)
		m:SetAttribute("FactionId", bridge.faction)
		for _, dir in { -1, 1 } do
			local base = from - along * 3 + side * (dir * 6.5)
			local y = groundAt(base.X, base.Z)
			local facing = CFrame.lookAt(Vector3.new(base.X, y, base.Z), Vector3.new(base.X, y, base.Z) - along)
			local tag = if dir < 0 then "L" else "R"
			block(
				m,
				"Pole" .. tag,
				Vector3.new(0.4, 11, 0.4),
				facing * CFrame.new(0, 5.5, 0),
				POLE,
				Enum.Material.Metal
			)
			block(
				m,
				"Finial" .. tag,
				Vector3.new(0.7, 0.7, 0.7),
				facing * CFrame.new(0, 11.2, 0),
				cloth,
				Enum.Material.Metal
			)
			block(
				m,
				"Cloth" .. tag,
				Vector3.new(2.6, 5, 0.12),
				facing * CFrame.new(0, 7.6, -0.3),
				cloth,
				Enum.Material.Fabric
			)
			block(
				m,
				"Stripe" .. tag,
				Vector3.new(2.6, 0.5, 0.14),
				facing * CFrame.new(0, 5.35, -0.3),
				trim,
				Enum.Material.Fabric
			)
		end
	end
end

-- Flat slate stepping stones from the plaza edge to each bridge landing.
local function paths(folder: Folder)
	local plaza = HubLayout.Plaza
	for _, bridge in HubLayout.Bridges do
		local m = model(folder, "Path_" .. bridge.faction)
		local target = Vector3.new(bridge.from.x, 0, bridge.from.z)
		local dir = (target - Vector3.new(plaza.x, 0, plaza.z)).Unit
		local start = plaza.radius + 2
		local stop = (target - Vector3.new(plaza.x, 0, plaza.z)).Magnitude - 7
		local count = HubDressing.StonesPerPath
		local size = Vector3.new(3.2, 0.3, 2.4)
		for i = 1, count do
			local d = start + (stop - start) * (i - 1) / math.max(1, count - 1)
			local at = Vector3.new(plaza.x, 0, plaza.z) + dir * d
			local turn = if i % 2 == 0 then 12 else -9
			-- facing at y = 0 so groundUnder can sample the footprint; the stone then sits
			-- 0.02 into the highest point under it (a light plant, inside the 0.05 check)
			local facing = CFrame.lookAt(Vector3.new(at.X, 0, at.Z), Vector3.new(at.X, 0, at.Z) + dir)
				* CFrame.Angles(0, math.rad(turn), 0)
			local y = groundUnder(facing, size.X / 2, size.Z / 2)
			block(m, "Stone" .. i, size, facing * CFrame.new(0, y + size.Y / 2 - 0.02, 0), PATH, Enum.Material.Slate)
		end
	end
end

local function lanterns(folder: Folder)
	for i, spot in HubDressing.Lanterns do
		local m = model(folder, "Lantern" .. i)
		local y = groundAt(spot.x, spot.z)
		local at = CFrame.new(spot.x, y, spot.z)
		block(m, "Base", Vector3.new(1.2, 0.4, 1.2), at * CFrame.new(0, 0.2, 0), STONE, Enum.Material.Slate)
		block(m, "Post", Vector3.new(0.35, 6.4, 0.35), at * CFrame.new(0, 3.6, 0), WOOD, Enum.Material.Wood)
		block(m, "Lamp", Vector3.new(0.8, 1, 0.8), at * CFrame.new(0, 7.3, 0), WARM, Enum.Material.Neon)
		block(m, "Cap", Vector3.new(1.2, 0.25, 1.2), at * CFrame.new(0, 7.92, 0), POLE, Enum.Material.Metal)
	end
end

local function beds(folder: Folder)
	for i, bed in HubDressing.Beds do
		local m = model(folder, "FlowerBed" .. i)
		local y = groundAt(bed.x, bed.z)
		local at = CFrame.new(bed.x, y, bed.z)
		block(m, "Rim", Vector3.new(6, 0.9, 3), at * CFrame.new(0, 0.45, 0), STONE, Enum.Material.Slate)
		block(m, "Soil", Vector3.new(5.4, 0.1, 2.4), at * CFrame.new(0, 0.93, 0), SOIL, Enum.Material.Ground)
		block(m, "Turf", Vector3.new(5.2, 0.35, 2.2), at * CFrame.new(0, 1.1, 0), LEAF, Enum.Material.Grass)
		for j = 1, 3 do
			-- one Neon petal per lit bed (4 in all); the rest are painted, not glowing
			local glowing = bed.petals and j == 2
			block(
				m,
				"Petal" .. j,
				Vector3.new(0.7, 0.5, 0.7),
				at * CFrame.new(-1.8 + (j - 1) * 1.8, 1.45, if j == 2 then 0.4 else -0.3),
				PETALS[(i + j - 2) % #PETALS + 1],
				if glowing then Enum.Material.Neon else Enum.Material.Fabric
			)
		end
	end
end

local function benches(folder: Folder)
	for i, spot in HubDressing.Benches do
		local m = model(folder, "Bench" .. i)
		local y = groundAt(spot.x, spot.z)
		local at = CFrame.new(spot.x, y, spot.z) * CFrame.Angles(0, math.rad(spot.yaw), 0)
		block(m, "Seat", Vector3.new(5, 0.35, 1.6), at * CFrame.new(0, 1.35, 0), WOOD, Enum.Material.WoodPlanks, true)
		block(m, "Back", Vector3.new(5, 1.2, 0.3), at * CFrame.new(0, 2.2, 0.75), WOOD, Enum.Material.WoodPlanks, true)
		for _, x in { -2, 2 } do
			block(m, "Leg", Vector3.new(0.4, 1.2, 1.3), at * CFrame.new(x, 0.6, 0), POLE, Enum.Material.Metal)
		end
	end
end

local function noticeBoard(folder: Folder)
	local spot = HubDressing.NoticeBoard
	local m = model(folder, "NoticeBoard")
	local y = groundAt(spot.x, spot.z)
	local at = CFrame.new(spot.x, y, spot.z) * CFrame.Angles(0, math.rad(spot.yaw), 0)
	for _, x in { -2.6, 2.6 } do
		block(m, "Post", Vector3.new(0.4, 5.6, 0.4), at * CFrame.new(x, 2.8, 0), WOOD, Enum.Material.Wood)
	end
	block(m, "Board", Vector3.new(5, 3, 0.3), at * CFrame.new(0, 3.4, 0), WOOD, Enum.Material.WoodPlanks)
	block(m, "Roof", Vector3.new(6, 0.3, 1.2), at * CFrame.new(0, 5.7, 0), POLE, Enum.Material.Metal)
	for i, offset in { { -1.4, 3.8 }, { 0.2, 3.2 }, { 1.5, 3.9 } } do
		block(
			m,
			"Note" .. i,
			Vector3.new(1.1, 1.3, 0.05),
			at * CFrame.new(offset[1], offset[2], -0.18),
			PAPER,
			Enum.Material.SmoothPlastic
		)
	end
end

local function crystals(folder: Folder)
	local ring = HubDressing.CrystalRing
	for i, angle in ring.angles do
		local m = model(folder, "Crystals" .. i)
		local a = math.rad(angle)
		local cx, cz = ring.x + math.cos(a) * ring.radius, ring.z + math.sin(a) * ring.radius
		local y = groundAt(cx, cz)
		for j = 1, 3 do
			local t = math.rad(angle * 2 + j * 120)
			local h = 2 + j * 0.7
			block(
				m,
				"Shard" .. j,
				Vector3.new(0.9, h, 1.1),
				CFrame.new(cx + math.sin(t) * 0.6, y + h / 2 - 0.2, cz + math.cos(t) * 0.6)
					* CFrame.Angles(math.rad(8 * (j - 2)), t, math.rad(10 - 6 * j)),
				CRYSTALS[(i + j - 2) % #CRYSTALS + 1],
				Enum.Material.Ice,
				false,
				"WedgePart"
			)
		end
	end
end

-- OT-235 (H5): covered western wagon at (60, -6), counter facing -x toward the rift.
-- The Counter is the world.trader prompt part. Canvas hood on 4 hoops, 4 spoked
-- wheels, crates of goods and a hanging lantern (Neon bulb, no Light object).
function HubDressing.buildWagon(root: Instance): BasePart
	local existing = root:FindFirstChild("TraderWagon")
	if existing then
		local found = existing:FindFirstChild("Counter", true)
		if found and found:IsA("BasePart") then
			return found
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "TraderWagon"
	folder.Parent = root
	local base = CFrame.new(60, 0.05, -6)
	local canvas = Color3.fromRGB(222, 196, 150)
	local wagonWood = Color3.fromRGB(104, 74, 44)
	block(
		folder,
		"WagonBed",
		Vector3.new(5, 0.6, 13),
		base * CFrame.new(0, 1.9, 0),
		wagonWood,
		Enum.Material.WoodPlanks
	)
	for _, side in { -1, 1 } do
		block(
			folder,
			"SidePanel",
			Vector3.new(0.25, 1.6, 13),
			base * CFrame.new(side * 2.4, 2.9, 0),
			wagonWood,
			Enum.Material.WoodPlanks
		)
		block(
			folder,
			"CanvasSide",
			Vector3.new(0.16, 1, 10.5),
			base * CFrame.new(side * 2.55, 5.35, 0),
			canvas,
			Enum.Material.Fabric
		)
	end
	for _, endSide in { -1, 1 } do
		block(
			folder,
			"EndPanel",
			Vector3.new(5, 1.6, 0.25),
			base * CFrame.new(0, 2.9, endSide * 6.4),
			wagonWood,
			Enum.Material.WoodPlanks
		)
	end
	for _, z in { -5.5, -1.8, 1.8, 5.5 } do
		for _, side in { -1, 1 } do
			block(
				folder,
				"CanvasHoopPost",
				Vector3.new(0.18, 2.4, 0.18),
				base * CFrame.new(side * 2.45, 4.6, z),
				WOOD,
				Enum.Material.Wood
			)
		end
		block(
			folder,
			"CanvasHoop",
			Vector3.new(5.1, 0.18, 0.18),
			base * CFrame.new(0, 5.85, z),
			WOOD,
			Enum.Material.Wood
		)
	end
	for _, z in { -3.65, 0, 3.65 } do
		block(
			folder,
			"CanvasHood",
			Vector3.new(5.3, 0.16, 3.4),
			base * CFrame.new(0, 5.95, z),
			canvas,
			Enum.Material.Fabric
		)
	end
	for _, z in { -4.8, 4.8 } do
		for _, side in { -1, 1 } do
			local wheel = block(
				folder,
				"WagonWheel",
				Vector3.new(0.55, 2.7, 2.7),
				base * CFrame.new(side * 2.7, 1.35, z),
				POLE,
				Enum.Material.Metal
			);
			(wheel :: Part).Shape = Enum.PartType.Cylinder
			local hub = block(
				folder,
				"WheelHub",
				Vector3.new(0.7, 0.8, 0.8),
				base * CFrame.new(side * 2.7, 1.35, z),
				WOOD,
				Enum.Material.Wood
			);
			(hub :: Part).Shape = Enum.PartType.Cylinder
			block(
				folder,
				"WheelSpoke",
				Vector3.new(0.62, 2.4, 0.3),
				base * CFrame.new(side * 2.7, 1.35, z),
				WOOD,
				Enum.Material.Wood
			)
			block(
				folder,
				"WheelSpoke",
				Vector3.new(0.62, 0.3, 2.4),
				base * CFrame.new(side * 2.7, 1.35, z),
				WOOD,
				Enum.Material.Wood
			)
		end
	end
	local counter =
		block(folder, "Counter", Vector3.new(1.1, 2, 6.5), base * CFrame.new(-3.6, 1.45, 0), WOOD, Enum.Material.Wood)
	counter:SetAttribute("PromptId", "world.trader")
	block(
		folder,
		"FoldDownCounterTop",
		Vector3.new(2, 0.22, 6.9),
		base * CFrame.new(-3.9, 2.55, 0),
		WOOD,
		Enum.Material.WoodPlanks
	)
	for _, z in { -2.5, 2.5 } do
		block(
			folder,
			"CounterSupport",
			Vector3.new(0.18, 2.4, 0.18),
			base * CFrame.new(-4.6, 1.2, z),
			POLE,
			Enum.Material.Metal
		)
	end
	block(
		folder,
		"GoodsCrate",
		Vector3.new(1.2, 1.1, 1.2),
		base * CFrame.new(1, 2.8, -3),
		WOOD,
		Enum.Material.WoodPlanks
	)
	block(
		folder,
		"GoodsCrate",
		Vector3.new(1, 0.9, 1),
		base * CFrame.new(1.2, 2.7, -0.8),
		WOOD,
		Enum.Material.WoodPlanks
	)
	block(
		folder,
		"GoodsCrate",
		Vector3.new(1.1, 1, 1.1),
		base * CFrame.new(0.8, 2.75, 1.6),
		WOOD,
		Enum.Material.WoodPlanks
	)
	block(folder, "GoodsBox", Vector3.new(0.9, 0.7, 0.9), base * CFrame.new(-1, 2.6, 3.4), canvas, Enum.Material.Fabric)
	local sack = block(
		folder,
		"GoodsSack",
		Vector3.new(0.9, 0.9, 0.9),
		base * CFrame.new(-1.2, 2.65, -2.4),
		canvas,
		Enum.Material.Fabric
	);
	(sack :: Part).Shape = Enum.PartType.Ball
	block(
		folder,
		"LanternHook",
		Vector3.new(0.16, 1, 0.16),
		base * CFrame.new(-3.2, 4.3, -4.5),
		POLE,
		Enum.Material.Metal
	)
	block(
		folder,
		"LanternBulb",
		Vector3.new(0.65, 0.8, 0.65),
		base * CFrame.new(-3.2, 3.6, -4.5),
		WARM,
		Enum.Material.Neon
	)
	block(
		folder,
		"LanternCap",
		Vector3.new(0.9, 0.2, 0.9),
		base * CFrame.new(-3.2, 4.1, -4.5),
		POLE,
		Enum.Material.Metal
	)
	for _, side in { -1, 1 } do
		block(
			folder,
			"HitchPole",
			Vector3.new(0.22, 0.22, 3.4),
			base * CFrame.new(side * 1.2, 1.1, 8),
			WOOD,
			Enum.Material.Wood
		)
	end
	local traderSign = block(
		folder,
		"TraderSign",
		Vector3.new(0.2, 1, 4.5),
		base * CFrame.new(-2.65, 4.4, 0) * CFrame.Angles(0, -math.pi / 2, 0),
		WOOD,
		Enum.Material.WoodPlanks
	)
	sign(traderSign, "TRADER")
	return counter
end

-- OT-235 (H5): corrugated shipping container at (0, 44.5), long axis along x, with a
-- heavy round vault door on the -z face toward the spawn. The door is world.stash.
function HubDressing.buildVault(root: Instance): BasePart
	local existing = root:FindFirstChild("StashVault")
	if existing then
		local found = existing:FindFirstChild("VaultDoor", true)
		if found and found:IsA("BasePart") then
			return found
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "StashVault"
	folder.Parent = root
	local base = CFrame.new(0, 0.05, 44.5)
	local container = Color3.fromRGB(96, 118, 122)
	local containerDark = Color3.fromRGB(62, 76, 82)
	block(
		folder,
		"ContainerFloor",
		Vector3.new(20, 0.35, 8),
		base * CFrame.new(0, 0.18, 0),
		containerDark,
		Enum.Material.Metal
	)
	block(
		folder,
		"ContainerBody",
		Vector3.new(19, 4.8, 7),
		base * CFrame.new(0, 2.6, 0),
		container,
		Enum.Material.Metal
	)
	block(
		folder,
		"ContainerRoof",
		Vector3.new(20, 0.3, 8),
		base * CFrame.new(0, 5.15, 0),
		containerDark,
		Enum.Material.Metal
	)
	for _, x in { -8, -6, -4, 4, 6, 8 } do
		block(
			folder,
			"CorrugationRib",
			Vector3.new(0.35, 4.6, 0.18),
			base * CFrame.new(x, 2.6, -3.6),
			containerDark,
			Enum.Material.Metal
		)
	end
	for _, x in { -8, -5, -2, 1, 4, 7 } do
		block(
			folder,
			"CorrugationRib",
			Vector3.new(0.35, 4.6, 0.18),
			base * CFrame.new(x, 2.6, 3.6),
			containerDark,
			Enum.Material.Metal
		)
	end
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			block(
				folder,
				"CornerPost",
				Vector3.new(0.5, 5, 0.5),
				base * CFrame.new(sx * 9.6, 2.6, sz * 3.6),
				containerDark,
				Enum.Material.Metal
			)
		end
	end
	local rim = block(
		folder,
		"VaultDoorRim",
		Vector3.new(0.3, 4.9, 4.9),
		base * CFrame.new(0, 2.6, -3.65) * CFrame.Angles(0, math.pi / 2, 0),
		containerDark,
		Enum.Material.Metal
	);
	(rim :: Part).Shape = Enum.PartType.Cylinder
	local door = block(
		folder,
		"VaultDoor",
		Vector3.new(0.55, 4.4, 4.4),
		base * CFrame.new(0, 2.6, -3.9) * CFrame.Angles(0, math.pi / 2, 0),
		STONE,
		Enum.Material.Metal
	);
	(door :: Part).Shape = Enum.PartType.Cylinder
	door:SetAttribute("PromptId", "world.stash")
	local wheelRim = block(
		folder,
		"HandWheel",
		Vector3.new(0.25, 1.6, 1.6),
		base * CFrame.new(0, 2.6, -4.4) * CFrame.Angles(0, math.pi / 2, 0),
		POLE,
		Enum.Material.Metal
	);
	(wheelRim :: Part).Shape = Enum.PartType.Cylinder
	local wheelHub = block(
		folder,
		"HandWheelHub",
		Vector3.new(0.45, 0.55, 0.55),
		base * CFrame.new(0, 2.6, -4.45) * CFrame.Angles(0, math.pi / 2, 0),
		POLE,
		Enum.Material.Metal
	);
	(wheelHub :: Part).Shape = Enum.PartType.Cylinder
	for _, angle in { 0, 60, 120 } do
		block(
			folder,
			"HandWheelSpoke",
			Vector3.new(1.45, 0.22, 0.14),
			base * CFrame.new(0, 2.6, -4.5) * CFrame.Angles(0, 0, math.rad(angle)),
			POLE,
			Enum.Material.Metal
		)
	end
	for _, y in { 1.5, 3.7 } do
		block(
			folder,
			"VaultHinge",
			Vector3.new(0.65, 0.85, 0.28),
			base * CFrame.new(2.45, y, -3.95),
			containerDark,
			Enum.Material.Metal
		)
	end
	block(folder, "VaultStep", Vector3.new(3.4, 0.3, 1.4), base * CFrame.new(0, 0.15, -4.6), STONE, Enum.Material.Slate)
	block(folder, "LockBox", Vector3.new(0.8, 1, 0.4), base * CFrame.new(-3.1, 2.2, -3.8), POLE, Enum.Material.Metal)
	local stashSign = block(
		folder,
		"StashSign",
		Vector3.new(6, 1.25, 0.22),
		base * CFrame.new(0, 5.95, -3.7),
		containerDark,
		Enum.Material.Metal
	)
	sign(stashSign, "STASH")
	return door
end

-- Builds the wagon and the vault under `root`; returns (trader counter, vault door).
function HubDressing.buildCampStructures(root: Instance): (BasePart, BasePart)
	local trader = HubDressing.buildWagon(root)
	local stash = HubDressing.buildVault(root)
	return trader, stash
end

local function courtyard(folder: Folder)
	local rift = HubLayout.Rift
	local dais = model(folder, "ClassDais")
	-- The south stone is the single BasePart for HubClassDais.bind.
	for i = -1, 1 do
		local at = CFrame.new(rift.x, rift.y + 0.1, rift.z)
			* CFrame.Angles(0, i * math.pi / 5, 0)
			* CFrame.new(0, 0, rift.daisRadius)
		local stone = block(
			dais,
			"DaisStone" .. (i + 2),
			Vector3.new(4, 0.35, 4),
			at * CFrame.new(0, 0.175, 0),
			PATH,
			Enum.Material.Slate,
			true
		)
		if i == 0 then
			dais.PrimaryPart = stone
		end
		block(
			dais,
			"Inlay",
			Vector3.new(2, 0.05, 2),
			at * CFrame.new(0, 0.375, 0) * CFrame.Angles(0, math.pi / 4, 0),
			CRYSTALS[i + 2],
			Enum.Material.SmoothPlastic
		)
	end
	local hearth = model(folder, "Hearth")
	local site = HubLayout.Hearth
	local origin = CFrame.new(site.x, HubLayout.Plaza.top, site.z)
	for i = 1, 10 do
		local cf = origin * CFrame.Angles(0, i * math.pi / 5, 0)
		block(
			hearth,
			"Stone" .. i,
			Vector3.new(1.1, 0.65, 0.75),
			cf * CFrame.new(0, 0.325, 2.1),
			STONE,
			Enum.Material.Slate
		)
	end
	for _, side in { -1, 1 } do
		block(
			hearth,
			"Log",
			Vector3.new(2.6, 0.5, 0.5),
			origin * CFrame.new(0, 0.25, side * 0.5),
			WOOD,
			Enum.Material.Wood
		)
		local cf = origin * CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.new(0, 0, 5)
		block(
			hearth,
			"Seat",
			Vector3.new(5, 0.4, 1.5),
			cf * CFrame.new(0, 1.3, 0),
			WOOD,
			Enum.Material.WoodPlanks,
			true
		)
		for _, x in { -1.8, 1.8 } do
			block(hearth, "Leg", Vector3.new(0.5, 1.1, 1.3), cf * CFrame.new(x, 0.55, 0), STONE, Enum.Material.Slate)
		end
	end
	local coals =
		block(hearth, "Coals", Vector3.new(1.7, 0.2, 1.5), origin * CFrame.new(0, 0.6, 0), WARM, Enum.Material.Neon)
	local flame = Instance.new("Fire")
	flame.Size = 3
	flame.Heat = 2
	flame.Parent = coals
end

function HubDressing.build(root: Instance?): Folder
	local worldRoot: Instance = root or workspace:FindFirstChild("HubWorld")
	assert(worldRoot, "Build HubWorld before its dressing")
	local existing = worldRoot:FindFirstChild("Dressing")
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "Dressing"
	banners(folder)
	paths(folder)
	lanterns(folder)
	beds(folder)
	benches(folder)
	noticeBoard(folder)
	crystals(folder)
	if isLayoutV2() then
		HubDressing.buildCampStructures(folder)
		local old = worldRoot:FindFirstChild("SocialArea")
		if old then
			old:Destroy()
		end
		courtyard(folder)
	end
	folder.Parent = worldRoot
	return folder
end

return HubDressing
