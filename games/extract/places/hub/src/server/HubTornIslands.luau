--!strict
-- Persistent, primitive scenery on faction-island models. HubIslands owns
-- stage content; HubEvolved translates every descendant of the model.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("HubLayout"))
local Shape = require(Shared:WaitForChild("HubTerrainShape"))

type Point = { number }
type Piece = {
	name: string,
	at: Point,
	size: Point,
	color: Point,
	material: string?,
	shape: string?,
	angles: Point?,
	transparency: number?,
	fog: { rate: number, color: Point }?,
}
type Assembly = {
	name: string,
	zone: string,
	at: Point,
	foot: Point?,
	parts: { Piece },
}
type Specs = { [string]: { Assembly } }

local HubTornIslands = {}

local function pcm(v: Point): Vector3
	return Vector3.new(v[1], v[2], v[3])
end

local function loadSpecs(): Specs
	local out: Specs = {}
	local requireModule: (ModuleScript) -> any = require :: any
	local dir = Shared:FindFirstChild("HubTornSpecs")
	if dir then
		for _, module in dir:GetChildren() do
			if module:IsA("ModuleScript") and Layout.ByFaction[module.Name] then
				out[module.Name] = requireModule(module)
			end
		end
	end
	return out
end

local function folder(parent: Instance, name: string): Folder
	local new = Instance.new("Folder")
	new.Name, new.Parent = name, parent
	return new
end

local function originFor(layout: Layout.Island, a: Assembly): CFrame
	local x, z = layout.x + a.at[1], layout.z + a.at[3]
	local y = layout.y
	if a.zone == "Rim" then
		-- Sample under the actual foot, not under a mushroom cap farther out in
		-- the void. Nothing uses the stage turf (which grows inside r45).
		local foot = a.foot or { 0, 0 }
		local floor = assert(Shape.topY(layout, x, z), "torn rim anchor must sit on terrain")
		for _, dx in { -foot[1], 0, foot[1] } do
			for _, dz in { -foot[2], 0, foot[2] } do
				floor = math.max(floor, Shape.topY(layout, x + dx, z + dz) or floor)
			end
		end
		y = floor
	end
	return CFrame.new(x, y + a.at[2], z)
end

local function add(assembly: Folder, base: CFrame, d: Piece, offset: Vector3, phase: number?, faction: string)
	local shape = d.shape or "Block"
	local p: BasePart
	if shape == "Wedge" then
		p = Instance.new("WedgePart")
	else
		local part = Instance.new("Part")
		part.Shape = (Enum.PartType :: any)[shape]
		part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p = part
	end
	local c = d.color
	local material = d.material or "SmoothPlastic"
	p.Name, p.Size = d.name, pcm(d.size)
	p.Color, p.Material = Color3.fromRGB(c[1], c[2], c[3]), (Enum.Material :: any)[material]
	p.Transparency = d.transparency or 0
	local r = d.angles or { 0, 0, 0 }
	local authored = base * CFrame.new(pcm(d.at)) * CFrame.Angles(math.rad(r[1]), math.rad(r[2]), math.rad(r[3]))
	p.CFrame = authored + offset
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	if phase then
		p:SetAttribute("EX_TornBase", authored)
		p:SetAttribute("EX_TornPhase", phase)
		p:AddTag("EX_Orbit")
	end
	if d.fog then
		assert(faction == "horror" and d.fog.rate > 0 and d.fog.rate <= 8, "only horror may add low-rate rim fog")
		local fog = Instance.new("ParticleEmitter")
		local rgb = d.fog.color
		fog.Name, fog.Rate = "FogSpill", d.fog.rate
		fog.Color = ColorSequence.new(Color3.fromRGB(rgb[1], rgb[2], rgb[3]))
		fog.Lifetime, fog.Speed = NumberRange.new(2, 4), NumberRange.new(0.2, 0.6)
		fog.Size, fog.Transparency = NumberSequence.new(3), NumberSequence.new(0.83)
		fog.EmissionDirection = Enum.NormalId.Bottom
		fog.Parent = p
	end
	p.Parent = assembly
end

-- Explicit root/specs let the offline tools build the exact server parts
-- without faking Roblox's replicated module directory.
function HubTornIslands.build(root: Instance?, specs: Specs?): { Folder }
	local world = root or workspace:FindFirstChild("HubWorld")
	local islands = if world then world:FindFirstChild("Islands") else nil
	local made: { Folder } = {}
	if not islands then
		return made
	end
	local chosen: Specs = specs or loadSpecs()
	for id, spec in chosen do
		local layout, island = Layout.ByFaction[id], islands:FindFirstChild(id)
		if not layout or not island then
			continue
		end
		local old = island:FindFirstChild("Torn")
		if old and old:IsA("Folder") then
			table.insert(made, old)
			continue
		end
		local torn = Instance.new("Folder")
		torn.Name = "Torn"
		local themed = folder(torn, id)
		local zones: { [string]: Folder } = {}
		local moved = island:GetAttribute("EvolvedOffset")
		local offset = if typeof(moved) == "Vector3" then moved else Vector3.zero
		for i, a in spec do
			local zone = zones[a.zone]
			if not zone then
				zone = folder(themed, a.zone)
				zones[a.zone] = zone
			end
			local item = folder(zone, a.name)
			local base = originFor(layout, a)
			local phase = if a.zone == "Debris" then i * 1.618 else nil
			for _, piece in a.parts do
				add(item, base, piece, offset, phase, id)
			end
		end
		torn.Parent = island
		table.insert(made, torn)
	end
	return made
end

return HubTornIslands
