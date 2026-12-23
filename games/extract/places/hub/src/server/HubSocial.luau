--!strict
-- A quiet courtyard south of the spawn. Leave the plaza routes north and to the sides open.
local HubSocial = {}

local STONE = Color3.fromRGB(163, 167, 150)
local PAVER = Color3.fromRGB(143, 149, 137)
local TRIM = Color3.fromRGB(99, 113, 111)
local WOOD = Color3.fromRGB(123, 90, 62)
local METAL = Color3.fromRGB(57, 66, 62)
local WATER = Color3.fromRGB(70, 151, 164)
local LEAVES = Color3.fromRGB(65, 112, 80)
local LAMP = Color3.fromRGB(255, 214, 151)
local CENTER_Z = 78

local function block(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	solid: boolean
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = solid
	p.CanTouch = false
	p.CanQuery = solid
	p.Parent = parent
	return p
end

local function bench(parent: Instance, cf: CFrame)
	for _, x in { -3.3, 3.3 } do
		block(
			parent,
			"BenchLeg",
			Vector3.new(0.55, 1.55, 2.25),
			cf * CFrame.new(x, 0.775, 0),
			METAL,
			Enum.Material.Metal,
			true
		)
	end
	block(
		parent,
		"BenchSeat",
		Vector3.new(8.2, 0.35, 2.6),
		cf * CFrame.new(0, 1.55, 0),
		WOOD,
		Enum.Material.WoodPlanks,
		true
	)
	block(
		parent,
		"BenchBack",
		Vector3.new(8.2, 1.35, 0.35),
		cf * CFrame.new(0, 2.45, 1.1),
		WOOD,
		Enum.Material.WoodPlanks,
		true
	)
	for _, x in { -2, 2 } do
		local seat = Instance.new("Seat")
		seat.Name = "CourtyardSeat"
		seat.Size = Vector3.new(2.6, 0.2, 1.6)
		seat.CFrame = cf * CFrame.new(x, 1.8, -0.3)
		seat.Anchored = true
		seat.Transparency = 1
		seat.Parent = parent
	end
end

local function disk(
	parent: Instance,
	name: string,
	diameter: number,
	height: number,
	y: number,
	color: Color3,
	solid: boolean
): Part
	local part = block(
		parent,
		name,
		Vector3.new(height, diameter, diameter),
		CFrame.new(0, y, CENTER_Z) * CFrame.Angles(0, 0, math.pi / 2),
		color,
		Enum.Material.SmoothPlastic,
		solid
	)
	part.Shape = Enum.PartType.Cylinder
	return part
end

local function fountain(parent: Instance)
	disk(parent, "FountainPlinth", 15, 0.35, 0.175, TRIM, true)
	disk(parent, "FountainBasin", 13.8, 0.8, 0.73, STONE, true)
	disk(parent, "BasinWater", 12.5, 0.09, 1.17, WATER, false)
	disk(parent, "FountainStem", 1.9, 2.1, 2.1, TRIM, true)
	disk(parent, "FountainBowl", 4.5, 0.38, 3.15, STONE, true)
	disk(parent, "BowlWater", 3.8, 0.09, 3.39, WATER, false)
	for i = 0, 7 do
		local angle = i * math.pi / 4
		local cf = CFrame.new(0, 1.23, CENTER_Z) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, 6.15)
		block(parent, "BasinLip", Vector3.new(4.75, 0.5, 0.48), cf, STONE, Enum.Material.Slate, true)
	end
end

local function planter(parent: Instance, x: number, z: number)
	block(parent, "Planter", Vector3.new(7, 1.4, 3.4), CFrame.new(x, 0.7, z), TRIM, Enum.Material.Slate, true)
	block(parent, "PlanterSoil", Vector3.new(6.4, 0.12, 2.8), CFrame.new(x, 1.43, z), WOOD, Enum.Material.Ground, false)
	for i = -1, 1 do
		local leaf = block(
			parent,
			"PlanterLeaves",
			Vector3.new(2.7, if i == 0 then 2.5 else 1.8, 2.5),
			CFrame.new(x + i * 2, 1.96, z),
			LEAVES,
			Enum.Material.SmoothPlastic,
			false
		)
		leaf.Shape = Enum.PartType.Ball
	end
end

local function stringLights(parent: Instance, z: number)
	-- Straight overhead cable; the nine-stud clearance leaves the walk lanes free.
	for _, x in { -31, 31 } do
		block(
			parent,
			"LightPost",
			Vector3.new(0.48, 9.8, 0.48),
			CFrame.new(x, 4.9, z),
			METAL,
			Enum.Material.Metal,
			true
		)
	end
	block(parent, "LightCable", Vector3.new(62, 0.12, 0.12), CFrame.new(0, 9.55, z), METAL, Enum.Material.Metal, false)
	for i = -5, 5 do
		local bulb = block(
			parent,
			"StringBulb",
			Vector3.new(0.62, 0.62, 0.62),
			CFrame.new(i * 5.3, 9.2, z),
			LAMP,
			Enum.Material.Neon,
			false
		)
		bulb.Shape = Enum.PartType.Ball
		if i % 2 == 0 then
			local light = Instance.new("PointLight")
			light.Color = LAMP
			light.Brightness = 0.45
			light.Range = 12
			light.Parent = bulb
		end
	end
end

local function noticeBoard(parent: Instance)
	local x, z = -24, 49
	for _, dx in { -4.5, 4.5 } do
		block(
			parent,
			"NoticePost",
			Vector3.new(0.5, 5.7, 0.5),
			CFrame.new(x + dx, 2.85, z),
			WOOD,
			Enum.Material.Wood,
			true
		)
	end
	local panel = block(
		parent,
		"NoticeBoard",
		Vector3.new(10, 3.5, 0.45),
		CFrame.new(x, 4.1, z - 0.2),
		METAL,
		Enum.Material.Wood,
		true
	)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 35
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.9, 0.84)
	label.Position = UDim2.fromScale(0.05, 0.08)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Color3.fromRGB(243, 237, 210)
	label.TextScaled = true
	label.Text = "COURTYARD\nRest between raids"
	label.Parent = gui
	gui.Parent = panel
end

function HubSocial.build(root: Instance)
	local area = Instance.new("Folder")
	area.Name = "SocialArea"
	area.Parent = root

	-- Flush, non-colliding paving marks a loop around the fountain.
	local function path(name: string, x: number, z: number, width: number, length: number)
		block(area, name, Vector3.new(width, 0.08, length), CFrame.new(x, 0.045, z), PAVER, Enum.Material.Slate, false)
	end
	path("ArrivalPath", 0, 52, 8, 22)
	path("NorthWalk", 0, 66, 32, 6)
	path("SouthWalk", 0, 90, 32, 6)
	path("WestWalk", -13, 78, 6, 18)
	path("EastWalk", 13, 78, 6, 18)
	path("GardenPath", 0, 100, 8, 14)

	fountain(area)
	for _, side in { -1, 1 } do
		for _, z in { 69, 88 } do
			bench(area, CFrame.new(side * 24, 0, z) * CFrame.Angles(0, side * math.pi / 2, 0))
		end
		for _, z in { 55, 104 } do
			planter(area, side * 24, z)
		end
	end
	stringLights(area, 60)
	stringLights(area, 98)
	noticeBoard(area)
end

return HubSocial
