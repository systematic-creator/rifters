--!strict
-- Slasher Town, built entirely from code and primitives (no Studio needed).
-- Contract: create everything under `root` and tag markers (see places/maps/README.md).
-- Only uses Instance, Vector3, CFrame, Color3, Enum and math so tests can run it in Lune.
--
-- Layout (500 x 500 since OT-269/OT-270's expansion, north = +Z; the town core is the original 400 x 400):
--   Main Street runs west-east (z = 0); Elm Street runs south-north (x = 0).
--   North side of Main: houses, the Starlite Diner. South side: Toy shop, houses, hardware.
--   Elm Street: houses to the north, the sheriff's office to the south.
--   North-east corner: the closed carnival with tents, a Ferris wheel and the Funhouse.
--   West edge: the cornfield (rows block sight, perfect for hiding and for being hunted).
--   Extracts: Town Limits (east end of Main), Cornfield Truck (south-west), Carnival Back Gate.
--   Outer ring (OT-270): the county road east to Last Stop Gas, a lane north to the old
--   drive-in, and a lane south to the water tower, in a band of dead trees, hedges and fences.

local function block(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function marker(parent: Instance, tag: string, cf: CFrame, size: Vector3, attrs: { [string]: any }?): Part
	local p = Instance.new("Part")
	p.Name = tag
	p.Size = size
	p.CFrame = cf
	p.Anchored = true
	p.CanCollide = false
	-- OT-334: the hidden point markers are built opaque. MapLoader hides them at load,
	-- so players see no change, and the transparent budget stays free for zones and glass.
	local hiddenPoint = tag == "EX_RaidSpawn"
		or tag == "EX_LootSpawn"
		or tag == "EX_KillerSpawn"
		or tag == "EX_MobSpawn"
		or tag == "EX_PatrolPoint"
	p.Transparency = if hiddenPoint then 0 else 1
	p:AddTag(tag)
	if attrs then
		for k, v in attrs do
			p:SetAttribute(k, v)
		end
	end
	p.Parent = parent
	return p
end

-- Deterministic pseudo-random numbers so the layout is the same every build.
local seed = 4242
local function rand(): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end

local ASPHALT = Color3.fromRGB(38, 38, 42)
local SIDEWALK = Color3.fromRGB(110, 108, 104)
local LINE = Color3.fromRGB(200, 180, 90)
local GRASS = Color3.fromRGB(44, 56, 36)
local TRIM = Color3.fromRGB(70, 62, 56)
local GLASS = Color3.fromRGB(120, 140, 150)
local LIT = Color3.fromRGB(255, 196, 110)
local CORN = Color3.fromRGB(150, 140, 70)
local FENCE = Color3.fromRGB(80, 70, 60)

local HOUSE_COLORS = {
	Color3.fromRGB(120, 104, 92),
	Color3.fromRGB(92, 104, 112),
	Color3.fromRGB(128, 120, 96),
	Color3.fromRGB(104, 88, 96),
	Color3.fromRGB(96, 110, 92),
}

local D = math.rad(1)

-- A building: box room on `base` (floor center; local -Z is the front, where the door is).
-- Returns its folder. `opts.gable` adds a pitched roof; `opts.lit` lights some windows.
-- `opts.door` = false leaves an open doorway (shops); otherwise a hinged EX_Door is made.
local function building(
	parent: Instance,
	name: string,
	base: CFrame,
	w: number,
	d: number,
	h: number,
	color: Color3,
	opts: {
		gable: boolean?,
		lit: boolean?,
		door: boolean?,
		floor: Color3?,
		floorMaterial: Enum.Material?,
		divider: boolean?,
	}
): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	local t = 1
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	block(
		f,
		"Floor",
		Vector3.new(w, 0.6, d),
		at(0, 0.3, 0),
		opts.floor or Color3.fromRGB(70, 56, 44),
		opts.floorMaterial or Enum.Material.WoodPlanks
	)
	block(f, "Ceiling", Vector3.new(w + 2, 0.8, d + 2), at(0, h + 0.4, 0), TRIM, Enum.Material.Wood)
	block(f, "WallBack", Vector3.new(w, h, t), at(0, h / 2, d / 2), color, Enum.Material.Wood)
	block(f, "WallE", Vector3.new(t, h, d), at(w / 2, h / 2, 0), color, Enum.Material.Wood)
	block(f, "WallW", Vector3.new(t, h, d), at(-w / 2, h / 2, 0), color, Enum.Material.Wood)
	local gap = 6
	local side = (w - gap) / 2
	block(f, "WallFront1", Vector3.new(side, h, t), at(-gap / 2 - side / 2, h / 2, -d / 2), color, Enum.Material.Wood)
	block(f, "WallFront2", Vector3.new(side, h, t), at(gap / 2 + side / 2, h / 2, -d / 2), color, Enum.Material.Wood)
	block(f, "Lintel", Vector3.new(gap, h - 8, t), at(0, 8 + (h - 8) / 2, -d / 2), color, Enum.Material.Wood)
	if opts.door ~= false then
		local door = block(
			f,
			"Door",
			Vector3.new(gap - 0.2, 7.8, 0.4),
			at(0, 4.5, -d / 2),
			Color3.fromRGB(64, 44, 34),
			Enum.Material.Wood
		)
		door:AddTag("EX_Door")
	end
	-- windows (glass panes on the outside; some glow from inside)
	for _, x in { -w / 4 - 1, w / 4 + 1 } do
		local lit = opts.lit and rand() < 0.6
		local pane = block(
			f,
			"Window",
			Vector3.new(4, 3.5, 0.2),
			at(x, h * 0.55, -d / 2 - 0.6),
			if lit then LIT else GLASS,
			if lit then Enum.Material.Neon else Enum.Material.Glass
		)
		pane.CanCollide = false
		if not lit then
			pane.Transparency = 0.3
		end
	end
	if opts.gable then
		local a = math.rad(30)
		local len = (d / 2 + 1) / math.cos(a)
		local rise = (d / 4 + 0.5) * math.tan(a)
		for _, s in { 1, -1 } do
			block(
				f,
				"Roof",
				Vector3.new(w + 3, 0.6, len),
				at(0, h + 0.8 + rise, s * (d / 4 + 0.5)) * CFrame.Angles(s * a, 0, 0),
				Color3.fromRGB(56, 40, 36),
				Enum.Material.Slate
			)
		end
		-- chimney
		block(
			f,
			"Chimney",
			Vector3.new(2, 6, 2),
			at(w / 3, h + 3, d / 4),
			Color3.fromRGB(96, 60, 50),
			Enum.Material.Brick
		)
	end
	-- porch light by the door
	local lamp =
		block(f, "PorchLamp", Vector3.new(0.8, 0.8, 0.8), at(gap / 2 + 1, 8.5, -d / 2 - 0.8), LIT, Enum.Material.Neon)
	lamp.CanCollide = false
	if opts.lit then
		local light = Instance.new("PointLight")
		light.Color = LIT
		light.Range = 14
		light.Brightness = 0.8
		light.Parent = lamp
	else
		lamp.Material = Enum.Material.Glass
		lamp.Color = Color3.fromRGB(60, 56, 50)
	end
	-- interior divider wall (half), so houses have two rooms
	if w >= 22 and opts.divider ~= false then
		block(f, "Divider", Vector3.new(t, h, d * 0.55), at(w / 8, h / 2, d / 2 - d * 0.275), color, Enum.Material.Wood)
	end
	return f
end

local function loot(markers: Instance, cf: CFrame, tableName: string)
	marker(markers, "EX_LootSpawn", cf * CFrame.new(0, 1.5, 0), Vector3.new(2, 1, 2), { LootTable = tableName })
end

-- Furnishings use local building coordinates. The floor surface is at y = 0.6.
local CABINET = Color3.fromRGB(99, 110, 104)
local WOOD_PROP = Color3.fromRGB(86, 64, 49)
local CREAM = Color3.fromRGB(160, 151, 128)
local STEEL = Color3.fromRGB(78, 87, 91)

local function piece(
	room: Instance,
	base: CFrame,
	name: string,
	size: Vector3,
	x: number,
	y: number,
	z: number,
	color: Color3,
	material: Enum.Material
): Part
	return block(room, name, size, base * CFrame.new(x, y, z), color, material)
end

-- Small trim reads at phone scale but never becomes an obstacle or casts speckled shadows.
local function accent(
	room: Instance,
	cf: CFrame,
	name: string,
	size: Vector3,
	x: number,
	y: number,
	z: number,
	color: Color3,
	material: Enum.Material
): Part
	local p = piece(room, cf, name, size, x, y, z, color, material)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	return p
end

local function tableAt(
	room: Instance,
	cf: CFrame,
	name: string,
	x: number,
	z: number,
	w: number,
	d: number,
	top: Color3
)
	piece(room, cf, name .. "Top", Vector3.new(w, 0.28, d), x, 3.06, z, top, Enum.Material.Wood)
	-- A pair of trestle ends holds the top without filling the legroom or using four posts.
	for _, dx in { -1, 1 } do
		piece(
			room,
			cf,
			name .. "Trestle",
			Vector3.new(0.38, 2.32, d * 0.66),
			x + dx * (w / 2 - 0.43),
			1.76,
			z,
			WOOD_PROP,
			Enum.Material.Wood
		)
	end
end

local HOME_CLOTH = {
	Color3.fromRGB(129, 104, 82),
	Color3.fromRGB(112, 111, 124),
	Color3.fromRGB(101, 123, 113),
	Color3.fromRGB(140, 112, 107),
}

local function livedIn(room: Instance, cf: CFrame, layout: number)
	local f = Instance.new("Folder")
	f.Name = "Interior Details"
	f.Parent = room
	local cloth = HOME_CLOTH[layout]
	-- The divider's existing rear half separates the rooms; a shallow front return
	-- leaves a 4.9-stud bedroom door, without narrowing the main entry.
	piece(f, cf, "BedroomReturn", Vector3.new(0.65, 8, 3.6), 3, 4.6, -7.7, WOOD_PROP, Enum.Material.WoodPlanks)
	piece(f, cf, "BedroomHeader", Vector3.new(0.65, 1.1, 4.9), 3, 7.75, -3.45, TRIM, Enum.Material.Wood)
	piece(f, cf, "EntryBench", Vector3.new(1.65, 1.35, 3.4), -10.65, 1.275, -6.7, WOOD_PROP, Enum.Material.Wood)
	accent(f, cf, "CoatRail", Vector3.new(0.22, 0.34, 2.8), -11.36, 4.6, -6.7, TRIM, Enum.Material.Wood)
	accent(f, cf, "EntryRunner", Vector3.new(3.6, 0.06, 4.0), 0, 0.635, -6.3, cloth, Enum.Material.Fabric)
	accent(f, cf, "RunnerStripe", Vector3.new(3.38, 0.025, 0.14), 0, 0.67, -7.78, CREAM, Enum.Material.Fabric)
	-- Solid frame/floor contact; the blanket and two pillows break up the silhouette.
	piece(f, cf, "BedFrame", Vector3.new(4.65, 1.05, 6.55), 7.8, 1.125, 5.9, WOOD_PROP, Enum.Material.Wood)
	piece(f, cf, "Headboard", Vector3.new(4.75, 2.5, 0.4), 7.8, 1.85, 9.12, TRIM, Enum.Material.Wood)
	accent(f, cf, "Mattress", Vector3.new(4.45, 0.55, 6.2), 7.8, 1.925, 5.78, CREAM, Enum.Material.Fabric)
	accent(f, cf, "Blanket", Vector3.new(4.48, 0.13, 4.15), 7.8, 2.265, 4.86, cloth, Enum.Material.Fabric)
	for _, x in { 6.72, 8.88 } do
		accent(
			f,
			cf,
			"Pillow",
			Vector3.new(1.75, 0.32, 0.86),
			x,
			2.36,
			8.08,
			Color3.fromRGB(199, 184, 159),
			Enum.Material.Fabric
		)
	end
	tableAt(f, cf, "KitchenTable", -6, -2, 4.2, 2.8, WOOD_PROP)
	for _, z in { -4.8, 0.85 } do
		if layout % 2 == 0 and z < 0 then
			continue
		end
		local facing = if z < -2 then -1 else 1
		piece(f, cf, "ChairSeat", Vector3.new(1.68, 0.35, 1.6), -6, 1.7, z, WOOD_PROP, Enum.Material.Wood)
		for _, dx in { -0.57, 0.57 } do
			piece(f, cf, "ChairSide", Vector3.new(0.22, 0.93, 1.3), -6 + dx, 1.065, z, TRIM, Enum.Material.Wood)
		end
		piece(f, cf, "ChairBack", Vector3.new(1.58, 1.55, 0.24), -6, 2.42, z + facing * 0.68, TRIM, Enum.Material.Wood)
	end
	accent(f, cf, "TableLinen", Vector3.new(0.66, 0.04, 1.28), -7.35, 3.22, -2, cloth, Enum.Material.Fabric)
	accent(f, cf, "Cup", Vector3.new(0.32, 0.36, 0.32), -7.35, 3.42, -2.25, CREAM, Enum.Material.SmoothPlastic)
	accent(f, cf, "PictureFrame", Vector3.new(0.16, 1.7, 2.04), -11.4, 5.8, -2.1, TRIM, Enum.Material.Wood)
	accent(f, cf, "PictureMat", Vector3.new(0.045, 1.3, 1.62), -11.295, 5.8, -2.1, cloth, Enum.Material.Fabric)
end

local function houseFurniture(room: Instance, cf: CFrame, layout: number)
	if layout == 1 then
		piece(room, cf, "KitchenCabinet", Vector3.new(2, 2.9, 4.4), -10.3, 2.05, 4.5, CREAM, Enum.Material.Wood)
		piece(room, cf, "KitchenWorktop", Vector3.new(2.15, 0.22, 4.5), -10.28, 3.61, 4.5, STEEL, Enum.Material.Metal)
		piece(room, cf, "Fridge", Vector3.new(2.4, 5.6, 2.6), -10.25, 3.4, 8.1, CABINET, Enum.Material.Metal)
		accent(room, cf, "FridgeHandle", Vector3.new(0.16, 1.06, 0.2), -8.97, 4.25, 7.36, STEEL, Enum.Material.Metal)
	elseif layout == 2 then
		piece(room, cf, "WardrobeBack", Vector3.new(5.8, 6.5, 0.5), -7.7, 3.85, 9.1, WOOD_PROP, Enum.Material.Wood)
		for _, x in { -10.45, -4.95 } do
			piece(room, cf, "WardrobeSide", Vector3.new(0.45, 6.5, 3.6), x, 3.85, 7.1, WOOD_PROP, Enum.Material.Wood)
		end
		piece(room, cf, "WardrobeTop", Vector3.new(5.8, 0.36, 3.8), -7.7, 7.1, 7.1, TRIM, Enum.Material.Wood)
	elseif layout == 3 then
		piece(
			room,
			cf,
			"ReadingSettee",
			Vector3.new(6.3, 1.7, 2.5),
			-7.6,
			1.45,
			7.65,
			Color3.fromRGB(111, 81, 89),
			Enum.Material.Fabric
		)
		piece(room, cf, "SetteeBack", Vector3.new(6.3, 2.3, 0.55), -7.6, 2.45, 8.9, TRIM, Enum.Material.Fabric)
		piece(room, cf, "LowBookcase", Vector3.new(1.9, 3.3, 3.2), -10.4, 2.25, 3.7, WOOD_PROP, Enum.Material.Wood)
	else
		piece(room, cf, "Pantry", Vector3.new(5.8, 4.5, 2), -7.6, 2.85, 8, CABINET, Enum.Material.Wood)
		for _, x in { -9.2, -7.6, -6 } do
			piece(room, cf, "PantryCrate", Vector3.new(1.25, 0.65, 1.25), x, 5.43, 8, WOOD_PROP, Enum.Material.Wood)
		end
		piece(room, cf, "UtilitySink", Vector3.new(2, 2.7, 2.7), -10.55, 1.95, 3.5, CREAM, Enum.Material.Metal)
	end
end

local function hardwareFurniture(room: Instance, cf: CFrame)
	for _, x in { -5.15, 4.85 } do
		piece(room, cf, "ShelfBack", Vector3.new(0.35, 6.1, 7.1), x, 3.65, 2.1, CABINET, Enum.Material.Metal)
		for _, y in { 0.78, 2.6, 4.35, 6.6 } do
			piece(room, cf, "ShelfTray", Vector3.new(2.3, 0.24, 7.1), x, y, 2.1, STEEL, Enum.Material.Metal)
		end
		for _, z in { -0.5, 1.65, 4.15 } do
			piece(room, cf, "PartsBox", Vector3.new(1.5, 1.05, 1.25), x, 3.25, z, WOOD_PROP, Enum.Material.Wood)
		end
	end
	piece(room, cf, "CheckoutCounter", Vector3.new(6.2, 2.95, 2.3), -8.7, 2.075, -6.7, WOOD_PROP, Enum.Material.Wood)
	piece(room, cf, "CheckoutTop", Vector3.new(6.35, 0.22, 2.48), -8.7, 3.65, -6.7, CREAM, Enum.Material.Wood)
	piece(room, cf, "Workbench", Vector3.new(6.5, 2.9, 2.5), 8.8, 2.05, -6.7, CABINET, Enum.Material.Wood)
	piece(room, cf, "WorkbenchTop", Vector3.new(6.7, 0.26, 2.65), 8.8, 3.63, -6.7, STEEL, Enum.Material.Metal)
	accent(room, cf, "ToolBoard", Vector3.new(6.2, 2.0, 0.18), 8.8, 5.25, -10.41, WOOD_PROP, Enum.Material.Wood)
end

local function sheriffFurniture(room: Instance, cf: CFrame)
	piece(room, cf, "LobbyDesk", Vector3.new(5.8, 3, 2.55), -8.1, 2.1, -5.8, WOOD_PROP, Enum.Material.Wood)
	piece(room, cf, "LobbyDeskTop", Vector3.new(6, 0.24, 2.75), -8.1, 3.72, -5.8, CREAM, Enum.Material.Wood)
	-- Cell fronts have intentionally open 4.4-stud entrances; no new lock mechanics.
	for _, center in { -9.2, -3.1 } do
		for _, dx in { -2.75, -2.4, 2.4, 2.75 } do
			piece(room, cf, "CellBar", Vector3.new(0.18, 6, 0.26), center + dx, 3.6, 3.1, STEEL, Enum.Material.Metal)
		end
		piece(room, cf, "CellHeader", Vector3.new(5.8, 0.32, 0.35), center, 6.77, 3.1, STEEL, Enum.Material.Metal)
		piece(room, cf, "CellBench", Vector3.new(1.6, 0.9, 1.6), center + 1.15, 1.05, 8.55, CREAM, Enum.Material.Wood)
	end
	for _, x in { -6.15, -0.08 } do
		for i = 0, 9 do
			piece(
				room,
				cf,
				"CellDividerBar",
				Vector3.new(0.2, 6, 0.22),
				x,
				3.6,
				3.3 + i * 0.64,
				STEEL,
				Enum.Material.Metal
			)
		end
		piece(room, cf, "CellDividerRail", Vector3.new(0.28, 0.28, 6.4), x, 6.6, 6.55, STEEL, Enum.Material.Metal)
	end
	-- The evidence room has a wide opening from the lobby; the office has an open side.
	piece(room, cf, "EvidenceSideWall", Vector3.new(0.5, 8, 6.6), 2, 4.6, 6.4, CREAM, Enum.Material.Wood)
	piece(room, cf, "EvidenceFrontL", Vector3.new(2.5, 8, 0.5), 3.2, 4.6, 3.2, CREAM, Enum.Material.Wood)
	piece(room, cf, "EvidenceFrontR", Vector3.new(2.55, 8, 0.5), 11.5, 4.6, 3.2, CREAM, Enum.Material.Wood)
	piece(room, cf, "EvidenceRack", Vector3.new(2.05, 5.6, 4.25), 10.8, 3.4, 7.2, CABINET, Enum.Material.Metal)
	piece(room, cf, "OfficeDesk", Vector3.new(4.3, 2.9, 2.3), 9.3, 2.05, -5.8, WOOD_PROP, Enum.Material.Wood)
	piece(room, cf, "OfficeScreen", Vector3.new(3.5, 5.1, 0.48), 10.75, 3.15, -2.55, CREAM, Enum.Material.Wood)
	accent(room, cf, "EvidenceMat", Vector3.new(3.2, 0.04, 2.15), 7.25, 0.625, 4.9, STEEL, Enum.Material.Fabric)
	piece(room, cf, "FilingCabinet", Vector3.new(1.55, 3.7, 2.2), 11.8, 2.45, -7.7, CABINET, Enum.Material.Metal)
end

local function church(world: Instance, markers: Instance)
	local cf = CFrame.new(-102, 0, 109)
	local chapel =
		building(world, "Church", cf, 32, 36, 16, CREAM, { gable = true, lit = false, door = false, divider = false })
	piece(chapel, cf, "BelfryBase", Vector3.new(6.5, 6, 5.5), 0, 22, -12.8, TRIM, Enum.Material.Wood)
	piece(chapel, cf, "BelfryCap", Vector3.new(7.3, 0.65, 6.1), 0, 25.25, -12.8, STEEL, Enum.Material.Slate)
	piece(chapel, cf, "BelfryFinial", Vector3.new(1.1, 2.4, 1.1), 0, 26.65, -12.8, CREAM, Enum.Material.Wood)
	for _, side in { -1, 1 } do
		for _, z in { -10, -5.5, -1, 3.5 } do
			piece(
				chapel,
				cf,
				"PewSeat",
				Vector3.new(6.2, 1.25, 1.65),
				side * 7.6,
				1.225,
				z,
				WOOD_PROP,
				Enum.Material.Wood
			)
			piece(chapel, cf, "PewBack", Vector3.new(6.2, 1.7, 0.36), side * 7.6, 2, z - 0.78, TRIM, Enum.Material.Wood)
		end
	end
	piece(chapel, cf, "Pulpit", Vector3.new(3.9, 3.65, 2.5), -4.6, 2.425, 13, WOOD_PROP, Enum.Material.Wood)
	piece(chapel, cf, "PulpitTop", Vector3.new(4.1, 0.3, 2.7), -4.6, 4.4, 13, CREAM, Enum.Material.Wood)
	piece(chapel, cf, "VestrySide", Vector3.new(0.55, 9, 9.7), 7, 5.1, 12.75, CREAM, Enum.Material.Wood)
	piece(chapel, cf, "VestryFront", Vector3.new(4.2, 9, 0.55), 13.6, 5.1, 8.1, CREAM, Enum.Material.Wood)
	accent(
		chapel,
		cf,
		"CenterAisleRunner",
		Vector3.new(3.2, 0.045, 20),
		0,
		0.626,
		-4.5,
		HOME_CLOTH[4],
		Enum.Material.Fabric
	)
	piece(chapel, cf, "VestryDesk", Vector3.new(4.8, 2.8, 1.9), 12, 2, 15.9, WOOD_PROP, Enum.Material.Wood)
	for i, tint in { Color3.fromRGB(102, 133, 151), Color3.fromRGB(150, 112, 146), LIT } do
		local glass = piece(
			chapel,
			cf,
			"ColoredGlass",
			Vector3.new(1.05, 4.4 - math.abs(i - 2), 0.22),
			-1.5 + (i - 1) * 1.5,
			9,
			17.31,
			tint,
			Enum.Material.Glass
		)
		glass.CanCollide = false
	end
	piece(chapel, cf, "ChurchWalk", Vector3.new(6, 0.26, 14), 0, 0.13, -25.4, SIDEWALK, Enum.Material.Slate)
	-- Keep the vestry opening between the side wall and the short return clear.
	accent(
		chapel,
		cf,
		"VestryMat",
		Vector3.new(2.45, 0.06, 2.75),
		9.05,
		0.635,
		10.4,
		Color3.fromRGB(103, 88, 108),
		Enum.Material.Fabric
	)
	accent(chapel, cf, "VestryLedger", Vector3.new(0.72, 0.14, 0.87), 13.53, 3.47, 15.76, TRIM, Enum.Material.Fabric)
	accent(chapel, cf, "NoticeBacking", Vector3.new(1.8, 1.35, 0.14), 12.8, 5.25, 17.38, WOOD_PROP, Enum.Material.Wood)
	accent(chapel, cf, "VestryNotice", Vector3.new(1.1, 0.92, 0.04), 12.85, 5.26, 17.29, CREAM, Enum.Material.Fabric)
	loot(markers, cf * CFrame.new(14.25, 0.65, 11.2), "horror_room")
	loot(markers, cf * CFrame.new(11.9, 2.5, 15.9), "valuables")
	marker(markers, "EX_PatrolPoint", cf * CFrame.new(0, 3, -24), Vector3.new(2, 1, 2))
end

local function streetLight(parent: Instance, x: number, z: number, working: boolean)
	block(parent, "LightPole", Vector3.new(0.6, 14, 0.6), CFrame.new(x, 7, z), TRIM, Enum.Material.Metal)
	local head = block(
		parent,
		"LightHead",
		Vector3.new(2, 0.6, 1.2),
		CFrame.new(x, 14, z),
		if working then LIT else Color3.fromRGB(50, 50, 50),
		if working then Enum.Material.Neon else Enum.Material.Metal
	)
	if working then
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Bottom
		light.Angle = 100
		light.Range = 26
		light.Brightness = 1.4
		light.Color = LIT
		light.Parent = head
	end
end

type HouseSpot = { name: string, cf: CFrame, lootA: string, lootB: string }

local function exteriorDressing(world: Folder, markers: Folder, houseSpots: { HouseSpot }, sx: number, sz: number)
	local function group(name: string, parent: Instance): Folder
		local folder = Instance.new("Folder")
		folder.Name, folder.Parent = name, parent
		return folder
	end
	local dressing = group("Town Dressing", world)
	local yards = group("Front Yards", dressing)
	local road = group("Streetside Details", dressing)
	local transport = group("Parked Cars", dressing)
	local bus = group("Elm Bus Stop", dressing)
	local utility = group("Utility Line", dressing)
	local chalk = Color3.fromRGB(162, 158, 140)
	local blueGrey = Color3.fromRGB(100, 122, 130)
	local sage = Color3.fromRGB(100, 122, 101)
	local grayWood = Color3.fromRGB(117, 109, 103)
	local asphaltTrim = Color3.fromRGB(88, 91, 96)
	local rusted = Color3.fromRGB(83, 77, 69)
	local shutter = Color3.fromRGB(58, 72, 75)
	local greens = {
		Color3.fromRGB(54, 67, 48),
		Color3.fromRGB(65, 73, 51),
		Color3.fromRGB(53, 69, 54),
		Color3.fromRGB(70, 79, 58),
	}
	local materialWood = Enum.Material.WoodPlanks
	local materialMetal = Enum.Material.CorrodedMetal

	local function extents(cf: CFrame, size: Vector3): (number, number, number)
		local half = size / 2
		local a, b, c = cf.RightVector, cf.UpVector, cf.LookVector
		return math.abs(a.X) * half.X + math.abs(b.X) * half.Y + math.abs(c.X) * half.Z,
			math.abs(a.Z) * half.X + math.abs(b.Z) * half.Y + math.abs(c.Z) * half.Z,
			math.abs(a.Y) * half.X + math.abs(b.Y) * half.Y + math.abs(c.Y) * half.Z
	end
	type Exclusion = { at: Vector3, x: number, z: number, clearance: number, always: boolean }
	local protected: { Exclusion } = {}
	for _, m in markers:GetChildren() do
		if m:IsA("BasePart") then
			local hx, hz = extents(m.CFrame, m.Size)
			local core = m:HasTag("EX_LootSpawn")
				or m:HasTag("EX_Extract")
				or m:HasTag("EX_Hazard")
				or m:HasTag("EX_RaidSpawn")
				or m:HasTag("EX_RiftPoint")
			table.insert(
				protected,
				{ at = m.CFrame.Position, x = hx, z = hz, clearance = if core then 4 else 3, always = core }
			)
		end
	end

	type Walk = { cf: CFrame, size: Vector3 }
	local doors: { Walk } = {}
	for _, item in world:GetDescendants() do
		if item:IsA("BasePart") and item:HasTag("EX_Door") then
			-- Across the threshold and out to the front walk. Flat steps and overhead
			-- roofs are allowed here; solid waist/head-height elements are not.
			table.insert(doors, { cf = item.CFrame, size = Vector3.new(item.Size.X + 0.5, 7, 17) })
		end
	end

	local function deco(
		parent: Instance,
		name: string,
		cf: CFrame,
		size: Vector3,
		color: Color3,
		material: Enum.Material,
		shape: Enum.PartType?,
		solid: boolean?
	): Part?
		local at = cf.Position
		local hx, hz, hy = extents(cf, size)
		local walkable = at.Y + hy <= 0.64
		local aboveHead = at.Y - hy >= 8.3
		if math.abs(at.X) + hx >= sx / 2 - 1 or math.abs(at.Z) + hz >= sz / 2 - 1 then
			return nil
		end
		for _, zone in protected do
			if zone.always or not (walkable or aboveHead) then
				local x = math.max(0, math.abs(at.X - zone.at.X) - hx - zone.x)
				local z = math.max(0, math.abs(at.Z - zone.at.Z) - hz - zone.z)
				if x * x + z * z < zone.clearance ^ 2 then
					return nil
				end
			end
		end
		if solid and not walkable and not aboveHead then
			-- The travel lanes stay clear even when both shoulders have parked cars.
			if math.abs(at.Z) - hz < 6 or (math.abs(at.X) - hx < 6 and at.Z > -194 and at.Z < 151) then
				return nil
			end
			for _, entry in doors do
				local p = entry.cf:PointToObjectSpace(at)
				local rx, rz = extents(entry.cf:ToObjectSpace(cf), size)
				if math.abs(p.X) < entry.size.X / 2 + rx and math.abs(p.Z) < entry.size.Z / 2 + rz then
					return nil
				end
			end
		end
		local result = block(parent, name, size, cf, color, material)
		result.Shape = shape or Enum.PartType.Block
		result.CanCollide = solid == true
		result.CanQuery = solid == true
		result.CanTouch = false
		result.CastShadow = false
		return result
	end

	local styles = {
		{ width = 12.8, trim = chalk, panels = blueGrey, cue = "swing" },
		{ width = 10.5, trim = sage, panels = grayWood, cue = "pots" },
		{ width = 13.5, trim = blueGrey, panels = chalk, cue = "bicycle" },
		{ width = 11.5, trim = grayWood, panels = chalk, cue = "bench" },
		{ width = 10.5, trim = chalk, panels = sage, cue = "pots" },
		{ width = 12, trim = sage, panels = chalk, cue = "bench" },
		{ width = 13.5, trim = blueGrey, panels = grayWood, cue = "bicycle" },
		{ width = 11.5, trim = chalk, panels = blueGrey, cue = "pots" },
	}

	for i, house in houseSpots do
		local lot = group(house.name .. " Front", yards)
		local base = house.cf
		local style = styles[i]
		local width, trim, panelColor, cue = style.width, style.trim, style.panels, style.cue
		for _, side in { -1, 1 } do
			deco(
				lot,
				"Lawn",
				base * CFrame.new(side * 11.8, 0.025, -17.1),
				Vector3.new(8.5, 0.055, 11.5),
				greens[(i - 1) % #greens + 1],
				Enum.Material.Grass
			)
			deco(
				lot,
				"Front Walk",
				base * CFrame.new(side * 2.25, 0.035, -20.1),
				Vector3.new(4.45, 0.075, 7.3),
				asphaltTrim,
				Enum.Material.Concrete
			)
		end
		deco(
			lot,
			"Porch Deck",
			base * CFrame.new(0, 0.303, -13.4),
			Vector3.new(width, 0.61, 7),
			panelColor,
			materialWood,
			nil,
			true
		)
		for j = 0, 1 do
			local h = 0.2 + j * 0.2
			deco(
				lot,
				"Porch Step",
				base * CFrame.new(0, h / 2, -18.65 + j * 0.93),
				Vector3.new(7.2 - j * 0.4, h, 0.98),
				panelColor,
				materialWood,
				nil,
				true
			)
		end
		local roofHeight = if i % 3 == 0 then 9.53 else 9.13
		if cue == "bench" then
			-- A lighter, open timber profile on the bench porches.
			for slat = 0, 5 do
				deco(
					lot,
					"Pergola Slat",
					base * CFrame.new(0, roofHeight, -10.45 - slat * 1.31),
					Vector3.new(width + 0.48, 0.29, 0.52),
					trim,
					materialWood
				)
			end
			for _, side in { -1, 1 } do
				deco(
					lot,
					"Pergola Bearer",
					base * CFrame.new(side * (width / 2 - 0.37), roofHeight - 0.24, -13.65),
					Vector3.new(0.38, 0.35, 7.2),
					panelColor,
					materialWood
				)
			end
		else
			deco(
				lot,
				"Porch Awning",
				base * CFrame.new(0, roofHeight, -13.7) * CFrame.Angles(-0.075, 0, 0),
				Vector3.new(width + 0.8, 0.32, 7.6),
				if i % 2 == 0 then trim else shutter,
				Enum.Material.Slate
			)
		end
		deco(
			lot,
			"Awning Fascia",
			base * CFrame.new(0, roofHeight + 0.22, -17.41),
			Vector3.new(width + 0.77, 0.42, 0.19),
			trim,
			materialWood
		)
		for _, side in { -1, 1 } do
			local px = side * (width / 2 - 0.37)
			deco(
				lot,
				"Porch Upright",
				base * CFrame.new(px, (roofHeight + 0.61) / 2, -16.62),
				Vector3.new(0.47, roofHeight - 0.47, 0.47),
				trim,
				materialWood,
				nil,
				true
			)
			deco(
				lot,
				"Porch Brace",
				base * CFrame.new(px - side * 0.44, roofHeight - 0.72, -16.62) * CFrame.Angles(0, 0, -side * 0.67),
				Vector3.new(0.22, 1.45, 0.23),
				trim,
				materialWood
			)
			deco(
				lot,
				"Porch Rail",
				base * CFrame.new(px, 2.96, -13.45),
				Vector3.new(0.24, 0.23, 6.05),
				trim,
				materialWood,
				nil,
				true
			)
			for k = 0, 5 do
				deco(
					lot,
					"Porch Baluster",
					base * CFrame.new(px, 1.84, -10.76 - k * 1.05),
					Vector3.new(0.21, 2.42, 0.21),
					panelColor,
					materialWood,
					nil,
					true
				)
			end
			local near, far = 4.6, if i == 3 then 13.4 else 15.0
			local fenceZ = if i % 2 == 0 then -22.4 else -23.2
			local run = far - near
			for _, y in { 0.8, 1.94 } do
				deco(
					lot,
					"Picket Cross Rail",
					base * CFrame.new(side * (near + run / 2), y, fenceZ + 0.07),
					Vector3.new(run + 0.29, 0.19, 0.2),
					trim,
					materialWood,
					nil,
					true
				)
			end
			-- OT-334: k = 0 sits exactly inside the Gate Post (hidden), so it is not built.
			-- Same on all 8 houses, so every front yard still matches its neighbours.
			for k = 1, math.floor(run / 0.76) do
				local x = side * (near + k * 0.76)
				deco(
					lot,
					"Picket",
					base * CFrame.new(x, 1.1, fenceZ),
					Vector3.new(0.27, 2.2, 0.17),
					panelColor,
					materialWood,
					nil,
					true
				)
				deco(
					lot,
					"Picket Cap",
					base * CFrame.new(x, 2.24, fenceZ) * CFrame.Angles(0, 0, math.pi / 4),
					Vector3.new(0.18, 0.18, 0.16),
					trim,
					materialWood
				)
			end
			deco(
				lot,
				"Gate Post",
				base * CFrame.new(side * near, 1.4, fenceZ),
				Vector3.new(0.38, 2.8, 0.39),
				trim,
				materialWood,
				nil,
				true
			)
			if side == 1 then
				-- Park the unlatched leaf next to the fence, never across the walk.
				local gate = base * CFrame.new(near + 0.25, 0, fenceZ + 0.42) * CFrame.Angles(0, -0.36, 0)
				for y = 0.73, 1.83, 1.10 do
					deco(
						lot,
						"Open Gate Rail",
						gate * CFrame.new(1.45, y, 0),
						Vector3.new(2.9, 0.22, 0.17),
						trim,
						materialWood,
						nil,
						true
					)
				end
				for k = 0, 3 do
					deco(
						lot,
						"Open Gate Picket",
						gate * CFrame.new(0.38 + k * 0.71, 1.15, 0),
						Vector3.new(0.27, 2, 0.18),
						panelColor,
						materialWood,
						nil,
						true
					)
				end
			end
		end
		-- Retain the old mailbox placement and add the readable letterbox silhouette.
		deco(
			lot,
			"Mailbox Shell",
			base * CFrame.new(-8, 3.91, -15),
			Vector3.new(1.32, 0.85, 1.91),
			rusted,
			materialMetal
		)
		deco(
			lot,
			"Mailbox Door",
			base * CFrame.new(-8, 3.86, -15.98),
			Vector3.new(1.25, 0.74, 0.08),
			blueGrey,
			materialMetal
		)
		deco(
			lot,
			"Mailbox Handle",
			base * CFrame.new(-8, 4.04, -16.05),
			Vector3.new(0.33, 0.13, 0.12),
			chalk,
			materialMetal
		)

		if cue == "swing" then
			local x, z = 4.7, -11.5
			deco(
				lot,
				"Swing Seat",
				base * CFrame.new(x, 2.05, z),
				Vector3.new(2.7, 0.29, 1.45),
				panelColor,
				materialWood
			)
			deco(
				lot,
				"Swing Back",
				base * CFrame.new(x, 2.64, z + 0.68),
				Vector3.new(2.7, 0.98, 0.165),
				trim,
				materialWood
			)
			for _, side in { -1, 1 } do
				deco(
					lot,
					"Swing Chain",
					base * CFrame.new(x + side * 1.23, (roofHeight + 2.18) / 2, z),
					Vector3.new(0.065, roofHeight - 2.18, 0.065),
					rusted,
					materialMetal
				)
			end
		elseif cue == "bench" then
			local x = if i == 4 then -4 else 4.1
			deco(
				lot,
				"Porch Bench",
				base * CFrame.new(x, 1.82, -12.5),
				Vector3.new(2.55, 0.22, 1.35),
				trim,
				materialWood
			)
			deco(
				lot,
				"Porch Bench Back",
				base * CFrame.new(x, 2.35, -11.9),
				Vector3.new(2.55, 0.85, 0.22),
				trim,
				materialWood
			)
			for _, side in { -1, 1 } do
				deco(
					lot,
					"Bench Leg",
					base * CFrame.new(x + 0.96 * side, 1.16, -12.5),
					Vector3.new(0.22, 1.3, 1.14),
					rusted,
					materialMetal
				)
			end
		elseif cue == "bicycle" then
			local x, z = if i == 3 then 8.7 else -8.7, -12.5
			for _, delta in { -0.96, 0.96 } do
				deco(
					lot,
					"Bicycle Tire",
					base * CFrame.new(x + delta, 0.61, z) * CFrame.Angles(0, math.pi / 2, 0),
					Vector3.new(0.13, 1.19, 1.19),
					shutter,
					materialMetal,
					Enum.PartType.Cylinder
				)
				deco(
					lot,
					"Bicycle Hub",
					base * CFrame.new(x + delta, 0.61, z - 0.07) * CFrame.Angles(0, math.pi / 2, 0),
					Vector3.new(0.05, 0.48, 0.48),
					chalk,
					materialMetal,
					Enum.PartType.Cylinder
				)
			end
			deco(
				lot,
				"Bicycle Frame",
				base * CFrame.new(x, 0.86, z) * CFrame.Angles(0, 0, 0.28),
				Vector3.new(1.65, 0.10, 0.13),
				sage,
				materialMetal
			)
			deco(
				lot,
				"Bicycle Handlebar",
				base * CFrame.new(x + 0.81, 1.31, z),
				Vector3.new(0.13, 0.13, 0.55),
				rusted,
				materialMetal
			)
		else
			for _, x in { -4.1, 4.3 } do
				deco(
					lot,
					"Dry Planter",
					base * CFrame.new(x, 0.95, -16.3) * CFrame.Angles(0, 0, math.pi / 2),
					Vector3.new(0.71, 0.91, 0.91),
					FENCE,
					Enum.Material.Brick,
					Enum.PartType.Cylinder
				)
				deco(
					lot,
					"Planter Soil",
					base * CFrame.new(x, 1.29, -16.3) * CFrame.Angles(0, 0, math.pi / 2),
					Vector3.new(0.12, 0.78, 0.78),
					shutter,
					Enum.Material.Ground,
					Enum.PartType.Cylinder
				)
				for j = -1, 1 do
					deco(
						lot,
						"Dry Stem",
						base * CFrame.new(x + j * 0.15, 1.57, -16.3) * CFrame.Angles(0, 0, j * 0.28),
						Vector3.new(0.055, 0.62, 0.06),
						sage,
						materialWood
					)
				end
			end
		end
		for j = 0, 3 do
			local side = if i % 2 == 0 then -1 else 1
			deco(
				lot,
				"Clipped Hedge",
				base * CFrame.new(side * (11.2 + j * 0.8), 0.7, -20.55),
				Vector3.new(1.62, 1.44 + (j % 2) * 0.33, 1.63),
				greens[(i + j) % #greens + 1],
				Enum.Material.LeafyGrass,
				Enum.PartType.Ball
			)
		end
	end

	for _, axis in { "main", "elm" } do
		local first = if axis == "main" then -141 else -184
		local last = if axis == "main" then 178 else 141
		for i = first, last, 10 do
			if math.abs(i) >= 20 then
				for _, side in { -1, 1 } do
					local x, z = if axis == "main" then i else side * 10.87, if axis == "main" then side * 10.87 else i
					local cf = CFrame.new(x, 0.28, z) * CFrame.Angles(0, if axis == "main" then 0 else math.pi / 2, 0)
					deco(
						road,
						"Concrete Kerb",
						cf,
						Vector3.new(9.5, 0.28, 0.3),
						if i % 3 == 0 then SIDEWALK else asphaltTrim,
						Enum.Material.Concrete
					)
				end
			end
		end
	end
	for i, t in
		{
			{ -130, -9.5 },
			{ -88, 8.7 },
			{ -21, -8.8 },
			{ 45, 9.05 },
			{ 110, -8.8 },
			{ 168, 9 },
			{ 9, -150 },
			{ -9, -94 },
			{ 9, 42 },
			{ -8.8, 114 },
		}
	do
		for j = 0, 3 do
			local x, z = t[1] + math.cos(i * 7 + j * 1.9) * 1.6, t[2] + math.sin(i * 3 + j * 2.2) * 0.77
			deco(
				road,
				if j == 0 then "Discarded Paper" else "Dry Leaf",
				CFrame.new(x, 0.34 + j * 0.002, z) * CFrame.Angles(0, i + j * 1.3, 0),
				Vector3.new(if j == 0 then 0.59 else 0.28, 0.02, 0.23),
				if j == 0 then chalk else Color3.fromRGB(115, 95, 63),
				Enum.Material.Fabric
			)
		end
	end
	for i, t in
		{
			{ -130, 18 },
			{ -74, -16.8 },
			{ -40, 18 },
			{ 83, 19 },
			{ 148, -17 },
			{ 19, -134 },
			{ -18, -81 },
			{ 18, 76 },
			{ -19, 126 },
		}
	do
		local x, z = t[1], t[2]
		local bin = CFrame.new(x, 0, z) * CFrame.Angles(0, 0, math.pi / 2)
		deco(
			road,
			"Ribbed Trash Can",
			bin * CFrame.new(0.9, 0, 0),
			Vector3.new(1.8, 1.37, 1.37),
			blueGrey,
			materialMetal,
			Enum.PartType.Cylinder
		)
		for _, y in { 0.38, 1.45, 1.81 } do
			deco(
				road,
				"Trash Can Rim",
				bin * CFrame.new(y, 0, 0),
				Vector3.new(0.10, 1.46, 1.46),
				rusted,
				materialMetal,
				Enum.PartType.Cylinder
			)
		end
		deco(road, "Bin Lid Handle", CFrame.new(x, 1.94, z), Vector3.new(0.36, 0.13, 0.22), rusted, materialMetal)
		local bx = x + (if i % 2 == 0 then -1.12 else 1.12)
		deco(
			road,
			"Trash Bag",
			CFrame.new(bx, 0.47, z + 0.26),
			Vector3.new(0.99, 0.91, 0.92),
			shutter,
			Enum.Material.Fabric,
			Enum.PartType.Ball
		)
		deco(
			road,
			"Bag Knot",
			CFrame.new(bx, 0.94, z + 0.26),
			Vector3.new(0.2, 0.12, 0.2),
			shutter,
			Enum.Material.Fabric,
			Enum.PartType.Ball
		)
	end

	local function car(name: string, base: CFrame, tint: Color3, length: number, tall: boolean)
		local body = group(name, transport)
		local function carPiece(
			namePart: string,
			size: Vector3,
			at: CFrame,
			color: Color3,
			material: Enum.Material?,
			shape: Enum.PartType?,
			solid: boolean?
		)
			return deco(body, namePart, base * at, size, color, material or materialMetal, shape, solid)
		end
		carPiece("Car Lower Body", Vector3.new(length, 1.13, 4.2), CFrame.new(0, 1.26, 0), tint, nil, nil, true)
		carPiece("Car Hood", Vector3.new(3.2, 0.45, 4.15), CFrame.new(-length / 2 + 1.6, 2.0, 0), tint)
		carPiece("Car Trunk", Vector3.new(2.24, 0.42, 4.12), CFrame.new(length / 2 - 1.12, 1.99, 0), tint)
		local cabHeight, cLength = if tall then 1.79 else 1.34, length - 5.44
		local cabin = carPiece(
			"Car Cabin",
			Vector3.new(cLength, cabHeight, 3.66),
			CFrame.new(0.48, 1.82 + cabHeight / 2, 0),
			shutter,
			Enum.Material.Glass
		)
		if cabin then
			cabin.Transparency = 0.39
		end
		for _, side in { -1, 1 } do
			for _, edge in { -1, 1 } do
				carPiece(
					"Car Window Frame",
					Vector3.new(0.14, cabHeight, 0.16),
					CFrame.new(0.48 + edge * (cLength / 2 - 0.06), 1.82 + cabHeight / 2, side * 1.77),
					rusted
				)
			end
		end
		carPiece("Car Roof", Vector3.new(cLength - 0.22, 0.17, 3.78), CFrame.new(0.48, 1.90 + cabHeight, 0), tint)
		for _, endSide in { -1, 1 } do
			carPiece(
				"Car Bumper",
				Vector3.new(0.21, 0.27, 4.24),
				CFrame.new(endSide * (length / 2 + 0.03), 0.94, 0),
				rusted
			)
			for _, z in { -2.02, 2.02 } do
				local x = endSide * (length / 2 - 2)
				carPiece(
					"Car Tire",
					Vector3.new(0.37, 1.52, 1.52),
					CFrame.new(x, 0.77, z) * CFrame.Angles(0, math.pi / 2, 0),
					shutter,
					Enum.Material.Rubber,
					Enum.PartType.Cylinder
				)
				carPiece(
					"Car Hubcap",
					Vector3.new(0.10, 0.79, 0.79),
					CFrame.new(x, 0.77, z * 1.1) * CFrame.Angles(0, math.pi / 2, 0),
					chalk,
					nil,
					Enum.PartType.Cylinder
				)
			end
			for _, z in { -1.42, 1.42 } do
				carPiece(
					"Unlit Car Lamp",
					Vector3.new(0.15, 0.43, 0.63),
					CFrame.new(endSide * (length / 2 + 0.03), 1.57, z),
					if endSide < 0 then chalk else FENCE,
					Enum.Material.Glass
				)
			end
		end
	end
	car("Station Wagon", CFrame.new(-37, 0.3, -8.4), sage, 12.2, true)
	car("Blue Sedan", CFrame.new(94, 0.3, 8.5) * CFrame.Angles(0, math.pi, 0), blueGrey, 11.2, false)
	car("Sand Coupe", CFrame.new(145, 0.3, -8.5), Color3.fromRGB(128, 111, 85), 10.3, false)
	car("Elm Roadster", CFrame.new(8.7, 0.32, -115) * CFrame.Angles(0, -math.pi / 2, 0), grayWood, 11.0, false)

	local shelter = CFrame.new(21.6, 0, -158.8) * CFrame.Angles(0, math.pi / 2, 0)
	local function shelterPart(name: string, size: Vector3, at: CFrame, tint: Color3, mat: Enum.Material)
		return deco(bus, name, shelter * at, size, tint, mat)
	end
	shelterPart(
		"Shelter Slab",
		Vector3.new(11.1, 0.18, 4.75),
		CFrame.new(0, 0.09, 0),
		asphaltTrim,
		Enum.Material.Concrete
	)
	for _, x in { -4.95, 4.95 } do
		for _, z in { -1.83, 1.83 } do
			shelterPart("Shelter Post", Vector3.new(0.22, 7.2, 0.22), CFrame.new(x, 3.68, z), blueGrey, materialMetal)
		end
	end
	shelterPart("Shelter Back", Vector3.new(9.66, 3.1, 0.15), CFrame.new(0, 1.76, 1.79), blueGrey, materialMetal)
	local glazing = shelterPart(
		"Shelter Glazing",
		Vector3.new(9.6, 2.65, 0.1),
		CFrame.new(0, 4.68, 1.76),
		Color3.fromRGB(103, 123, 131),
		Enum.Material.Glass
	)
	if glazing then
		glazing.Transparency = 0.49
	end
	for _, divider in { -2.4, 0, 2.4 } do
		shelterPart(
			"Shelter Mullion",
			Vector3.new(0.12, 2.62, 0.14),
			CFrame.new(divider, 4.68, 1.73),
			blueGrey,
			materialMetal
		)
	end
	shelterPart(
		"Shelter Roof",
		Vector3.new(11.3, 0.27, 4.5),
		CFrame.new(0, 7.35, 0) * CFrame.Angles(0.07, 0, 0),
		chalk,
		materialMetal
	)
	shelterPart("Shelter Fascia", Vector3.new(11.22, 0.44, 0.16), CFrame.new(0, 7.12, -2.17), blueGrey, materialMetal)
	shelterPart("Bus Bench", Vector3.new(5.9, 0.24, 1.49), CFrame.new(0, 1.75, 0.8), grayWood, materialWood)
	for _, x in { -2.4, 2.4 } do
		shelterPart("Bus Bench Leg", Vector3.new(0.24, 1.56, 1.1), CFrame.new(x, 0.92, 0.8), rusted, materialMetal)
	end
	local sign = shelterPart(
		"Bus Route Board",
		Vector3.new(4.18, 0.93, 0.14),
		CFrame.new(0, 6.63, -2.15),
		shutter,
		materialMetal
	)
	local function busText(board: Part?, words: string, ink: Color3)
		if not board then
			return
		end
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 48
		gui.LightInfluence = 0.28
		gui.Parent = board
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextScaled = true
		label.Text = words
		label.Font = Enum.Font.GothamBold
		label.TextColor3 = ink
		label.Parent = gui
		local maxText = Instance.new("UITextSizeConstraint")
		maxText.MinTextSize, maxText.MaxTextSize = 8, 34
		maxText.Parent = label
	end
	busText(sign, "ELM / MAIN", chalk)
	local stopPost = CFrame.new(16.9, 0, -157.2) * CFrame.Angles(0, math.pi / 2, 0)
	deco(
		bus,
		"Bus Stop Foot",
		stopPost * CFrame.new(0, 0.13, 0),
		Vector3.new(0.69, 0.26, 0.69),
		asphaltTrim,
		Enum.Material.Concrete
	)
	deco(bus, "Bus Stop Pole", stopPost * CFrame.new(0, 2.82, 0), Vector3.new(0.14, 5.42, 0.14), rusted, materialMetal)
	local flag = deco(
		bus,
		"Bus Stop Flag",
		stopPost * CFrame.new(0, 5.48, -0.073),
		Vector3.new(1.24, 0.91, 0.16),
		chalk,
		materialMetal
	)
	busText(flag, "BUS", shutter)
	shelterPart("Shelter Lamp Head", Vector3.new(1.4, 0.2, 0.35), CFrame.new(3.6, 7.08, -0.69), LIT, Enum.Material.Neon)
	deco(road, "Curb Lamp Post", CFrame.new(-132.8, 5.4, 16.1), Vector3.new(0.38, 10.8, 0.38), shutter, materialMetal)
	deco(road, "Curb Lamp Arm", CFrame.new(-132.8, 10.55, 15.45), Vector3.new(0.24, 0.25, 1.45), shutter, materialMetal)
	deco(road, "Curb Lamp Head", CFrame.new(-132.8, 10.42, 14.8), Vector3.new(1.21, 0.25, 0.8), LIT, Enum.Material.Neon)

	local poleXs = { -137, -83, -34, 30, 103, 157 }
	local wireZ = 18.55
	for i, x in poleXs do
		deco(utility, "Utility Pole", CFrame.new(x, 8.8, wireZ), Vector3.new(0.58, 17.6, 0.59), FENCE, materialWood)
		deco(
			utility,
			"Utility Crossarm",
			CFrame.new(x, 16.65, wireZ),
			Vector3.new(0.39, 0.35, 2.04),
			FENCE,
			materialWood
		)
		for _, lineOffset in { -0.39, 0.39 } do
			deco(
				utility,
				"Wire Insulator",
				CFrame.new(x, 16.92, wireZ + lineOffset),
				Vector3.new(0.21, 0.32, 0.21),
				chalk,
				Enum.Material.CeramicTiles
			)
			if i < #poleXs then
				local nextX = poleXs[i + 1]
				local prev = Vector3.new(x, 16.97, wireZ + lineOffset)
				for k = 1, 7 do
					local t = k / 7
					local point = Vector3.new(x + (nextX - x) * t, 16.97 - 2.65 * 4 * t * (1 - t), wireZ + lineOffset)
					deco(
						utility,
						"Sagging Wire",
						CFrame.lookAt((prev + point) / 2, point),
						Vector3.new(0.077, 0.077, (point - prev).Magnitude + 0.025),
						shutter,
						materialMetal
					)
					prev = point
				end
			end
		end
	end
end

-- OT-270: the outer ring between the town core (400 x 400) and the new 500 x 500 edge. Three
-- points of interest joined to the street grid (the county road east, a lane north, a lane
-- south), and a band of dead trees, pines, hedges, boulders and broken fences. Stock primitives
-- only, all opaque and textured: no lights, no Neon, no transparency. Runs after the core so
-- the core's random layout is unchanged.
local RING_POIS = {
	{ name = "Last Stop Gas", x = 226, z = -32, hx = 20, hz = 24 },
	{ name = "Old Drive-In", x = -62, z = 224, hx = 22, hz = 18 },
	{ name = "Water Tower", x = -96, z = -228, hx = 16, hz = 14 },
}
local RING_LANES: { { name: string, width: number, points: { { number } } } } = {
	{ name = "County Road", width = 22, points = { { 200, 0 }, { 249, 0 } } },
	{ name = "Drive-In Lane", width = 10, points = { { 0, 150 }, { -8, 185 }, { -30, 208 }, { -46, 214 } } },
	{ name = "Water Tower Lane", width = 10, points = { { 0, -190 }, { -25, -208 }, { -60, -220 }, { -82, -224 } } },
}

local function outerRing(world: Folder, markers: Folder, sx: number, sz: number, core: number)
	local ring = Instance.new("Folder")
	ring.Name = "Outer Ring"
	ring.Parent = world
	local rust = Color3.fromRGB(96, 70, 56)
	local darkMetal = Color3.fromRGB(58, 60, 64)
	local weathered = Color3.fromRGB(118, 112, 102)
	local fadedRed = Color3.fromRGB(116, 48, 42)
	local bark = Color3.fromRGB(64, 54, 46)
	local deadBark = Color3.fromRGB(92, 86, 80)

	local function part(
		parent: Instance,
		name: string,
		size: Vector3,
		cf: CFrame,
		color: Color3,
		material: Enum.Material,
		solid: boolean?,
		shape: Enum.PartType?
	): Part
		local p = block(parent, name, size, cf, color, material)
		p.Shape = shape or Enum.PartType.Block
		p.CanCollide = solid == true
		p.CanQuery = solid == true
		p.CanTouch = false
		p.CastShadow = solid == true and size.Y > 6
		return p
	end
	local function vertical(height: number, diameter: number): Vector3
		return Vector3.new(height, diameter, diameter)
	end
	local UP = CFrame.Angles(0, 0, math.pi / 2) -- a cylinder's axis turned to vertical

	-- Lanes and the county road ---------------------------------------------------------
	local lanes = Instance.new("Folder")
	lanes.Name = "Lanes"
	lanes.Parent = ring
	for _, lane in RING_LANES do
		local road = lane.name == "County Road"
		for i = 2, #lane.points do
			local a = Vector3.new(lane.points[i - 1][1], 0, lane.points[i - 1][2])
			local b = Vector3.new(lane.points[i][1], 0, lane.points[i][2])
			local y = if road then 0.15 else 0.08 + i * 0.001
			local strip = part(
				lanes,
				lane.name,
				Vector3.new(
					lane.width,
					if road then 0.3 else 0.12,
					(b - a).Magnitude + (if i < #lane.points then lane.width / 2 else 0)
				),
				CFrame.lookAt((a + b) / 2 + Vector3.new(0, y, 0), b + Vector3.new(0, y, 0)),
				if road then ASPHALT else Color3.fromRGB(78, 68, 56),
				if road then Enum.Material.Asphalt else Enum.Material.Ground
			)
			strip:SetAttribute("LaneStart", a)
			strip:SetAttribute("LaneEnd", b)
			strip:SetAttribute("LaneWidth", lane.width)
		end
	end
	for x = 206, 246, 16 do
		part(lanes, "Line", Vector3.new(7, 0.05, 0.5), CFrame.new(x, 0.33, 0), LINE, Enum.Material.Asphalt)
	end
	-- Leaning utility poles along the county road's north shoulder.
	for i, x in { 208, 228, 246 } do
		local lean = CFrame.new(x, 0, 16) * CFrame.Angles((i % 2) * 0.05, 0, (i - 2) * 0.04)
		part(
			lanes,
			"Utility Pole",
			vertical(15, 0.8),
			lean * CFrame.new(0, 7.5, 0) * UP,
			bark,
			Enum.Material.Wood,
			true,
			Enum.PartType.Cylinder
		)
		part(lanes, "Pole Crossarm", Vector3.new(0.4, 0.4, 5), lean * CFrame.new(0, 13.6, 0), bark, Enum.Material.Wood)
	end

	local function poi(index: number): (Folder, CFrame)
		local spec = RING_POIS[index]
		local f = Instance.new("Folder")
		f.Name = spec.name
		f:SetAttribute("PointOfInterest", spec.name)
		f:SetAttribute("Centre", Vector3.new(spec.x, 0, spec.z))
		f.Parent = ring
		return f, CFrame.new(spec.x, 0, spec.z)
	end

	-- Last Stop Gas (east, south of the county road) ----------------------------------------
	local gas, g = poi(1)
	part(
		gas,
		"Forecourt",
		Vector3.new(26, 0.25, 30),
		g * CFrame.new(0, 0.125, 6),
		Color3.fromRGB(98, 96, 92),
		Enum.Material.Concrete
	)
	for _, c in { { -6, 2 }, { 6, 2 }, { -6, 10 }, { 6, 10 } } do
		part(
			gas,
			"Canopy Post",
			Vector3.new(0.8, 9, 0.8),
			g * CFrame.new(c[1], 4.6, c[2]),
			darkMetal,
			Enum.Material.Metal,
			true
		)
	end
	part(gas, "Canopy", Vector3.new(16, 0.8, 12), g * CFrame.new(0, 9.4, 6), darkMetal, Enum.Material.CorrodedMetal)
	part(gas, "Canopy Fascia", Vector3.new(16.4, 0.7, 12.4), g * CFrame.new(0, 8.75, 6), fadedRed, Enum.Material.Metal)
	for _, x in { -3, 3 } do
		part(gas, "Pump", Vector3.new(1.4, 4, 1), g * CFrame.new(x, 2.25, 6), weathered, Enum.Material.Metal, true)
		part(gas, "Pump Head", Vector3.new(1.6, 0.9, 1.2), g * CFrame.new(x, 4.7, 6), fadedRed, Enum.Material.Metal)
		part(
			gas,
			"Pump Hose",
			Vector3.new(0.25, 2.6, 0.25),
			g * CFrame.new(x + 0.85, 2.6, 6) * CFrame.Angles(0, 0, 0.25),
			darkMetal,
			Enum.Material.Rubber
		)
	end
	part(
		gas,
		"Kiosk",
		Vector3.new(10, 8, 7),
		g * CFrame.new(0, 4, -12.5),
		Color3.fromRGB(104, 92, 84),
		Enum.Material.Brick,
		true
	)
	part(
		gas,
		"Kiosk Roof",
		Vector3.new(11, 0.5, 8),
		g * CFrame.new(0, 8.25, -12.5),
		darkMetal,
		Enum.Material.CorrodedMetal
	)
	part(
		gas,
		"Kiosk Door",
		Vector3.new(3, 6.4, 0.3),
		g * CFrame.new(-2.5, 3.2, -8.9),
		Color3.fromRGB(40, 36, 34),
		Enum.Material.WoodPlanks
	)
	for i, y in { 3.6, 5 } do
		part(
			gas,
			"Boarded Window",
			Vector3.new(4.2, 0.6, 0.3),
			g * CFrame.new(2.4, y, -8.9) * CFrame.Angles(0, 0, (i - 1.5) * 0.18),
			Color3.fromRGB(117, 109, 103),
			Enum.Material.WoodPlanks
		)
	end
	part(
		gas,
		"Price Sign Pole",
		Vector3.new(0.6, 14, 0.6),
		g * CFrame.new(13, 7, 17),
		darkMetal,
		Enum.Material.Metal,
		true
	)
	part(gas, "Price Sign", Vector3.new(0.4, 5, 7), g * CFrame.new(13, 12, 17), weathered, Enum.Material.WoodPlanks)
	part(
		gas,
		"Price Sign Band",
		Vector3.new(0.5, 1, 7.1),
		g * CFrame.new(13, 13.6, 17),
		fadedRed,
		Enum.Material.WoodPlanks
	)
	for i, c in { { 7, -11 }, { 8.4, -12.6 }, { 6.8, -14 } } do
		part(
			gas,
			"Oil Drum",
			vertical(2.8, 1.9),
			g * CFrame.new(c[1], 1.4, c[2]) * UP,
			if i == 2 then fadedRed else rust,
			Enum.Material.CorrodedMetal,
			true,
			Enum.PartType.Cylinder
		)
	end
	for i = 0, 2 do
		part(
			gas,
			"Tire",
			Vector3.new(0.9, 2.6, 2.6),
			g * CFrame.new(-8, 0.45 + i * 0.85, -11) * CFrame.Angles(0, i * 0.4, math.pi / 2),
			Color3.fromRGB(30, 30, 32),
			Enum.Material.Rubber,
			i == 0,
			Enum.PartType.Cylinder
		)
	end

	-- Old Drive-In (north) -------------------------------------------------------------------
	local drive, d = poi(2)
	part(
		drive,
		"Drive-In Lot",
		Vector3.new(34, 0.2, 26),
		d * CFrame.new(0, 0.1, -4),
		Color3.fromRGB(76, 74, 70),
		Enum.Material.Pebble
	)
	for _, x in { -14, 14 } do
		part(drive, "Screen Leg", Vector3.new(1.2, 18, 1.2), d * CFrame.new(x, 9, 12), bark, Enum.Material.Wood, true)
		part(
			drive,
			"Screen Brace",
			Vector3.new(0.5, 0.5, 9),
			d * CFrame.new(x, 4.2, 15.5) * CFrame.Angles(math.rad(-48), 0, 0),
			bark,
			Enum.Material.Wood
		)
	end
	part(
		drive,
		"Screen",
		Vector3.new(30, 12, 0.6),
		d * CFrame.new(0, 12, 12.6),
		Color3.fromRGB(150, 148, 140),
		Enum.Material.WoodPlanks
	)
	part(drive, "Screen Frame", Vector3.new(31, 0.8, 0.9), d * CFrame.new(0, 18.4, 12.6), bark, Enum.Material.Wood)
	part(
		drive,
		"Torn Panel",
		Vector3.new(6, 4, 0.3),
		d * CFrame.new(8, 8, 12.1) * CFrame.Angles(0, 0, 0.3),
		Color3.fromRGB(122, 120, 112),
		Enum.Material.WoodPlanks
	)
	for _, row in { -10, -2 } do
		for _, x in { -12, 0, 12 } do
			part(
				drive,
				"Speaker Post",
				Vector3.new(0.3, 3, 0.3),
				d * CFrame.new(x, 1.5, row),
				darkMetal,
				Enum.Material.Metal,
				true
			)
			part(
				drive,
				"Speaker",
				Vector3.new(0.9, 0.8, 0.5),
				d * CFrame.new(x, 3.2, row),
				weathered,
				Enum.Material.Metal
			)
		end
	end
	for i, c in { { -6, -6, 0.2 }, { 6, -6, -0.15 } } do
		local car = d * CFrame.new(c[1], 0, c[2]) * CFrame.Angles(0, c[3], 0)
		part(
			drive,
			"Car Hulk",
			Vector3.new(5.6, 2.2, 10.5),
			car * CFrame.new(0, 1.3, 0),
			if i == 1 then rust else Color3.fromRGB(70, 82, 86),
			Enum.Material.CorrodedMetal,
			true
		)
		part(
			drive,
			"Car Cabin",
			Vector3.new(5, 1.8, 4.8),
			car * CFrame.new(0, 3.3, 0.8),
			darkMetal,
			Enum.Material.CorrodedMetal
		)
	end
	part(
		drive,
		"Ticket Booth",
		Vector3.new(4, 6, 4),
		d * CFrame.new(22, 3, 4),
		weathered,
		Enum.Material.WoodPlanks,
		true
	)
	part(drive, "Booth Roof", Vector3.new(5, 0.4, 5), d * CFrame.new(22, 6.2, 4), fadedRed, Enum.Material.WoodPlanks)
	part(
		drive,
		"Booth Window",
		Vector3.new(2.4, 1.6, 0.2),
		d * CFrame.new(22, 3.8, 1.9),
		Color3.fromRGB(32, 30, 30),
		Enum.Material.Slate
	)

	-- Water Tower (south) ---------------------------------------------------------------------
	local tower, t = poi(3)
	for _, c in { { -5, -5 }, { 5, -5 }, { -5, 5 }, { 5, 5 } } do
		local foot = t * CFrame.new(c[1], 0, c[2])
		local lean = CFrame.Angles(-c[2] * 0.012, 0, c[1] * 0.012)
		part(
			tower,
			"Tower Leg",
			Vector3.new(0.8, 18, 0.8),
			foot * lean * CFrame.new(0, 9, 0),
			darkMetal,
			Enum.Material.CorrodedMetal,
			true
		)
	end
	for _, side in { -1, 1 } do
		part(
			tower,
			"Tower Brace",
			Vector3.new(0.35, 0.35, 13.5),
			t * CFrame.new(side * 4.8, 9, 0) * CFrame.Angles(math.rad(42), 0, 0),
			darkMetal,
			Enum.Material.CorrodedMetal
		)
	end
	part(
		tower,
		"Tank",
		vertical(8, 12),
		t * CFrame.new(0, 22, 0) * UP,
		Color3.fromRGB(98, 104, 106),
		Enum.Material.CorrodedMetal,
		true,
		Enum.PartType.Cylinder
	)
	part(
		tower,
		"Tank Band",
		vertical(1.4, 12.3),
		t * CFrame.new(0, 22.4, 0) * UP,
		fadedRed,
		Enum.Material.Metal,
		false,
		Enum.PartType.Cylinder
	)
	part(
		tower,
		"Tank Roof",
		Vector3.new(12, 12, 12),
		t * CFrame.new(0, 24.4, 0),
		darkMetal,
		Enum.Material.CorrodedMetal,
		false,
		Enum.PartType.Ball
	)
	for _, x in { -0.6, 0.6 } do
		part(
			tower,
			"Ladder Rail",
			Vector3.new(0.2, 19, 0.2),
			t * CFrame.new(x, 9.5, -6.3),
			darkMetal,
			Enum.Material.Metal
		)
	end
	part(
		tower,
		"Pump House",
		Vector3.new(6, 5, 6),
		t * CFrame.new(-10, 2.5, -6),
		Color3.fromRGB(110, 106, 98),
		Enum.Material.Concrete,
		true
	)
	part(
		tower,
		"Pump House Roof",
		Vector3.new(6.8, 0.4, 6.8),
		t * CFrame.new(-10, 5.2, -6),
		darkMetal,
		Enum.Material.CorrodedMetal
	)
	part(
		tower,
		"Pump House Door",
		Vector3.new(2.2, 4, 0.25),
		t * CFrame.new(-10, 2, -2.9),
		Color3.fromRGB(40, 36, 34),
		Enum.Material.WoodPlanks
	)
	for i = 0, 3 do
		part(
			tower,
			"Fence Post",
			Vector3.new(0.3, 4, 0.3),
			t * CFrame.new(-6 + i * 4, 2, 9),
			darkMetal,
			Enum.Material.CorrodedMetal,
			true
		)
	end
	part(
		tower,
		"Fence Rail",
		Vector3.new(12, 0.25, 0.25),
		t * CFrame.new(0, 3.6, 9) * CFrame.Angles(0, 0, 0.05),
		darkMetal,
		Enum.Material.CorrodedMetal
	)

	-- The ring band: dressing on a jittered grid, clear of the core, the lanes, the points of
	-- interest, the edge and every marker.
	local protected = {}
	for _, m in markers:GetChildren() do
		if m:IsA("BasePart") then
			table.insert(protected, { at = m.CFrame.Position, r = math.max(m.Size.X, m.Size.Z) / 2 + 4 })
		end
	end
	local function free(x: number, z: number, r: number): boolean
		if math.max(math.abs(x), math.abs(z)) - r < core / 2 + 4 then
			return false
		end
		if math.abs(x) + r >= sx / 2 - 2 or math.abs(z) + r >= sz / 2 - 2 then
			return false
		end
		for _, spec in RING_POIS do
			if math.abs(x - spec.x) < spec.hx + r and math.abs(z - spec.z) < spec.hz + r then
				return false
			end
		end
		for _, lane in RING_LANES do
			for i = 2, #lane.points do
				local ax, az = lane.points[i - 1][1], lane.points[i - 1][2]
				local dx, dz = lane.points[i][1] - ax, lane.points[i][2] - az
				local k = math.clamp(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
				if (x - ax - k * dx) ^ 2 + (z - az - k * dz) ^ 2 < (lane.width / 2 + r + 2) ^ 2 then
					return false
				end
			end
		end
		for _, zone in protected do
			if (x - zone.at.X) ^ 2 + (z - zone.at.Z) ^ 2 < (zone.r + r) ^ 2 then
				return false
			end
		end
		return true
	end
	local band = Instance.new("Folder")
	band.Name = "Ring Dressing"
	band.Parent = ring
	local greens = { Color3.fromRGB(44, 60, 44), Color3.fromRGB(52, 66, 48), Color3.fromRGB(40, 54, 42) }
	for gx = -244, 244, 26 do
		for gz = -244, 244, 26 do
			local x, z = gx + (rand() - 0.5) * 8, gz + (rand() - 0.5) * 8
			local variant, yaw, size = rand(), rand() * 2 * math.pi, 0.8 + rand() * 0.5
			local base = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
			local tint = greens[math.floor(rand() * #greens) + 1]
			if variant < 0.3 and free(x, z, 4 * size) then
				-- A bare dead tree with two crooked limbs.
				local h = 14 * size
				part(
					band,
					"Dead Tree",
					vertical(h, 1.1 * size),
					base * CFrame.new(0, h / 2, 0) * UP,
					deadBark,
					Enum.Material.Wood,
					true,
					Enum.PartType.Cylinder
				)
				for side = -1, 1, 2 do
					part(
						band,
						"Dead Limb",
						Vector3.new(5 * size, 0.45, 0.45),
						base
							* CFrame.new(side * 1.6 * size, h * (0.62 + side * 0.08), 0)
							* CFrame.Angles(0, 0, side * 0.65),
						deadBark,
						Enum.Material.Wood
					)
				end
			elseif variant < 0.58 and free(x, z, 5 * size) then
				-- A dark pine: trunk and two stacked wedge boughs.
				local h = 7 * size
				part(
					band,
					"Pine Trunk",
					vertical(h, size),
					base * CFrame.new(0, h / 2, 0) * UP,
					bark,
					Enum.Material.Wood,
					true,
					Enum.PartType.Cylinder
				)
				for i = 0, 1 do
					local w = (9 - i * 3) * size
					part(
						band,
						"Pine Bough",
						Vector3.new(w, 6 * size, w * 0.8),
						base * CFrame.new(0, (7 + i * 4) * size, 0) * CFrame.Angles(0, i * 1.2, 0),
						tint,
						Enum.Material.LeafyGrass,
						false,
						Enum.PartType.Wedge
					)
				end
			elseif variant < 0.76 and free(x, z, 4) then
				part(
					band,
					"Hedge",
					Vector3.new(7 * size, 3, 2.2),
					base * CFrame.new(0, 1.5, 0),
					tint,
					Enum.Material.LeafyGrass,
					true
				)
			elseif variant < 0.88 and free(x, z, 3) then
				part(
					band,
					"Boulder",
					Vector3.new(3.4, 2.2, 2.8) * size,
					base * CFrame.new(0, 0.7, 0),
					Color3.fromRGB(84, 86, 84),
					Enum.Material.Slate,
					true,
					Enum.PartType.Ball
				)
			elseif variant < 0.97 and free(x, z, 5) then
				-- A broken picket run: two posts and a sagging rail.
				for side = -1, 1, 2 do
					part(
						band,
						"Fence Post",
						Vector3.new(0.35, 3.6, 0.35),
						base * CFrame.new(side * 3.5, 1.8, 0),
						FENCE,
						Enum.Material.WoodPlanks,
						true
					)
				end
				part(
					band,
					"Fence Rail",
					Vector3.new(7.4, 0.3, 0.2),
					base * CFrame.new(0, 2.6, 0) * CFrame.Angles(0, 0, 0.12),
					FENCE,
					Enum.Material.WoodPlanks
				)
			end
		end
	end
end

return function(root: Folder, manifest: any)
	seed = 4242
	-- OT-334: the town keeps its own 500 x 500 region footprint; the map size now also
	-- covers Forest Cabin to the east (the same approach as Dust Creek, OT-144).
	local sx, sz = manifest.size.x, manifest.size.z
	for _, regionInfo in ((manifest :: any).regions or {}) :: { any } do
		if regionInfo.id == "slasher_town" and regionInfo.size then
			sx, sz = regionInfo.size[1], regionInfo.size[2]
		end
	end
	-- OT-270: the town core keeps its original 400 x 400 layout (cornfield rows and dressing
	-- bounds); only the ground, the boundary and the outer ring use the full footprint.
	local CORE = 400
	local world = Instance.new("Folder")
	world.Name = "World"
	world.Parent = root
	local markers = Instance.new("Folder")
	markers.Name = "Markers"
	markers.Parent = root

	-- Ground, boundary, streets ------------------------------------------------
	block(world, "Ground", Vector3.new(sx, 4, sz), CFrame.new(0, -2, 0), GRASS, Enum.Material.Grass)
	-- OT-334: the east wall opens where the County Road continues into Forest Cabin.
	-- The opening matches the 22-stud road, z -11 to 11; the wall stays closed elsewhere.
	local ROAD_HALF = 11
	local eastLen = sz / 2 - ROAD_HALF
	local eastMid = ROAD_HALF + eastLen / 2
	for _, w in
		{
			{ 0, sz / 2, sx, 2 },
			{ 0, -sz / 2, sx, 2 },
			{ sx / 2, eastMid, 2, eastLen },
			{ sx / 2, -eastMid, 2, eastLen },
			{ -sx / 2, 0, 2, sz },
		}
	do
		local wall = block(
			world,
			"Boundary",
			Vector3.new(w[3], 40, w[4]),
			CFrame.new(w[1], 20, w[2]),
			Color3.fromRGB(20, 22, 20),
			Enum.Material.SmoothPlastic
		)
		wall.Transparency = 0.6
	end
	local streets = Instance.new("Folder")
	streets.Name = "Streets"
	streets.Parent = world
	block(streets, "MainStreet", Vector3.new(350, 0.3, 22), CFrame.new(25, 0.15, 0), ASPHALT, Enum.Material.Asphalt)
	block(streets, "ElmStreet", Vector3.new(22, 0.32, 340), CFrame.new(0, 0.16, -20), ASPHALT, Enum.Material.Asphalt)
	for _, zs in { 13, -13 } do
		block(streets, "Sidewalk", Vector3.new(350, 0.5, 4), CFrame.new(25, 0.25, zs), SIDEWALK, Enum.Material.Concrete)
	end
	for _, xs in { 13, -13 } do
		block(
			streets,
			"Sidewalk",
			Vector3.new(4, 0.5, 340),
			CFrame.new(xs, 0.24, -20),
			SIDEWALK,
			Enum.Material.Concrete
		)
	end
	for x = -140, 190, 16 do
		if math.abs(x) > 14 then
			block(streets, "Line", Vector3.new(7, 0.05, 0.5), CFrame.new(x, 0.33, 0), LINE, Enum.Material.SmoothPlastic)
		end
	end
	local lamps = Instance.new("Folder")
	lamps.Name = "StreetLights"
	lamps.Parent = world
	local n = 0
	for x = -130, 170, 40 do
		n += 1
		streetLight(lamps, x, if n % 2 == 0 then 14 else -14, n % 3 ~= 0) -- every third one is dead
	end
	for z = -170, 130, 50 do
		n += 1
		streetLight(lamps, 14, z, n % 3 ~= 0)
	end
	-- town sign at the east entrance
	block(world, "SignPost", Vector3.new(0.6, 6, 0.6), CFrame.new(176, 3, 16), TRIM, Enum.Material.Wood)
	block(
		world,
		"Sign",
		Vector3.new(0.4, 4, 9),
		CFrame.new(176, 7, 16),
		Color3.fromRGB(150, 40, 36),
		Enum.Material.Wood
	)

	-- Houses --------------------------------------------------------------------
	local houses = Instance.new("Folder")
	houses.Name = "Houses"
	houses.Parent = world
	local south = CFrame.Angles(0, math.pi, 0) -- faces +Z (north side of the street is the default)
	local faceWest = CFrame.Angles(0, 90 * D, 0) -- front faces -X
	local faceEast = CFrame.Angles(0, -90 * D, 0) -- front faces +X
	local houseSpots: { HouseSpot } = {
		{ name = "House_Maple", cf = CFrame.new(-110, 0, 40), lootA = "horror_room", lootB = "common_room" },
		{ name = "House_Ashford", cf = CFrame.new(-60, 0, 40), lootA = "horror_room", lootB = "weapons" },
		{ name = "House_Corner", cf = CFrame.new(120, 0, 40), lootA = "valuables", lootB = "horror_room" },
		{ name = "House_Willow", cf = CFrame.new(-110, 0, -40) * south, lootA = "horror_room", lootB = "storage" },
		{ name = "House_Bell", cf = CFrame.new(60, 0, -40) * south, lootA = "horror_room", lootB = "common_room" },
		{ name = "House_Elm1", cf = CFrame.new(42, 0, 95) * faceWest, lootA = "horror_room", lootB = "valuables" },
		{ name = "House_Elm2", cf = CFrame.new(-42, 0, 95) * faceEast, lootA = "horror_room", lootB = "weapons" },
		{ name = "House_Elm3", cf = CFrame.new(42, 0, 140) * faceWest, lootA = "horror_cache", lootB = "common_room" },
	}
	for i, hs in houseSpots do
		local c = HOUSE_COLORS[(i - 1) % #HOUSE_COLORS + 1]
		local house = building(houses, hs.name, hs.cf, 24, 20, 11, c, { gable = true, lit = i % 2 == 1 })
		houseFurniture(house, hs.cf, (i - 1) % 4 + 1)
		-- front yard fence and a mailbox
		block(houses, "Mailbox", Vector3.new(1, 3.6, 1.4), hs.cf * CFrame.new(-8, 1.8, -15), TRIM, Enum.Material.Metal)
		livedIn(house, hs.cf, (i - 1) % 4 + 1)
		local safeRoom = hs.name == "House_Corner" or hs.name == "House_Elm3"
		loot(markers, hs.cf * CFrame.new(7.5, 0.65, if safeRoom then 0.55 else -0.8), hs.lootA)
		loot(markers, hs.cf * CFrame.new(-6, 3.24, -2), hs.lootB)
	end

	-- Starlite Diner (north side of Main, east of Elm) -----------------------------
	local dinerCf = CFrame.new(60, 0, 42)
	local diner = building(world, "StarliteDiner", dinerCf, 40, 26, 12, Color3.fromRGB(190, 190, 180), {
		lit = true,
		door = false,
		divider = false,
		floor = Color3.fromRGB(200, 200, 200),
		floorMaterial = Enum.Material.SmoothPlastic,
	})
	-- Separate the serving counter from the register so the front sightline opens
	-- into an actual cross-aisle, then turns to the kitchen at the east end.
	for _, bay in { { -9.5, 11.5 }, { 8, 7 } } do
		local x, width = bay[1], bay[2]
		piece(
			diner,
			dinerCf,
			"Counter",
			Vector3.new(width, 3.025, 2.5),
			x,
			2.1125,
			3,
			Color3.fromRGB(117, 60, 56),
			Enum.Material.Wood
		)
		piece(
			diner,
			dinerCf,
			"CounterTop",
			Vector3.new(width + 0.16, 0.25, 2.62),
			x,
			3.75,
			3,
			CREAM,
			Enum.Material.Marble
		)
	end
	for _, x in { -13.5, -9.5, -5.5, 5.25, 8.75, 11.2 } do
		local foot =
			piece(diner, dinerCf, "StoolFoot", Vector3.new(0.18, 1.28, 1.28), x, 0.69, 0.05, STEEL, Enum.Material.Metal)
		foot.Shape = Enum.PartType.Cylinder
		foot.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
		local stem =
			piece(diner, dinerCf, "StoolStem", Vector3.new(0.34, 1.5, 0.34), x, 1.53, 0.05, STEEL, Enum.Material.Metal)
		stem.CastShadow = false
		local seat = piece(
			diner,
			dinerCf,
			"Stool",
			Vector3.new(0.38, 1.42, 1.42),
			x,
			2.47,
			0.05,
			Color3.fromRGB(117, 60, 56),
			Enum.Material.Fabric
		)
		seat.Shape = Enum.PartType.Cylinder
		seat.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	end
	local boothXs = { -15, -7, 9 }
	for _, x in boothXs do
		block(
			diner,
			"Booth",
			Vector3.new(6, 1.35, 3),
			dinerCf * CFrame.new(x, 1.275, -9),
			Color3.fromRGB(150, 30, 34),
			Enum.Material.Fabric
		)
	end
	-- kitchen wall with a doorway on the east end
	block(
		diner,
		"KitchenWallW",
		Vector3.new(30, 12, 1),
		dinerCf * CFrame.new(-5, 6, 7.5),
		Color3.fromRGB(160, 160, 150),
		Enum.Material.Wood
	)
	block(
		diner,
		"KitchenWallE",
		Vector3.new(4, 12, 1),
		dinerCf * CFrame.new(18, 6, 7.5),
		Color3.fromRGB(160, 160, 150),
		Enum.Material.Wood
	)
	block(
		diner,
		"Stove",
		Vector3.new(6, 3.4, 3),
		dinerCf * CFrame.new(-10, 2, 11),
		Color3.fromRGB(70, 70, 74),
		Enum.Material.Metal
	)
	-- The counter aisle and east kitchen opening stay free; the tables read as diner booths.
	for _, x in boothXs do
		piece(diner, dinerCf, "BoothBack", Vector3.new(6, 1.52, 0.4), x, 2.7, -10.25, TRIM, Enum.Material.Fabric)
		tableAt(diner, dinerCf, "BoothTable", x, -5.55, 4.9, 1.7, CREAM)
		accent(
			diner,
			dinerCf,
			"Menu",
			Vector3.new(0.58, 0.07, 0.87),
			x - 1.2,
			3.24,
			-5.48,
			Color3.fromRGB(167, 111, 78),
			Enum.Material.Fabric
		)
		accent(
			diner,
			dinerCf,
			"NapkinHolder",
			Vector3.new(0.48, 0.42, 0.34),
			x + 1.55,
			3.41,
			-5.55,
			STEEL,
			Enum.Material.Metal
		)
	end
	tableAt(diner, dinerCf, "PrepStation", 8.05, 11.05, 2.45, 1.65, STEEL)
	for _, x in { 7.45, 8.62 } do
		local can =
			accent(diner, dinerCf, "TinCan", Vector3.new(0.48, 0.38, 0.38), x, 3.44, 11.32, CREAM, Enum.Material.Metal)
		can.Shape = Enum.PartType.Cylinder
		can.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	end
	local sign = block(
		diner,
		"DinerSign",
		Vector3.new(16, 3, 0.5),
		dinerCf * CFrame.new(0, 14.5, -13.5),
		Color3.fromRGB(255, 70, 90),
		Enum.Material.Neon
	)
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 70, 90)
	glow.Range = 30
	glow.Brightness = 1.2
	glow.Parent = sign
	loot(markers, dinerCf * CFrame.new(3.8, 0.65, 10.25), "diner_kitchen")
	loot(markers, dinerCf * CFrame.new(17.5, 0.65, 10.25), "diner_kitchen")
	loot(markers, dinerCf * CFrame.new(8, 3.7, 3), "valuables") -- the register

	-- Toy shop (south side of Main, west of Elm) -------------------------------------
	local toyCf = CFrame.new(-60, 0, -38) * south
	local toys = building(
		world,
		"ToyShop",
		toyCf,
		30,
		22,
		12,
		Color3.fromRGB(150, 110, 150),
		{ lit = false, door = true, divider = false }
	)
	local toyShelfXs = { -9, -0.75, 9 }
	for _, x in toyShelfXs do
		block(
			toys,
			"Shelf",
			Vector3.new(1.7, 7, 10),
			toyCf * CFrame.new(x, 4.1, 3.65),
			Color3.fromRGB(90, 70, 60),
			Enum.Material.Wood
		)
	end
	-- Split the window display so the full entry line stays clear.
	for _, x in { -11, -8.5, -6, 6.5, 9 } do
		local doll = block(
			toys,
			"WindowDoll",
			Vector3.new(0.9, 0.9, 0.9),
			toyCf * CFrame.new(x, 3.6, -9.5),
			Color3.fromRGB(236, 218, 206),
			Enum.Material.SmoothPlastic
		)
		doll.Shape = Enum.PartType.Ball
		block(
			toys,
			"DollPlinth",
			Vector3.new(1.6, 1, 1.6),
			toyCf * CFrame.new(x, 1.1, -9.5),
			Color3.fromRGB(60, 45, 40),
			Enum.Material.Wood
		)
		block(
			toys,
			"DollDress",
			Vector3.new(1, 1.6, 0.8),
			toyCf * CFrame.new(x, 2.4, -9.5),
			Color3.fromRGB(120, 30, 50),
			Enum.Material.Fabric
		)
	end
	tableAt(toys, toyCf, "ToyCheckout", 12, -6.75, 3.25, 2, Color3.fromRGB(131, 103, 123))
	accent(
		toys,
		toyCf,
		"WrappedToy",
		Vector3.new(0.9, 0.5, 0.75),
		12.98,
		3.45,
		-6.7,
		Color3.fromRGB(151, 119, 77),
		Enum.Material.SmoothPlastic
	)
	for i, x in toyShelfXs do
		accent(toys, toyCf, "ShelfEdge", Vector3.new(0.12, 0.25, 9.4), x - 0.9, 3.45, 3.65, TRIM, Enum.Material.Wood)
		accent(
			toys,
			toyCf,
			"ToyBox",
			Vector3.new(1.15, 0.63, 1.22),
			x,
			7.915,
			1.28,
			HOME_CLOTH[i],
			Enum.Material.SmoothPlastic
		)
	end
	loot(markers, toyCf * CFrame.new(12, 3.22, -6.75), "toy_shop")
	loot(markers, toyCf * CFrame.new(-4.5, 1, 6), "toy_shop") -- the aisle (shelves stand at x = -9, 0, 9)
	loot(markers, toyCf * CFrame.new(4.5, 1, -3), "toy_shop")

	-- Hardware store and sheriff's office (weapons) ----------------------------------
	local hwCf = CFrame.new(120, 0, -40) * south
	local hardware = building(
		world,
		"HardwareStore",
		hwCf,
		28,
		22,
		12,
		Color3.fromRGB(120, 90, 60),
		{ lit = false, divider = false }
	)
	hardwareFurniture(hardware, hwCf)
	accent(
		hardware,
		hwCf,
		"CheckoutLedger",
		Vector3.new(0.9, 0.12, 1.1),
		-8.7,
		3.82,
		-6.72,
		CREAM,
		Enum.Material.Fabric
	)
	accent(hardware, hwCf, "WorkbenchTray", Vector3.new(1.1, 0.16, 0.85), 10.95, 3.84, -6.45, TRIM, Enum.Material.Metal)
	loot(markers, hwCf * CFrame.new(8.8, 3.79, -6.7), "weapons")
	loot(markers, hwCf * CFrame.new(8, 1, 4), "weapons")
	loot(markers, hwCf * CFrame.new(-11.5, 0.65, 7.8), "storage")
	local shCf = CFrame.new(-44, 0, -110) * faceEast
	local sheriff = building(
		world,
		"SheriffOffice",
		shCf,
		26,
		20,
		11,
		Color3.fromRGB(150, 140, 120),
		{ lit = true, divider = false }
	)
	sheriffFurniture(sheriff, shCf)
	accent(sheriff, shCf, "LobbyLedger", Vector3.new(1.05, 0.14, 1.25), -8.21, 3.91, -5.64, CREAM, Enum.Material.Fabric)
	accent(sheriff, shCf, "ServiceMat", Vector3.new(2.3, 0.06, 3.1), 6.9, 0.635, 0.45, STEEL, Enum.Material.Fabric)
	loot(markers, shCf * CFrame.new(-10.25, 0.65, 8.55), "weapons")
	loot(markers, shCf * CFrame.new(5.18, 1, 8.8), "storage")

	church(world, markers)

	-- Carnival corner (north-east) -----------------------------------------------------
	local carnival = Instance.new("Folder")
	carnival.Name = "Carnival"
	carnival.Parent = world
	-- fence with an entrance on the south side (x 120-130) and the back gate on the east side
	local function fence(a: Vector3, b: Vector3)
		local mid = (a + b) / 2
		local len = (b - a).Magnitude
		block(
			carnival,
			"Fence",
			Vector3.new(len, 6, 0.4),
			CFrame.lookAt(mid, mid + (b - a).Unit:Cross(Vector3.new(0, 1, 0))),
			FENCE,
			Enum.Material.WoodPlanks
		)
	end
	fence(Vector3.new(105, 3, 75), Vector3.new(120, 3, 75))
	fence(Vector3.new(132, 3, 75), Vector3.new(196, 3, 75))
	fence(Vector3.new(105, 3, 75), Vector3.new(105, 3, 196))
	fence(Vector3.new(105, 3, 196), Vector3.new(196, 3, 196))
	fence(Vector3.new(196, 3, 75), Vector3.new(196, 3, 112))
	fence(Vector3.new(196, 3, 128), Vector3.new(196, 3, 196))
	block(
		carnival,
		"ArchL",
		Vector3.new(1, 12, 1),
		CFrame.new(120, 6, 75),
		Color3.fromRGB(200, 40, 40),
		Enum.Material.Wood
	)
	block(
		carnival,
		"ArchR",
		Vector3.new(1, 12, 1),
		CFrame.new(132, 6, 75),
		Color3.fromRGB(200, 40, 40),
		Enum.Material.Wood
	)
	block(
		carnival,
		"ArchTop",
		Vector3.new(14, 2.5, 1),
		CFrame.new(126, 12.5, 75),
		Color3.fromRGB(240, 200, 60),
		Enum.Material.Neon
	)
	-- striped tents
	for i, pos in { Vector3.new(125, 0, 105), Vector3.new(155, 0, 100), Vector3.new(180, 0, 140) } do
		for s = 0, 5 do
			local c = if s % 2 == 0 then Color3.fromRGB(190, 30, 36) else Color3.fromRGB(230, 220, 210)
			local seg = block(
				carnival,
				"TentStripe",
				Vector3.new(7, 10 - s * 1.4, 14 - s * 2),
				CFrame.new(pos + Vector3.new(0, (10 - s * 1.4) / 2, 0)) * CFrame.Angles(0, math.rad(s * 30), 0),
				c,
				Enum.Material.Fabric
			)
			seg.CanCollide = s == 0
		end
		loot(markers, CFrame.new(pos + Vector3.new(0, 0, -9)), if i == 3 then "horror_room" else "carnival_prizes")
	end
	-- Ferris wheel (static, rusted)
	local hub = Vector3.new(140, 26, 182)
	block(
		carnival,
		"WheelLegA",
		Vector3.new(1.2, 30, 1.2),
		CFrame.new(hub + Vector3.new(-6, -13, 0)) * CFrame.Angles(0, 0, math.rad(-12)),
		TRIM,
		Enum.Material.Metal
	)
	block(
		carnival,
		"WheelLegB",
		Vector3.new(1.2, 30, 1.2),
		CFrame.new(hub + Vector3.new(6, -13, 0)) * CFrame.Angles(0, 0, math.rad(12)),
		TRIM,
		Enum.Material.Metal
	)
	for k = 0, 11 do
		local a = math.rad(k * 30)
		local p = hub + Vector3.new(math.cos(a) * 18, math.sin(a) * 18, 0)
		block(
			carnival,
			"Spoke",
			Vector3.new(0.5, 18, 0.5),
			CFrame.new((hub + p) / 2) * CFrame.Angles(0, 0, a + math.rad(90)),
			TRIM,
			Enum.Material.Metal
		)
		block(
			carnival,
			"Car",
			Vector3.new(3, 3, 3),
			CFrame.new(p - Vector3.new(0, 1.5, 0)), -- the car hangs from the spoke end
			if k % 2 == 0 then Color3.fromRGB(80, 110, 150) else Color3.fromRGB(150, 120, 60),
			Enum.Material.Metal
		)
	end
	-- Ticket booth
	block(
		carnival,
		"TicketBooth",
		Vector3.new(6, 8, 6),
		CFrame.new(140, 4, 84),
		Color3.fromRGB(200, 60, 60),
		Enum.Material.Wood
	)
	loot(markers, CFrame.new(140, 0, 80), "carnival_prizes")
	-- The Funhouse: a small maze with a clown-face entrance and a cache in the middle
	local fhCf = CFrame.new(165, 0, 165)
	local funhouse = building(carnival, "Funhouse", fhCf, 32, 26, 14, Color3.fromRGB(110, 40, 120), {
		lit = false,
		door = false,
		divider = false,
		floor = Color3.fromRGB(30, 30, 30),
		floorMaterial = Enum.Material.SmoothPlastic,
	})
	local nose = block(
		funhouse,
		"ClownNose",
		Vector3.new(3, 3, 3),
		fhCf * CFrame.new(0, 11, -14),
		Color3.fromRGB(220, 20, 20),
		Enum.Material.Neon
	)
	nose.Shape = Enum.PartType.Ball
	for _, x in { -6, 6 } do
		local eye = block(
			funhouse,
			"ClownEye",
			Vector3.new(3, 3, 0.5),
			fhCf * CFrame.new(x, 12.5, -13.4),
			Color3.fromRGB(240, 240, 240),
			Enum.Material.SmoothPlastic
		)
		eye.Shape = Enum.PartType.Cylinder
	end
	-- Alternating wings form a readable S, with 4.5 clear studs between
	-- consecutive wings; the low prize area stays off that route.
	local mazeWalls = {
		{ -9, -6, 13, 1 },
		{ 8.5, -0.5, 14, 1 },
		{ -9.25, 5, 12.5, 1 },
	}
	for _, m in mazeWalls do
		block(
			funhouse,
			"MazeWall",
			Vector3.new(m[3], 14, m[4]),
			fhCf * CFrame.new(m[1], 7, m[2]),
			Color3.fromRGB(76, 47, 82),
			Enum.Material.WoodPlanks
		)
	end
	for _, band in
		{
			{ x = -2.55, z = -6, tint = HOME_CLOTH[2] },
			{ x = 1.55, z = -0.5, tint = HOME_CLOTH[4] },
			{ x = -3.05, z = 5, tint = HOME_CLOTH[2] },
		}
	do
		accent(
			funhouse,
			fhCf,
			"WingEdgeStripe",
			Vector3.new(0.11, 5.2, 0.88),
			band.x,
			3.2,
			band.z,
			band.tint,
			Enum.Material.Wood
		)
	end
	for i = 0, 3 do
		local mirror = block(
			funhouse,
			"Mirror",
			Vector3.new(4, 8, 0.3),
			fhCf * CFrame.new(-12 + i * 7, 4.5, 11.8),
			Color3.fromRGB(200, 210, 220),
			Enum.Material.Glass
		)
		mirror.Reflectance = 0.6
	end
	-- Flat staging mats and toy stock against the wall, not in a maze passage.
	accent(
		funhouse,
		fhCf,
		"PrizeMat",
		Vector3.new(3.2, 0.06, 3.0),
		11.9,
		0.635,
		-9.1,
		HOME_CLOTH[2],
		Enum.Material.Fabric
	)
	accent(funhouse, fhCf, "CacheMat", Vector3.new(3.05, 0.06, 2.6), 0, 0.635, 9, HOME_CLOTH[4], Enum.Material.Fabric)
	loot(markers, fhCf * CFrame.new(0, 1, 9), "horror_cache")
	loot(markers, fhCf * CFrame.new(12, 1, -9), "carnival_prizes")

	-- Cornfield (west edge) -------------------------------------------------------------
	local corn = Instance.new("Folder")
	corn.Name = "Cornfield"
	corn.Parent = world
	block(
		corn,
		"Soil",
		Vector3.new(48, 0.4, CORE - 10),
		CFrame.new(-172, 0.2, 0),
		Color3.fromRGB(70, 56, 40),
		Enum.Material.Ground
	)
	for x = -194, -152, 5 do
		local z = -CORE / 2 + 6
		while z < CORE / 2 - 6 do
			local len = 10 + rand() * 14
			local rowLength = math.min(len, CORE / 2 - 2 - z)
			local stalk = block(
				corn,
				"CornRow",
				Vector3.new(1.2, 8 + rand() * 2, rowLength),
				CFrame.new(x, 4.5, z + rowLength / 2),
				CORN,
				Enum.Material.Grass
			)
			stalk.CastShadow = false
			z += len + 3 + rand() * 3 -- gaps let you slip between rows
		end
	end
	-- scarecrow
	block(corn, "ScarecrowPost", Vector3.new(0.6, 10, 0.6), CFrame.new(-172, 5, 40), TRIM, Enum.Material.Wood)
	block(corn, "ScarecrowArms", Vector3.new(7, 0.5, 0.5), CFrame.new(-172, 8, 40), TRIM, Enum.Material.Wood)
	block(
		corn,
		"ScarecrowBody",
		Vector3.new(2, 3, 1),
		CFrame.new(-172, 7.4, 40),
		Color3.fromRGB(110, 80, 50),
		Enum.Material.Fabric
	)
	local sHead = block(
		corn,
		"ScarecrowHead",
		Vector3.new(1.8, 1.8, 1.8),
		CFrame.new(-172, 9.8, 40),
		Color3.fromRGB(200, 150, 70),
		Enum.Material.Fabric
	)
	sHead.Shape = Enum.PartType.Ball
	loot(markers, CFrame.new(-170, 0, 42), "weapons")
	loot(markers, CFrame.new(-160, 0, -60), "horror_room")
	-- the old pickup truck (extract)
	block(
		corn,
		"TruckBed",
		Vector3.new(7, 3, 9),
		CFrame.new(-178, 2.2, -164),
		Color3.fromRGB(110, 40, 30),
		Enum.Material.Metal
	)
	block(
		corn,
		"TruckCab",
		Vector3.new(7, 4, 5),
		CFrame.new(-178, 3.6, -157),
		Color3.fromRGB(120, 46, 34),
		Enum.Material.Metal
	)
	loot(markers, CFrame.new(-178, 3.7, -166), "storage")

	-- Hazard: a downed power line sparking in the street
	block(
		world,
		"BrokenPole",
		Vector3.new(0.8, 16, 0.8),
		CFrame.new(-22, 2, -62) * CFrame.Angles(0, 0, math.rad(70)),
		TRIM,
		Enum.Material.Wood
	)
	local spark = block(
		world,
		"Sparks",
		Vector3.new(1, 1, 1),
		CFrame.new(-28, 0.8, -62),
		Color3.fromRGB(140, 200, 255),
		Enum.Material.Neon
	)
	spark.CanCollide = false
	local sparkLight = Instance.new("PointLight")
	sparkLight.Color = Color3.fromRGB(140, 200, 255)
	sparkLight.Range = 12
	sparkLight.Parent = spark
	marker(
		markers,
		"EX_Hazard",
		CFrame.new(-28, 2, -62),
		Vector3.new(7, 4, 7),
		{ Damage = 15, HazardName = "Live wire" }
	)

	-- Markers: spawns, extracts, killer, patrol ---------------------------------------------
	for _, p in { Vector3.new(0, 3, -178), Vector3.new(-140, 3, -20), Vector3.new(150, 3, -85) } do
		marker(markers, "EX_RaidSpawn", CFrame.new(p), Vector3.new(4, 1, 4))
	end
	-- OT-208: rift points (docs/rift_points.md section 10), each both a drop and an exit. A
	-- 16 x 10 x 16 zone (invisible, no collision) over a thin opaque floor mark, so only the
	-- zones count as transparent parts. Positions are the listing's targets nudged onto flat
	-- floor and clear of patrol and mob points (rift_check).
	local riftSpots: { { id: string, name: string, x: number, z: number } } = {
		{ id = "elm_bus_stop", name = "Elm Street Bus Stop", x = 30, z = -180 },
		{ id = "cornfield_road", name = "Cornfield Road", x = -130, z = -30 },
		{ id = "carnival_lane", name = "Carnival Lane", x = 150, z = -85 },
	}
	for _, r in riftSpots do
		marker(
			markers,
			"EX_RiftPoint",
			CFrame.new(r.x, 5, r.z),
			Vector3.new(16, 10, 16),
			{ RiftId = r.id, RiftName = r.name }
		)
		local mark = Instance.new("Part")
		mark.Name = "Rift Floor Mark"
		mark.Anchored, mark.CanCollide, mark.CanQuery, mark.CanTouch, mark.CastShadow = true, false, false, false, false
		mark.Material = Enum.Material.SmoothPlastic
		mark.Color = Color3.fromRGB(150, 235, 225)
		mark.Size = Vector3.new(10, 0.1, 10)
		mark.CFrame = CFrame.new(r.x, 0.05, r.z)
		mark.Parent = world
	end
	-- Gremlins: outside the toy shop, behind the diner and around the carnival edge. The
	-- carnival points stay outside the Clown's 60-stud core and all points are away from raiders.
	-- OT-273 moved the two stacked carnival packs to the hardware store front and to Last
	-- Stop Gas in the outer ring.
	for _, p in
		{
			Vector3.new(-95, 3, -65),
			Vector3.new(-25, 3, -65),
			Vector3.new(40, 3, 75),
			Vector3.new(120, 3, -15),
			Vector3.new(215, 3, -50),
			Vector3.new(180, 3, 70),
			Vector3.new(100, 3, 95),
		}
	do
		marker(
			markers,
			"EX_MobSpawn",
			CFrame.new(p),
			Vector3.new(2, 1, 2),
			{ Mob = "gremlin", PackSize = 3, Radius = 25 }
		)
	end
	-- Hollowed Townsfolk: Main Street, the church yard and the cornfield edge; these avoid
	-- both killer lairs so the existing lineup remains readable. OT-273 moved three of them
	-- out: into the cornfield short of the Cornfield Truck, to the Old Drive-In and to the
	-- Water Tower.
	for _, p in
		{
			Vector3.new(-75, 3, 75),
			Vector3.new(35, 3, 0),
			Vector3.new(-35, 3, 0),
			Vector3.new(-125, 3, 75),
			Vector3.new(-130, 3, -150),
			Vector3.new(-70, 3, 205),
			Vector3.new(-110, 3, -205),
		}
	do
		marker(markers, "EX_MobSpawn", CFrame.new(p), Vector3.new(2, 1, 2), { Mob = "hollowed", Radius = 35 })
	end
	marker(markers, "EX_Extract", CFrame.new(190, 6, 0), Vector3.new(12, 12, 22), { ExtractName = "Town Limits" })
	marker(
		markers,
		"EX_Extract",
		CFrame.new(-178, 6, -164),
		Vector3.new(16, 12, 18),
		{ ExtractName = "Cornfield Truck", ExtractSeconds = 12 }
	)
	marker(
		markers,
		"EX_Extract",
		CFrame.new(190, 6, 120),
		Vector3.new(10, 12, 14),
		{ ExtractName = "Carnival Back Gate", ExtractSeconds = 8 }
	)
	-- Killer lineup (README "Killers"): the Masked Slasher hunts the whole town from the
	-- north end of Elm Street; the Clown owns the carnival; the Killer Doll owns the toy shop;
	-- the Butcher works the Starlite Diner back lot. Each spawn is 60+ studs from every raid
	-- spawn and 40+ from every extract (tested).
	marker(
		markers,
		"EX_KillerSpawn",
		CFrame.new(0, 3, 150),
		Vector3.new(4, 1, 4),
		{ Killer = "masked_slasher", TerritoryRadius = 200 }
	)
	-- The Clown: the open midway between the tents, in front of the Funhouse.
	marker(
		markers,
		"EX_KillerSpawn",
		CFrame.new(145, 3, 135),
		Vector3.new(4, 1, 4),
		{ Killer = "carnival_clown", TerritoryRadius = 60 }
	)
	for _, p in
		{
			Vector3.new(115, 3, 90), -- inside the entrance
			Vector3.new(170, 3, 85), -- past the ticket booth
			Vector3.new(185, 3, 100), -- by the back fence
			Vector3.new(165, 3, 130), -- between the tents
			Vector3.new(115, 3, 150), -- west fence, under the Ferris wheel's shadow
		}
	do
		marker(markers, "EX_PatrolPoint", CFrame.new(p), Vector3.new(2, 1, 2))
	end
	-- The Killer Doll: in the toy shop's middle aisle; it keeps to the shop and its sidewalk.
	marker(
		markers,
		"EX_KillerSpawn",
		toyCf * CFrame.new(4.5, 3, 0),
		Vector3.new(4, 1, 4),
		{ Killer = "killer_doll", TerritoryRadius = 40 }
	)
	for _, local_ in
		{
			Vector3.new(-4.5, 3, 6), -- back aisle
			Vector3.new(13, 3, 0), -- side aisle by the wall
			Vector3.new(0, 3, -7), -- behind the window display
		}
	do
		marker(markers, "EX_PatrolPoint", toyCf * CFrame.new(local_), Vector3.new(2, 1, 2))
	end
	for _, p in { Vector3.new(-60, 3, -20), Vector3.new(-80, 3, -20) } do -- the sidewalk out front
		marker(markers, "EX_PatrolPoint", CFrame.new(p), Vector3.new(2, 1, 2))
	end
	-- The Butcher: outdoors in the Starlite Diner back lot, behind the shell (it is 8.8
	-- studs tall, so never inside the diner). Territory 80 covers the diner, the back lot
	-- and a stretch of Main Street; not the data default 220, which would swallow the
	-- carnival and the toy shop (OT-150).
	marker(
		markers,
		"EX_KillerSpawn",
		CFrame.new(60, 3, 62),
		Vector3.new(4, 1, 4),
		{ Killer = "butcher", TerritoryRadius = 80 }
	)
	for _, p in
		{
			Vector3.new(44, 3, 70), -- west side of the back lot
			Vector3.new(60, 3, 78), -- back lot, behind the kitchen wall
			Vector3.new(76, 3, 70), -- east side of the back lot
		}
	do
		marker(markers, "EX_PatrolPoint", CFrame.new(p), Vector3.new(2, 1, 2))
	end
	for _, p in
		{
			Vector3.new(0, 3, 60),
			Vector3.new(-90, 3, 12),
			Vector3.new(90, 3, -12),
			Vector3.new(-40, 3, 205), -- OT-273: the Old Drive-In approach (was -110, 24)
			Vector3.new(60, 3, 30),
			Vector3.new(-60, 3, -28),
			Vector3.new(120, 3, -28),
			Vector3.new(0, 3, -90),
			Vector3.new(0, 3, -150),
			Vector3.new(126, 3, 95),
			Vector3.new(165, 3, 140),
			Vector3.new(-160, 3, 0),
			Vector3.new(-170, 3, -110),
			Vector3.new(30, 3, 120),
		}
	do
		marker(markers, "EX_PatrolPoint", CFrame.new(p), Vector3.new(2, 1, 2))
	end
	exteriorDressing(world, markers, houseSpots, CORE, CORE)

	-- OT-117: cover the three original searches that stood in the open. The
	-- markers keep their loot tables and are only moved under a roof.
	local function shelters()
		local group = Instance.new("Folder")
		group.Name = "Open Area Shelters"
		group.Parent = world

		local wood = Color3.fromRGB(86, 64, 49)
		local roof = Color3.fromRGB(56, 40, 36)
		local metal = Color3.fromRGB(78, 87, 91)

		local function part(
			parent: Instance,
			name: string,
			size: Vector3,
			cf: CFrame,
			color: Color3,
			material: Enum.Material,
			collide: boolean?
		)
			local p = Instance.new("Part")
			p.Name = name
			p.Size = size
			p.CFrame = cf
			p.Color = color
			p.Material = material
			p.Anchored = true
			p.CanCollide = collide ~= false
			p.TopSurface = Enum.SurfaceType.Smooth
			p.BottomSurface = Enum.SurfaceType.Smooth
			p.Parent = parent
			return p
		end

		local function shelter(
			name: string,
			origin: CFrame,
			width: number,
			depth: number,
			roofName: string,
			markerX: number,
			markerZ: number,
			markerY: number
		)
			local model = Instance.new("Model")
			model.Name = name
			model.Parent = group
			part(
				model,
				"Shelter Floor",
				Vector3.new(width, 0.3, depth),
				origin * CFrame.new(0, 0.55, 0),
				wood,
				Enum.Material.WoodPlanks
			)
			for _, x in { -width / 2 + 0.35, width / 2 - 0.35 } do
				for _, z in { -depth / 2 + 0.35, depth / 2 - 0.35 } do
					part(
						model,
						"Roof Post",
						Vector3.new(0.45, 6.2, 0.45),
						origin * CFrame.new(x, 3.85, z),
						wood,
						Enum.Material.Wood
					)
				end
			end
			part(
				model,
				roofName,
				Vector3.new(width + 0.8, 0.3, depth + 0.8),
				origin * CFrame.new(0, 7.15, 0),
				roof,
				Enum.Material.Slate
			)
			part(
				model,
				"Shelter Back",
				Vector3.new(width - 0.7, 3.6, 0.25),
				origin * CFrame.new(0, 2.5, depth / 2 - 0.2),
				metal,
				Enum.Material.CorrodedMetal
			)
			for _, x in { -width / 3, 0, width / 3 } do
				part(
					model,
					"Roof Rib",
					Vector3.new(0.12, 0.12, depth + 0.2),
					origin * CFrame.new(x, 7.35, 0),
					metal,
					Enum.Material.Metal,
					false
				)
			end
			for _, markerPart in markers:GetChildren() do
				if markerPart:IsA("BasePart") and markerPart:HasTag("EX_LootSpawn") then
					local position = markerPart.CFrame.Position
					if math.abs(position.X - markerX) < 0.02 and math.abs(position.Z - markerZ) < 0.02 then
						markerPart.CFrame = origin * CFrame.new(0, markerY, 0)
						markerPart.Parent = model
						return
					end
				end
			end
			error(`Missing original Slasher Town loot at {markerX}, {markerZ}`)
		end

		shelter("Cornfield Garden Shed", CFrame.new(-144, 0, 42), 8, 7, "Shelter Roof Garden Shed", -170, 42, 1.52)
		shelter("West Bus Shelter", CFrame.new(-144, 0, -60), 9, 7, "Shelter Roof Bus", -160, -60, 1.52)
		shelter("Carnival Game Stall", CFrame.new(140, 0, 64), 8, 7, "Shelter Roof Game Stall", 140, 80, 1.52)
	end
	shelters()
	outerRing(world, markers, sx, sz, CORE)

	-- OT-140 capture markers (server only): Attachments on the ground part, placed last so nothing
	-- above moves and no part is added. Two zones on open ground (the Main and Elm crossroads, the
	-- church yard) and the quest item at the carnival edge.
	local ground = world:FindFirstChild("Ground") :: any
	local function questMarker(tag: string, x: number, y: number, z: number, attrs: { [string]: any }?)
		local a = Instance.new("Attachment")
		a.Name = tag
		a.Position = ground.CFrame:PointToObjectSpace(Vector3.new(x, y, z))
		a:AddTag(tag)
		if attrs then
			for k, v in attrs do
				a:SetAttribute(k, v)
			end
		end
		a.Parent = ground
	end
	questMarker("EX_QuestZone", 0, 1, 0, { ZoneId = "crossroads", Radius = 10 })
	questMarker("EX_QuestZone", -102, 1, 76, { ZoneId = "church_yard", Radius = 8 })
	questMarker("EX_QuestItem", 100, 1.5, 60)

	-- OT-334: Forest Cabin joins Slasher Town as region 2 of Lantern's Rest. The region
	-- builder is src/map/regions/forest_cabin.luau, build(parent, origin, ctx). The offline
	-- tools and tests load this file on its own with no require, so its source is included
	-- here unchanged (the same approach as Rust Junction in Dust Creek) and called at the
	-- manifest origin.
	local buildForestCabin: (Instance, Vector3, any, Vector3?) -> ()
	do
		-- Forest Cabin as a standalone region builder for Lantern's Rest (horror Realm).
		-- Ported from the forest_cabin place build with coordinates relative to `origin`, the
		-- region module pattern of dust_creek/src/map/regions/rust_junction.luau: the whole
		-- 420 x 420 region (cabin, shed, campsite, bog, shelters, interiors and markers) is
		-- built under Regions/forest_cabin and can be moved by changing `origin`. It is not
		-- joined into Slasher Town yet. Rift point ids are prefixed with the region id.
		-- Primitives only; this builder creates no sound instances.
		-- Only uses Instance, Vector3, CFrame, Color3, Enum and math so tests can run it in Lune.

		local function fc_block(
			parent: Instance,
			name: string,
			size: Vector3,
			cf: CFrame,
			color: Color3,
			material: Enum.Material
		): Part
			local p = Instance.new("Part")
			p.Name = name
			p.Size = size
			p.CFrame = cf
			p.Color = color
			p.Material = material
			p.Anchored = true
			p.TopSurface = Enum.SurfaceType.Smooth
			p.BottomSurface = Enum.SurfaceType.Smooth
			p.Parent = parent
			return p
		end

		local function fc_marker(
			parent: Instance,
			tag: string,
			cf: CFrame,
			size: Vector3,
			attrs: { [string]: any }?
		): Part
			local p = Instance.new("Part")
			p.Name = tag
			p.Size = size
			p.CFrame = cf
			p.Anchored = true
			p.CanCollide = false
			-- OT-334: hidden point markers are built opaque; MapLoader hides them at load.
			local hiddenPoint = tag == "EX_RaidSpawn"
				or tag == "EX_LootSpawn"
				or tag == "EX_KillerSpawn"
				or tag == "EX_MobSpawn"
				or tag == "EX_PatrolPoint"
			p.Transparency = if hiddenPoint then 0 else 1
			p:AddTag(tag)
			if attrs then
				for k, v in attrs do
					p:SetAttribute(k, v)
				end
			end
			p.Parent = parent
			return p
		end

		local WOOD = Color3.fromRGB(92, 64, 44)
		local DARK_WOOD = Color3.fromRGB(60, 42, 30)
		local BARK = Color3.fromRGB(70, 52, 38)
		local PINE = Color3.fromRGB(30, 58, 36)
		local GROUND = Color3.fromRGB(46, 58, 38)

		-- All visible dressing is made from stock parts, never from imported assets.
		local PINE_TINTS = { Color3.fromRGB(38, 65, 45), Color3.fromRGB(51, 80, 54), Color3.fromRGB(60, 89, 62) }
		local LEAF_TINTS = { Color3.fromRGB(61, 89, 51), Color3.fromRGB(71, 95, 58), Color3.fromRGB(88, 108, 67) }
		local ROCK_TINTS = { Color3.fromRGB(78, 87, 84), Color3.fromRGB(91, 97, 90), Color3.fromRGB(66, 76, 77) }
		local TREE_SCALE = { 0.72, 1, 1.22 }
		local PATH_WIDTH = 8
		-- OT-269: the original 320 x 320 forest; everything outside it is the outer ring.
		local CORE_HALF = 160
		-- Outer-ring points of interest: centre and half extents (x, z) kept clear of trees.
		local OUTER_POIS = {
			{ name = "Standing Stones", x = 0, z = 188, hx = 15, hz = 15 },
			{ name = "Charcoal Kilns", x = -186, z = -30, hx = 16, hz = 16 },
			{ name = "Sawmill Ruin", x = -40, z = -188, hx = 17, hz = 13 },
		}
		local MOSS = Color3.fromRGB(74, 92, 52)
		local SOOT = Color3.fromRGB(58, 52, 48)
		local DARK_IRON = Color3.fromRGB(46, 46, 50)

		type Segment = { a: Vector3, b: Vector3 }
		type Protected = { cf: CFrame, half: Vector3 }
		type DressingOptions = {
			free: (number, number, number) -> boolean,
			rand: () -> number,
		}

		local function prop(
			parent: Instance,
			name: string,
			size: Vector3,
			cf: CFrame,
			color: Color3,
			material: Enum.Material,
			shape: Enum.PartType?,
			collides: boolean?,
			shadows: boolean?
		): Part
			local part = fc_block(parent, name, size, cf, color, material)
			part.Shape = shape or Enum.PartType.Block
			part.CanCollide = collides == true
			part.CanQuery = collides == true
			part.CanTouch = false
			part.CastShadow = shadows == true
			return part
		end

		local function pine(parent: Instance, x: number, z: number, scale: number, yaw: number, tint: Color3)
			local base = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
			local h = 8.8 * scale
			prop(
				parent,
				"PineTrunk",
				Vector3.new(h, 1.25 * scale, 1.25 * scale),
				base * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
				BARK,
				Enum.Material.Wood,
				Enum.PartType.Cylinder,
				true,
				h > 6
			)
			-- OT-334: two stacked bough tiers, matching the Slasher Town outer-ring pines.
			for i = 0, 1 do
				local w = (11 - i * 2.7) * scale
				local leaf = tint:Lerp(PINE_TINTS[3], i * 0.17)
				local layer = base * CFrame.new(0, (8.5 + i * 3.6) * scale, 0) * CFrame.Angles(0, i * 1.1, 0)
				prop(
					parent,
					"PineBough",
					Vector3.new(w, (7.7 - i * 0.8) * scale, w * 0.8),
					layer,
					leaf,
					Enum.Material.LeafyGrass,
					Enum.PartType.Wedge
				)
			end
		end

		local function birch(parent: Instance, x: number, z: number, scale: number, yaw: number, tint: Color3)
			local base = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
			local h = 13 * scale
			local bark = Color3.fromRGB(169, 160, 130)
			prop(
				parent,
				"BirchTrunk",
				Vector3.new(h, scale, scale),
				base * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
				bark,
				Enum.Material.Wood,
				Enum.PartType.Cylinder,
				true,
				h > 6
			)
			prop(
				parent,
				"BirchFork",
				Vector3.new(5 * scale, 0.6 * scale, 0.6 * scale),
				base * CFrame.new(1.2 * scale, 10.8 * scale, 0) * CFrame.Angles(0, 0, 0.96),
				bark,
				Enum.Material.Wood,
				Enum.PartType.Cylinder
			)
			for i = -1, 1 do
				prop(
					parent,
					"BirchCrown",
					Vector3.new(6.3, 5.7, 5.8) * scale,
					base * CFrame.new(i * 2.5 * scale, (13.3 - math.abs(i)) * scale, 0),
					tint,
					Enum.Material.LeafyGrass,
					Enum.PartType.Ball
				)
			end
		end

		local function trailNetwork(fc_root: Instance): { Segment }
			local folder = Instance.new("Folder")
			folder.Name = "Trails"
			folder.Parent = fc_root
			local routes = {
				{
					name = "Cabin",
					points = {
						{ -120, -130 },
						{ -108, -118 },
						{ -86, -98 },
						{ -65, -72 },
						{ -47, -53 },
						{ -18, -41 },
						{ -3, -22 },
						{ 0, -5 },
						{ 0, -1 },
					},
				},
				{ name = "SpawnSpur", points = { { -105, -135 }, { -102, -126 }, { -108, -118 } } },
				{
					name = "LoggingRoad",
					points = { { 0, -5 }, { 17, -8 }, { 36, -13 }, { 56, -4 }, { 79, 9 }, { 107, 24 } },
				},
				{
					name = "OldBridge",
					points = {
						{ 56, -4 },
						{ 71, -26 },
						{ 82, -57 },
						{ 89, -86 },
						{ 102, -105 },
						{ 118, -117 },
						{ 145, -120 },
					},
				},
				-- OT-269: spurs into the outer ring, appended so the original strips keep their heights.
				{ name = "StoneCircle", points = { { 96, 108 }, { 70, 128 }, { 40, 150 }, { 16, 168 }, { 4, 178 } } },
				{
					name = "Kilns",
					points = { { -65, -72 }, { -98, -62 }, { -130, -48 }, { -158, -38 }, { -172, -33 } },
				},
				{
					name = "Sawmill",
					points = { { -86, -98 }, { -78, -124 }, { -62, -150 }, { -48, -170 }, { -42, -178 } },
				},
			}
			local segments: { Segment } = {}
			local shades = { Color3.fromRGB(79, 73, 59), Color3.fromRGB(78, 72, 58), Color3.fromRGB(80, 74, 59) }
			for _, route in routes do
				for i = 2, #route.points do
					local first, last = route.points[i - 1], route.points[i]
					-- Offset neighboring strips vertically by a hair to avoid flicker at elbows.
					local y = 0.055 + (#segments + 1) * 0.0007
					local a, b = Vector3.new(first[1], y, first[2]), Vector3.new(last[1], y, last[2])
					table.insert(segments, { a = a, b = b })
					local width = PATH_WIDTH
					local jointOverlap = if i == #route.points and route.name == "Cabin" then 0 else width / 2
					local strip = prop(
						folder,
						route.name .. "Trail",
						Vector3.new(width, 0.065, (b - a).Magnitude + jointOverlap),
						CFrame.lookAt((a + b) / 2, b),
						shades[(i - 2) % #shades + 1],
						Enum.Material.Ground
					)
					strip:SetAttribute("TrailStart", a)
					strip:SetAttribute("TrailEnd", b)
				end
			end
			return segments
		end

		local function pointDistanceSquared(x: number, z: number, segment: Segment): number
			local dx, dz = segment.b.X - segment.a.X, segment.b.Z - segment.a.Z
			local t = math.clamp(((x - segment.a.X) * dx + (z - segment.a.Z) * dz) / (dx * dx + dz * dz), 0, 1)
			return (x - segment.a.X - t * dx) ^ 2 + (z - segment.a.Z - t * dz) ^ 2
		end

		local function forestOptions(
			fc_markers: Folder,
			halfX: number,
			halfZ: number,
			trails: { Segment }
		): DressingOptions
			local protected: { Protected } = {}
			for _, inst in fc_markers:GetChildren() do
				if inst:IsA("BasePart") then
					table.insert(protected, { cf = inst.CFrame, half = inst.Size / 2 })
				end
			end
			local fc_seed = 6147
			local function fc_rand(): number
				fc_seed = (fc_seed * 48271) % 2147483647
				return fc_seed / 2147483647
			end

			local function free(x: number, z: number, radius: number): boolean
				if math.abs(x) + radius >= halfX - 1 or math.abs(z) + radius >= halfZ - 1 then
					return false
				end
				-- Keep the full logging road and approaches, cabin, shed, campsite and bog clear.
				for _, r in
					{
						{ 107, 0, 12, halfZ },
						{ 0, 10, 18, 15 },
						{ -28, -24, 9, 8 },
						{ 29, -34, 11, 11 },
						{ -100, 100, 21, 16 },
						{ 150, -120, 6, 16 },
						{ OUTER_POIS[1].x, OUTER_POIS[1].z, OUTER_POIS[1].hx, OUTER_POIS[1].hz },
						{ OUTER_POIS[2].x, OUTER_POIS[2].z, OUTER_POIS[2].hx, OUTER_POIS[2].hz },
						{ OUTER_POIS[3].x, OUTER_POIS[3].z, OUTER_POIS[3].hx, OUTER_POIS[3].hz },
					}
				do
					if math.abs(x - r[1]) < r[3] + radius and math.abs(z - r[2]) < r[4] + radius then
						return false
					end
				end
				for _, zone in protected do
					local p = zone.cf:PointToObjectSpace(Vector3.new(x, zone.cf.Position.Y, z))
					local dx = math.max(0, math.abs(p.X) - zone.half.X)
					local dz = math.max(0, math.abs(p.Z) - zone.half.Z)
					if dx * dx + dz * dz < (radius + 4) ^ 2 then
						return false
					end
				end
				for _, segment in trails do
					if pointDistanceSquared(x, z, segment) < (PATH_WIDTH / 2 + radius + 2) ^ 2 then
						return false
					end
				end
				return true
			end
			return { free = free, rand = fc_rand }
		end

		local function landmarks(parent: Folder, options: DressingOptions)
			-- A firewood stack by the shed, with individual logs that read from the path.
			if options.free(-47, -17, 5) then
				for row = 0, 2 do
					for column = 0, 3 - row do
						prop(
							parent,
							"WoodpileLog",
							Vector3.new(5, 0.74, 0.74),
							CFrame.new(-47, 0.45 + row * 0.65, -18.6 + column * 1.0 + row * 0.45)
								* CFrame.Angles(0, 0.14, 0),
							WOOD,
							Enum.Material.Wood,
							Enum.PartType.Cylinder,
							true
						)
					end
				end
			end
			if options.free(-57, -33, 4.2) then
				local origin = CFrame.new(-57, 0, -33) * CFrame.Angles(0, -0.3, 0)
				for _, side in { -1, 1 } do
					prop(
						parent,
						"OuthouseWall",
						Vector3.new(0.25, 5.9, 3.8),
						origin * CFrame.new(side * 1.8, 2.95, 0),
						WOOD,
						Enum.Material.WoodPlanks,
						nil,
						true
					)
				end
				prop(
					parent,
					"OuthouseBack",
					Vector3.new(3.6, 5.9, 0.25),
					origin * CFrame.new(0, 2.95, 1.8),
					WOOD,
					Enum.Material.WoodPlanks,
					nil,
					true
				)
				prop(
					parent,
					"OuthouseDoor",
					Vector3.new(3.5, 5.5, 0.22),
					origin * CFrame.new(0, 2.75, -1.78),
					DARK_WOOD,
					Enum.Material.WoodPlanks,
					nil,
					true
				)
				prop(
					parent,
					"OuthouseRoof",
					Vector3.new(4.7, 0.3, 4.7),
					origin * CFrame.new(0, 5.9, 0) * CFrame.Angles(0.11, 0, 0),
					DARK_WOOD,
					Enum.Material.WoodPlanks,
					nil,
					true
				)
			end
			if options.free(141, -87, 7) then
				-- An old rowboat hauled onto the grass, outside the extract landing.
				local boat = CFrame.new(141, 0.7, -87) * CFrame.Angles(0, 0.68, 0.13)
				prop(parent, "RowboatKeel", Vector3.new(2.8, 0.35, 9.8), boat, DARK_WOOD, Enum.Material.WoodPlanks)
				for _, side in { -1, 1 } do
					prop(
						parent,
						"RowboatRail",
						Vector3.new(0.34, 1.05, 7.6),
						boat * CFrame.new(side * 1.45, 0.4, 0) * CFrame.Angles(0, 0, -side * 0.25),
						WOOD,
						Enum.Material.WoodPlanks
					)
					for _, tip in { -1, 1 } do
						prop(
							parent,
							"RowboatEnd",
							Vector3.new(0.3, 0.9, 2.6),
							boat * CFrame.new(side * 0.77, 0.4, tip * 4.5) * CFrame.Angles(0, -side * tip * 0.63, 0),
							WOOD,
							Enum.Material.WoodPlanks
						)
					end
				end
				for _, z in { -2.5, 1.4 } do
					prop(
						parent,
						"RowboatSeat",
						Vector3.new(3, 0.2, 0.62),
						boat * CFrame.new(0, 0.68, z),
						DARK_WOOD,
						Enum.Material.WoodPlanks
					)
				end
			end
		end

		-- Low undergrowth for one grid cell: a boulder, a stump with a fallen log, or a bush with fronds.
		-- `mossy` (outer ring only) adds a moss cap to boulders; the original pass never sets it.
		local function undergrowth(
			foliage: Folder,
			x: number,
			z: number,
			yaw: number,
			variant: number,
			tone: number,
			mossy: boolean
		)
			local base = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
			if variant < 0.12 then
				prop(
					foliage,
					"Boulder",
					Vector3.new(5.8, 2.8, 3.7),
					base * CFrame.new(0, 0.95, 0),
					ROCK_TINTS[tone],
					Enum.Material.Slate,
					Enum.PartType.Ball,
					true
				)
				prop(
					foliage,
					"RockFragment",
					Vector3.new(2.2, 1, 1.6),
					base * CFrame.new(2.7, 0.34, 0.6),
					ROCK_TINTS[tone],
					Enum.Material.Rock,
					Enum.PartType.Ball,
					true
				)
				if mossy then
					prop(
						foliage,
						"MossCap",
						Vector3.new(3.6, 0.5, 2.4),
						base * CFrame.new(0, 2.2, 0),
						MOSS,
						Enum.Material.LeafyGrass,
						Enum.PartType.Ball
					)
				end
			elseif variant < 0.23 then
				local stump = base * CFrame.new(-2.1, 0.48, 0) * CFrame.Angles(0, 0, math.pi / 2)
				prop(foliage, "Stump", Vector3.new(0.96, 2, 2), stump, BARK, Enum.Material.Wood, Enum.PartType.Cylinder)
				prop(
					foliage,
					"StumpCut",
					Vector3.new(0.08, 1.7, 1.7),
					stump * CFrame.new(0.5, 0, 0),
					Color3.fromRGB(151, 108, 70),
					Enum.Material.Wood,
					Enum.PartType.Cylinder
				)
				prop(
					foliage,
					"FallenLog",
					Vector3.new(5.4, 1.1, 1.1),
					base * CFrame.new(0.3, 0.48, 1.6),
					WOOD,
					Enum.Material.Wood,
					Enum.PartType.Cylinder,
					true
				)
			else
				prop(
					foliage,
					"Bush",
					Vector3.new(3.2, 1.7, 2.8),
					base * CFrame.new(0, 0.59, 0),
					LEAF_TINTS[tone],
					Enum.Material.LeafyGrass,
					Enum.PartType.Ball
				)
				-- Two fronds on each side form a low layered silhouette without collision.
				for i = 1, 4 do
					local leaf = base * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 0.39, 1.38)
					prop(
						foliage,
						"FernFrond",
						Vector3.new(0.8, 0.38, 2.25),
						leaf * CFrame.Angles(-0.24, 0, 0),
						LEAF_TINTS[(tone + i) % #LEAF_TINTS + 1],
						Enum.Material.LeafyGrass,
						Enum.PartType.Ball
					)
				end
			end
		end

		-- OT-269: a dead, bare pine (deadfall in waiting) for the outer ring's wilder edge.
		local function snag(parent: Instance, x: number, z: number, scale: number, yaw: number)
			local base = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
			local h = 10 * scale
			local grey = Color3.fromRGB(104, 98, 90)
			prop(
				parent,
				"SnagTrunk",
				Vector3.new(h, 1.1 * scale, 1.1 * scale),
				base * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.pi / 2 + 0.06),
				grey,
				Enum.Material.Wood,
				Enum.PartType.Cylinder,
				true,
				h > 6
			)
			prop(
				parent,
				"SnagBranch",
				Vector3.new(4 * scale, 0.45 * scale, 0.45 * scale),
				base * CFrame.new(1.3 * scale, h * 0.72, 0) * CFrame.Angles(0, 0, 0.7),
				grey,
				Enum.Material.Wood,
				Enum.PartType.Cylinder
			)
		end

		-- OT-269: the outer ring's points of interest, trail signs and lantern posts. Everything is
		-- stock primitives with no lights, Neon or transparency. Returns the trail-furniture spots so
		-- the forest pass keeps trees off them.
		local function outerLand(fc_world: Folder, options: DressingOptions): { { number } }
			local group = Instance.new("Folder")
			group.Name = "Outer Land"
			group.Parent = fc_world
			local function poi(index: number): (Folder, CFrame)
				local spec = OUTER_POIS[index]
				local f = Instance.new("Folder")
				f.Name = spec.name
				f:SetAttribute("PointOfInterest", spec.name)
				f:SetAttribute("Centre", Vector3.new(spec.x, 0, spec.z))
				f.Parent = group
				return f, CFrame.new(spec.x, 0, spec.z)
			end

			-- Standing Stones (north): a broken ring of mossy stones around a cairn, open to the south
			-- where the trail arrives.
			local stones, at = poi(1)
			for k = 0, 7 do
				local a = math.pi / 8 + k * math.pi / 4
				if math.sin(a) > -0.9 then
					local h = 5.4 + (k * 3 % 5) * 0.8
					local tint = ROCK_TINTS[k % #ROCK_TINTS + 1]
					local spot = at
						* CFrame.new(math.cos(a) * 9, 0, math.sin(a) * 9)
						* CFrame.Angles(0, -a, 0)
						* CFrame.Angles(0, 0, (k % 3 - 1) * 0.07)
					prop(
						stones,
						"Standing Stone",
						Vector3.new(2.4, h, 1.6),
						spot * CFrame.new(0, h / 2 - 0.3, 0),
						tint,
						Enum.Material.Slate,
						nil,
						true,
						true
					)
					prop(
						stones,
						"Stone Moss",
						Vector3.new(2.5, 0.35, 1.7),
						spot * CFrame.new(0, h - 0.25, 0),
						MOSS,
						Enum.Material.LeafyGrass
					)
				end
			end
			prop(
				stones,
				"Fallen Stone",
				Vector3.new(6, 1.6, 2.4),
				at * CFrame.new(13.5, 0.7, 3) * CFrame.Angles(0, 0.4, 0.05),
				ROCK_TINTS[2],
				Enum.Material.Slate,
				nil,
				true
			)
			for i, c in { { 3.2, 0.8 }, { 2.4, 2.3 }, { 1.5, 3.5 } } do
				prop(
					stones,
					"Cairn Stone",
					Vector3.new(c[1], c[1] * 0.6, c[1]),
					at * CFrame.new(0, c[2], 0) * CFrame.Angles(0, i * 0.9, 0),
					ROCK_TINTS[i],
					Enum.Material.Rock,
					nil,
					i == 1
				)
			end

			-- Charcoal Kilns (west): two soot-dark domed kilns facing the trail, with a log stack
			-- between them, a charcoal heap and a leaning rake.
			local kilns, kat = poi(2)
			for _, dz in { -8, 10 } do
				local k = kat * CFrame.new(-4, 0, dz)
				prop(
					kilns,
					"Kiln Body",
					Vector3.new(6, 9, 9),
					k * CFrame.new(0, 3, 0) * CFrame.Angles(0, 0, math.pi / 2),
					SOOT,
					Enum.Material.Brick,
					Enum.PartType.Cylinder,
					true,
					true
				)
				prop(
					kilns,
					"Kiln Dome",
					Vector3.new(9, 9, 9),
					k * CFrame.new(0, 6, 0),
					SOOT,
					Enum.Material.Brick,
					Enum.PartType.Ball,
					true,
					true
				)
				prop(
					kilns,
					"Kiln Band",
					Vector3.new(0.5, 9.3, 9.3),
					k * CFrame.new(0, 5.8, 0) * CFrame.Angles(0, 0, math.pi / 2),
					DARK_IRON,
					Enum.Material.Metal,
					Enum.PartType.Cylinder
				)
				prop(
					kilns,
					"Kiln Mouth",
					Vector3.new(0.4, 3.2, 2.6),
					k * CFrame.new(4.45, 1.6, 0),
					Color3.fromRGB(24, 22, 22),
					Enum.Material.Slate
				)
				prop(
					kilns,
					"Kiln Chimney",
					Vector3.new(3, 0.9, 0.9),
					k * CFrame.new(0, 11, 0) * CFrame.Angles(0, 0, math.pi / 2),
					SOOT,
					Enum.Material.Brick,
					Enum.PartType.Cylinder
				)
			end
			for row = 0, 2 do
				for column = 0, 2 - row do
					prop(
						kilns,
						"Kiln Log",
						Vector3.new(5, 0.8, 0.8),
						kat * CFrame.new(-4, 0.45 + row * 0.7, -1.2 + column * 0.95 + row * 0.47),
						WOOD,
						Enum.Material.Wood,
						Enum.PartType.Cylinder,
						true
					)
				end
			end
			prop(
				kilns,
				"Charcoal Heap",
				Vector3.new(3.4, 3.4, 3.4),
				kat * CFrame.new(5, 0.4, -12),
				Color3.fromRGB(30, 30, 32),
				Enum.Material.Slate,
				Enum.PartType.Ball
			)
			prop(
				kilns,
				"Rake Handle",
				Vector3.new(0.25, 5.5, 0.25),
				kat * CFrame.new(5, 2.6, 12) * CFrame.Angles(0, 0, 0.35),
				WOOD,
				Enum.Material.Wood
			)
			prop(
				kilns,
				"Rake Head",
				Vector3.new(0.3, 0.3, 2),
				kat * CFrame.new(5.95, 0.2, 12),
				DARK_IRON,
				Enum.Material.Metal
			)

			-- Sawmill Ruin (south): a cobbled floor with a half-fallen roof, a rusted blade in its saw
			-- table, a log carriage, a plank stack and a sawdust heap.
			local mill, mat = poi(3)
			local floorTop = 1
			prop(
				mill,
				"Mill Floor",
				Vector3.new(24, floorTop, 14),
				mat * CFrame.new(0, floorTop / 2, 0),
				Color3.fromRGB(96, 94, 88),
				Enum.Material.Cobblestone,
				nil,
				true
			)
			for _, p in { { -11, -6, 9 }, { -11, 6, 9 }, { 11, -6, 4.5 }, { 11, 6, 4.5 } } do
				prop(
					mill,
					"Mill Post",
					Vector3.new(1, p[3], 1),
					mat * CFrame.new(p[1], floorTop + p[3] / 2, p[2]),
					DARK_WOOD,
					Enum.Material.WoodPlanks,
					nil,
					true,
					true
				)
			end
			prop(
				mill,
				"Mill Roof",
				Vector3.new(13, 0.5, 15),
				mat * CFrame.new(-5.5, floorTop + 9.1, 0) * CFrame.Angles(0, 0, -0.1),
				PINE_TINTS[1]:Lerp(DARK_WOOD, 0.6),
				Enum.Material.WoodPlanks,
				nil,
				false,
				true
			)
			prop(
				mill,
				"Fallen Roof",
				Vector3.new(9, 0.5, 13),
				mat * CFrame.new(6.5, floorTop + 1.6, 0.5) * CFrame.Angles(0.04, 0.1, 0.32),
				DARK_WOOD,
				Enum.Material.WoodPlanks
			)
			prop(
				mill,
				"Saw Table",
				Vector3.new(2, 2, 10),
				mat * CFrame.new(2, floorTop + 1, -1),
				WOOD,
				Enum.Material.WoodPlanks,
				nil,
				true
			)
			prop(
				mill,
				"Saw Blade",
				Vector3.new(0.2, 6, 6),
				mat * CFrame.new(2, floorTop + 2.6, -1),
				Color3.fromRGB(122, 98, 84),
				Enum.Material.CorrodedMetal,
				Enum.PartType.Cylinder
			)
			for _, dx in { -1.3, 1.3 } do
				prop(
					mill,
					"Carriage Log",
					Vector3.new(10, 2, 2),
					mat * CFrame.new(-5 + dx, floorTop + 1, -1) * CFrame.Angles(0, math.pi / 2, 0),
					BARK,
					Enum.Material.Wood,
					Enum.PartType.Cylinder,
					true
				)
			end
			for i = 0, 3 do
				prop(
					mill,
					"Plank Stack",
					Vector3.new(8, 0.3, 1.2),
					mat * CFrame.new(-4, floorTop + 0.15 + i * 0.32, 5) * CFrame.Angles(0, (i % 2) * 0.05, 0),
					WOOD,
					Enum.Material.WoodPlanks,
					nil,
					i == 0
				)
			end
			prop(
				mill,
				"Sawdust Heap",
				Vector3.new(3, 3, 3),
				mat * CFrame.new(8, floorTop - 0.4, 4.5),
				Color3.fromRGB(176, 150, 112),
				Enum.Material.Sand,
				Enum.PartType.Ball
			)

			-- Trail furniture: a fingerpost where each spur leaves the old network, and a lantern post
			-- beside every later stretch. Lanterns are dark iron and amber plastic: no light, no Neon.
			local spots: { { number } } = {}
			local spurs = {
				{ { 96, 108 }, { 70, 128 }, { 40, 150 }, { 16, 168 }, { 4, 178 } },
				{ { -65, -72 }, { -98, -62 }, { -130, -48 }, { -158, -38 }, { -172, -33 } },
				{ { -86, -98 }, { -78, -124 }, { -62, -150 }, { -48, -170 }, { -42, -178 } },
			}
			local furniture = Instance.new("Folder")
			furniture.Name = "Trail Furniture"
			furniture.Parent = group
			for _, points in spurs do
				for i = 2, #points - 1 do
					local a = Vector3.new(points[i - 1][1], 0, points[i - 1][2])
					local b = Vector3.new(points[i][1], 0, points[i][2])
					local dir = (b - a).Unit
					local side = Vector3.new(-dir.Z, 0, dir.X) * (if i % 2 == 0 then 8 else -8)
					local along = if i == 2 then a + dir * 10 else (a + b) / 2
					local p = along + side
					if not options.free(p.X, p.Z, 1.2) then
						-- Another trail is close on that side: use the other verge.
						side = -side
						p = along + side
					end
					if options.free(p.X, p.Z, 1.2) then
						table.insert(spots, { p.X, p.Z, 1.2 })
						-- `base` faces the trail, so the lantern hangs out over its edge.
						local base = CFrame.lookAt(p, p - side)
						prop(
							furniture,
							"Lantern Post",
							Vector3.new(0.5, 7, 0.5),
							base * CFrame.new(0, 3.5, 0),
							DARK_WOOD,
							Enum.Material.WoodPlanks,
							nil,
							true
						)
						if i == 2 then
							-- The fingerpost: a board with a pointed end aimed down the spur.
							local fc_sign = CFrame.lookAt(p, p + dir)
							prop(
								furniture,
								"Sign Board",
								Vector3.new(0.2, 0.9, 3.4),
								fc_sign * CFrame.new(0, 5.6, -1.5),
								WOOD,
								Enum.Material.WoodPlanks
							)
							prop(
								furniture,
								"Sign Point",
								Vector3.new(0.2, 0.9, 0.9),
								fc_sign * CFrame.new(0, 5.6, -3.65) * CFrame.Angles(0, math.pi, 0),
								WOOD,
								Enum.Material.WoodPlanks,
								Enum.PartType.Wedge
							)
						end
						prop(
							furniture,
							"Lantern Arm",
							Vector3.new(0.25, 0.25, 1.4),
							base * CFrame.new(0, 6.6, -0.7),
							DARK_IRON,
							Enum.Material.Metal
						)
						prop(
							furniture,
							"Lantern Cap",
							Vector3.new(0.9, 0.25, 0.9),
							base * CFrame.new(0, 6.25, -1.35),
							DARK_IRON,
							Enum.Material.Metal
						)
						prop(
							furniture,
							"Lantern Glass",
							Vector3.new(0.6, 0.8, 0.6),
							base * CFrame.new(0, 5.75, -1.35),
							Color3.fromRGB(214, 160, 82),
							Enum.Material.SmoothPlastic
						)
					end
				end
			end
			return spots
		end

		local function buildForest(fc_world: Folder, fc_markers: Folder, halfX: number, halfZ: number)
			local trails = trailNetwork(fc_world)
			local options = forestOptions(fc_markers, halfX, halfZ, trails)
			local fc_rand = options.rand
			local foliage = Instance.new("Folder")
			foliage.Name = "ForestDressing"
			foliage.Parent = fc_world
			local accents = Instance.new("Folder")
			accents.Name = "ForestLandmarks"
			accents.Parent = fc_world
			landmarks(accents, options)
			local keepClear = { { -47, -17, 5 }, { -57, -33, 4.2 }, { 141, -87, 7 } }
			for _, spot in outerLand(fc_world, options) do
				table.insert(keepClear, spot)
			end

			local function free(x: number, z: number, radius: number): boolean
				-- Leave a little air around the hand-placed scene props as well as the trails.
				for _, spot in keepClear do
					if (x - spot[1]) ^ 2 + (z - spot[2]) ^ 2 < (radius + spot[3] + 1) ^ 2 then
						return false
					end
				end
				return options.free(x, z, radius)
			end

			for gx = -146, 146, 15 do
				for gz = -146, 146, 15 do
					local x, z = gx + (fc_rand() - 0.5) * 8, gz + (fc_rand() - 0.5) * 8
					local scale = TREE_SCALE[math.floor(fc_rand() * #TREE_SCALE) + 1]
					local tint = math.floor(fc_rand() * #PINE_TINTS) + 1
					local yaw, variant = fc_rand() * 2 * math.pi, fc_rand()
					-- The cabin clearing reads as open space, not another wall of trees.
					if (math.abs(x) >= 40 or math.abs(z) >= 42 or variant > 0.84) and free(x, z, 8.8 * scale) then
						if variant < 0.22 then
							birch(foliage, x, z, scale, yaw, LEAF_TINTS[tint])
						else
							pine(foliage, x, z, scale, yaw, PINE_TINTS[tint])
						end
					end
				end
			end

			for gx = -139, 143, 18 do
				for gz = -139, 143, 18 do
					local x, z = gx + (fc_rand() - 0.5) * 7, gz + (fc_rand() - 0.5) * 7
					local yaw, variant = fc_rand() * 2 * math.pi, fc_rand()
					local tone = math.floor(fc_rand() * #LEAF_TINTS) + 1
					if free(x, z, 5.1) and variant < 0.91 then
						undergrowth(foliage, x, z, yaw, variant, tone, false)
					end
				end
			end

			-- OT-269: the outer ring (outside the original 320 x 320). Runs after the original passes, so
			-- their random sequence and layout are unchanged. Sparser than the core so the larger map
			-- stays inside the part budget, with taller pines, dead snags and mossy boulders at the edge.
			local RING_SCALE = { 0.72, 1, 1.22, 1.4 }
			for gx = -204, 204, 19 do
				for gz = -204, 204, 19 do
					local x, z = gx + (fc_rand() - 0.5) * 8, gz + (fc_rand() - 0.5) * 8
					local scale = RING_SCALE[math.floor(fc_rand() * #RING_SCALE) + 1]
					local tint = math.floor(fc_rand() * #PINE_TINTS) + 1
					local yaw, variant = fc_rand() * 2 * math.pi, fc_rand()
					local outside = math.max(math.abs(x), math.abs(z)) >= CORE_HALF
					if outside and variant < 0.8 and free(x, z, 8.8 * scale) then
						if variant < 0.12 then
							birch(foliage, x, z, scale, yaw, LEAF_TINTS[tint])
						elseif variant < 0.24 then
							snag(foliage, x, z, scale, yaw)
						else
							pine(foliage, x, z, scale, yaw, PINE_TINTS[tint])
						end
					end
				end
			end
			for gx = -201, 201, 28 do
				for gz = -201, 201, 28 do
					local x, z = gx + (fc_rand() - 0.5) * 9, gz + (fc_rand() - 0.5) * 9
					local yaw, variant = fc_rand() * 2 * math.pi, fc_rand()
					local tone = math.floor(fc_rand() * #LEAF_TINTS) + 1
					local outside = math.max(math.abs(x), math.abs(z)) >= CORE_HALF
					if outside and variant < 0.9 and free(x, z, 5.1) then
						-- Weighted toward boulders and deadfall at the wild edge.
						undergrowth(foliage, x, z, yaw, variant * 0.5, tone, true)
					end
				end
			end

			-- The cabin's only warm window uses Neon geometry, not a second light.
			prop(
				accents,
				"WarmCabinWindow",
				Vector3.new(0.12, 2.6, 2.1),
				CFrame.new(15.56, 6.7, 18.8),
				Color3.fromRGB(225, 153, 82),
				Enum.Material.Neon
			)
		end

		-- A box room with a door gap on the -Z wall.
		local function room(parent: Instance, name: string, cx: number, cz: number, w: number, d: number, h: number)
			local f = Instance.new("Folder")
			f.Name = name
			f.Parent = parent
			local t = 1
			fc_block(f, "Floor", Vector3.new(w, 0.6, d), CFrame.new(cx, 0.3, cz), DARK_WOOD, Enum.Material.WoodPlanks)
			fc_block(
				f,
				"Roof",
				Vector3.new(w + 2, 0.8, d + 2),
				CFrame.new(cx, h + 0.4, cz),
				if name == "Shed" then PINE_TINTS[1] else DARK_WOOD,
				Enum.Material.WoodPlanks
			)
			fc_block(f, "WallN", Vector3.new(w, h, t), CFrame.new(cx, h / 2, cz + d / 2), WOOD, Enum.Material.Wood)
			fc_block(f, "WallE", Vector3.new(t, h, d), CFrame.new(cx + w / 2, h / 2, cz), WOOD, Enum.Material.Wood)
			fc_block(f, "WallW", Vector3.new(t, h, d), CFrame.new(cx - w / 2, h / 2, cz), WOOD, Enum.Material.Wood)
			local door = 6
			local side = (w - door) / 2
			fc_block(
				f,
				"WallS1",
				Vector3.new(side, h, t),
				CFrame.new(cx - door / 2 - side / 2, h / 2, cz - d / 2),
				WOOD,
				Enum.Material.Wood
			)
			fc_block(
				f,
				"WallS2",
				Vector3.new(side, h, t),
				CFrame.new(cx + door / 2 + side / 2, h / 2, cz - d / 2),
				WOOD,
				Enum.Material.Wood
			)
			fc_block(
				f,
				"Lintel",
				Vector3.new(door, h - 8, t),
				CFrame.new(cx, 8 + (h - 8) / 2, cz - d / 2),
				WOOD,
				Enum.Material.Wood
			)
			return f
		end

		local LINEN = Color3.fromRGB(173, 156, 124)
		local MOSS_CLOTH = Color3.fromRGB(108, 121, 91)
		local CLAY = Color3.fromRGB(155, 109, 72)
		local IRON = Color3.fromRGB(81, 83, 77)
		local PINE_WOOD = Color3.fromRGB(126, 99, 65)

		local function furnishing(
			parent: Instance,
			name: string,
			size: Vector3,
			at: Vector3,
			color: Color3,
			mat: Enum.Material,
			solid: boolean?
		): Part
			return prop(parent, name, size, CFrame.new(at), color, mat, nil, solid)
		end

		local function plank(
			parent: Instance,
			name: string,
			x: number,
			y: number,
			z: number,
			w: number,
			h: number,
			d: number
		)
			furnishing(parent, name, Vector3.new(w, h, d), Vector3.new(x, y, z), PINE_WOOD, Enum.Material.Wood, true)
		end

		local function trestle(parent: Instance, name: string, x: number, z: number, width: number, depth: number)
			plank(parent, name .. "Top", x, 3.05, z, width, 0.3, depth)
			for _, dx in { -1, 1 } do
				plank(parent, name .. "Trestle", x + dx * (width / 2 - 0.46), 1.75, z, 0.38, 2.3, depth * 0.72)
			end
		end

		local function tin(
			parent: Instance,
			name: string,
			x: number,
			y: number,
			z: number,
			radius: number,
			height: number,
			color: Color3
		)
			prop(
				parent,
				name,
				Vector3.new(height, radius * 2, radius * 2),
				CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.pi / 2),
				color,
				Enum.Material.Metal,
				Enum.PartType.Cylinder
			)
		end

		local function cabinInterior(cabin: Folder)
			local f = Instance.new("Folder")
			f.Name = "Interior Details"
			f.Parent = cabin
			-- Lay the runner short of both the exterior threshold and the cross aisle.
			furnishing(
				f,
				"EntryRunner",
				Vector3.new(3.8, 0.055, 5.1),
				Vector3.new(0, 0.635, 3.65),
				MOSS_CLOTH,
				Enum.Material.Fabric
			)
			for _, z in { 1.45, 5.84 } do
				furnishing(
					f,
					"WovenStripe",
					Vector3.new(3.5, 0.02, 0.13),
					Vector3.new(0, 0.665, z),
					LINEN,
					Enum.Material.Fabric
				)
			end
			plank(f, "BunkFrame", -10.7, 1.11, 16.5, 4.75, 1.02, 6.05)
			plank(f, "BunkHeadboard", -10.7, 1.9, 19.5, 4.9, 2.6, 0.35)
			furnishing(
				f,
				"Mattress",
				Vector3.new(4.5, 0.52, 5.75),
				Vector3.new(-10.7, 1.88, 16.4),
				LINEN,
				Enum.Material.Fabric
			)
			furnishing(
				f,
				"FoldedQuilt",
				Vector3.new(4.52, 0.16, 3.72),
				Vector3.new(-10.7, 2.21, 15.63),
				MOSS_CLOTH,
				Enum.Material.Fabric
			)
			furnishing(
				f,
				"QuiltBand",
				Vector3.new(4.53, 0.03, 0.26),
				Vector3.new(-10.7, 2.3, 15.1),
				LINEN,
				Enum.Material.Fabric
			)
			for _, x in { -11.72, -9.68 } do
				furnishing(
					f,
					"Pillow",
					Vector3.new(1.5, 0.29, 0.96),
					Vector3.new(x, 2.285, 18.65),
					LINEN,
					Enum.Material.Fabric
				)
			end
			plank(f, "WardrobeBody", -13.3, 3.38, 9.7, 1.8, 5.56, 3.05)
			plank(f, "WardrobeTop", -13.3, 6.22, 9.7, 1.94, 0.16, 3.17)
			for _, z in { 9.29, 10.11 } do
				furnishing(
					f,
					"WardrobePull",
					Vector3.new(0.16, 0.42, 0.15),
					Vector3.new(-12.32, 3.45, z),
					IRON,
					Enum.Material.Metal
				)
			end

			-- Dining runs along the west wall rather than jutting into the entry aisle.
			trestle(f, "CabinTable", -12.65, 6.55, 3.05, 3.05)
			for _, z in { 4.05, 9.05 } do
				plank(f, "ChairSeat", -11.35, 1.74, z, 1.63, 0.34, 1.48)
				for _, x in { -11.93, -10.77 } do
					plank(f, "ChairSide", x, 1.085, z, 0.22, 0.97, 1.14)
				end
				local rear = if z < 6.55 then -0.62 else 0.62
				plank(f, "ChairBack", -11.35, 2.46, z + rear, 1.54, 1.42, 0.18)
			end
			furnishing(
				f,
				"TableCloth",
				Vector3.new(0.84, 0.05, 1.65),
				Vector3.new(-13.29, 3.225, 6.67),
				MOSS_CLOTH,
				Enum.Material.Fabric
			)
			tin(f, "EnamelCup", -13.29, 3.4, 6.92, 0.21, 0.3, LINEN)

			-- A short, floor-supported slat screen backs the bunk nook. The open end faces
			-- the cross aisle, so the bed is still approachable without a narrow doorway.
			for _, x in { -14.27, -10.46 } do
				plank(f, "BunkScreenPost", x, 2.48, 12.63, 0.3, 3.76, 0.32)
			end
			for _, y in { 1.2, 4.19 } do
				plank(f, "BunkScreenRail", -12.365, y, 12.63, 3.55, 0.17, 0.2)
			end
			for _, x in { -13.79, -13.08, -12.37, -11.66, -10.95 } do
				plank(f, "BunkScreenSlat", x, 2.695, 12.63, 0.43, 2.83, 0.15)
			end
			furnishing(
				f,
				"TrailSketchFrame",
				Vector3.new(0.16, 1.65, 2.15),
				Vector3.new(-14.39, 5.7, 12.3),
				DARK_WOOD,
				Enum.Material.Wood
			)
			furnishing(
				f,
				"TrailSketchPaper",
				Vector3.new(0.03, 1.31, 1.78),
				Vector3.new(-14.3, 5.7, 12.3),
				LINEN,
				Enum.Material.Fabric
			)
			furnishing(
				f,
				"TrailSketchLine",
				Vector3.new(0.028, 0.075, 0.85),
				Vector3.new(-14.27, 5.77, 12.3),
				MOSS_CLOTH,
				Enum.Material.Fabric
			)

			-- Pantry racks run along the east wall, behind the cabinet's search face.
			trestle(f, "PantryCounter", 13.35, 2.05, 2.25, 3.9)
			tin(f, "WaterPail", 13.67, 3.65, 0.88, 0.45, 0.9, IRON)
			furnishing(
				f,
				"CuttingBoard",
				Vector3.new(0.84, 0.09, 1.10),
				Vector3.new(12.89, 3.245, 2.62),
				LINEN,
				Enum.Material.Wood
			)
			for _, z in { 9.1, 16.3 } do
				plank(f, "PantryRackEnd", 13.6, 3.27, z, 1.52, 5.34, 0.28)
			end
			for _, y in { 1.02, 2.75, 4.55, 5.87 } do
				plank(f, "PantryRackShelf", 13.6, y, 12.7, 1.5, 0.22, 7.3)
			end
			for i, z in { 10.2, 11, 12.16, 14.2, 15.15 } do
				tin(f, "PantryTin", 13.5, 3.175, z, 0.23, 0.63, if i % 2 == 0 then CLAY else IRON)
			end
			furnishing(
				f,
				"FlourBox",
				Vector3.new(0.91, 1.04, 1.28),
				Vector3.new(13.55, 1.65, 14.95),
				CLAY,
				Enum.Material.Wood
			)
			furnishing(
				f,
				"WrappedPantryStock",
				Vector3.new(1.05, 0.71, 1.1),
				Vector3.new(13.57, 5.015, 11.6),
				LINEN,
				Enum.Material.Fabric
			)

			-- The existing cellar hatch is flush enough to cross. Its hardware is decorative.
			furnishing(
				f,
				"CellarHatch",
				Vector3.new(4, 0.3, 4),
				Vector3.new(8, 0.75, 16),
				DARK_WOOD,
				Enum.Material.WoodPlanks,
				true
			)
			for _, x in { 6.66, 9.34 } do
				furnishing(
					f,
					"HatchStrap",
					Vector3.new(0.23, 0.055, 3.73),
					Vector3.new(x, 0.9275, 16),
					IRON,
					Enum.Material.Metal
				)
			end
			furnishing(
				f,
				"HatchPull",
				Vector3.new(0.83, 0.11, 0.16),
				Vector3.new(8, 0.955, 14.43),
				IRON,
				Enum.Material.Metal
			)
		end

		local function shedInterior(shed: Folder)
			local f = Instance.new("Folder")
			f.Name = "Interior Details"
			f.Parent = shed
			-- The original raised toolbox keeps its support and inward-facing search.
			-- Run the top to the east wall and mount the peg strip alongside it.
			trestle(f, "ShedWorkbench", -23.95, -20.4, 4.9, 2.05)
			plank(f, "ShedBenchBackboard", -21.62, 4.16, -20.4, 0.24, 1.9, 2.05)
			plank(f, "ShedBenchShelf", -21.99, 4.22, -20.42, 0.5, 0.18, 1.84)
			tin(f, "FastenerTin", -22.0, 4.5, -20.63, 0.2, 0.38, IRON)
			furnishing(
				f,
				"BenchPartsTray",
				Vector3.new(0.66, 0.19, 0.75),
				Vector3.new(-25.58, 3.295, -20.67),
				IRON,
				Enum.Material.Metal
			)
			plank(f, "ShedStoolSeat", -32.8, 1.9, -26.1, 1.51, 0.27, 1.41)
			for _, x in { -33.34, -32.26 } do
				plank(f, "ShedStoolSide", x, 1.183, -26.1, 0.21, 1.166, 1.06)
			end
			plank(f, "ToolPegRail", -21.58, 4.82, -24.35, 0.15, 0.52, 3.53)
			for _, z in { -23.12, -24.35, -25.58 } do
				furnishing(
					f,
					"ToolHook",
					Vector3.new(0.28, 0.16, 0.16),
					Vector3.new(-21.77, 4.83, z),
					IRON,
					Enum.Material.Metal
				)
				furnishing(
					f,
					"HangingHandle",
					Vector3.new(0.2, 1.05, 0.22),
					Vector3.new(-21.86, 4.23, z),
					PINE_WOOD,
					Enum.Material.Wood
				)
			end
			furnishing(
				f,
				"ToolRackCloth",
				Vector3.new(0.19, 0.81, 0.65),
				Vector3.new(-21.77, 4.3, -26.33),
				MOSS_CLOTH,
				Enum.Material.Fabric
			)
			furnishing(
				f,
				"BootTray",
				Vector3.new(1.85, 0.085, 2.12),
				Vector3.new(-31.25, 0.645, -28.1),
				IRON,
				Enum.Material.Metal
			)
		end

		-- OT-117 Forest Cabin pass. Existing trail and vegetation generation run first,
		-- so shelter siting cannot quietly change old landmarks or dense forest layout.
		local function fc_shelters(fc_world: Folder, fc_markers: Folder)
			local group = Instance.new("Folder")
			group.Name = "Open Area Shelters"
			group.Parent = fc_world

			local function site(name: string): Folder
				local f = Instance.new("Folder")
				f.Name = name
				f.Parent = group
				return f
			end

			local function fc_piece(
				parent: Folder,
				origin: CFrame,
				name: string,
				size: Vector3,
				at: CFrame,
				color: Color3,
				material: Enum.Material,
				solid: boolean?
			): Part
				return prop(parent, name, size, origin * at, color, material, nil, solid)
			end

			local function post(
				f: Folder,
				origin: CFrame,
				x: number,
				z: number,
				bottom: number,
				top: number,
				width: number
			)
				fc_piece(
					f,
					origin,
					"Roof Post",
					Vector3.new(width, top - bottom, width),
					CFrame.new(x, (top + bottom) / 2, z),
					WOOD,
					Enum.Material.WoodPlanks,
					true
				)
			end

			local function brace(f: Folder, origin: CFrame, a: Vector3, b: Vector3)
				fc_piece(
					f,
					origin,
					"Timber Brace",
					Vector3.new(0.26, 0.26, (b - a).Magnitude),
					CFrame.lookAt((a + b) / 2, b),
					DARK_WOOD,
					Enum.Material.WoodPlanks
				)
			end

			local function floor(f: Folder, origin: CFrame, width: number, depth: number, top: number)
				fc_piece(
					f,
					origin,
					"Shelter Floor",
					Vector3.new(width, top, depth),
					CFrame.new(0, top / 2, 0),
					WOOD,
					Enum.Material.WoodPlanks,
					true
				)
			end

			local function move(oldX: number, oldZ: number, newX: number, newY: number, newZ: number)
				-- Move a single authored slot, retaining its tag, original table, size and identity.
				for _, spot in fc_markers:GetChildren() do
					if spot:IsA("BasePart") and spot:HasTag("EX_LootSpawn") then
						local at = spot.CFrame.Position
						if math.abs(at.X - oldX) < 0.02 and math.abs(at.Z - oldZ) < 0.02 then
							spot.CFrame = CFrame.new(newX, newY, newZ)
							return
						end
					end
				end
				error(`Missing original shelter loot spot at {oldX}, {oldZ}`)
			end

			-- Canvas lean-to at the clearing edge, leaving the tent flap and fire circle alone.
			local camp = site("Camp Canvas Lean-to")
			local campAt = CFrame.new(42, 0, -33)
			local canvas = Color3.fromRGB(116, 124, 89)
			floor(camp, campAt, 9.65, 7.1, 0.24)
			for _, x in { -4.52, 4.52 } do
				post(camp, campAt, x, -3.08, 0.24, 7.76, 0.39)
				post(camp, campAt, x, 3.08, 0.24, 6.90, 0.39)
				brace(camp, campAt, Vector3.new(x, 6.1, -3.08), Vector3.new(x, 7.56, -1.35))
			end
			local tarpAt = CFrame.new(0, 7.41, 0) * CFrame.Angles(math.rad(8), 0, 0)
			fc_piece(
				camp,
				campAt,
				"Shelter Roof Canvas",
				Vector3.new(10.8, 0.22, 8.25),
				tarpAt,
				canvas,
				Enum.Material.Fabric,
				true
			)
			for _, x in { -4.73, -1.57, 1.57, 4.73 } do
				fc_piece(
					camp,
					campAt,
					"Canvas Seam",
					Vector3.new(0.12, 0.055, 8.15),
					tarpAt * CFrame.new(x, 0.128, 0),
					Color3.fromRGB(155, 149, 108),
					Enum.Material.Fabric
				)
			end
			fc_piece(
				camp,
				campAt,
				"Canvas Windbreak",
				Vector3.new(9.24, 3.6, 0.17),
				CFrame.new(0, 2.23, 3.18),
				canvas,
				Enum.Material.Fabric
			)
			fc_piece(
				camp,
				campAt,
				"Canvas Rear Rail",
				Vector3.new(9.18, 0.26, 0.25),
				CFrame.new(0, 4.04, 3.13),
				DARK_WOOD,
				Enum.Material.WoodPlanks
			)
			move(26, -34, 40.05, 1.51, -31.8)
			move(32, -31, 43.95, 1.51, -31.8)

			-- A low hunter's blind, with a real slit and a wide, unobstructed entrance.
			local blind = site("Western Hunter Blind")
			local blindAt = CFrame.new(-140, 0, 20)
			floor(blind, blindAt, 7.7, 7.36, 0.28)
			for _, x in { -3.56, 3.56 } do
				for _, z in { -3.31, 3.31 } do
					post(blind, blindAt, x, z, 0.28, if z < 0 then 6.82 else 6.67, 0.4)
				end
				fc_piece(
					blind,
					blindAt,
					"Blind Half Wall",
					Vector3.new(0.29, 3.15, 5.88),
					CFrame.new(x, 1.855, 0.5),
					Color3.fromRGB(89, 86, 67),
					Enum.Material.WoodPlanks,
					true
				)
				fc_piece(
					blind,
					blindAt,
					"Blind Viewing Rail",
					Vector3.new(0.36, 0.17, 5.96),
					CFrame.new(x, 3.5, 0.5),
					DARK_WOOD,
					Enum.Material.WoodPlanks
				)
			end
			fc_piece(
				blind,
				blindAt,
				"Blind Rear Boarding",
				Vector3.new(7.18, 3.25, 0.28),
				CFrame.new(0, 1.905, 3.30),
				WOOD,
				Enum.Material.WoodPlanks,
				true
			)
			fc_piece(
				blind,
				blindAt,
				"Blind Top Screen",
				Vector3.new(7.18, 1.68, 0.28),
				CFrame.new(0, 5.84, 3.30),
				WOOD,
				Enum.Material.WoodPlanks
			)
			fc_piece(
				blind,
				blindAt,
				"Shelter Roof Blind",
				Vector3.new(8.29, 0.36, 8.0),
				CFrame.new(0, 6.83, 0) * CFrame.Angles(math.rad(2), 0, 0),
				BARK,
				Enum.Material.WoodPlanks,
				true
			)
			move(-140, 20, -140, 1.51, 21.2)

			-- Ground-level ranger overlook with a shallow step and a visible ridge.
			local ranger = site("Northern Ranger Lookout")
			local rangerAt = CFrame.new(67, 0, 88)
			floor(ranger, rangerAt, 8.1, 7.84, 0.47)
			fc_piece(
				ranger,
				rangerAt,
				"Lookout Step",
				Vector3.new(3.8, 0.25, 0.65),
				CFrame.new(0, 0.125, -4.06),
				WOOD,
				Enum.Material.WoodPlanks,
				true
			)
			for _, x in { -3.84, 3.84 } do
				for _, z in { -3.58, 3.58 } do
					post(ranger, rangerAt, x, z, 0.47, 7.49, 0.39)
				end
				fc_piece(
					ranger,
					rangerAt,
					"Lookout Side Rail",
					Vector3.new(0.20, 0.29, 6.5),
					CFrame.new(x, 2.82, 0.56),
					WOOD,
					Enum.Material.WoodPlanks,
					true
				)
				brace(ranger, rangerAt, Vector3.new(x, 6.0, 3.58), Vector3.new(x, 7.51, 2.0))
			end
			for _, side in { -1, 1 } do
				fc_piece(
					ranger,
					rangerAt,
					"Shelter Roof Lookout",
					Vector3.new(8.96, 0.30, 4.58),
					CFrame.new(0, 7.93, side * 2.13) * CFrame.Angles(side * math.rad(13), 0, 0),
					Color3.fromRGB(72, 91, 87),
					Enum.Material.Slate,
					true
				)
			end
			fc_piece(
				ranger,
				rangerAt,
				"Lookout Ridge",
				Vector3.new(9.05, 0.20, 0.35),
				CFrame.new(0, 8.51, 0),
				BARK,
				Enum.Material.WoodPlanks
			)
			fc_piece(
				ranger,
				rangerAt,
				"Ranger Square",
				Vector3.new(0.70, 0.58, 0.07),
				CFrame.new(3.84, 5.51, -3.80),
				Color3.fromRGB(173, 113, 68),
				Enum.Material.Fabric
			)
			move(70, 80, 67, 1.55, 89.4)

			-- Small open-faced woodshed beside, not on, the old south patrol waypoint.
			local shed = site("South Trail Woodshed")
			local shedAt = CFrame.new(52, 0, -100)
			floor(shed, shedAt, 8.1, 8.08, 0.29)
			for _, x in { -3.79, 3.79 } do
				for _, z in { -3.65, 3.65 } do
					post(shed, shedAt, x, z, 0.29, if z < 0 then 7.25 else 6.54, 0.48)
				end
				fc_piece(
					shed,
					shedAt,
					"Woodshed Side Boards",
					Vector3.new(0.29, 4.8, 4.98),
					CFrame.new(x, 2.69, 1.12),
					WOOD,
					Enum.Material.WoodPlanks,
					true
				)
			end
			fc_piece(
				shed,
				shedAt,
				"Woodshed Rear Wall",
				Vector3.new(7.58, 5.6, 0.29),
				CFrame.new(0, 3.09, 3.70),
				BARK,
				Enum.Material.WoodPlanks,
				true
			)
			fc_piece(
				shed,
				shedAt,
				"Shelter Roof Woodshed",
				Vector3.new(9.1, 0.34, 8.85),
				CFrame.new(0, 6.94, 0) * CFrame.Angles(math.rad(6), 0, 0),
				DARK_WOOD,
				Enum.Material.WoodPlanks,
				true
			)
			for i = 1, 3 do
				fc_piece(
					shed,
					shedAt,
					"Cordwood End",
					Vector3.new(1.54, 0.44, 0.41),
					CFrame.new(-2.65, 0.52 + 0.39 * (i - 1), 2.35 - 0.22 * (i - 1)),
					if i % 2 == 0 then BARK else WOOD,
					Enum.Material.Wood
				)
			end
			move(60, -100, 52, 1.55, -98.6)
		end

		-- OT-272 mob marker spots { x, z }. Counts stay 6 Thornlings and 4 Glimmers.
		local THORNLING_SPOTS = {
			{ -42, -28 }, -- the shed and workbench (unchanged)
			{ -45, 60 }, -- the west camp (unchanged)
			{ -90, 140 }, -- north of the bog, by the rare cache
			{ 55, -62 }, -- the Old Bridge road, by the woodpile cache
			{ -170, -8 }, -- the Charcoal Kilns trail
			{ -40, -168 }, -- the Sawmill Ruin
		}
		local GLIMMER_SPOTS = {
			{ 35, 25 }, -- the cabin clearing (unchanged)
			{ 5, 172 }, -- the Standing Stones
			{ 0, -55 }, -- the south path into the clearing (unchanged)
			{ 120, 80 }, -- the Logging Truck approach
		}

		local function build(parent: Instance, origin: Vector3, _ctx: any, joinOrigin: Vector3?)
			local regions: Instance = parent
			if parent.Name ~= "Regions" then
				local found = parent:FindFirstChild("Regions")
				if found then
					regions = found
				else
					local folder = Instance.new("Folder")
					folder.Name = "Regions"
					folder.Parent = parent
					regions = folder
				end
			end
			local fc_root = Instance.new("Folder")
			fc_root.Name = "forest_cabin"
			fc_root.Parent = regions
			local fc_sx, fc_sz = 420, 420
			local fc_world = Instance.new("Folder")
			fc_world.Name = "World"
			fc_world.Parent = fc_root
			local fc_markers = Instance.new("Folder")
			fc_markers.Name = "Markers"
			fc_markers.Parent = fc_root

			-- Ground and boundary
			fc_block(
				fc_world,
				"Ground",
				Vector3.new(fc_sx, 4, fc_sz),
				CFrame.new(0, -2, 0),
				GROUND,
				Enum.Material.Grass
			)
			-- OT-334: once joined, the west wall would sit exactly inside Slasher Town's east
			-- wall on the shared edge, so the joined build leaves it out and Slasher Town's east
			-- wall, opened at the road, is the only wall there. Built on its own (no joinOrigin),
			-- the region keeps all four walls.
			local walls = { { 0, fc_sz / 2, fc_sx, 2 }, { 0, -fc_sz / 2, fc_sx, 2 }, { fc_sx / 2, 0, 2, fc_sz } }
			if joinOrigin == nil then
				table.insert(walls, { -fc_sx / 2, 0, 2, fc_sz })
			end
			for _, w in walls do
				local wall = fc_block(
					fc_world,
					"Boundary",
					Vector3.new(w[3], 40, w[4]),
					CFrame.new(w[1], 20, w[2]),
					PINE,
					Enum.Material.Grass
				)
				wall.Transparency = 0.4
			end

			-- Logging road on the east side
			fc_block(
				fc_world,
				"Road",
				Vector3.new(22, 0.3, fc_sz - 10),
				CFrame.new(107, 0.15, 0),
				Color3.fromRGB(80, 70, 58),
				Enum.Material.Ground
			)

			-- Cabin, shed and a campsite in the clearing
			local cabin = room(fc_world, "Cabin", 0, 10, 30, 22, 12)
			local shed = room(fc_world, "Shed", -28, -24, 14, 12, 10)
			cabinInterior(cabin)
			shedInterior(shed)
			local fire = fc_block(
				fc_world,
				"Campfire",
				Vector3.new(3, 1, 3),
				CFrame.new(24, 0.5, -30),
				Color3.fromRGB(255, 120, 40),
				Enum.Material.Neon
			)
			local fc_glow = Instance.new("PointLight")
			fc_glow.Color = Color3.fromRGB(255, 140, 60)
			fc_glow.Range = 18
			fc_glow.Brightness = 2
			fc_glow.Parent = fire
			fc_block(
				fc_world,
				"Tent",
				Vector3.new(8, 5, 8),
				CFrame.new(32, 2.5, -38),
				Color3.fromRGB(70, 90, 60),
				Enum.Material.Fabric
			)

			-- Bog in the north-west (hazard)
			fc_block(
				fc_world,
				"BogWater",
				Vector3.new(40, 0.4, 30),
				CFrame.new(-100, 0.1, 100),
				Color3.fromRGB(40, 50, 30),
				Enum.Material.Mud
			)
			fc_marker(
				fc_markers,
				"EX_Hazard",
				CFrame.new(-100, 2, 100),
				Vector3.new(40, 4, 30),
				{ Damage = 6, HazardName = "Bog" }
			)

			-- Player spawns: south-west edge of the forest
			fc_marker(fc_markers, "EX_RaidSpawn", CFrame.new(-120, 3, -130), Vector3.new(4, 1, 4))
			fc_marker(fc_markers, "EX_RaidSpawn", CFrame.new(-105, 3, -135), Vector3.new(4, 1, 4))

			-- OT-209: rift points (docs/rift_points.md section 10), each both a drop and an exit. A
			-- 16 x 10 x 16 zone (invisible, no collision) over a thin opaque floor mark, so only the
			-- zones count as transparent parts. Placed before the forest pass so trees keep clear.
			local fc_riftSpots: { { id: string, name: string, x: number, z: number } } = {
				{ id = "forest_cabin_southwest_trail", name = "Southwest Trail", x = -120, z = -130 },
				{ id = "forest_cabin_northwest_clearing", name = "North-West Clearing", x = -132, z = 100 },
			}
			for _, r in fc_riftSpots do
				fc_marker(
					fc_markers,
					"EX_RiftPoint",
					CFrame.new(r.x, 5, r.z),
					Vector3.new(16, 10, 16),
					{ RiftId = r.id, RiftName = r.name }
				)
				local mark = Instance.new("Part")
				mark.Name = "Rift Floor Mark"
				mark.Anchored, mark.CanCollide, mark.CanQuery, mark.CanTouch, mark.CastShadow =
					true, false, false, false, false
				mark.Material = Enum.Material.SmoothPlastic
				mark.Color = Color3.fromRGB(150, 235, 225)
				mark.Size = Vector3.new(10, 0.1, 10)
				mark.CFrame = CFrame.new(r.x, 0.05, r.z)
				mark.Parent = fc_world
			end

			-- Mob markers: Thornlings wait at the tree line and around the shed; Glimmers drift through
			-- the open clearing and cabin yard. All are well away from the south-west raid spawns.
			-- OT-272 spreads them over the 420 x 420 map: the shed and cabin yard keep a Thornling
			-- and a Glimmer, the bog cache, the Old Bridge road and the three outer-ring landmarks get
			-- one each, and the Glimmers pressure the Logging Truck and the east woods.
			for _, p in THORNLING_SPOTS do
				fc_marker(fc_markers, "EX_MobSpawn", CFrame.new(p[1], 2, p[2]), Vector3.new(2, 1, 2), {
					Mob = "thornling",
					Radius = 20,
				})
			end
			for _, p in GLIMMER_SPOTS do
				fc_marker(fc_markers, "EX_MobSpawn", CFrame.new(p[1], 2, p[2]), Vector3.new(2, 1, 2), {
					Mob = "glimmer",
					Radius = 30,
				})
			end

			-- Loot
			-- { x, z, table, y? }: y defaults to 1.5; pickups land 0.6 above it (and extra rolls 1.6
			-- studs apart along world X), so no marker may sit inside the table, shelf or tent.
			local fc_loot: { { any } } = {
				{ -7.4, 7, "common_room", 3.3 }, -- on the trestle table
				{ -12, 1.5, "common_room" },
				{ 12.75, 6, "storage" }, -- pantry cabinet
				{ 8, 19.15, "cabin_cellar" }, -- safe beside the existing hatch,
				{ -24.1, -20.4, "storage", 3.34 }, -- toolbox on the workbench,
				{ -32, -20, "storage" },
				{ 26, -34, "common_room" },
				{ 32, -31, "valuables" }, -- at the tent flap (the tent is solid)
				{ -60, 40, "common_room" },
				{ 70, 80, "common_room" },
				{ -100, 110, "rare_cache" },
				{ 60, -100, "common_room" },
				{ -140, 20, "valuables" },
			}
			for _, l in fc_loot do
				fc_marker(
					fc_markers,
					"EX_LootSpawn",
					CFrame.new(l[1], l[4] or 1.5, l[2]),
					Vector3.new(2, 1, 2),
					{ LootTable = l[3] }
				)
			end

			-- Extraction points: the road's north end, and the far east bridge (shorter wait)
			fc_block(
				fc_world,
				"Truck",
				Vector3.new(8, 6, 14),
				CFrame.new(107, 3, 140),
				Color3.fromRGB(60, 40, 35),
				Enum.Material.Metal
			)
			fc_marker(
				fc_markers,
				"EX_Extract",
				CFrame.new(107, 3, 125),
				Vector3.new(18, 6, 12),
				{ ExtractName = "Logging Truck" }
			)
			fc_block(
				fc_world,
				"Bridge",
				Vector3.new(10, 1, 30),
				CFrame.new(150, 1, -120),
				WOOD,
				Enum.Material.WoodPlanks
			)
			fc_marker(
				fc_markers,
				"EX_Extract",
				CFrame.new(150, 3, -120),
				Vector3.new(10, 6, 20),
				{ ExtractName = "Old Bridge", ExtractSeconds = 12 }
			)

			-- Killer spawn deep in the woods (territory covers the map), and patrol points. OT-272 moves
			-- two of her eight points into the outer ring (the Standing Stones and the east woods); the
			-- rest stay. Every point is still inside her 200-stud territory.
			fc_marker(
				fc_markers,
				"EX_KillerSpawn",
				CFrame.new(60, 3, 60),
				Vector3.new(4, 1, 4),
				{ Killer = "thornmother", TerritoryRadius = 200 } -- OT-227: the region boss (D116)
			)
			for _, p in
				{
					{ 0, -10 },
					{ -30, -40 },
					{ 30, -30 },
					{ -60, 40 },
					{ 70, 80 },
					{ 168, 20 },
					{ 0, 165 },
					{ 60, -100 },
				}
			do
				fc_marker(fc_markers, "EX_PatrolPoint", CFrame.new(p[1], 2, p[2]), Vector3.new(2, 1, 2))
			end

			-- The Bride starts on the logging road, west of the Old Bridge approach.
			-- Her patrol points sit beyond the Slasher's existing radius, so the
			-- shared point list does not change which waypoints either killer uses.
			fc_marker(
				fc_markers,
				"EX_KillerSpawn",
				CFrame.new(103, 3, -107),
				Vector3.new(4, 1, 4),
				{ Killer = "phantom_bride", TerritoryRadius = 43 }
			)
			for _, p in { { 99, -137 }, { 105, -140 }, { 98, -143 }, { 106, -146 }, { 102, -149 } } do
				fc_marker(fc_markers, "EX_PatrolPoint", CFrame.new(p[1], 2, p[2]), Vector3.new(2, 1, 2))
			end
			buildForest(fc_world, fc_markers, fc_sx / 2, fc_sz / 2)
			fc_shelters(fc_world, fc_markers)

			-- OT-140 capture markers (server only): Attachments on the ground part, placed last so the
			-- forest pass above is unchanged and no part is added. The campsite and the logging road, and
			-- the quest item on the logging road by the cabin turn-off.
			local fc_ground = fc_world:FindFirstChild("Ground") :: any
			local function fc_questMarker(tag: string, x: number, y: number, z: number, attrs: { [string]: any }?)
				local a = Instance.new("Attachment")
				a.Name = tag
				a.Position = fc_ground.CFrame:PointToObjectSpace(Vector3.new(x, y, z))
				a:AddTag(tag)
				if attrs then
					for k, v in attrs do
						a:SetAttribute(k, v)
					end
				end
				a.Parent = fc_ground
			end
			fc_questMarker("EX_QuestZone", 12, 1, -30, { ZoneId = "campsite", Radius = 10 })
			fc_questMarker("EX_QuestZone", 107, 1, -60, { ZoneId = "logging_road", Radius = 10 })
			fc_questMarker("EX_QuestItem", 100, 1.5, 10)

			-- Everything above is placed at the region's local (0, 0, 0), exactly as in the
			-- forest_cabin place, so its internal layout is unchanged. Move it to `origin`:
			-- part positions shift, while rotations, sizes and Ground attachments follow.
			if origin ~= Vector3.new(0, 0, 0) then
				for _, inst in fc_root:GetDescendants() do
					if inst:IsA("BasePart") then
						local part = inst :: BasePart
						part.CFrame = part.CFrame + origin
					end
				end
			end
		end

		buildForestCabin = build
	end

	local fcOrigin = Vector3.new(460, 0, 0)
	for _, regionInfo in ((manifest :: any).regions or {}) :: { any } do
		if regionInfo.id == "forest_cabin" and regionInfo.origin then
			local o = regionInfo.origin
			fcOrigin = Vector3.new(o[1], o[2], o[3])
		end
	end
	buildForestCabin(root, fcOrigin, nil, fcOrigin)

	-- OT-334: the road between the regions. It continues the County Road (22 studs wide,
	-- asphalt, centre line) from its east end through the opening in the shared boundary
	-- walls, then becomes a packed-earth forest road in Forest Cabin's own logging-road
	-- colour that bends south of the pine by the west edge and meets the Kilns trail.
	local joinRoad = Instance.new("Folder")
	joinRoad.Name = "Join Road"
	joinRoad.Parent = world
	local function roadStrip(
		name: string,
		a: Vector3,
		b: Vector3,
		width: number,
		color: Color3,
		material: Enum.Material
	)
		local strip = block(
			joinRoad,
			name,
			Vector3.new(width, 0.3, (b - a).Magnitude + width / 2),
			CFrame.lookAt((a + b) / 2 + Vector3.new(0, 0.15, 0), b + Vector3.new(0, 0.15, 0)),
			color,
			material
		)
		strip.CanCollide = false
		strip:SetAttribute("LaneStart", a)
		strip:SetAttribute("LaneEnd", b)
		strip:SetAttribute("LaneWidth", width)
		return strip
	end
	local ASPHALT_JOIN = Color3.fromRGB(38, 38, 42)
	local EARTH = Color3.fromRGB(80, 70, 58)
	local seam = fcOrigin.X - 210 -- the shared edge: town east wall and forest west wall
	roadStrip(
		"County Road",
		Vector3.new(249, 0, 0),
		Vector3.new(seam + 1, 0, 0),
		22,
		ASPHALT_JOIN,
		Enum.Material.Asphalt
	)
	for _, x in { 244, 256 } do
		local line = block(
			joinRoad,
			"Line",
			Vector3.new(7, 0.05, 0.5),
			CFrame.new(x, 0.33, 0),
			Color3.fromRGB(200, 180, 90),
			Enum.Material.Asphalt
		)
		line.CanCollide = false
	end
	local forestPts = {
		Vector3.new(seam + 1, 0, 0),
		fcOrigin + Vector3.new(-196, 0, -5),
		fcOrigin + Vector3.new(-176, 0, -7),
		fcOrigin + Vector3.new(-165, 0, -12),
	}
	for i = 2, #forestPts do
		roadStrip("Forest Road", forestPts[i - 1], forestPts[i], 14, EARTH, Enum.Material.Ground)
	end
end
