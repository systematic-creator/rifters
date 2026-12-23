--!strict
-- Builds faction islands from pure stage specs. Geometry is server-owned so collisions and
-- streamed content remain authoritative; HubVisuals only animates and hides what is replicated.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FactionRegistry = require(Shared:WaitForChild("FactionRegistry"))
local HubLayout = require(Shared:WaitForChild("HubLayout"))
local HubStageSchema = require(Shared:WaitForChild("HubStageSchema"))
local Strings = require(Shared:WaitForChild("Strings"))
local StageModules = Shared:WaitForChild("HubStageSpecs")

local HubIslands = {}
local built = false
local records: { [string]: { model: Model, spec: any, groups: { [string]: Instance } } } = {}

local function rgb(value: any, fallback: Color3): Color3
	if
		type(value) == "table"
		and type(value[1]) == "number"
		and type(value[2]) == "number"
		and type(value[3]) == "number"
	then
		return Color3.fromRGB(value[1], value[2], value[3])
	end
	return fallback
end

local function colors(faction: any): { primary: Color3, accent: Color3 }
	local booth = faction.booth or {}
	return {
		primary = rgb(booth.color, Color3.fromRGB(100, 100, 100)),
		accent = rgb(booth.accent, Color3.fromRGB(120, 220, 255)),
	}
end

local loadSpec: (ModuleScript) -> any = require :: any

local function specFor(faction: any): any
	local module = StageModules:FindFirstChild(faction.id) or StageModules:FindFirstChild("frontier")
	if not module or not module:IsA("ModuleScript") then
		module = StageModules:FindFirstChild("frontier")
	end
	local spec = if module and module:IsA("ModuleScript") then loadSpec(module) else { groups = {} }
	local valid = HubStageSchema.validate(spec, faction)
	if not valid then
		warn(`[HubIslands] invalid spec for {faction.id}; using empty island`)
	end
	return HubStageSchema.settle(spec)
end

local function dimensions(size: any): (number, number, number)
	return size[1] or size.x, size[2] or size.y, size[3] or size.z
end

local function partFor(parent: Instance, descriptor: any, origin: CFrame, palette: any): BasePart
	local shape = descriptor.shape
	local instance = Instance.new(if shape == "Wedge" then "WedgePart" else "Part") :: BasePart
	instance.Name = descriptor.name
	local sx, sy, sz = dimensions(descriptor.size)
	instance.Size = Vector3.new(sx, sy, sz)
	local cf = descriptor.cf
	instance.CFrame = origin * CFrame.new(cf.x, cf.y, cf.z) * CFrame.Angles(0, cf.rotY or 0, 0)
	instance.Color = if descriptor.color == "accent"
		then palette.accent
		elseif descriptor.color == "primary" then palette.primary
		else rgb(descriptor.color, palette.primary)
	instance.Material = (Enum.Material :: any)[descriptor.material] or Enum.Material.SmoothPlastic
	instance.Anchored = true
	instance.CanCollide = descriptor.collide == true
	instance.CanTouch = false
	instance.CanQuery = descriptor.collide == true
	instance.TopSurface = Enum.SurfaceType.Smooth
	instance.BottomSurface = Enum.SurfaceType.Smooth
	if shape == "Ball" or shape == "Cylinder" then
		(instance :: Part).Shape = (Enum.PartType :: any)[shape]
	end
	instance:SetAttribute("GrowthReady", false)
	instance.Parent = parent
	if descriptor.glow then
		local light = Instance.new("PointLight")
		light.Color = instance.Color
		light.Range = 12
		light.Brightness = 0.8
		light.Shadows = false
		light.Parent = instance
	end
	return instance
end

local function groupShouldBeActive(spec: any, target: number, groupId: string): boolean
	local active = false
	for stage = 1, target do
		for _, group in spec.groups do
			if group.stage == stage then
				if group.id == groupId then
					active = true
				end
				for _, removed in group.remove or {} do
					if removed == groupId then
						active = false
					end
				end
			end
		end
	end
	return active
end

local function setGroup(record: any, faction: any, group: any, origin: CFrame)
	local folder = Instance.new("Model")
	folder.Name = group.id
	folder:SetAttribute("Stage", group.stage)
	local palette = colors(faction)
	for _, descriptor in group.parts do
		partFor(folder, descriptor, origin, palette)
	end
	folder.Parent = record.model.Content
	record.groups[group.id] = folder
end

-- The turf is a ground cover, not a raised floor: the stage specs stand on island-local y = 0
-- (the terrain top), so its top face sits TURF_TOP above the terrain at every stage and only its
-- radius grows. It also stops at the flat area, so it never hangs over the island's rolled lip.
local TURF_RADIUS = { 14, 24, 33, 41, 48 }
local TURF_THICKNESS = 0.1
local TURF_TOP = 0.04

local function updateTurf(record: any, faction: any, stage: number, origin: CFrame, palette: any)
	local old = record.model.Content:FindFirstChild("Turf")
	if old then
		old:Destroy()
	end
	local radius = math.min(TURF_RADIUS[stage], HubLayout.ByFaction[faction.id].flatRadius)
	local turf = Instance.new("Part")
	turf.Name = "Turf"
	turf.Shape = Enum.PartType.Cylinder
	turf.Size = Vector3.new(TURF_THICKNESS, radius * 2, radius * 2)
	turf.CFrame = origin * CFrame.new(0, TURF_TOP - TURF_THICKNESS / 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
	turf.Color = palette.primary:Lerp(Color3.fromRGB(70, 150, 75), 0.55)
	turf.Material = Enum.Material.Grass
	turf.Anchored = true
	turf.CanCollide = false
	turf.CanTouch = false
	turf.CanQuery = false
	turf:SetAttribute("GrowthReady", true)
	turf.Parent = record.model.Content
end

local function updatePillar(record: any, faction: any, stage: number, origin: CFrame)
	local model = record.model
	local islands = assert(model.Parent, "faction model is not parented")
	local beacons = islands:FindFirstChild("Beacons")
	if not beacons then
		beacons = Instance.new("Folder")
		beacons.Name = "Beacons"
		beacons.Parent = islands
	end
	local holder = beacons:FindFirstChild(faction.id)
	if not holder then
		local persistent = Instance.new("Model")
		persistent.Name = faction.id
		persistent.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		persistent.Parent = beacons
		holder = persistent
	end
	local existing = holder:FindFirstChild("BeaconPillar")
	if existing then
		existing:Destroy()
	end
	local pillar = Instance.new("Part")
	pillar.Name = "BeaconPillar"
	pillar.Size = Vector3.new(0.8, 20 + 12 * stage, 0.8)
	pillar.CFrame = origin * CFrame.new(0, pillar.Size.Y / 2, 0)
	pillar.Color = colors(faction).accent
	pillar.Material = Enum.Material.Neon
	pillar.Anchored = true
	pillar.CanCollide = false
	pillar.CanTouch = false
	pillar.CanQuery = false
	pillar.CastShadow = false
	pillar:SetAttribute("GrowthReady", true)
	pillar.Parent = holder

	if not record.pillarOffsetConnection then
		-- HubEvolved moves the island model, not this separate streaming model.
		-- Listen once per faction and move whichever stage pillar is current.
		local moved = model:GetAttribute("EvolvedOffset")
		local baseOrigin = origin - (if typeof(moved) == "Vector3" then moved else Vector3.zero)
		record.pillarOffsetConnection = model:GetAttributeChangedSignal("EvolvedOffset"):Connect(function()
			local current = holder:FindFirstChild("BeaconPillar")
			if current and current:IsA("BasePart") then
				local offset = model:GetAttribute("EvolvedOffset")
				local target = baseOrigin + (if typeof(offset) == "Vector3" then offset else Vector3.zero)
				current.CFrame = target * CFrame.new(0, current.Size.Y / 2, 0)
			end
		end)
	end
end

local function updatePlaque(record: any, faction: any, stage: number, origin: CFrame)
	local old = record.model.Content:FindFirstChild("Plaque")
	if old then
		old:Destroy()
	end
	local board = Instance.new("Part")
	board.Name = "Plaque"
	board.Size = Vector3.new(8, 4, 0.25)
	board.CFrame = origin * CFrame.new(0, 2.1, -17)
	board.Color = colors(faction).primary:Lerp(Color3.fromRGB(20, 20, 24), 0.5)
	board.Material = Enum.Material.WoodPlanks
	board.Anchored = true
	board.CanCollide = false
	board.CanTouch = false
	board.CanQuery = false
	local topName = record.model:GetAttribute("TopName")
	local isStub = faction.status == "stub"
	local tier = faction.tiers[stage]
	local text = if isStub
		then Strings.get("hub.stage.soon")
		else `{faction.name}\n{Strings.get("hub.stage.title", { name = tier.name })}\n{Strings.get(
			"hub.stage.level",
			{ stage = stage }
		)}`
	if type(topName) == "string" and topName ~= "" and not isStub then
		text ..= `\n{Strings.get("hub.stage.raised_by", { name = topName })}`
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 24
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = colors(faction).accent
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextWrapped = true
	label.Text = text
	label.Parent = gui
	gui.Parent = board
	board.Parent = record.model.Content
end

local function apply(record: any, faction: any, stage: number)
	local island = HubLayout.ByFaction[faction.id]
	-- OT-045: the evolved hub moves each island once; new stage content follows it.
	local moved = record.model:GetAttribute("EvolvedOffset")
	local offset = if typeof(moved) == "Vector3" then moved else Vector3.zero
	local origin = CFrame.new(island.x + offset.X, island.y + offset.Y, island.z + offset.Z)
	for _, group in record.spec.groups do
		local wanted = groupShouldBeActive(record.spec, stage, group.id)
		local existing = record.groups[group.id]
		if wanted and not existing then
			setGroup(record, faction, group, origin)
		elseif not wanted and existing then
			existing:SetAttribute("Dismantle", true)
			task.delay(2, function()
				if existing.Parent then
					existing:Destroy()
				end
				if record.groups[group.id] == existing then
					record.groups[group.id] = nil
				end
			end)
			record.groups[group.id] = nil
		end
	end
	local palette = colors(faction)
	updateTurf(record, faction, stage, origin, palette)
	updatePillar(record, faction, stage, origin)
	updatePlaque(record, faction, stage, origin)
end

local function makeIsland(root: Instance, faction: any): Model
	local model = Instance.new("Model")
	model.Name = faction.id
	local content = Instance.new("Folder")
	content.Name = "Content"
	content.Parent = model
	model.Parent = root
	local record = { model = model, spec = specFor(faction), groups = {} }
	records[faction.id] = record
	model:GetAttributeChangedSignal("Stage"):Connect(function()
		local stage = math.clamp(tonumber(model:GetAttribute("Stage")) or 1, 1, 5)
		apply(record, faction, stage)
	end)
	model:GetAttributeChangedSignal("TopName"):Connect(function()
		local stage = math.clamp(tonumber(model:GetAttribute("Stage")) or 1, 1, 5)
		apply(record, faction, stage)
	end)
	apply(record, faction, 1)
	return model
end

function HubIslands.build(): Folder
	local root = workspace:FindFirstChild("HubWorld")
	if not root then
		error("HubWorld must be built before HubIslands")
	end
	local islands = root:FindFirstChild("Islands")
	if not islands then
		islands = Instance.new("Folder")
		islands.Name = "Islands"
		islands.Parent = root
	end
	if built then
		return islands :: Folder
	end
	built = true
	for _, faction in FactionRegistry.all() do
		if not records[faction.id] then
			makeIsland(islands, faction)
		end
	end
	return islands :: Folder
end

return HubIslands
