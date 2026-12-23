--!strict
-- The shape of the hub's floating islands (docs/hub-world.md section 1). Pure and
-- deterministic: plain numbers in, plain numbers and material names out, no Roblox types.
-- Noise is math.noise with fixed offsets (SEED plus each island's own seed), so every
-- server builds the same island. HubTerrain (server) writes it to Terrain; Lune tests it.
--
-- Island data comes from HubLayout (an Island table). For any island:
--   inside(island, x, z)              is (x, z) over land?
--   topY(island, x, z)                height of the top surface (nil outside)
--   bottomY(island, x, z)             height of the underside (nil outside), below topY
--   materialAt(island, x, y, z)       "Grass", "Ground", "Slate", "Rock", "Basalt" or "Air"
--   districtTop(districts, centre, x, z)  the top material of the district wedge at (x, z), or nil
-- Scenery placement (debris, far chunks, roots, rim) is also here, seeded the same way.

local HubTerrainShape = {}

HubTerrainShape.SEED = 17.31 -- non-integer: math.noise is 0 on integer lattice points
HubTerrainShape.Voxel = 4

-- Material layers from the top (section 1).
HubTerrainShape.GrassDepth = 3
HubTerrainShape.GroundDepth = 4 -- below the grass
HubTerrainShape.BasaltDepth = 12 -- the last studs of the main island's underside
HubTerrainShape.FactionBasaltDepth = 6
HubTerrainShape.MinThickness = 4 -- the rim is never thinner than this
HubTerrainShape.PadThickness = 8 -- extra rock under a landing (bridge ends, the Beacon)

type Island = any -- HubLayout.Island (kept loose so this module has no dependencies)

-- H3 (OT-233, hub_redesign.md 11.2): the top layer of each district wedge of HubDistricts, by
-- wedge id. Locked wedges are painted too. A wedge missing here keeps the island's Grass.
HubTerrainShape.DistrictTop = {
	cartoon = "Grass", -- Toonfield: the bright grass
	scifi = "Concrete", -- Neon Spire
	horror = "Mud", -- Hollow Lane
	western = "Sandstone", -- Rustline
	fantasy = "LeafyGrass", -- Lumenwild
}
-- The edge between two wedges is ragged (11.3): it steps sideways by Tooth studs, alternating
-- every ToothRun studs outward.
HubTerrainShape.Tooth = 4
HubTerrainShape.ToothRun = 8

local function noise3(a: number, b: number, c: number): number
	return math.clamp(math.noise(a, b, c), -1, 1)
end

local function smoothstep(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Radius of the island's own outline at angle theta (a closed loop: noise on the circle).
function HubTerrainShape.outlineRadius(island: Island, theta: number): number
	local n = noise3(math.cos(theta) * 1.7, math.sin(theta) * 1.7, HubTerrainShape.SEED + island.seed)
	return island.radius + island.outlineNoise * n
end

-- How far past a pad's centre the land must reach: its flat area plus the whole lip, so the
-- ground stays level across the flat area and the lip only starts beyond it.
function HubTerrainShape.padReach(island: Island, p: any): number
	return p.flat + island.lip + 2
end

-- How far land reaches at angle theta: the outline, pushed out over each pad so a pad
-- is always fully on land (the union of the island and the pad's circle, seen from the centre).
function HubTerrainShape.edgeRadius(island: Island, theta: number): number
	local r = HubTerrainShape.outlineRadius(island, theta)
	for _, p in island.pads do
		local dx, dz = p.x - island.x, p.z - island.z
		local dp = math.sqrt(dx * dx + dz * dz)
		local reach = HubTerrainShape.padReach(island, p)
		if dp > 0 and dp + reach > r then
			local diff = math.abs((theta - math.atan2(dz, dx) + math.pi) % (2 * math.pi) - math.pi)
			local perp = dp * math.sin(diff)
			if diff < math.pi / 2 and perp < reach then
				r = math.max(r, dp * math.cos(diff) + math.sqrt(reach * reach - perp * perp))
			end
		end
	end
	return r
end

local function polar(island: Island, x: number, z: number): (number, number)
	local dx, dz = x - island.x, z - island.z
	return math.sqrt(dx * dx + dz * dz), math.atan2(dz, dx)
end

function HubTerrainShape.inside(island: Island, x: number, z: number): boolean
	local d, theta = polar(island, x, z)
	return d <= HubTerrainShape.edgeRadius(island, theta)
end

-- The top surface before the lip: flat, then hills (main island), then flattened under pads.
local function surface(island: Island, x: number, z: number, d: number): (number, number)
	local y = island.y
	if island.hills > 0 and d > island.flatRadius then
		-- scaled by the island's own `hills` so the crest stays a fixed share of it (the main island's
		-- hills are low, +2: a taller crest hid the faction islands' plates from the plaza, pt62u)
		local h = island.hills * (0.55 + 0.45 * noise3(x / 45, z / 45, HubTerrainShape.SEED + island.seed + 0.25))
		h = math.clamp(h, 0, island.hills)
		y += h * smoothstep((d - island.flatRadius) / 25)
	end
	local padWeight = 0
	for _, p in island.pads do
		local dx, dz = x - p.x, z - p.z
		local dist = math.sqrt(dx * dx + dz * dz)
		if dist < p.flat + p.blend then
			local w = 1 - smoothstep((dist - p.flat) / p.blend)
			y += (p.y - y) * w
			padWeight = math.max(padWeight, w)
		end
	end
	return y, padWeight
end

-- Top and bottom together (one noise pass), or nil outside the island.
function HubTerrainShape.column(island: Island, x: number, z: number): (number?, number?)
	local d, theta = polar(island, x, z)
	local edge = HubTerrainShape.edgeRadius(island, theta)
	if d > edge then
		return nil, nil
	end
	local top, padWeight = surface(island, x, z, d)
	if d > island.flatRadius then
		-- the rounded lip: rolls down over the last `lip` studs, never a vertical drop
		local t = math.clamp((d - (edge - island.lip)) / island.lip, 0, 1)
		top -= island.lipDrop * t * t
	end
	local u = math.min(1, d / edge)
	local bottom = island.y
		- island.depth * (1 - u * u) ^ 0.8
		+ island.spikes * noise3(x / 20, z / 20, HubTerrainShape.SEED + island.seed + 0.5)
	-- a landing keeps solid ground under it even on the thin rim
	bottom = math.min(bottom, top - HubTerrainShape.MinThickness - HubTerrainShape.PadThickness * padWeight)
	return top, bottom
end

function HubTerrainShape.topY(island: Island, x: number, z: number): number?
	local top = HubTerrainShape.column(island, x, z)
	return top
end

function HubTerrainShape.bottomY(island: Island, x: number, z: number): number?
	local _, bottom = HubTerrainShape.column(island, x, z)
	return bottom
end

-- The material at a point inside a known column (top, bottom from column()).
function HubTerrainShape.materialIn(
	island: Island,
	x: number,
	y: number,
	z: number,
	top: number,
	bottom: number,
	topMaterial: string?
): string
	if y > top or y < bottom then
		return "Air"
	end
	local fromTop = top - y
	local main = island.kind == "main"
	-- the top layers win over the basalt where the island is thin (the rim)
	if fromTop < HubTerrainShape.GrassDepth then
		return if main then topMaterial or "Grass" else "Ground"
	end
	if fromTop < HubTerrainShape.GrassDepth + HubTerrainShape.GroundDepth then
		return if main then "Ground" else "Rock"
	end
	if y - bottom < (if main then HubTerrainShape.BasaltDepth else HubTerrainShape.FactionBasaltDepth) then
		return "Basalt"
	end
	if main then
		local n = noise3(x / 30, y / 18, z / 30 + HubTerrainShape.SEED)
		return if n > 0.2 then "Rock" else "Slate"
	end
	return "Rock"
end

-- The top material of the district wedge under (x, z) on the main island, or nil for the
-- neutral core and beyond the district ring. `districts` is HubDistricts (passed in, so this
-- module keeps no dependencies), `centre` the wedges' centre { x, z }. The boundary is pushed
-- sideways by +-Tooth studs in alternate ToothRun-stud steps outward, so two grounds meet in
-- teeth, never on a straight line.
function HubTerrainShape.districtTop(districts: any, centre: any, x: number, z: number): string?
	local dx, dz = x - centre.x, z - centre.z
	local r = math.sqrt(dx * dx + dz * dz)
	if r < districts.innerRadius or r > districts.outerRadius then
		return nil
	end
	local step = math.floor(r / HubTerrainShape.ToothRun)
	local shift = (if step % 2 == 0 then 1 else -1) * HubTerrainShape.Tooth
	local angle = math.deg(math.atan2(dx, -dz) + shift / r)
	local wedge = districts.forAngle(angle)
	return wedge and HubTerrainShape.DistrictTop[wedge.id]
end

function HubTerrainShape.materialAt(island: Island, x: number, y: number, z: number): string
	local top, bottom = HubTerrainShape.column(island, x, z)
	if top == nil or bottom == nil then
		return "Air"
	end
	return HubTerrainShape.materialIn(island, x, y, z, top, bottom)
end

-- Fraction (0-1) of a voxel cell [y0, y0 + size] that is solid: smooth tops in Terrain.
function HubTerrainShape.occupancy(top: number, bottom: number, y0: number, size: number): number
	local lo = math.max(bottom, y0)
	local hi = math.min(top, y0 + size)
	return math.clamp((hi - lo) / size, 0, 1)
end

-- The 2D bounds an island can cover: { minX, maxX, minZ, maxZ } (outline plus pads).
function HubTerrainShape.bounds(island: Island): { number }
	local reach = island.radius + island.outlineNoise
	for _, p in island.pads do
		local dx, dz = p.x - island.x, p.z - island.z
		reach = math.max(reach, math.sqrt(dx * dx + dz * dz) + HubTerrainShape.padReach(island, p))
	end
	return { island.x - reach, island.x + reach, island.z - reach, island.z + reach }
end

-- Scenery ----------------------------------------------------------------------------------

-- A tiny deterministic generator (Park-Miller), so placement never depends on Random.
local function generator(seed: number): () -> number
	local state = math.max(1, math.floor(seed) % 2147483646)
	return function(): number
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
end
HubTerrainShape.generator = generator

local function range(rand: () -> number, lo: number, hi: number): number
	return lo + (hi - lo) * rand()
end

-- Shortest 2D distance from (x, z) to the segment a-b.
function HubTerrainShape.segmentDistance(x: number, z: number, a: any, b: any): number
	local abx, abz = b.x - a.x, b.z - a.z
	local len2 = abx * abx + abz * abz
	local t = if len2 > 0 then math.clamp(((x - a.x) * abx + (z - a.z) * abz) / len2, 0, 1) else 0
	local px, pz = a.x + abx * t, a.z + abz * t
	return math.sqrt((x - px) ^ 2 + (z - pz) ^ 2)
end

-- Clearance (2D) a floating chunk keeps from islands and bridges.
HubTerrainShape.DebrisClearance = 20

local function clearOfLand(layout: any, x: number, z: number, size: number): boolean
	for _, island in layout.Islands do
		local d = math.sqrt((x - island.x) ^ 2 + (z - island.z) ^ 2)
		local b = HubTerrainShape.bounds(island)
		local reach = (b[2] - b[1]) / 2
		if d < reach + size + HubTerrainShape.DebrisClearance then
			return false
		end
	end
	for _, br in layout.Bridges do
		if HubTerrainShape.segmentDistance(x, z, br.from, br.to) < size + HubTerrainShape.DebrisClearance then
			return false
		end
	end
	return true
end

-- The band of heights a floating chunk `r` studs from the ring centre must stay out of. Seen from the
-- plaza, the main island's grass ends at the horizon, about 5 degrees below eye level to 1.5 above
-- it; a chunk that crosses that line looks half-sunk into the grass (pt62u). Wide enough for a
-- viewer anywhere on the plaza (up to 90 studs off the centre). `reach` is the chunk's radius.
function HubTerrainShape.crossesHorizon(y: number, reach: number, r: number): boolean
	local d = r + 90
	return y + reach >= 4 - 0.1 * d and y - reach <= 4 + 0.05 * d
end

export type Rock = { x: number, y: number, z: number, size: number, angle: number }
export type Chunk = { x: number, y: number, z: number, core: number, rocks: { Rock } }

-- 12-16 floating rock chunks around the main island: a terrain core (FillBall, radius
-- `core`) with 2-4 Slate parts on it. Never over an island or a bridge.
local moveDebrisOffHomestead: (layout: any, out: { Chunk }) -> ()

function HubTerrainShape.debris(layout: any): { Chunk }
	local cfg = layout.Debris
	local rand = generator(9001)
	local out: { Chunk } = {}
	local tries = 0
	while #out < cfg.count and tries < 2000 do
		tries += 1
		local theta = rand() * 2 * math.pi
		local r = range(rand, cfg.minRadius, cfg.maxRadius)
		local core = range(rand, cfg.minCore, cfg.maxCore)
		local x = layout.RingCentre.x + r * math.cos(theta)
		local z = layout.RingCentre.z + r * math.sin(theta)
		local y = range(rand, cfg.minY, cfg.maxY)
		if clearOfLand(layout, x, z, core + 6) and not HubTerrainShape.crossesHorizon(y, core + 6, r) then
			local rocks: { Rock } = {}
			for _ = 1, 2 + math.floor(rand() * 3) do
				-- each slate rock rests ON the terrain core (its centre a fifth of its size past the
				-- surface), so most of it shows; they used to sit inside the core and vanish into it
				local a = rand() * 2 * math.pi
				local lift = range(rand, -0.2, 0.9) -- radians above the core's equator
				local size = range(rand, 3, 6)
				local out2 = core + size * 0.2
				table.insert(rocks, {
					x = x + math.cos(a) * math.cos(lift) * out2,
					y = y + math.sin(lift) * out2,
					z = z + math.sin(a) * math.cos(lift) * out2,
					size = size,
					angle = rand() * 2 * math.pi,
				})
			end
			table.insert(out, { x = x, y = y, z = z, core = core, rocks = rocks })
		end
	end
	moveDebrisOffHomestead(layout, out)
	return out
end

-- Homestead Isle (hub D3) moved 55 studs closer, onto three debris chunks: one floating over the
-- isle, one just under its keel and one near its north-east rim. Those chunks (and any within DebrisClearance of
-- the isle's bounds or its bridge) move to the next free spot from a generator of their own, so
-- every other chunk keeps its place. Runs after the main draw, which is unchanged.
local function hitsHomestead(layout: any, c: Chunk): boolean
	local hs = layout.Homestead
	if not hs then
		return false
	end
	local size = c.core + 6
	local isle = hs.isle
	local d = math.sqrt((c.x - isle.x) ^ 2 + (c.z - isle.z) ^ 2)
	local b = HubTerrainShape.bounds(isle)
	if d < (b[2] - b[1]) / 2 + size + HubTerrainShape.DebrisClearance then
		return true
	end
	return HubTerrainShape.segmentDistance(c.x, c.z, hs.bridge.from, hs.bridge.to)
		< size + HubTerrainShape.DebrisClearance
end

moveDebrisOffHomestead = function(layout: any, out: { Chunk })
	local cfg = layout.Debris
	local rand = generator(9002)
	for _, c in out do
		if hitsHomestead(layout, c) then
			local placed = false
			local tries = 0
			while not placed and tries < 2000 do
				tries += 1
				local theta = rand() * 2 * math.pi
				local r = range(rand, cfg.minRadius, cfg.maxRadius)
				local x = layout.RingCentre.x + r * math.cos(theta)
				local z = layout.RingCentre.z + r * math.sin(theta)
				local y = range(rand, cfg.minY, cfg.maxY)
				local size = c.core + 6
				local free = clearOfLand(layout, x, z, size)
					and not HubTerrainShape.crossesHorizon(y, size, r)
					and not hitsHomestead(layout, { x = x, y = y, z = z, core = c.core, rocks = {} })
				for _, other in out do
					if other ~= c then
						local dx, dy, dz = x - other.x, y - other.y, z - other.z
						if math.sqrt(dx * dx + dy * dy + dz * dz) < size + other.core + 6 then
							free = false
						end
					end
				end
				if free then
					local mx, my, mz = x - c.x, y - c.y, z - c.z
					c.x, c.y, c.z = x, y, z
					for _, rock in c.rocks do
						rock.x, rock.y, rock.z = rock.x + mx, rock.y + my, rock.z + mz
					end
					placed = true
				end
			end
		end
	end
end

-- 6 distant chunks (parts only, 4-8 Slate wedges each) for depth against the stars.
function HubTerrainShape.farChunks(layout: any): { Chunk }
	local cfg = layout.FarChunks
	local rand = generator(4242)
	local out: { Chunk } = {}
	for i = 1, cfg.count do
		local theta = (i - 1 + rand() * 0.6) * 2 * math.pi / cfg.count
		local r = range(rand, cfg.minRadius, cfg.maxRadius)
		local x = layout.RingCentre.x + r * math.cos(theta)
		local z = layout.RingCentre.z + r * math.sin(theta)
		local y = range(rand, cfg.minY, cfg.maxY)
		local size = range(rand, 14, 30)
		-- keep clear of the horizon band (see crossesHorizon): draw the height again, then give up
		local tries = 0
		while HubTerrainShape.crossesHorizon(y, size * 1.6, r) and tries < 50 do
			tries += 1
			y = range(rand, cfg.minY, cfg.maxY)
		end
		local rocks: { Rock } = {}
		for _ = 1, 4 + math.floor(rand() * 5) do
			table.insert(rocks, {
				x = x + range(rand, -1, 1) * size,
				y = y + range(rand, -0.6, 0.6) * size,
				z = z + range(rand, -1, 1) * size,
				size = range(rand, 0.4, 1) * size,
				angle = rand() * 2 * math.pi,
			})
		end
		table.insert(out, { x = x, y = y, z = z, core = size, rocks = rocks })
	end
	return out
end

export type Root = { x: number, y: number, z: number, length: number, radius: number, material: string }

-- 40-60 roots hanging from the main island's rim and underside (start at the underside).
function HubTerrainShape.roots(layout: any): { Root }
	local island = layout.Main
	local rand = generator(777)
	local out: { Root } = {}
	local tries = 0
	while #out < layout.Roots.count and tries < 2000 do
		tries += 1
		local theta = rand() * 2 * math.pi
		local edge = HubTerrainShape.edgeRadius(island, theta)
		-- mostly near the rim, where they show from the plains
		local d = edge * (0.55 + 0.42 * math.sqrt(rand()))
		local x = island.x + d * math.cos(theta)
		local z = island.z + d * math.sin(theta)
		local _, bottom = HubTerrainShape.column(island, x, z)
		if bottom then
			table.insert(out, {
				x = x,
				y = bottom + 0.5, -- starts just inside the rock
				z = z,
				length = range(rand, 8, 22),
				radius = range(rand, 0.35, 0.8),
				material = if rand() < 0.6 then "Wood" else "Mud",
			})
		end
	end
	return out
end

export type RimProp = { kind: "rock" | "bush", x: number, y: number, z: number, size: number, angle: number }

-- Low rocks and bushes along the main island's lip (scenery, not walls), clear of the
-- bridge landings and the Beacon.
function HubTerrainShape.rim(layout: any): { RimProp }
	local island = layout.Main
	local rand = generator(31337)
	local n = layout.Rim.rocks + layout.Rim.bushes
	local out: { RimProp } = {}
	for i = 1, n do
		local theta = (i - 1 + range(rand, 0.1, 0.9)) * 2 * math.pi / n
		local edge = HubTerrainShape.edgeRadius(island, theta)
		local d = edge - island.lip - range(rand, 0, 3)
		local x = island.x + d * math.cos(theta)
		local z = island.z + d * math.sin(theta)
		local clear = true
		for _, p in island.pads do
			if math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2) < p.flat + p.blend then
				clear = false
			end
		end
		local top = HubTerrainShape.topY(island, x, z)
		if clear and top then
			local isRock = i % 2 == 1
			table.insert(out, {
				kind = if isRock then "rock" else "bush",
				x = x,
				y = top,
				z = z,
				size = if isRock then range(rand, 1.2, 2.5) else range(rand, 1.5, 3),
				angle = rand() * 2 * math.pi,
			})
		end
	end
	return out
end

return HubTerrainShape
