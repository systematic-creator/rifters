--!strict
-- Hub faction booths: one booth with an NPC vendor per faction (Shared/Factions), built in
-- code from the faction's `npc` and `booth` data. HubServer puts the "Talk" prompt on the
-- part each booth returns (the NPC torso). Outsource listing: booth visuals (internal board).
local FactionBooths = {}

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

local function trim(parent: Instance, genre: string, base: CFrame, color: Color3, accent: Color3)
	local dark = color:Lerp(Color3.fromRGB(22, 25, 31), 0.45)
	local function prop(name: string, size: Vector3, where: CFrame, tint: Color3, material: Enum.Material?): Part
		local p = block(parent, name, size, base * where, tint, material)
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		return p
	end

	if genre == "horror" then
		for side = -1, 1, 2 do
			local x = side * 6.8
			prop("LanternHook", Vector3.new(0.22, 1.1, 0.22), CFrame.new(x, 9.55, -5.85), dark, Enum.Material.Metal)
			local bulb = prop(
				"HangingLantern",
				Vector3.new(0.9, 1.05, 0.9),
				CFrame.new(x, 8.5, -5.85),
				accent,
				Enum.Material.Neon
			)
			local glow = Instance.new("PointLight")
			glow.Color = accent
			glow.Range = 9
			glow.Brightness = 0.65
			glow.Parent = bulb
		end
		for i = -2, 2 do
			local depth = 0.55 + (i % 3) * 0.26
			prop(
				"CrookedValance",
				Vector3.new(3.15, depth, 0.22),
				CFrame.new(i * 3.2, 10.75 - depth / 2, -6.3),
				accent,
				Enum.Material.Fabric
			)
		end
	elseif genre == "fantasy" then
		for side = -1, 1, 2 do
			local x = side * 6.5
			prop("BannerRod", Vector3.new(2.3, 0.24, 0.3), CFrame.new(x, 8.85, -5.85), accent, Enum.Material.Metal)
			prop("Banner", Vector3.new(1.55, 4.2, 0.12), CFrame.new(x, 6.7, -5.85), color, Enum.Material.Fabric)
			prop(
				"BannerCrest",
				Vector3.new(0.7, 0.7, 0.12),
				CFrame.new(x, 7, -5.96) * CFrame.Angles(0, 0, math.pi / 4),
				accent
			)
			prop(
				"Gable",
				Vector3.new(8.4, 0.4, 0.9),
				CFrame.new(side * 4, 11.15, -5.9) * CFrame.Angles(0, 0, -side * 0.23),
				accent
			)
		end
	elseif genre == "scifi" then
		for side = -1, 1, 2 do
			local x = side * 5
			prop("Emitter", Vector3.new(1.45, 0.3, 1.2), CFrame.new(x, 4, -4), dark, Enum.Material.Metal)
			local screen = prop(
				"HoloPanel",
				Vector3.new(1.7, 1.45, 0.12),
				CFrame.new(x, 4.85, -4) * CFrame.Angles(-0.2, 0, 0),
				accent,
				Enum.Material.Neon
			)
			screen.Transparency = 0.28
			prop("HoloLine", Vector3.new(1.25, 0.11, 0.12), CFrame.new(x, 5, -4.13), dark)
		end
		prop("ScannerRail", Vector3.new(13.2, 0.3, 0.6), CFrame.new(0, 10.8, -5.9), accent, Enum.Material.Neon)
	elseif genre == "cartoon" then
		for i = -3, 3 do
			local stripe = if i % 2 == 0 then color else accent
			prop("AwningStripe", Vector3.new(2.18, 0.24, 4.1), CFrame.new(i * 2.25, 10.55, -4), stripe)
			local bead = prop("Scallop", Vector3.new(2.2, 1, 1.13), CFrame.new(i * 2.25, 10.21, -6.25), stripe)
			bead.Shape = Enum.PartType.Ball
		end
	elseif genre == "postapoc" then
		for side = -1, 1, 2 do
			local cf = CFrame.new(side * 6.55, 1.55, -5.26) * CFrame.Angles(0, math.pi / 2, 0)
			local wheel = prop("WagonWheel", Vector3.new(0.36, 2.95, 2.95), cf, dark, Enum.Material.Metal)
			wheel.Shape = Enum.PartType.Cylinder
			local hub = prop("WheelHub", Vector3.new(0.49, 0.85, 0.85), cf, accent, Enum.Material.Metal)
			hub.Shape = Enum.PartType.Cylinder
		end
		for i = -2, 2 do
			prop(
				"SalvagePanel",
				Vector3.new(2.05, 2.45, 0.2),
				CFrame.new(i * 2.15, 1.6, -5.1),
				if i % 2 == 0 then color else dark,
				Enum.Material.DiamondPlate
			)
		end
	elseif genre == "western" then
		for i = -4, 4 do
			prop(
				"PorchSlat",
				Vector3.new(1.7, 1.2, 0.34),
				CFrame.new(i * 1.73, 10.72, -5.9),
				color,
				Enum.Material.WoodPlanks
			)
		end
		for side = -1, 1, 2 do
			local x = side * 2.7
			prop(
				"SaloonDoorFace",
				Vector3.new(5.25, 2.1, 0.23),
				CFrame.new(x, 1.77, -5.14),
				dark,
				Enum.Material.WoodPlanks
			)
			prop("DoorRail", Vector3.new(5.2, 0.2, 0.15), CFrame.new(x, 1.77, -5.31), accent, Enum.Material.Wood)
		end
	elseif genre == "cyberpunk" then
		for side = -1, 1, 2 do
			prop(
				"NeonUpright",
				Vector3.new(0.23, 6.2, 0.23),
				CFrame.new(side * 7.2, 6.5, -5.96),
				accent,
				Enum.Material.Neon
			)
		end
		for i = 0, 2 do
			prop(
				"CounterNeon",
				Vector3.new(9.4 - i * 1.4, 0.17, 0.2),
				CFrame.new(0, 1.4 + i * 0.36, -5.11),
				accent,
				Enum.Material.Neon
			)
		end
	end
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

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- Booth slots: four on the west side, three on the east, all facing the plaza centre.
local BOOTH_SLOTS = {
	CFrame.new(-88, 0, -45) * CFrame.Angles(0, math.rad(-90), 0),
	CFrame.new(-88, 0, -15) * CFrame.Angles(0, math.rad(-90), 0),
	CFrame.new(-88, 0, 15) * CFrame.Angles(0, math.rad(-90), 0),
	CFrame.new(-88, 0, 45) * CFrame.Angles(0, math.rad(-90), 0),
	CFrame.new(88, 0, -30) * CFrame.Angles(0, math.rad(90), 0),
	CFrame.new(88, 0, 0) * CFrame.Angles(0, math.rad(90), 0),
	CFrame.new(88, 0, 30) * CFrame.Angles(0, math.rad(90), 0),
}

-- A blocky NPC vendor (anchored parts, no Humanoid: it never moves). Returns the torso.
local function npcFigure(parent: Instance, npc: any, base: CFrame, opts: { light: boolean? }?): Part
	local body, head, accent = rgb(npc.body), rgb(npc.head), rgb(npc.accent)
	local fig = Instance.new("Model")
	fig.Name = "NPC_" .. npc.name
	fig.Parent = parent
	block(fig, "LegL", Vector3.new(0.9, 2.6, 1), base * CFrame.new(-0.5, 1.3, 0), body)
	block(fig, "LegR", Vector3.new(0.9, 2.6, 1), base * CFrame.new(0.5, 1.3, 0), body)
	local torso = block(fig, "Torso", Vector3.new(2, 2.4, 1.1), base * CFrame.new(0, 3.8, 0), body)
	block(fig, "ArmL", Vector3.new(0.8, 2.3, 0.9), base * CFrame.new(-1.45, 3.75, 0), body)
	block(fig, "ArmR", Vector3.new(0.8, 2.3, 0.9), base * CFrame.new(1.45, 3.75, 0), body)
	block(fig, "Head", Vector3.new(1.3, 1.3, 1.3), base * CFrame.new(0, 5.7, 0), head)
	block(fig, "Sash", Vector3.new(2.05, 0.4, 1.15), base * CFrame.new(0, 3.2, 0), accent, Enum.Material.Fabric)
	local sole = body:Lerp(Color3.fromRGB(24, 26, 30), 0.45)
	for side = -1, 1, 2 do
		block(fig, "Boot", Vector3.new(0.94, 0.48, 1.25), base * CFrame.new(side * 0.5, 0.24, -0.13), sole).CanCollide =
			false
		block(
			fig,
			"Shoulder",
			Vector3.new(0.86, 0.48, 1),
			base * CFrame.new(side * 1.42, 4.72, 0),
			accent,
			Enum.Material.Fabric
		).CanCollide =
			false
		block(fig, "Hand", Vector3.new(0.61, 0.62, 0.7), base * CFrame.new(side * 1.45, 2.39, -0.04), head).CanCollide =
			false
	end
	block(fig, "Collar", Vector3.new(1.55, 0.21, 1.16), base * CFrame.new(0, 4.68, -0.04), accent, Enum.Material.Fabric).CanCollide =
		false
	block(fig, "Buckle", Vector3.new(0.46, 0.38, 0.15), base * CFrame.new(0, 3.2, -0.65), sole, Enum.Material.Metal).CanCollide =
		false
	local hat = npc.hat
	if hat == "hood" then
		block(fig, "Hood", Vector3.new(1.6, 1.2, 1.6), base * CFrame.new(0, 6.1, 0.1), body, Enum.Material.Fabric)
	elseif hat == "wide_hat" then
		block(fig, "Brim", Vector3.new(3, 0.2, 3), base * CFrame.new(0, 6.4, 0), accent)
		block(fig, "Crown", Vector3.new(1.4, 0.8, 1.4), base * CFrame.new(0, 6.9, 0), accent)
	elseif hat == "top_hat" then
		block(fig, "Brim", Vector3.new(2, 0.2, 2), base * CFrame.new(0, 6.4, 0), body)
		block(fig, "Crown", Vector3.new(1.2, 1.6, 1.2), base * CFrame.new(0, 7.3, 0), body)
	elseif hat == "helmet" or hat == "cap" then
		block(fig, "Helmet", Vector3.new(1.5, 0.6, 1.5), base * CFrame.new(0, 6.5, 0), accent, Enum.Material.Metal)
	elseif hat == "crown" then
		block(fig, "Crown", Vector3.new(1.4, 0.5, 1.4), base * CFrame.new(0, 6.6, 0), accent, Enum.Material.Metal)
	elseif hat == "antenna" then
		block(fig, "Antenna", Vector3.new(0.2, 1.4, 0.2), base * CFrame.new(0, 7, 0), accent, Enum.Material.Neon)
	end
	-- a small light in the accent colour (lantern, neon sign, campfire...)
	local glow =
		block(fig, "Glow", Vector3.new(0.5, 0.7, 0.5), base * CFrame.new(1.9, 2.5, -0.6), accent, Enum.Material.Neon)
	if not (opts and opts.light == false) then
		local light = Instance.new("PointLight")
		light.Color = accent
		light.Range = 12
		light.Brightness = 1.2
		light.Parent = glow
	end
	return torso
end

local function factionBooth(parent: Instance, f: any, cf: CFrame): Part
	local b = f.booth
	local color, accent = rgb(b.color), rgb(b.accent)
	local material = (Enum.Material :: any)[b.material] or Enum.Material.Wood
	local folder = Instance.new("Folder")
	folder.Name = "Booth_" .. f.id
	folder.Parent = parent
	-- local -Z faces the plaza: counter in front, back wall with the sign behind the NPC
	block(folder, "Floor", Vector3.new(16, 0.4, 12), cf * CFrame.new(0, 0.2, 0), color, material)
	block(folder, "Counter", Vector3.new(12, 3.5, 2), cf * CFrame.new(0, 1.75, -4), color, material)
	block(folder, "CounterTop", Vector3.new(12.4, 0.3, 2.4), cf * CFrame.new(0, 3.65, -4), accent)
	block(folder, "PostL", Vector3.new(0.8, 10, 0.8), cf * CFrame.new(-7.6, 5, -5.6), color, material)
	block(folder, "PostR", Vector3.new(0.8, 10, 0.8), cf * CFrame.new(7.6, 5, -5.6), color, material)
	block(folder, "Awning", Vector3.new(16.5, 0.5, 12.5), cf * CFrame.new(0, 10.2, 0), accent, Enum.Material.Fabric)
	block(folder, "Back", Vector3.new(16, 10, 0.6), cf * CFrame.new(0, 5, 5.7), color, material)
	-- Front signage sits above the vendor and faces the plaza.
	local signPart =
		block(folder, "Sign", Vector3.new(12, 2.4, 0.3), cf * CFrame.new(0, 8.45, -5.87), Color3.fromRGB(20, 20, 24))
	sign(signPart, if f.status == "open" then b.sign else b.sign .. " · SOON", accent)
	signPart.CanCollide = false
	trim(folder, f.genre, cf, color, accent)
	-- the NPC stands behind the counter, facing the plaza
	return npcFigure(folder, f.npc, cf * CFrame.new(0, 0.4, 1.5))
end

FactionBooths.npcFigure = npcFigure

-- H8 (OT-238, hub.md sections 3 and 7, hub D1/D6): the V2 layout puts each
-- open faction's booth on its HubDistricts wedge axis, and the locked Neon
-- Spire wedge's two vendors (Unit K-7 for scifi, Vex for cyberpunk) keep a
-- small counter at the fog line so their shops stay available.
FactionBooths.BoothRadius = 95
FactionBooths.FogRadius = 132
FactionBooths.FogLineFactionIds = table.freeze({ "scifi", "cyberpunk" })

local function sharedModule(name: string): any?
	local ok, module = pcall(function(): any
		local shared = (game :: any):GetService("ReplicatedStorage"):WaitForChild("Shared")
		return require(shared:WaitForChild(name)) :: any
	end)
	return if ok then module else nil
end

local function isLayoutV2(districts: any?): boolean
	if districts ~= nil then
		return true
	end
	local config = sharedModule("Config")
	return config ~= nil and config.Hub ~= nil and config.Hub.LayoutV2 == true
end

local function groundY(x: number, z: number): number
	local layout = sharedModule("HubLayout")
	local shape = sharedModule("HubTerrainShape")
	if layout and shape and layout.Main then
		local top = shape.topY(layout.Main, x, z)
		if type(top) == "number" then
			return top
		end
	end
	return if layout and layout.Plaza then layout.Plaza.top else 0
end

local function plazaCentre(): (number, number)
	local layout = sharedModule("HubLayout")
	if layout and layout.Plaza then
		return layout.Plaza.x or 0, layout.Plaza.z or 0
	end
	return 0, 0
end

local function fogCounter(parent: Instance, f: any, cf: CFrame): Part
	local b = f.booth
	local color, accent = rgb(b.color), rgb(b.accent)
	local material = (Enum.Material :: any)[b.material] or Enum.Material.Wood
	local folder = Instance.new("Folder")
	folder.Name = "FogCounter_" .. f.id
	folder:SetAttribute("FactionId", f.id)
	folder:SetAttribute("FogLine", true)
	folder.Parent = parent
	block(folder, "Floor", Vector3.new(12, 0.4, 9), cf * CFrame.new(0, 0.2, 0), color, material)
	block(folder, "Counter", Vector3.new(10, 3.5, 2), cf * CFrame.new(0, 1.75, -3), color, material)
	block(folder, "CounterTop", Vector3.new(10.4, 0.3, 2.4), cf * CFrame.new(0, 3.65, -3), accent)
	local signPart =
		block(folder, "Sign", Vector3.new(10, 2.2, 0.3), cf * CFrame.new(0, 7, -4.5), Color3.fromRGB(20, 20, 24))
	sign(signPart, if f.status == "open" then b.sign else b.sign .. " · SOON", accent)
	signPart.CanCollide = false
	return npcFigure(folder, f.npc, cf * CFrame.new(0, 0.4, 1))
end

-- V2: booths on wedge axes, fog-line counters for the locked wedge (D1).
-- `districts` is injectable for tests; it defaults to HubDistricts.
function FactionBooths.buildV2(root: Instance, factions: { any }, districts: any?): { [string]: BasePart }
	local wedges: { any }
	if districts == nil then
		local loaded = sharedModule("HubDistricts")
		wedges = if loaded then loaded.wedges else {}
	else
		wedges = districts.wedges or districts
	end
	local byGenre: { [string]: any } = {}
	for _, wedge in wedges do
		for _, genreId in wedge.genreIds or {} do
			byGenre[genreId] = wedge
		end
	end
	local cx, cz = plazaCentre()
	local function frame(wedge: any, radius: number, side: number): CFrame
		local a = math.rad(wedge.axis)
		local ux, uz = math.sin(a), -math.cos(a)
		local vx, vz = math.cos(a), math.sin(a)
		local x, z = cx + ux * radius + vx * side, cz + uz * radius + vz * side
		return CFrame.new(x, groundY(x, z), z) * CFrame.Angles(0, wedge.rotation or -a, 0)
	end
	-- Group booth factions by wedge so Rustline's two vendors sit side by side.
	local groups: { [string]: { any } } = {}
	local order: { string } = {}
	for _, f in factions do
		local wedge = byGenre[f.genre]
		if wedge and not table.find(FactionBooths.FogLineFactionIds, f.id) then
			if not groups[wedge.id] then
				groups[wedge.id] = {}
				table.insert(order, wedge.id)
			end
			table.insert(groups[wedge.id], f)
		end
	end
	local booths: { [string]: BasePart } = {}
	for _, wedgeId in order do
		local list = groups[wedgeId]
		table.sort(list, function(a: any, b: any): boolean
			return (a.order or 0) < (b.order or 0)
		end)
		local wedge = byGenre[list[1].genre]
		for i, f in list do
			if not booths[f.id] then
				local side = (i - (#list + 1) / 2) * 22
				booths[f.id] = factionBooth(root, f, frame(wedge, FactionBooths.BoothRadius, side))
			end
		end
	end
	-- Fog-line counters (D1): K-7 and Vex, side by side on the locked axis.
	local fog: { any } = {}
	for _, f in factions do
		if table.find(FactionBooths.FogLineFactionIds, f.id) and byGenre[f.genre] and not booths[f.id] then
			table.insert(fog, f)
		end
	end
	table.sort(fog, function(a: any, b: any): boolean
		return (a.order or 0) < (b.order or 0)
	end)
	for i, f in fog do
		local wedge = byGenre[f.genre]
		local side = (i - (#fog + 1) / 2) * 20
		booths[f.id] = fogCounter(root, f, frame(wedge, FactionBooths.FogRadius, side))
	end
	-- Any faction with no wedge (hidden/new) keeps a legacy slot, if one is free.
	for _, f in factions do
		if not booths[f.id] then
			local slot = BOOTH_SLOTS[f.order]
			if slot then
				booths[f.id] = factionBooth(root, f, slot)
			end
		end
	end
	-- Landmark seeds share the V2 hub (HubWorld cannot be edited for H8).
	pcall(function()
		local landmarks = require((script.Parent :: any):WaitForChild("HubLandmarks")) :: any
		if landmarks and landmarks.build then
			landmarks.build(root)
		end
	end)
	return booths
end

-- Builds every faction's booth in its `order` slot. Returns factionId -> NPC torso part.
-- Behind Config.Hub.LayoutV2 (hub D6) this builds the H8 wedge layout instead;
-- with the flag off (or unreadable offline) the legacy slots are unchanged.
function FactionBooths.build(root: Instance, factions: { any }): { [string]: BasePart }
	if isLayoutV2(nil) then
		return FactionBooths.buildV2(root, factions)
	end
	local booths: { [string]: BasePart } = {}
	for _, f in factions do
		local slot = BOOTH_SLOTS[f.order]
		if slot and not booths[f.id] then
			booths[f.id] = factionBooth(root, f, slot)
		end
	end
	return booths
end

return FactionBooths
