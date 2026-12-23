--!strict
-- Builds the hub in code: trader, shop, stash locker, benches, one walk-through gateway per
-- registered map (docs/hub_redesign.md section 3.1), and one faction booth (with its NPC vendor)
-- per faction in Shared/Factions. Returns the parts HubServer attaches prompts to.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FactionRegistry = require(Shared:WaitForChild("FactionRegistry"))
local HubLayout = require(Shared:WaitForChild("HubLayout"))
local MapList = require(Shared:WaitForChild("MapList"))

local FactionBooths = require(script.Parent:WaitForChild("FactionBooths"))
local GeneralStore = require(script.Parent:WaitForChild("GeneralStore"))
local HubSocial = require(script.Parent:WaitForChild("HubSocial"))

local HubWorld = {}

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

local function sign(part: BasePart, text: string, color: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = color
	label.Text = text
	label.Parent = gui
	gui.Parent = part
end

local function stall(parent: Instance, name: string, x: number, color: Color3): Part
	block(
		parent,
		name .. "Counter",
		Vector3.new(12, 4, 4),
		CFrame.new(x, 2, -20),
		Color3.fromRGB(90, 70, 50),
		Enum.Material.Wood
	)
	-- The sign stands on the counter (bottom flush with the counter top at y = 4) and is turned
	-- to face +Z: a SurfaceGui's Front face looks down -Z, which was away from the plaza.
	local board = block(
		parent,
		name,
		Vector3.new(12, 5, 1),
		CFrame.new(x, 6.5, -21) * CFrame.Angles(0, math.pi, 0),
		Color3.fromRGB(30, 30, 35)
	)
	sign(board, name, color)
	return board
end

-- Gateway map select (docs/hub_redesign.md section 3.1, pt65u). One walk-through gateway per map
-- replaces the PR #140 deploy boards, pads and consoles. Each gateway is a themed frame around a
-- 6 x 9-stud opening, a faint shimmer, and a closed diorama box behind it that shows that world.
-- Walking into the opening (the invisible QueueZone) joins the squad; the zone also carries the
-- controller-friendly "Join squad" prompt. A billboard above shows the squad count (HubServer).
-- Primitives only, no lights: the glow is Neon. tools/hub_clipping.luau checks the sight lines
-- and the walk-in corridor of every gateway.
HubWorld.GatewayZ = -62 -- the threshold plane; gateways face +z, toward the plaza
HubWorld.GatewaySpacing = 26
HubWorld.GatewayOpening = { width = 6, height = 9 }
HubWorld.GatewayLimits = { parts = 150, lights = 0, transparent = 3, neon = 15 }

function HubWorld.gatewayX(index: number, count: number): number
	return (index - (count + 1) / 2) * HubWorld.GatewaySpacing
end

type Gateway = { model: Model, zone: BasePart, indicator: BillboardGui }

-- The squad indicator's size, and its level row (OT-197): the band text fills the left part
-- (right-aligned), the viewer's status word the rest. HubServer copies these for the per-player
-- billboard, so both line up.
HubWorld.IndicatorSize = UDim2.new(9, 90, 4.3, 50)
HubWorld.LevelRow = table.freeze({ y = 0.8, height = 0.2, split = 0.5 })
type Theme = {
	accent: Color3,
	frame: Color3,
	frameMaterial: Enum.Material,
	sky: Color3,
	dress: (
		(string, Vector3, CFrame, Color3, Enum.Material?, boolean?) -> BasePart,
		(number, number, number) -> CFrame
	) -> (),
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- A world-dressing part: anchored, and by default decorative (no collision, query, touch or shadow).
local function gpart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	solid: boolean?,
	class: string?
): BasePart
	local p = Instance.new(class or "Part") :: BasePart
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = solid == true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function ball(p: BasePart): BasePart
	(p :: Part).Shape = Enum.PartType.Ball
	return p
end

local THEMES: { [string]: Theme } = {
	-- A broken suburban house doorframe; through it, a wet night street with a lit window.
	slasher_town = {
		accent = rgb(110, 190, 255),
		frame = rgb(196, 190, 174),
		frameMaterial = Enum.Material.WoodPlanks,
		sky = rgb(26, 32, 56),
		dress = function(add, at)
			local trim = rgb(92, 72, 56)
			add("PorchRoof", Vector3.new(15, 0.6, 4.4), at(0, 14.35, 2) * CFrame.Angles(math.rad(10), 0, 0), trim)
			for _, side in { -1, 1 } do
				add("PorchPost", Vector3.new(0.6, 13.6, 0.6), at(side * 6.6, 6.8, 3.2), trim, Enum.Material.Wood, true)
			end
			add(
				"BrokenPlank",
				Vector3.new(0.4, 6, 1),
				at(8.02, 3.01, 0.3) * CFrame.Angles(0, 0, math.rad(15)),
				rgb(176, 168, 150),
				Enum.Material.WoodPlanks
			)
			-- the view
			local asphalt =
				add("Asphalt", Vector3.new(12, 0.2, 9), at(0, 0.5, -5.5), rgb(38, 40, 46), Enum.Material.Asphalt)
			asphalt.Reflectance = 0.12
			add("Sidewalk", Vector3.new(12, 0.5, 3), at(0, 0.65, -11.5), rgb(120, 122, 128), Enum.Material.Concrete)
			add("House", Vector3.new(6, 6, 1.6), at(-1.5, 3.9, -12.2), rgb(92, 96, 110), Enum.Material.WoodPlanks)
			add("HouseRoof", Vector3.new(6.6, 1.2, 1.8), at(-1.5, 7.5, -12.2), rgb(50, 46, 52), Enum.Material.Slate)
			add("LitWindow", Vector3.new(1.4, 1.2, 0.1), at(-2.8, 4.6, -11.35), rgb(255, 196, 110), Enum.Material.Neon)
			add("HouseDoor", Vector3.new(1.2, 2.4, 0.1), at(-0.2, 2.1, -11.35), rgb(40, 30, 28))
			add("LampPole", Vector3.new(0.3, 7, 0.3), at(3.6, 4.4, -11), rgb(50, 54, 62), Enum.Material.Metal)
			add("LampArm", Vector3.new(1.6, 0.2, 0.2), at(2.95, 7.8, -11), rgb(50, 54, 62), Enum.Material.Metal)
			ball(add("Lamp", Vector3.new(0.8, 0.8, 0.8), at(2.2, 7.45, -11), rgb(255, 224, 160), Enum.Material.Neon))
			add("Silhouette", Vector3.new(2.6, 4.2, 0.6), at(4.4, 3, -12.7), rgb(20, 24, 40))
			add("Silhouette", Vector3.new(2.2, 3.2, 0.6), at(-5, 2.5, -12.7), rgb(20, 24, 40))
		end,
	},
	-- A log-cabin door in an arch of twisted dead trees; through it, a moonlit pine clearing.
	forest_cabin = {
		accent = rgb(176, 140, 255),
		frame = rgb(88, 64, 46),
		frameMaterial = Enum.Material.Wood,
		sky = rgb(24, 28, 60),
		dress = function(add, at)
			local bark = rgb(62, 48, 38)
			for _, side in { -1, 1 } do
				add(
					"TwistedTrunk",
					Vector3.new(1.6, 15, 1.6),
					at(side * 7.8, 7.553, 0) * CFrame.Angles(0, 0, math.rad(side * 6)),
					bark,
					Enum.Material.Wood
				)
				add(
					"ArchBranch",
					Vector3.new(0.8, 8, 0.8),
					at(side * 3.6, 16.2, 0) * CFrame.Angles(0, 0, math.rad(side * 70)),
					bark,
					Enum.Material.Wood
				)
			end
			local log = add("LogLintel", Vector3.new(7, 1.2, 1.2), at(0, 9, 1.6), rgb(120, 84, 56), Enum.Material.Wood);
			(log :: Part).Shape = Enum.PartType.Cylinder
			add(
				"CabinDoor",
				Vector3.new(2.8, 8.4, 0.3),
				-- swung wide open against the frame's face, so it never hides the view
				at(-3 - 1.4 * math.cos(math.rad(20)), 4.4, 1.15 + 1.4 * math.sin(math.rad(20)))
					* CFrame.Angles(0, math.rad(-160), 0),
				rgb(112, 78, 52),
				Enum.Material.WoodPlanks
			)
			-- the view
			add("Grass", Vector3.new(12, 0.3, 12), at(0, 0.55, -7), rgb(42, 66, 48), Enum.Material.Grass)
			ball(add("Moon", Vector3.new(2.4, 2.4, 2.4), at(2.4, 9.8, -12), rgb(232, 236, 255), Enum.Material.Neon))
			for _, pine in { { -4, -9.5, 1 }, { 4.2, -8.5, 0.9 }, { -2.2, -12.2, 0.8 } } do
				local px, pz, h = pine[1], pine[2], pine[3]
				local trunkTop = 0.7 + 1.6 * h
				add("PineTrunk", Vector3.new(0.5, 1.6 * h, 0.5), at(px, 0.7 + 0.8 * h, pz), rgb(70, 52, 40))
				local low = trunkTop - 0.2
				add(
					"PineCrown",
					Vector3.new(2.6 * h, 3.2 * h, 2.6 * h),
					at(px, low + 1.6 * h, pz) * CFrame.Angles(0, math.rad(45), 0),
					rgb(28, 58, 46),
					Enum.Material.Grass
				)
				local top = low + 3.2 * h - 0.4
				add(
					"PineCrown",
					Vector3.new(1.6 * h, 2.6 * h, 1.6 * h),
					at(px, top + 1.3 * h, pz) * CFrame.Angles(0, math.rad(45), 0),
					rgb(32, 66, 52),
					Enum.Material.Grass
				)
			end
			add("Cabin", Vector3.new(3.6, 2.6, 2.4), at(1, 2, -11.2), rgb(110, 76, 50), Enum.Material.WoodPlanks)
			add("CabinRoof", Vector3.new(4.2, 0.8, 2.8), at(1, 3.7, -11.2), rgb(60, 44, 36), Enum.Material.Slate)
			add("CabinWindow", Vector3.new(0.9, 0.8, 0.1), at(1.6, 2.2, -9.95), rgb(255, 190, 100), Enum.Material.Neon)
			add("CabinDoorway", Vector3.new(0.8, 1.6, 0.1), at(0.3, 1.5, -9.95), rgb(36, 26, 22))
		end,
	},
	-- Saloon swing doors in a plank frame with a cattle skull; through them, a desert street at dusk.
	-- No bar, bottles or barrels: Extract stays alcohol-free (13+ Moderate).
	dust_creek = {
		accent = rgb(255, 170, 80),
		frame = rgb(150, 110, 72),
		frameMaterial = Enum.Material.WoodPlanks,
		sky = rgb(226, 138, 82),
		dress = function(add, at)
			local plank = rgb(128, 92, 60)
			local bone = rgb(232, 224, 204)
			for _, side in { -1, 1 } do
				add(
					"FramePost",
					Vector3.new(1.2, 16, 1.2),
					at(side * 7.6, 8, 0.4),
					plank,
					Enum.Material.WoodPlanks,
					true
				)
				add(
					"SwingDoor",
					Vector3.new(2.6, 3.4, 0.15),
					at(side * (3.15 - 1.3 * math.cos(math.rad(70))), 4.3, 0.95 + 1.3 * math.sin(math.rad(70)))
						* CFrame.Angles(0, math.rad(if side < 0 then -70 else -110), 0),
					plank,
					Enum.Material.WoodPlanks
				)
				add(
					"SkullHorn",
					Vector3.new(2, 0.35, 0.35),
					at(side * 1.5, 17.25, 1.5) * CFrame.Angles(0, 0, math.rad(side * 25)),
					bone
				)
			end
			add("Crossbar", Vector3.new(17.6, 1.4, 1.2), at(0, 16.7, 0.4), plank, Enum.Material.WoodPlanks)
			add("CattleSkull", Vector3.new(1.4, 1.2, 1), at(0, 16.6, 1.5), bone)
			add("SkullSnout", Vector3.new(0.9, 0.8, 0.5), at(0, 15.75, 1.65), bone)
			-- the view
			add("Sand", Vector3.new(12, 0.3, 12), at(0, 0.55, -7), rgb(206, 162, 108), Enum.Material.Sand)
			ball(add("Sun", Vector3.new(2, 2, 2), at(-2.6, 5.2, -12.1), rgb(255, 206, 130), Enum.Material.Neon))
			add("Mesa", Vector3.new(4.4, 3.6, 1), at(3.4, 2.5, -12.5), rgb(156, 82, 58), Enum.Material.Sandstone)
			add("Mesa", Vector3.new(3, 2.4, 1), at(-4.4, 1.9, -12.5), rgb(140, 74, 54), Enum.Material.Sandstone)
			add(
				"Storefront",
				Vector3.new(3.2, 3.6, 2.4),
				at(-3.8, 2.5, -8.6),
				rgb(150, 104, 66),
				Enum.Material.WoodPlanks
			)
			add(
				"FalseFront",
				Vector3.new(3.6, 1.2, 0.3),
				at(-3.8, 4.9, -7.25),
				rgb(170, 120, 76),
				Enum.Material.WoodPlanks
			)
			add("StoreWindow", Vector3.new(0.9, 0.9, 0.1), at(-3.2, 2.9, -7.35), rgb(255, 186, 96), Enum.Material.Neon)
			add("HitchRail", Vector3.new(3, 0.25, 0.25), at(2.6, 1.9, -6), plank, Enum.Material.Wood)
			for _, px in { 1.3, 3.9 } do
				add("HitchPost", Vector3.new(0.3, 1.3, 0.3), at(px, 1.35, -6), plank, Enum.Material.Wood)
			end
			add("Cactus", Vector3.new(0.7, 3, 0.7), at(4.4, 2.2, -9.6), rgb(70, 120, 66), Enum.Material.Grass)
			add("CactusArm", Vector3.new(0.5, 1.3, 0.5), at(5, 2.8, -9.6), rgb(70, 120, 66), Enum.Material.Grass)
		end,
	},
}
HubWorld.GatewayThemes = THEMES

-- One gateway at x. Local coordinates: lx across, ly up from the plaza, lz toward the plaza
-- (the frame spans lz -1 to 1 around the threshold plane, the diorama box lz -1 to -14).
function HubWorld.gateway(root: Instance, m: any, x: number): Gateway
	local theme = THEMES[m.id]
	local accent = if theme then theme.accent else rgb(120, 255, 140)
	local frameColor = if theme then theme.frame else rgb(60, 62, 70)
	local frameMaterial = if theme then theme.frameMaterial else Enum.Material.Metal
	local ground = HubLayout.Plaza.top
	local z0 = HubWorld.GatewayZ
	local w, h = HubWorld.GatewayOpening.width, HubWorld.GatewayOpening.height
	local function at(lx: number, ly: number, lz: number): CFrame
		return CFrame.new(x + lx, ground + ly, z0 + lz)
	end
	local model = Instance.new("Model")
	model.Name = "Gateway_" .. m.id
	model:SetAttribute("MapId", m.id)
	model.Parent = root
	local function add(
		name: string,
		size: Vector3,
		cf: CFrame,
		color: Color3,
		material: Enum.Material?,
		solid: boolean?
	): BasePart
		return gpart(model, name, size, cf, color, material, solid)
	end
	-- the frame around the opening, and the closed box behind it
	add("JambL", Vector3.new(4, 13, 2), at(-(w / 2 + 2), 6.5, 0), frameColor, frameMaterial, true)
	add("JambR", Vector3.new(4, 13, 2), at(w / 2 + 2, 6.5, 0), frameColor, frameMaterial, true)
	local lintel = add("Lintel", Vector3.new(w, 13 - h, 2), at(0, h + (13 - h) / 2, 0), frameColor, frameMaterial, true)
	add("Threshold", Vector3.new(w, 0.2, 2), at(0, 0.1, 0), rgb(70, 66, 62), Enum.Material.Slate, true)
	local sky = if theme then theme.sky else rgb(20, 22, 30)
	local inner = rgb(28, 26, 30)
	add("Floor", Vector3.new(12, 0.4, 12), at(0, 0.2, -7), inner, Enum.Material.Slate, true)
	add("WallL", Vector3.new(1, 13, 13), at(-6.5, 6.5, -7.5), frameColor, frameMaterial, true)
	add("WallR", Vector3.new(1, 13, 13), at(6.5, 6.5, -7.5), frameColor, frameMaterial, true)
	add("Backdrop", Vector3.new(12, 13, 1), at(0, 6.5, -13.5), sky, Enum.Material.SmoothPlastic, true)
	add("Roof", Vector3.new(14, 1, 15), at(0, 13.5, -6.5), frameColor, frameMaterial, true)
	-- the shimmer you step into (it stops you; the queue zone in front of it has already joined you)
	local shimmer = add(
		"Shimmer",
		Vector3.new(w, h - 0.2, 0.2),
		at(0, 0.2 + (h - 0.2) / 2, -0.9) * CFrame.Angles(0, math.pi, 0),
		accent,
		Enum.Material.ForceField,
		true
	)
	shimmer.Transparency = 0.35
	shimmer:SetAttribute("EX_GatewayView", m.id)
	-- the map name over the opening, read from the approach (the billboard is what the spawn reads)
	local plaque =
		add("Plaque", Vector3.new(5, 1.4, 0.2), at(0, 11, 1.1) * CFrame.Angles(0, math.pi, 0), rgb(24, 22, 26))
	plaque:SetAttribute("EX_SightFrom", "approach")
	sign(plaque, m.name, accent)
	if theme then
		theme.dress(add, at)
	end
	-- the walk-in queue zone: the threshold and 1.4 studs in front of the frame, up to head height
	local zone = gpart(model, "QueueZone", Vector3.new(w - 0.4, 7, 3.2), at(0, 3.5, 0.8), accent, nil, false)
	zone.Transparency = 1
	zone.CanTouch = true
	zone.CastShadow = false
	zone:SetAttribute("MapId", m.id)
	-- the squad indicator: the map name, one pip per seat, the count or countdown, and the level
	-- band (OT-197; HubServer lays each player's own status word over the band row)
	local gui = Instance.new("BillboardGui")
	gui.Name = "SquadIndicator"
	gui.Size = HubWorld.IndicatorSize
	gui.StudsOffsetWorldSpace = Vector3.new(0, 9, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 220
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Size = UDim2.fromScale(1, 0.34)
	title.BackgroundTransparency = 1
	title.TextScaled = true
	title.Font = Enum.Font.GothamBlack
	title.TextColor3 = accent
	title.TextStrokeTransparency = 0.2
	title.Text = m.name
	title.Parent = gui
	local pips = Instance.new("Frame")
	pips.Name = "Pips"
	pips.Size = UDim2.fromScale(1, 0.2)
	pips.Position = UDim2.fromScale(0, 0.36)
	pips.BackgroundTransparency = 1
	pips.Parent = gui
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0.02, 0)
	list.Parent = pips
	for i = 1, math.max(1, m.playerCap) do
		local pip = Instance.new("Frame")
		pip.Name = "Pip" .. i
		pip.LayoutOrder = i
		pip.Size = UDim2.fromScale(0.09, 1)
		pip.BackgroundColor3 = accent
		pip.BackgroundTransparency = 0.7
		pip.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = pip
		pip.Parent = pips
	end
	local status = Instance.new("TextLabel")
	status.Name = "Status"
	status.Size = UDim2.fromScale(1, 0.2)
	status.Position = UDim2.fromScale(0, 0.58)
	status.BackgroundTransparency = 1
	status.TextScaled = true
	status.Font = Enum.Font.GothamBold
	status.TextColor3 = Color3.new(1, 1, 1)
	status.TextStrokeTransparency = 0.2
	status.Text = "Walk in to join"
	status.Parent = gui
	-- OT-197: the region's level band. Loaded here, not at the top, so the offline hub tools
	-- (fixed module maps) still build the hub; a failed load only leaves the row empty.
	local okLd, LevelDisplay = pcall(require, Shared:WaitForChild("LevelDisplay"))
	local okRegions, Regions = pcall(require, Shared:WaitForChild("Regions"))
	local band = if okLd and okRegions then Regions.bandOf(m.id) else nil
	if band then
		local row = HubWorld.LevelRow
		local level = Instance.new("TextLabel")
		level.Name = "Band"
		level.Size = UDim2.fromScale(row.split, row.height)
		level.Position = UDim2.fromScale(0, row.y)
		level.BackgroundTransparency = 1
		level.TextScaled = true
		level.Font = Enum.Font.GothamBold
		level.TextColor3 = Color3.new(1, 1, 1)
		level.TextStrokeTransparency = 0.2
		level.TextXAlignment = Enum.TextXAlignment.Right
		level.Text = LevelDisplay.bandText(band) .. "  "
		level.Parent = gui
	end
	gui.Parent = lintel
	return { model = model, zone = zone, indicator = gui }
end

-- Fills `root` with the hub content and returns the parts HubServer attaches prompts to.
-- Split from build() so tools/clip_scan.luau can run it without a DataModel.
function HubWorld.fill(root: Instance): any
	-- The spawn pad HubLayout.Spawn has always described (structure "SpawnLocation"): a flat,
	-- invisible, non-colliding pad on the plaza so players start in front of the stalls.
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HubSpawn"
	spawn.Size = Vector3.new(12, 0.4, 12)
	spawn.CFrame = CFrame.new(HubLayout.Spawn.x, HubLayout.Plaza.top + 0.2, HubLayout.Spawn.z)
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.CanTouch = false
	spawn.CanQuery = false
	spawn.Transparency = 1
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = root

	local trader = stall(root, "TRADER", -30, Color3.fromRGB(255, 200, 90))
	local shop = GeneralStore.build(root)
	local stash = stall(root, "STASH", 30, Color3.fromRGB(200, 200, 200))

	HubSocial.build(root) -- benches and the social area (places/hub/src/server/HubSocial.luau)

	-- The gateway map select (docs/hub_redesign.md section 3.1): one walk-through gateway per map.
	local deployBoards: { [string]: BasePart } = {}
	local deployTriggers: { [string]: BasePart } = {}
	local deployIndicators: { [string]: BillboardGui } = {}
	for i, m in MapList do
		local gate = HubWorld.gateway(root, m, HubWorld.gatewayX(i, #MapList))
		deployBoards[m.id] = gate.zone
		deployTriggers[m.id] = gate.zone
		deployIndicators[m.id] = gate.indicator
	end

	-- Faction booths (data in Shared/Factions; docs/factions.md)
	local factionBooths = FactionBooths.build(root, FactionRegistry.all())

	return {
		deployBoards = deployBoards,
		deployTriggers = deployTriggers,
		deployIndicators = deployIndicators,
		trader = trader,
		shop = shop,
		stash = stash,
		factionBooths = factionBooths,
	}
end

function HubWorld.build(): any
	local root = Instance.new("Folder")
	root.Name = "HubWorld"
	local world = HubWorld.fill(root)
	-- OT-138: the contract board (docs/hub_redesign.md layout map); a failure never stops the hub
	local ok, err = pcall(function()
		require(script.Parent:WaitForChild("HubContractBoard")).build(root)
	end)
	if not ok then
		warn(`[Hub] contract board failed: {err}`)
	end
	if not pcall(require(script.Parent:WaitForChild("HubSalvageBench")).build, root) then -- OT-178: salvage bench
		warn("[Hub] salvage bench failed")
	end
	if not pcall(require(script.Parent:WaitForChild("HubHomestead")).build, root) then -- OT-184: Homestead Isle
		warn("[Hub] Homestead Isle failed")
	end
	root.Parent = workspace
	return world
end

return HubWorld
