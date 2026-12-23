--!strict
-- The evolved hub (docs/hub-world.md section 9, OT-045): every extra part as pure data.
-- No requires and no Roblox types, so hub_budget.luau and the Lune tests load it bare.
-- HubEvolved (server) and HubEvolvedFx (client) build from these records; nothing here
-- is placed anywhere else. Budget (owner decision, Dec 6): at most 320 parts, 8 lights.
--
-- Descriptor fields (one record = one part):
--   name, group, shape ("Block" | "Wedge" | "Ball" | "Cylinder"), size { x, y, z }
--   pos { x, y, z }: world studs; with `ground` = { x, z } the y is above the evolved
--     terrain top at that point (a cluster shares one base). Crown parts are relative to
--     the top centre of the faction's CrownSocket instead (group "crown").
--   ry, rx, rz: degrees, applied as CFrame.Angles(0, ry, 0) * CFrame.Angles(rx, 0, rz)
--   look { x, y, z }: optional; the part faces this point (beams)
--   color: { r, g, b }, "accent" (crown faction) or "faction:<order>"
--   material, transparency, glow { range, brightness } (one shadowless PointLight),
--   collide (default false), client (built by HubEvolvedFx, not the server),
--   halo (crown part shown only at stage 5).

export type Descriptor = {
	name: string,
	group: string,
	shape: string,
	size: { number },
	pos: { number },
	ground: { number }?,
	ry: number?,
	rx: number?,
	rz: number?,
	look: { number }?,
	color: any,
	material: string,
	transparency: number?,
	glow: { range: number, brightness: number }?,
	collide: boolean?,
	client: boolean?,
	halo: boolean?,
}

local Spec = {}

Spec.maxParts = 320
Spec.maxLights = 8

-- Copies of HubLayout values this data is placed around (a test keeps them in sync).
Spec.Centre = { x = 0, z = 15 } -- HubLayout.Main
Spec.Beacon = { x = 0, y = 0, z = -105, radius = 7 } -- HubLayout.Beacon
Spec.PlinthTop = 1.2 -- HubBeacon: the upper step's top
Spec.Bridges = { -- HubLayout.Bridges: main-island end, faction-island end
	{ faction = "horror", from = { -86, 0, -108 }, to = { -142, 6, -188 } },
	{ faction = "fantasy", from = { -145, 0, -24 }, to = { -240, 12, -49 } },
	{ faction = "scifi", from = { -145, 0, 54 }, to = { -240, 12, 79 } },
	{ faction = "cartoon", from = { -86, 0, 138 }, to = { -142, 6, 218 } },
	{ faction = "postapoc", from = { 115, 0, -81 }, to = { 190, 8, -144 } },
	{ faction = "western", from = { 150, 0, 15 }, to = { 248, 14, 15 } },
	{ faction = "cyberpunk", from = { 115, 0, 111 }, to = { 190, 8, 174 } },
}

-- The terrain ring and the island pull-in.
Spec.Ring = { grow = 25, chunks = 4, bridgePads = { 12, 24 } } -- pads along each bridge, studs past its end
Spec.IslandPull = 0.10 -- faction islands move 10 per cent closer to the main island
Spec.MaxBridgeSlope = 8.8 -- degrees; an island also drops if its shorter bridge would be steeper

-- The transformation sequence (about 12 s) and the crystal wave.
Spec.Sequence = { treeRise = 3, waveStart = 3, islandsStart = 6.5, islandGap = 0.5, crowns = 10.5 }
Spec.Wave = { tick = 0.2, perTick = 20, maxPerTick = 60 }

local CYAN = { 96, 232, 255 }
local VIOLET = { 176, 120, 255 }
local WHITE = { 236, 244, 255 }
local PINK = { 255, 150, 205 }
local PETAL = { 250, 246, 240 }
Spec.Colors = {
	crystals = { CYAN, VIOLET, WHITE },
	flowers = { PINK, PETAL },
	vein = { 150, 220, 255 },
	trunk = { 226, 222, 250 },
	aurora = { { 80, 240, 210 }, { 120, 170, 255 }, { 175, 110, 255 } },
}

-- Placement rules the data below was generated under (re-checked by the tests).
Spec.Clearance = { bridge = 11, beacon = 26, padRing = 24 }

local parts: { Descriptor } = {}
Spec.parts = parts
local groups: { [string]: { Descriptor } } = {}
Spec.groups = groups

local function add(d: Descriptor)
	table.insert(parts, d)
	local list = groups[d.group]
	if not list then
		list = {}
		groups[d.group] = list
	end
	table.insert(list, d)
end

-- A tiny deterministic generator (Park-Miller), the same idea as HubTerrainShape's.
local seed = 4512
local function rand(): number
	seed = (seed * 16807) % 2147483647
	return seed / 2147483647
end

local function segmentDistance(px: number, pz: number, ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	local t = math.clamp(((px - ax) * dx + (pz - az) * dz) / (dx * dx + dz * dz), 0, 1)
	local cx, cz = ax + dx * t, az + dz * t
	return math.sqrt((px - cx) ^ 2 + (pz - cz) ^ 2)
end

-- Distance from (x, z) to the nearest bridge corridor: each deck plus 40 studs of it
-- inland, which is where the new ring and the bridge-end pads put ground under it.
function Spec.bridgeDistance(x: number, z: number): number
	local best = math.huge
	for _, b in Spec.Bridges do
		local fx, fz, tx, tz = b.from[1], b.from[3], b.to[1], b.to[3]
		local len = math.sqrt((tx - fx) ^ 2 + (tz - fz) ^ 2)
		local ux, uz = (tx - fx) / len, (tz - fz) / len
		best = math.min(best, segmentDistance(x, z, fx - ux * 10, fz - uz * 10, tx, tz))
	end
	return best
end

local function clearOfBeacon(x: number, z: number, margin: number): boolean
	return math.sqrt((x - Spec.Beacon.x) ^ 2 + (z - Spec.Beacon.z) ^ 2) >= margin
end

-- Crystal bloom: 60 clusters on the hills, the rim and the new ring (124-164 studs out),
-- three wedges each and four in every twentieth one (183 wedges). Neon, cyan/violet/white.
Spec.Clusters = {} :: { { x: number, z: number, count: number, scale: number, turn: number } }
for i = 1, 60 do
	local x, z, found = 0, 0, false
	for _ = 1, 50 do
		local theta = (i - 1 + 0.15 + rand() * 0.7) * 2 * math.pi / 60
		local d = 124 + rand() * 40
		x = Spec.Centre.x + d * math.cos(theta)
		z = Spec.Centre.z + d * math.sin(theta)
		if Spec.bridgeDistance(x, z) >= Spec.Clearance.bridge and clearOfBeacon(x, z, Spec.Clearance.beacon) then
			found = true
			break
		end
	end
	assert(found, "no clear spot for crystal cluster " .. i)
	local count = if i % 20 == 1 then 4 else 3
	local cluster = { x = x, z = z, count = count, scale = 0.8 + rand() * 0.6, turn = rand() * 360 }
	table.insert(Spec.Clusters, cluster)
	local color = Spec.Colors.crystals[(i - 1) % 3 + 1]
	for j = 1, count do
		local a = math.rad(cluster.turn + j * 360 / count)
		local s = cluster.scale
		local h = (2.6 + 1.1 * (j % 3)) * s
		local r = 0.75 * s
		add({
			name = `Crystal{i}_{j}`,
			group = "crystal",
			shape = "Wedge",
			size = { 1.0 * s, h, 1.2 * s },
			pos = { x + math.sin(a) * r, h / 2 - 0.4, z + math.cos(a) * r },
			ground = { x, z },
			ry = math.deg(a),
			rx = 10 + 6 * (j % 2),
			color = color,
			material = "Neon",
		})
	end
end

-- Flower fields: low discs on the plains at the edge of the flat area, off the plaza disc.
Spec.Flowers = {} :: { { x: number, z: number, diameter: number } }
for i = 1, 12 do
	local x, z, found = 0, 0, false
	for _ = 1, 80 do
		local theta = (i - 1 + rand()) * 2 * math.pi / 12
		local d = 104 + rand() * 18
		x = Spec.Centre.x + d * math.cos(theta)
		z = Spec.Centre.z + d * math.sin(theta)
		-- off the plaza disc (radius 100 at the origin), the booths (x +-81.5..94.5, z +-52.5)
		-- and the courtyard path (x +-31, z up to 107)
		local offPlaza = math.sqrt(x * x + z * z) >= 103
		local offBooths = math.abs(x) < 77 or math.abs(x) > 99 or math.abs(z) > 59
		local offCourt = math.abs(x) > 35 or z < 30
		if
			offPlaza
			and offBooths
			and offCourt
			and Spec.bridgeDistance(x, z) >= Spec.Clearance.bridge
			and clearOfBeacon(x, z, Spec.Clearance.beacon)
		then
			found = true
			break
		end
	end
	assert(found, "no clear spot for flower field " .. i)
	local diameter = 4 + rand() * 3
	table.insert(Spec.Flowers, { x = x, z = z, diameter = diameter })
	add({
		name = `Flowers{i}`,
		group = "flower",
		shape = "Cylinder",
		size = { 0.3, diameter, diameter },
		pos = { x, 0.15, z },
		ground = { x, z },
		rz = 90,
		color = Spec.Colors.flowers[(i - 1) % 2 + 1],
		material = "SmoothPlastic",
	})
end

-- Light veins: eight thin Neon strips lying in the paving between the stalls and the spawn.
for k = 1, 8 do
	local a = math.rad((k - 0.5) * 45)
	local r0, r1 = 30, 46
	local mid = (r0 + r1) / 2
	add({
		name = `Vein{k}`,
		group = "vein",
		shape = "Block",
		size = { 0.35, 0.06, r1 - r0 },
		pos = { math.cos(a) * mid, 0.08, math.sin(a) * mid },
		ry = 90 - math.deg(a),
		color = Spec.Colors.vein,
		material = "Neon",
	})
end

-- The Tree of Light on the Beacon plinth: six stacked cylinders, 30 translucent Neon
-- spheres in the faction colours, one soft light, and the seven pillar beams.
local bx, bz = Spec.Beacon.x, Spec.Beacon.z
local trunkTop = Spec.PlinthTop
for i = 1, 6 do
	local d = 3.2 - (i - 1) * 0.3
	add({
		name = `Trunk{i}`,
		group = "tree",
		shape = "Cylinder",
		size = { 3.2, d, d },
		pos = { bx, trunkTop + 1.6, bz },
		rz = 90,
		color = Spec.Colors.trunk,
		material = "SmoothPlastic",
		glow = if i == 6 then { range = 24, brightness = 1.2 } else nil,
	})
	trunkTop += 3.2
end
Spec.TrunkTop = trunkTop
local canopyY = trunkTop + 2.5
for i = 1, 30 do
	-- a Fibonacci dome: evenly spread over the upper sphere
	local t = (i - 0.5) / 30
	local y = 1 - t * 1.25
	local ring = math.sqrt(math.max(0, 1 - y * y))
	local a = i * 2.39996
	local radius = 7
	add({
		name = `Canopy{i}`,
		group = "tree",
		shape = "Ball",
		size = { 2.4 + (i % 3) * 0.6, 2.4 + (i % 3) * 0.6, 2.4 + (i % 3) * 0.6 },
		pos = { bx + math.cos(a) * ring * radius, canopyY + y * radius * 0.7, bz + math.sin(a) * ring * radius },
		color = `faction:{(i - 1) % 7 + 1}`,
		material = "Neon",
		transparency = 0.35,
	})
end
for order = 1, 7 do
	-- HubBeacon: pillar `order` stands at this angle, radius - 1.5 out, 3 studs tall at y 2.7
	local a = (order - 1) * math.pi * 2 / 7 - math.pi / 2
	local from = { bx + math.cos(a) * (Spec.Beacon.radius - 1.5), 4.2, bz + math.sin(a) * (Spec.Beacon.radius - 1.5) }
	local to = { bx + math.cos(a) * 1.1, 11, bz + math.sin(a) * 1.1 }
	local length = math.sqrt((to[1] - from[1]) ^ 2 + (to[2] - from[2]) ^ 2 + (to[3] - from[3]) ^ 2)
	add({
		name = `PillarBeam{order}`,
		group = "tree",
		shape = "Block",
		size = { 0.35, 0.35, length },
		pos = { (from[1] + to[1]) / 2, (from[2] + to[2]) / 2, (from[3] + to[3]) / 2 },
		look = to,
		color = `faction:{order}`,
		material = "Neon",
	})
end

-- Crowns: a faceted Neon crystal on each HQ's CrownSocket (6 parts); a stage-5 faction
-- adds a 4-part halo (10). The gem's light is faint below stage 5.
Spec.Crown = {
	faint = { range = 8, brightness = 0.35 },
	full = { range = 14, brightness = 1.1 },
	parts = {} :: { Descriptor },
}
local crown = Spec.Crown.parts
table.insert(crown, {
	name = "CrownBase",
	group = "crown",
	shape = "Cylinder",
	size = { 0.3, 2.6, 2.6 },
	pos = { 0, 0.15, 0 },
	rz = 90,
	color = "accent",
	material = "Metal",
})
table.insert(crown, {
	name = "CrownGem",
	group = "crown",
	shape = "Block",
	size = { 1.3, 2.4, 1.3 },
	pos = { 0, 1.6, 0 },
	ry = 45,
	color = "accent",
	material = "Neon",
	glow = Spec.Crown.faint,
})
for j = 1, 4 do
	table.insert(crown, {
		name = `CrownFacet{j}`,
		group = "crown",
		shape = "Wedge",
		size = { 1.3, 1.1, 0.65 },
		pos = { math.sin(math.rad(j * 90)) * 0.33, 3.35, math.cos(math.rad(j * 90)) * 0.33 },
		ry = j * 90 + 180,
		color = "accent",
		material = "Neon",
	})
end
for j = 1, 4 do
	local a = math.rad(j * 90 + 45)
	table.insert(crown, {
		name = `CrownHalo{j}`,
		group = "crown",
		shape = "Block",
		size = { 4.2, 0.18, 0.18 },
		pos = { math.cos(a) * 2.1, 1.6, math.sin(a) * 2.1 },
		ry = -90 - math.deg(a), -- each bar tangent to the ring
		color = "accent",
		material = "Neon",
		halo = true,
	})
end
for _ = 1, #Spec.Bridges do -- one crown per faction island, counted at its stage-5 maximum
	for _, d in crown do
		add(d)
	end
end

-- Aurora (client): three large translucent Neon curtains high above, teal to violet.
local auroraAt = { { -140, 255, -160, 25 }, { 40, 275, 30, -10 }, { 190, 260, 200, 35 } }
for i, at in auroraAt do
	add({
		name = `Aurora{i}`,
		group = "aurora",
		shape = "Block",
		size = { 360, 90, 1 },
		pos = { at[1], at[2], at[3] },
		ry = at[4],
		color = Spec.Colors.aurora[i],
		material = "Neon",
		transparency = 0.85,
		client = true,
	})
end

-- Existing parts the evolved set restyles (no new parts): per bridge, the 10 deck parts
-- turn to Glass and the 10 rails and 10 posts to thin Neon. hub_budget counts their
-- transparency and Neon, not their parts.
Spec.BridgeStyle = { deckTransparency = 0.35, railSize = 0.12, postSize = 0.16 }
Spec.restyle = {} :: { Descriptor }
for _, b in Spec.Bridges do
	for i = 1, 10 do
		table.insert(Spec.restyle, {
			name = `{b.faction}/Deck_{i}`,
			group = "bridge",
			shape = "Block",
			size = { 8, 0.6, 1 },
			pos = { 0, 0, 0 },
			color = "accent",
			material = "Glass",
			transparency = Spec.BridgeStyle.deckTransparency,
		})
	end
	for _, kind in { "Rail", "Post" } do
		for i = 1, 10 do
			table.insert(Spec.restyle, {
				name = `{b.faction}/{kind}_{i}`,
				group = "bridge",
				shape = "Block",
				size = { 0.12, 0.12, 1 },
				pos = { 0, 0, 0 },
				color = "accent",
				material = "Neon",
			})
		end
	end
end

-- Parts in the order the wave reveals them: nearest the Beacon first.
function Spec.waveOrder(list: { Descriptor }): { Descriptor }
	local out = table.clone(list)
	local function dist(d: Descriptor): number
		local p = d.ground or { d.pos[1], d.pos[3] }
		return (p[1] - Spec.Beacon.x) ^ 2 + (p[2] - Spec.Beacon.z) ^ 2
	end
	table.sort(out, function(a, b)
		local da, db = dist(a), dist(b)
		if da == db then
			return a.name < b.name
		end
		return da < db
	end)
	return out
end

-- Split a list into the wave's ticks: at most `perTick` (never over maxPerTick) each.
function Spec.waveBatches(list: { any }, perTick: number?): { { any } }
	local size = math.clamp(perTick or Spec.Wave.perTick, 1, Spec.Wave.maxPerTick)
	local batches: { { any } } = {}
	for i, item in list do
		local b = (i - 1) // size + 1
		batches[b] = batches[b] or {}
		table.insert(batches[b], item)
	end
	return batches
end

return Spec
