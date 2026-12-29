--!strict
-- H8 (OT-238, hub.md section 7): the five open-district landmark seeds of the
-- new hub layout, one on each HubDistricts wedge axis inside its rim band.
-- Each seed is 8 parts or fewer (HubTornSpecs/landmarks), primitives only, no
-- lights, no emitters, no transparency, at most one Neon part per seed.
-- Built only behind Config.Hub.LayoutV2 (hub D6); with the flag off nothing
-- here builds and the legacy island hub is untouched. The budget tool calls
-- build(parent) to preview the group, so -- like HubResearcher -- the flag is
-- only enforced when running in a real DataModel (Shared is an Instance).
local HubLandmarks = {}

HubLandmarks.Radius = 120 -- seed axis radius: inside the rim band (108 to 132)
HubLandmarks.SideOffset = 18 -- to the side of the axis, clear of the booth on it
HubLandmarks.MaxPartsPerSeed = 8

type SeedPart = {
	name: string,
	offset: { number },
	size: { number },
	color: { number },
	material: string,
	shape: string?,
	angles: { number }?,
}
type Seed = { id: string, wedgeId: string, name: string, genreIds: { string }, parts: { SeedPart } }

local function fallbackSeeds(): { Seed }
	local ok, spec = pcall(function(): any
		local shared = (game :: any):GetService("ReplicatedStorage"):WaitForChild("Shared")
		local dir = shared:WaitForChild("HubTornSpecs")
		return require(dir:WaitForChild("landmarks")) :: any
	end)
	if ok and type(spec) == "table" and type(spec.seeds) == "table" then
		return spec.seeds
	end
	-- Offline fallback (tests load this module with no DataModel): the same
	-- five seeds, kept tiny. HubTornSpecs/landmarks.luau is the canonical copy.
	local function p(n: string, o: { number }, s: { number }, c: { number }, m: string, sh: string?): SeedPart
		return { name = n, offset = o, size = s, color = c, material = m, shape = sh }
	end
	return {
		{
			id = "toonfield_seed",
			wedgeId = "cartoon",
			name = "Toonfield Seed",
			genreIds = { "cartoon" },
			parts = {
				p("Base", { 0, 0.25, 0 }, { 5, 0.5, 5 }, { 110, 183, 56 }, "Grass"),
				p("Stem", { 0, 1.8, 0 }, { 1.1, 2.6, 1.1 }, { 253, 231, 181 }, "Wood"),
				p("Cap", { 0, 3.6, 0 }, { 4.4, 1.8, 4.4 }, { 227, 66, 82 }, "Fabric", "Ball"),
			},
		},
		{
			id = "neon_spire_seed",
			wedgeId = "scifi",
			name = "Neon Spire Seed",
			genreIds = { "scifi", "cyberpunk" },
			parts = {
				p("Base", { 0, 0.25, 0 }, { 5, 0.5, 5 }, { 44, 52, 64 }, "Metal"),
				p("Pylon", { 0, 2.2, 0 }, { 1.2, 3.9, 1.2 }, { 72, 74, 80 }, "Metal"),
				p("BeaconTip", { 0, 4.6, 0 }, { 0.8, 0.8, 0.8 }, { 80, 220, 255 }, "Neon", "Ball"),
			},
		},
		{
			id = "hollow_lane_seed",
			wedgeId = "horror",
			name = "Hollow Lane Seed",
			genreIds = { "horror" },
			parts = {
				p("Base", { 0, 0.25, 0 }, { 5, 0.5, 5 }, { 89, 97, 94 }, "Slate"),
				p("Post", { 0, 2, 0 }, { 0.7, 3.5, 0.7 }, { 57, 62, 60 }, "Metal"),
				p("Lamp", { -0.5, 3.2, -1.4 }, { 0.9, 1, 0.9 }, { 255, 176, 70 }, "Neon"),
			},
		},
		{
			id = "rustline_seed",
			wedgeId = "western",
			name = "Rustline Seed",
			genreIds = { "postapoc", "western" },
			parts = {
				p("Base", { 0, 0.25, 0 }, { 6, 0.5, 5 }, { 150, 110, 72 }, "WoodPlanks"),
				p("PostL", { -2.2, 1.9, 0 }, { 0.6, 3.3, 0.6 }, { 128, 92, 60 }, "Wood"),
				p("PostR", { 2.2, 1.9, 0 }, { 0.6, 3.3, 0.6 }, { 128, 92, 60 }, "Wood"),
				p("Crossbar", { 0, 3.6, 0 }, { 5.6, 0.5, 0.6 }, { 128, 92, 60 }, "WoodPlanks"),
			},
		},
		{
			id = "lumenwild_seed",
			wedgeId = "fantasy",
			name = "Lumenwild Seed",
			genreIds = { "fantasy" },
			parts = {
				p("Base", { 0, 0.25, 0 }, { 5.4, 0.5, 5 }, { 122, 113, 117 }, "Slate"),
				p("PierL", { -1.8, 1.6, 0 }, { 1.1, 2.7, 1.1 }, { 170, 157, 139 }, "Cobblestone"),
				p("PierR", { 1.8, 1.6, 0 }, { 1.1, 2.7, 1.1 }, { 170, 157, 139 }, "Cobblestone"),
				p("ArchTop", { 0, 3.4, 0 }, { 4.8, 0.9, 1.2 }, { 200, 184, 155 }, "Limestone"),
			},
		},
	}
end

local function loadDistricts(): any?
	local ok, districts = pcall(function(): any
		local shared = (game :: any):GetService("ReplicatedStorage"):WaitForChild("Shared")
		return require(shared:WaitForChild("HubDistricts")) :: any
	end)
	return if ok then districts else nil
end

local function isLayoutV2InGame(): boolean?
	-- nil when there is no DataModel to ask (offline tools/tests preview V2).
	local ok, result = pcall(function(): boolean?
		local shared = (game :: any):GetService("ReplicatedStorage"):WaitForChild("Shared")
		if typeof(shared) ~= "Instance" then
			return nil
		end
		local config = require(shared:WaitForChild("Config")) :: any
		return config ~= nil and config.Hub ~= nil and config.Hub.LayoutV2 == true
	end)
	return if ok then result else nil
end

local function groundY(x: number, z: number): number
	local ok, y = pcall(function(): number
		local shared = (game :: any):GetService("ReplicatedStorage"):WaitForChild("Shared")
		local layout = require(shared:WaitForChild("HubLayout")) :: any
		local shape = require(shared:WaitForChild("HubTerrainShape")) :: any
		-- The highest point under the seed's footprint, so no part sinks on a slope.
		local best: number? = nil
		for _, dx in { -3, 0, 3 } do
			for _, dz in { -3, 0, 3 } do
				local top = shape.topY(layout.Main, x + dx, z + dz)
				if type(top) == "number" then
					best = if best then math.max(best, top) else top
				end
			end
		end
		return if best then best else layout.Plaza.top
	end)
	return if ok and type(y) == "number" then y else 0
end

local function centre(): (number, number)
	local ok, plaza = pcall(function(): any
		local shared = (game :: any):GetService("ReplicatedStorage"):WaitForChild("Shared")
		return (require(shared:WaitForChild("HubLayout")) :: any).Plaza
	end)
	if ok and type(plaza) == "table" then
		return plaza.x or 0, plaza.z or 0
	end
	return 0, 0
end

-- Pure plan: one entry per wedge, on its axis, in the rim band. `districts`
-- and `seeds` are injectable for tests; they default to the real modules.
function HubLandmarks.plan(districts: any?, seeds: { Seed }?): { any }
	local wedges = if districts then districts.wedges else nil
	if wedges == nil then
		local loaded = loadDistricts()
		wedges = if loaded then loaded.wedges else {}
	end
	local list = seeds or fallbackSeeds()
	local byWedge: { [string]: Seed } = {}
	for _, seed in list do
		byWedge[seed.wedgeId] = seed
	end
	local cx, cz = centre()
	local out = {}
	for _, wedge in wedges do
		local seed = byWedge[wedge.id]
		if seed then
			assert(#seed.parts <= HubLandmarks.MaxPartsPerSeed, seed.id .. " exceeds 8 parts")
			local a = math.rad(wedge.axis)
			local ux, uz = math.sin(a), -math.cos(a)
			local vx, vz = math.cos(a), math.sin(a)
			local r, side = HubLandmarks.Radius, HubLandmarks.SideOffset
			table.insert(out, {
				seed = seed,
				wedge = wedge,
				x = cx + ux * r + vx * side,
				z = cz + uz * r + vz * side,
				axis = wedge.axis,
				rotation = wedge.rotation,
				radius = math.sqrt((ux * r + vx * side) ^ 2 + (uz * r + vz * side) ^ 2),
			})
		end
	end
	return out
end

HubLandmarks.seeds = fallbackSeeds

function HubLandmarks.build(parent: Instance, districts: any?, seeds: { Seed }?): Folder?
	if isLayoutV2InGame() == false then
		return nil
	end
	local existing = parent:FindFirstChild("HubLandmarks")
	if existing and existing:IsA("Folder") then
		return existing
	end
	local root = Instance.new("Folder")
	root.Name = "HubLandmarks"
	for _, entry in HubLandmarks.plan(districts, seeds) do
		local model = Instance.new("Model")
		model.Name = entry.seed.id
		model:SetAttribute("WedgeId", entry.wedge.id)
		model:SetAttribute("DistrictId", entry.wedge.districtId or entry.wedge.id)
		model:SetAttribute("Axis", entry.axis)
		local base = CFrame.new(entry.x, groundY(entry.x, entry.z), entry.z) * CFrame.Angles(0, entry.rotation, 0)
		for _, part in entry.seed.parts do
			local p = Instance.new("Part")
			p.Name = part.name
			p.Size = Vector3.new(part.size[1], part.size[2], part.size[3])
			local angles = part.angles or { 0, 0, 0 }
			p.CFrame = base
				* CFrame.new(part.offset[1], part.offset[2], part.offset[3])
				* CFrame.Angles(math.rad(angles[1]), math.rad(angles[2]), math.rad(angles[3]))
			p.Color = Color3.fromRGB(part.color[1], part.color[2], part.color[3])
			p.Material = (Enum.Material :: any)[part.material] or Enum.Material.SmoothPlastic
			-- Apply the hub finishes to both shared seeds and offline previews.
			if entry.seed.id == "neon_spire_seed" and part.name == "BeaconTip" then
				p.Color = Color3.fromRGB(83, 93, 114)
				p.Material = Enum.Material.SmoothPlastic
			elseif entry.seed.id == "hollow_lane_seed" and part.name == "Lamp" then
				p.Color = Color3.fromRGB(255, 200, 140)
			end
			if part.shape then
				(p :: Part).Shape = (Enum.PartType :: any)[part.shape] or Enum.PartType.Block
			end
			p.Anchored = true
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
			p.CastShadow = false
			p.TopSurface = Enum.SurfaceType.Smooth
			p.BottomSurface = Enum.SurfaceType.Smooth
			p.Parent = model
		end
		model.Parent = root
	end
	root.Parent = parent
	return root
end

-- Explicit V2 entry point (same build; the name makes the gate clear at call sites).
HubLandmarks.buildV2 = HubLandmarks.build

return HubLandmarks
