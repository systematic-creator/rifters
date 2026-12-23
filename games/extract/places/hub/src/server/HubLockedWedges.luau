--!strict
-- H10 staged builder; the H14 layout switch owns the live call to build().
-- hub_budget and hub_clipping use the same build(parent) entry point.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local HubDistricts = require(Shared:WaitForChild("HubDistricts"))
local HubLayout = require(Shared:WaitForChild("HubLayout"))
local HubTerrainShape = require(Shared:WaitForChild("HubTerrainShape"))

local HubLockedWedges = {}
local TAG = "EX_HubLockedWedge"
local FOG = Color3.fromRGB(83, 93, 114)
local SHADOW = Color3.fromRGB(41, 49, 67)
local FOG_LINE_OFFSET = 28 -- leave a public approach to H8's fog-line counters
local ARC_SEGMENTS = 6

local function point(angle: number, radius: number): Vector3
	local theta = math.rad(angle)
	local plaza = HubLayout.Plaza
	return Vector3.new(plaza.x + math.sin(theta) * radius, plaza.top, plaza.z - math.cos(theta) * radius)
end

local function groundAt(position: Vector3): number
	local plaza = HubLayout.Plaza
	if (position.X - plaza.x) ^ 2 + (position.Z - plaza.z) ^ 2 <= plaza.radius ^ 2 then
		local y = HubTerrainShape.topY(HubLayout.Main, position.X, position.Z)
		return math.max(plaza.top, y or -math.huge)
	end
	return HubTerrainShape.topY(HubLayout.Main, position.X, position.Z) or plaza.top
end

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, solid: boolean): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Anchored = true
	p.CastShadow = false
	p.CanCollide = solid
	p.CanTouch = false
	p.CanQuery = solid
	p.Transparency = if solid then 1 else 0
	p.Parent = parent
	return p
end

local function wall(parent: Folder, a: Vector3, b: Vector3)
	local centre = (a + b) / 2
	-- Start below both ends and extend above the higher end so the barrier
	-- has no gap over sloping ground or at a joint.
	local aY, bY, midY = groundAt(a), groundAt(b), groundAt(centre)
	local bottom = math.min(aY, bY, midY) - 4
	local top = math.max(aY, bY, midY) + 24
	local at = Vector3.new(centre.X, (bottom + top) / 2, centre.Z)
	part(parent, "Blocker", Vector3.new(1, top - bottom, (b - a).Magnitude + 0.5), CFrame.lookAt(at, at + b - a), true)
end

local function bounds(wedge: HubDistricts.Wedge): (number, number, number, number)
	local width = (wedge.endAngle - wedge.startAngle) % 360
	-- Keep the shared seam traversable; neighboring closed sectors never
	-- install duplicate collision along the same boundary.
	return wedge.startAngle + 2, width - 4, wedge.innerRadius + FOG_LINE_OFFSET, wedge.outerRadius
end

local function blockers(parent: Model, wedge: HubDistricts.Wedge)
	local folder = Instance.new("Folder")
	folder.Name = "Blockers"
	local start, width, inner, outer = bounds(wedge)
	for _, radius in { inner, outer } do
		for i = 0, ARC_SEGMENTS - 1 do
			wall(
				folder,
				point(start + width * i / ARC_SEGMENTS, radius),
				point(start + width * (i + 1) / ARC_SEGMENTS, radius)
			)
		end
	end
	for _, angle in { start, start + width } do
		local middle = (inner + outer) / 2
		wall(folder, point(angle, inner), point(angle, middle))
		wall(folder, point(angle, middle), point(angle, outer))
	end
	folder.Parent = parent
end

local function restOnGround(at: Vector3, size: Vector3, yaw: number): CFrame
	local facing = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
	local ground = groundAt(at)
	for _, x in { -0.45, 0, 0.45 } do
		for _, z in { -0.45, 0, 0.45 } do
			ground = math.max(ground, groundAt(facing * Vector3.new(size.X * x, 0, size.Z * z)))
		end
	end
	return facing + Vector3.new(0, ground + size.Y / 2 - at.Y, 0)
end

local function visuals(parent: Model, wedge: HubDistricts.Wedge)
	local folder = Instance.new("Folder")
	folder.Name = "FogVisuals"
	local start, width, _, outer = bounds(wedge)
	-- Keep the visible bank along the outer shelf, not on the legacy
	-- plaza footprint (beacon, booths and the first path stones).
	for i = 0, 5 do
		local angle = start + width * (i + 0.5) / 6
		local at = point(angle, outer - 20 + (i % 2) * 2)
		local height = if i % 2 == 0 then 10 else 7
		local size = Vector3.new(16, height, 12)
		local fog = part(folder, "FogBank", size, restOnGround(at, size, -math.rad(angle)), false)
		fog.Shape = Enum.PartType.Ball
		fog.Color = FOG:Lerp(SHADOW, i % 2 * 0.28)
		fog.Material = Enum.Material.SmoothPlastic
	end
	for i, along in { 0.18, 0.5, 0.75 } do
		local at = point(start + width * along, outer - 6 - (i % 2) * 2)
		local size = Vector3.new(5 + i, 8 + (i % 2) * 6, 6)
		local form = part(folder, "UnlitSilhouette", size, restOnGround(at, size, wedge.rotation), false)
		form.Color = SHADOW
		form.Material = if wedge.fogLineFactionIds then Enum.Material.Metal else Enum.Material.Slate
	end
	folder.Parent = parent
end

-- Server-only; no remotes. When a lock opens, collision goes away at
-- once, while HubVisuals fades the non-interactive opaque decoration.
function HubLockedWedges.setLocked(model: Model, wedge: HubDistricts.Wedge, locked: boolean)
	if model:GetAttribute("WedgeId") ~= wedge.id then
		return
	end
	local folder = model:FindFirstChild("Blockers")
	if locked and not folder then
		blockers(model, wedge)
	elseif not locked and folder then
		folder:Destroy()
	end
	model:SetAttribute("Locked", locked)
end

function HubLockedWedges.build(parent: Instance): Folder
	local existing = parent:FindFirstChild("LockedWedges")
	if existing and existing:IsA("Folder") then
		return existing
	end
	local root = Instance.new("Folder")
	root.Name = "LockedWedges"
	for _, wedge in HubDistricts.wedges do
		if wedge.locked then
			local model = Instance.new("Model")
			model.Name = wedge.name
			model:SetAttribute("WedgeId", wedge.id)
			visuals(model, wedge)
			HubLockedWedges.setLocked(model, wedge, true)
			model:AddTag(TAG)
			model.Parent = root
		end
	end
	root.Parent = parent
	return root
end

return HubLockedWedges
