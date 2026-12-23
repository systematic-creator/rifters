--!strict
-- Builds the hub's floating islands at server start (docs/hub-world.md section 1). The
-- shape is pure (Shared/HubTerrainShape, positions in Shared/HubLayout); this module only
-- writes it: Terrain:WriteVoxels in 128-stud chunks with 4-stud voxels, the central chunk
-- (spawn and plaza) first and a task.wait() between chunks, then the faction islands,
-- then the scenery parts (debris, far chunks, roots, the rim, the paved plaza disc).
-- Runs once per server from Main.server.luau, before HubServer.start. No assets.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HubLayout = require(Shared:WaitForChild("HubLayout"))
local Shape = require(Shared:WaitForChild("HubTerrainShape"))

local HubTerrain = {}

HubTerrain.ChunkSize = 128
HubTerrain.GridOrigin = -64 -- chunk edges at -64 + 128k: the spawn and the plaza centre share one chunk

local VOXEL = Shape.Voxel

local SLATE = Color3.fromRGB(78, 82, 92)
local ROCK = Color3.fromRGB(96, 92, 88)
local ROOT_WOOD = Color3.fromRGB(92, 64, 42)
local ROOT_MUD = Color3.fromRGB(74, 58, 44)
local BUSH = Color3.fromRGB(58, 104, 62)
local PAVING = Color3.fromRGB(115, 115, 122)

export type Chunk = { x0: number, z0: number, islands: { any }, main: boolean, distance: number }

local function overlaps(b: { number }, x0: number, z0: number, size: number): boolean
	return b[1] < x0 + size and b[2] > x0 and b[3] < z0 + size and b[4] > z0
end

-- The chunks to write, in order: main-island chunks by distance from the spawn (the
-- central one first), then the faction islands' chunks. Pure (no Roblox API).
function HubTerrain.chunks(): { Chunk }
	local size = HubTerrain.ChunkSize
	local seen: { [string]: Chunk } = {}
	local list: { Chunk } = {}
	for _, island in HubLayout.Islands do
		local b = Shape.bounds(island)
		local i0 = math.floor((b[1] - HubTerrain.GridOrigin) / size)
		local i1 = math.floor((b[2] - HubTerrain.GridOrigin) / size)
		local k0 = math.floor((b[3] - HubTerrain.GridOrigin) / size)
		local k1 = math.floor((b[4] - HubTerrain.GridOrigin) / size)
		for i = i0, i1 do
			for k = k0, k1 do
				local x0 = HubTerrain.GridOrigin + i * size
				local z0 = HubTerrain.GridOrigin + k * size
				if overlaps(b, x0, z0, size) then
					local key = `{i},{k}`
					local found = seen[key]
					local c: Chunk
					if found then
						c = found
					else
						local cx, cz = x0 + size / 2 - HubLayout.Spawn.x, z0 + size / 2 - HubLayout.Spawn.z
						c = { x0 = x0, z0 = z0, islands = {}, main = false, distance = math.sqrt(cx * cx + cz * cz) }
						seen[key] = c
						table.insert(list, c)
					end
					table.insert(c.islands, island)
					c.main = c.main or island.kind == "main"
				end
			end
		end
	end
	table.sort(list, function(a: Chunk, b: Chunk): boolean
		if a.main ~= b.main then
			return a.main
		end
		return a.distance < b.distance
	end)
	return list
end

-- One chunk's voxels: { yMin, yMax, materials[x][y][z], occupancy[x][y][z] } with material
-- names, or nil when no land falls in the chunk. Pure (names, not Enum values). With
-- `districts` (HubDistricts, H3 / OT-233, new layout only) the main island's top layer takes
-- each district wedge's ground (HubTerrainShape.DistrictTop) around the plaza centre.
function HubTerrain.voxels(chunk: Chunk, districts: any?): any
	local size = HubTerrain.ChunkSize
	local n = size // VOXEL
	local columns = {}
	local yMin, yMax = math.huge, -math.huge
	for ix = 1, n do
		local row = {}
		columns[ix] = row
		local x = chunk.x0 + (ix - 0.5) * VOXEL
		for iz = 1, n do
			local z = chunk.z0 + (iz - 0.5) * VOXEL
			for _, island in chunk.islands do
				local top, bottom = Shape.column(island, x, z)
				if top and bottom then
					local topMaterial = if districts and island.kind == "main"
						then Shape.districtTop(districts, HubLayout.Plaza, x, z)
						else nil
					row[iz] = { island = island, top = top, bottom = bottom, topMaterial = topMaterial }
					yMin = math.min(yMin, bottom)
					yMax = math.max(yMax, top)
					break
				end
			end
		end
	end
	if yMin > yMax then
		return nil
	end
	yMin = math.floor(yMin / VOXEL) * VOXEL
	yMax = math.ceil(yMax / VOXEL) * VOXEL
	local ny = math.max(1, (yMax - yMin) // VOXEL)
	local materials, occupancy = {}, {}
	for ix = 1, n do
		local mx, ox = {}, {}
		materials[ix], occupancy[ix] = mx, ox
		local x = chunk.x0 + (ix - 0.5) * VOXEL
		for iy = 1, ny do
			local my, oy = {}, {}
			mx[iy], ox[iy] = my, oy
			local y0 = yMin + (iy - 1) * VOXEL
			for iz = 1, n do
				local col = columns[ix][iz]
				local occ = if col then Shape.occupancy(col.top, col.bottom, y0, VOXEL) else 0
				if occ > 0 then
					local z = chunk.z0 + (iz - 0.5) * VOXEL
					-- sample inside the solid part of the cell, so a thin top still gets its grass
					local y = math.clamp(y0 + VOXEL / 2, col.bottom + 0.01, col.top - 0.01)
					my[iz] = Shape.materialIn(col.island, x, y, z, col.top, col.bottom, col.topMaterial)
					oy[iz] = occ
				else
					my[iz] = "Air"
					oy[iz] = 0
				end
			end
		end
	end
	return { yMin = yMin, yMax = yMin + ny * VOXEL, materials = materials, occupancy = occupancy }
end

local function writeChunk(terrain: Terrain, chunk: Chunk, districts: any?)
	local v = HubTerrain.voxels(chunk, districts)
	if not v then
		return
	end
	local mats = v.materials
	for _, plane in mats do
		for _, line in plane do
			for iz, name in line do
				line[iz] = (Enum.Material :: any)[name]
			end
		end
	end
	local size = HubTerrain.ChunkSize
	local region =
		Region3.new(Vector3.new(chunk.x0, v.yMin, chunk.z0), Vector3.new(chunk.x0 + size, v.yMax, chunk.z0 + size))
	terrain:WriteVoxels(region:ExpandToGrid(VOXEL), VOXEL, mats, v.occupancy)
end

local function part(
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
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function folder(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- The paved plaza disc (replaces the old Plaza part). Built first, so the spawn has a floor
-- from the very first frame.
function HubTerrain.buildPlaza(root: Instance): Part
	local p = HubLayout.Plaza
	local disc = part(
		root,
		"PlazaDisc",
		Vector3.new(p.thickness, p.radius * 2, p.radius * 2),
		CFrame.new(p.x, p.top - p.thickness / 2, p.z) * CFrame.Angles(0, 0, math.pi / 2),
		PAVING,
		Enum.Material.Concrete,
		true
	)
	disc.Shape = Enum.PartType.Cylinder
	return disc
end

-- Scenery parts only (no Terrain): debris rocks, far chunks, roots and the rim. Everything
-- anchored; nothing but the low rim rocks collides. Returns the debris list so the caller
-- can add the terrain cores.
function HubTerrain.buildScenery(root: Instance): { any }
	local debris = Shape.debris(HubLayout)
	local debrisFolder = folder(root, "Debris")
	for i, c in debris do
		local model = Instance.new("Model")
		model.Name = `Debris{i}`
		model.Parent = debrisFolder
		for j, r in c.rocks do
			part(
				model,
				`Slate{j}`,
				Vector3.new(r.size, r.size * 0.7, r.size * 0.9),
				CFrame.new(r.x, r.y, r.z) * CFrame.Angles(r.angle * 0.3, r.angle, r.angle * 0.2),
				SLATE,
				Enum.Material.Slate,
				false
			)
		end
	end

	local far = folder(root, "FarChunks")
	for i, c in Shape.farChunks(HubLayout) do
		local model = Instance.new("Model")
		model.Name = `Far{i}`
		model.Parent = far
		for j, r in c.rocks do
			local w = Instance.new("WedgePart")
			w.Name = `Wedge{j}`
			w.Size = Vector3.new(r.size, r.size * 0.8, r.size * 1.2)
			w.CFrame = CFrame.new(r.x, r.y, r.z) * CFrame.Angles(r.angle, r.angle * 1.3, r.angle * 0.7)
			w.Color = SLATE
			w.Material = Enum.Material.Slate
			w.Anchored = true
			w.CanCollide = false
			w.CanTouch = false
			w.CanQuery = false
			w.CastShadow = false
			w.Parent = model
		end
	end

	-- Roots: three tapered cylinder segments each, hanging straight down.
	local roots = folder(root, "Roots")
	for i, r in Shape.roots(HubLayout) do
		local seg = r.length / 3
		local isWood = r.material == "Wood"
		for s = 0, 2 do
			local radius = r.radius * (1 - s * 0.28)
			local sway = s * 0.35
			local cy = r.y - seg * (s + 0.5)
			local p = part(
				roots,
				`Root{i}_{s + 1}`,
				Vector3.new(seg + 0.2, radius * 2, radius * 2),
				CFrame.new(r.x + sway, cy, r.z) * CFrame.Angles(0, 0, math.pi / 2),
				if isWood then ROOT_WOOD else ROOT_MUD,
				if isWood then Enum.Material.Wood else Enum.Material.Mud,
				false
			)
			p.Shape = Enum.PartType.Cylinder
			p.CastShadow = false
		end
	end

	-- A low rim of rocks and bushes along the main island's lip: scenery, not walls.
	local rim = folder(root, "Rim")
	for i, r in Shape.rim(HubLayout) do
		if r.kind == "rock" then
			part(
				rim,
				`Rock{i}`,
				Vector3.new(r.size * 1.4, r.size, r.size * 1.1),
				CFrame.new(r.x, r.y + r.size * 0.3, r.z) * CFrame.Angles(0, r.angle, 0.15),
				ROCK,
				Enum.Material.Slate,
				true
			)
		else
			local b = part(
				rim,
				`Bush{i}`,
				Vector3.new(r.size * 1.3, r.size, r.size * 1.3),
				CFrame.new(r.x, r.y + r.size * 0.35, r.z) * CFrame.Angles(0, r.angle, 0),
				BUSH,
				Enum.Material.Grass,
				false
			)
			b.Shape = Enum.PartType.Ball
		end
	end
	return debris
end

-- The whole build. Safe on an empty Terrain; meant to run once, before HubServer.start.
-- Under Config.Hub.LayoutV2 (H3, OT-233) the district wedges are painted into the main
-- island's top and the seams are built (HubSeams). Config, HubDistricts and HubSeams are
-- required here, not at the top, so the tools can load this module without them.
function HubTerrain.build(): Folder
	local started = os.clock()
	local root = Instance.new("Folder")
	root.Name = "HubTerrain"
	root.Parent = workspace
	HubTerrain.buildPlaza(root)

	local Config = require(Shared:WaitForChild("Config")) :: any
	local v2 = Config.Hub and Config.Hub.LayoutV2 == true
	local districts = if v2 then require(Shared:WaitForChild("HubDistricts")) :: any else nil

	local terrain = workspace.Terrain
	for _, chunk in HubTerrain.chunks() do
		writeChunk(terrain, chunk, districts)
		task.wait()
	end
	if v2 then
		require(script.Parent:WaitForChild("HubSeams")).build(root)
	end

	local debris = HubTerrain.buildScenery(root)
	for _, c in debris do
		terrain:FillBall(Vector3.new(c.x, c.y, c.z), c.core, Enum.Material.Rock)
	end
	root:SetAttribute("BuildSeconds", math.floor((os.clock() - started) * 100) / 100)
	return root
end

return HubTerrain
