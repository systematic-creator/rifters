--!strict
-- Seven primitive-part footbridges. Deck surfaces share sampled seam points so
-- the mild arch never introduces a step requiring a jump.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local FactionRegistry = require(Shared:WaitForChild("FactionRegistry"))
local HubLayout = require(Shared:WaitForChild("HubLayout"))

local HubBridges = {}
local SEGMENTS = 10
local DECK_HEIGHT, DECK_WIDTH = 0.6, 8
local SEAM = 0.14
local WOOD = { Color3.fromRGB(95, 69, 47), Color3.fromRGB(109, 79, 53) }
local METAL = Color3.fromRGB(66, 64, 65)

local function block(
	parent: Instance,
	name: string,
	size: Vector3,
	pivot: CFrame,
	color: Color3,
	material: Enum.Material,
	solid: boolean
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = pivot
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = solid
	p.CanTouch = false
	p.CanQuery = solid
	p.CastShadow = material ~= Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function point(p: HubLayout.Point): Vector3
	return Vector3.new(p.x, p.y, p.z)
end

local function makeBridge(folder: Folder, entry: HubLayout.Bridge, glow: Color3)
	local model = Instance.new("Model")
	model.Name = "Bridge_" .. entry.faction
	model:SetAttribute("FactionId", entry.faction)
	model:SetAttribute("Evolved", false)

	local a, b = point(entry.from), point(entry.to)
	local delta = b - a
	local horizontal = Vector3.new(delta.X, 0, delta.Z)
	local levelFrame = CFrame.lookAt(Vector3.zero, horizontal)
	local side = levelFrame.RightVector
	-- 4*h is the largest additional vertical derivative (per unit t).
	-- Western is the steepest bridge; cap the arch so even it stays below 9 degrees.
	local riseRoom = math.max(0, horizontal.Magnitude * math.tan(math.rad(8.8)) - math.abs(delta.Y))
	local crown = math.min(0.8, riseRoom / 4)
	local function sample(t: number): Vector3
		return a + delta * t + Vector3.yAxis * (4 * crown * t * (1 - t))
	end

	for i = 1, SEGMENTS do
		local startPoint, finish = sample((i - 1) / SEGMENTS), sample(i / SEGMENTS)
		local frame = CFrame.lookAt((startPoint + finish) / 2, finish)
		block(
			model,
			"Deck_" .. i,
			Vector3.new(DECK_WIDTH, DECK_HEIGHT, (finish - startPoint).Magnitude + SEAM),
			frame - frame.UpVector * (DECK_HEIGHT / 2),
			WOOD[(i - 1) % #WOOD + 1],
			Enum.Material.WoodPlanks,
			true
		)
	end

	for pair = 1, SEGMENTS / 2 do
		local startPoint, finish = sample((pair - 1) * 2 / SEGMENTS), sample(pair * 2 / SEGMENTS)
		local center = (startPoint + finish) / 2
		local run = (finish - startPoint).Magnitude + SEAM
		local frame = CFrame.lookAt(center, finish)
		for _, direction in { -1, 1 } do
			local tag = if direction == -1 then "L" else "R"
			local offset = direction * side * (DECK_WIDTH / 2 - 0.18)
			-- Exactly five sections, with one post each and both sides supported.
			block(
				model,
				"Rail_" .. tag .. pair,
				Vector3.new(0.18, 0.18, run),
				frame + offset + Vector3.yAxis * 1.11,
				METAL,
				Enum.Material.Metal,
				true
			)
			block(
				model,
				"Glow_" .. tag .. pair,
				Vector3.new(0.10, 0.09, run),
				frame + offset + Vector3.yAxis * 0.12,
				glow,
				Enum.Material.Neon,
				false
			)
			local post = sample((pair * 2 - 1) / SEGMENTS) + offset + Vector3.yAxis * 0.59
			block(
				model,
				"Post_" .. tag .. pair,
				Vector3.new(0.25, 1.22, 0.25),
				CFrame.new(post) * levelFrame,
				METAL,
				Enum.Material.Metal,
				true
			)
		end
	end

	model.Parent = folder
end

function HubBridges.build(): Folder
	local root = workspace:FindFirstChild("HubWorld")
	assert(root, "Build HubWorld before its bridges and Beacon")
	local existing = root:FindFirstChild("Bridges")
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "Bridges"
	for _, entry in HubLayout.Bridges do
		local faction = FactionRegistry.get(entry.faction)
		local c = if faction then faction.booth.accent else { 172, 172, 178 }
		makeBridge(folder, entry, Color3.fromRGB(c[1], c[2], c[3]))
	end
	folder.Parent = root
	return folder
end

return HubBridges
