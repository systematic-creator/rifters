--!strict
-- Geometry only: the evolution and ritual tasks own all interactive behavior.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local FactionRegistry = require(Shared:WaitForChild("FactionRegistry"))
local HubLayout = require(Shared:WaitForChild("HubLayout"))

local HubBeacon = {}
local STONE = Color3.fromRGB(68, 68, 78)
local EDGE = Color3.fromRGB(95, 94, 111)
local OFF = Color3.fromRGB(48, 48, 49)

local function block(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	tint: Color3,
	material: Enum.Material,
	solid: boolean
): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = name, size, cf
	p.Color, p.Material = tint, material
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = solid, solid, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function disc(
	parent: Instance,
	name: string,
	center: Vector3,
	radius: number,
	height: number,
	tint: Color3,
	material: Enum.Material,
	solid: boolean
): Part
	local cf = CFrame.new(center) * CFrame.Angles(0, 0, math.pi / 2)
	local p = block(parent, name, Vector3.new(height, radius * 2, radius * 2), cf, tint, material, solid)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function soon(parent: Instance, position: Vector3, outward: Vector3)
	local plate = block(
		parent,
		"SoonPlate",
		Vector3.new(1.35, 0.52, 0.09),
		CFrame.lookAt(position, position + outward),
		STONE,
		Enum.Material.Slate,
		false
	)
	local face = Instance.new("SurfaceGui")
	face.Face = Enum.NormalId.Front
	face.MaxDistance = 36
	face.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	face.PixelsPerStud = 46
	face.Parent = plate
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = "SOON"
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(223, 205, 172)
	label.Font = Enum.Font.GothamBold
	label.Parent = face
end

-- Keep HubEvolution's model, ring and faction keys. The low foundation anchors
-- its model prompt within reach, even though the crystal rises above the gates.
local function buildRift(beacon: Model, base: Vector3)
	local slate = Enum.Material.Slate
	local rock = Color3.fromRGB(43, 39, 59)
	local violet = Color3.fromRGB(164, 98, 255)
	disc(beacon, "Courtyard", base + Vector3.yAxis * 0.05, 13, 0.1, STONE, slate, true)
	local ring = disc(beacon, "RitualRing", base + Vector3.yAxis * 0.13, 12, 0.04, violet, Enum.Material.Neon, false)
	ring.Transparency = 1
	beacon.PrimaryPart =
		disc(beacon, "RiftPillar", base + Vector3.yAxis * 1.6, HubLayout.Rift.radius, 3, rock, slate, true)
	disc(beacon, "Crown", base + Vector3.yAxis * 3.3, 3, 0.4, EDGE, slate, true)
	for i, h in { 9, 13, 7, 11, 8 } do
		local cf = CFrame.new(base) * CFrame.Angles(0, i * 2 * math.pi / 5, 0)
		block(beacon, "Basalt" .. i, Vector3.new(1.6, h, 1.2), cf * CFrame.new(0, 3.5 + h / 2, 1.9), rock, slate, true)
	end
	local crystal = block(
		beacon,
		"RiftCrystal",
		Vector3.new(1.8, 20, 1.8),
		CFrame.new(base + Vector3.yAxis * 13.5) * CFrame.Angles(0, math.pi / 4, 0),
		violet,
		Enum.Material.Neon,
		false
	)
	block(
		beacon,
		"CrystalTip",
		Vector3.new(1.8, 1.8, 1.8),
		CFrame.new(base + Vector3.yAxis * 23.5) * CFrame.Angles(0, math.pi / 4, math.pi / 4),
		violet,
		Enum.Material.Neon,
		false
	)
	-- Offline geometry tools have no tween service.
	if TweenInfo then
		game:GetService("TweenService")
			:Create(
				crystal,
				TweenInfo.new(3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Color = Color3.fromRGB(224, 184, 255) }
			)
			:Play()
	end
end

function HubBeacon.build(): Model
	local root = workspace:FindFirstChild("HubWorld")
	assert(root, "Build HubWorld before its bridges and Beacon")
	local existing = root:FindFirstChild("Beacon")
	if existing and existing:IsA("Model") then
		return existing
	end
	local beacon = Instance.new("Model")
	beacon.Name = "Beacon"
	local ok, config = pcall(function(): any
		return require(Shared:WaitForChild("Config"))
	end)
	local v2 = ok and config ~= nil and config.Hub ~= nil and config.Hub.LayoutV2 == true
	local layout = if v2 then HubLayout.Rift else HubLayout.Beacon
	local base = Vector3.new(layout.x, layout.y, layout.z)
	if v2 then
		buildRift(beacon, base)
	else
		disc(beacon, "BottomStep", base + Vector3.yAxis * 0.3, layout.radius, 0.6, STONE, Enum.Material.Slate, true)
		disc(beacon, "UpperStep", base + Vector3.yAxis * 0.9, layout.radius - 0.6, 0.6, EDGE, Enum.Material.Slate, true)

		-- A shallow, clear socket. Keep the center free for the evolved Tree of Light.
		local socket = Instance.new("Folder")
		socket.Name = "TreeSocket"
		socket.Parent = beacon
		for i = 1, 8 do
			local angle = (i - 1) * math.pi / 4
			local v = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local p = base + v * 1.9 + Vector3.yAxis * 1.27
			block(
				socket,
				"SocketRim_" .. i,
				Vector3.new(1.38, 0.14, 0.19),
				CFrame.lookAt(p, p + v),
				STONE,
				Enum.Material.Slate,
				false
			)
		end
		local ring = disc(
			beacon,
			"RitualRing",
			base + Vector3.yAxis * 0.075,
			12,
			0.04,
			Color3.fromRGB(120, 132, 172),
			Enum.Material.SmoothPlastic,
			false
		)
		ring.Transparency = 0.6
	end

	for _, faction in FactionRegistry.all() do
		local angle = (faction.order - 1) * math.pi * 2 / 7 - math.pi / 2
		local v = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local p = base
			+ v * (if v2 then layout.radius + 0.1 else layout.radius - 1.5)
			+ Vector3.yAxis * (if v2 then 1.6 else 2.7)
		local pillar = block(
			beacon,
			"Pillar_" .. faction.id,
			if v2 then Vector3.new(1.45, 2.4, 0.2) else Vector3.new(0.95, 3, 0.95),
			CFrame.lookAt(p, p + v),
			OFF,
			Enum.Material.Neon,
			true
		)
		pillar:SetAttribute("FactionId", faction.id)
		pillar:SetAttribute("Lit", false)
		if faction.status == "stub" then
			soon(pillar, p + v * (if v2 then 0.15 else 0.54) - Vector3.yAxis * 0.56, v)
		end
	end

	beacon.Parent = root
	return beacon
end

return HubBeacon
