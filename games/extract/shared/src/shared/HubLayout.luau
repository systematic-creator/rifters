--!strict
-- Every coordinate of the hub world (docs/hub-world.md sections 1 and 3, decision D29).
-- Pure data: plain numbers and tables, no Roblox types, so Lune tests can load it.
-- Positions are studs; `y` is the island's top height. The hub's origin never moves.
--
-- Read by HubTerrainShape (terrain), HubTerrain (the server builder) and the later
-- hub-world tasks (bridges, stages, the Beacon). Do not rename fields; add new ones.

export type Point = { x: number, y: number, z: number }
-- A flat landing on an island: the terrain is flattened to `y` within `flat` studs of
-- (x, z) and blends back over `blend` more; the island outline is pushed out so the
-- landing always has ground under it (bridge ends sit on the lip of their islands).
export type Pad = { x: number, y: number, z: number, flat: number, blend: number }
export type Island = {
	id: string, -- "main" or the faction id
	kind: "main" | "faction",
	order: number, -- faction order (1-7); 0 for the main island
	x: number, -- centre
	y: number, -- top of the flat area
	z: number,
	radius: number, -- mean outline radius
	flatRadius: number, -- flat at `y` within this distance of the centre
	outlineNoise: number, -- the outline wobbles by up to this many studs
	lip: number, -- width of the rounded lip at the rim
	lipDrop: number, -- how far the top rolls down across the lip
	hills: number, -- rolling hills up to this height (0 = none)
	depth: number, -- depth of the underside cone at the centre
	spikes: number, -- stalactite noise on the underside
	seed: number, -- per-island noise offset
	pads: { Pad },
}
export type Bridge = { faction: string, order: number, from: Point, to: Point }

local HubLayout = {}

HubLayout.VoidY = -140
HubLayout.Spawn = { x = 0, y = 0.5, z = 30 }
HubLayout.Beacon = { x = 0, y = 0, z = -105, radius = 7, clearance = 20 }
HubLayout.RingCentre = { x = 0, z = 15 }
HubLayout.RingRadius = 300

-- The paved plaza disc that replaced the old 240 x 240 Plaza part (section 1). Centred on
-- the old plaza (the booths and stalls are symmetric around z = 0). Top at y = 0.05, just
-- over the terrain, so the courtyard paving (y 0.005-0.085) and the pads stay visible.
HubLayout.Plaza = { x = 0, z = 0, radius = 100, thickness = 0.4, top = 0.05 }

-- H6: the gate ring and districts radiate from the plaza origin in V2.
HubLayout.Rift = { x = 0, z = 0, y = HubLayout.Plaza.top, radius = 3, daisRadius = 10 }
HubLayout.Hearth = { x = -19, z = 39 }

-- The existing hub content (section 1); it must stand on the flat, solid area. Footprints
-- are half-sizes around the centre (x, z). Booths: FactionBooths.SLOTS; stalls and
-- gateways: HubWorld; courtyard: HubSocial (CENTER_Z = 78, paths to z = 107, x +-31).
HubLayout.Structures = {
	{ name = "SpawnLocation", x = 0, z = 30, hx = 6, hz = 6 },
	{ name = "Booth1", x = -88, z = -45, hx = 6.5, hz = 7.5 },
	{ name = "Booth2", x = -88, z = -15, hx = 6.5, hz = 7.5 },
	{ name = "Booth3", x = -88, z = 15, hx = 6.5, hz = 7.5 },
	{ name = "Booth4", x = -88, z = 45, hx = 6.5, hz = 7.5 },
	{ name = "Booth5", x = 88, z = -30, hx = 6.5, hz = 7.5 },
	{ name = "Booth6", x = 88, z = 0, hx = 6.5, hz = 7.5 },
	{ name = "Booth7", x = 88, z = 30, hx = 6.5, hz = 7.5 },
	{ name = "TraderStall", x = -30, z = -21, hx = 6, hz = 2.5 },
	{ name = "ShopStall", x = 0, z = -21, hx = 8, hz = 4 },
	{ name = "StashStall", x = 30, z = -21, hx = 6, hz = 2.5 },
	-- the walk-through gateways (HubWorld.gateway, docs/hub_redesign.md 3.1): threshold z = -62,
	-- diorama boxes back to z = -76, room for 4 maps 26 studs apart
	{ name = "Gateways", x = 0, z = -67, hx = 46, hz = 9 },
	{ name = "Courtyard", x = 0, z = 78, hx = 31, hz = 29 },
}

local function pad(x: number, y: number, z: number): Pad
	return { x = x, y = y, z = z, flat = 8, blend = 14 }
end

-- Section 3, by faction `order`. theta is measured in the x-z plane from +x toward +z.
-- `from` is the main-island end of the bridge, `to` the faction-island end.
local FACTIONS = {
	{
		order = 1,
		id = "horror",
		theta = -125,
		x = -172,
		y = 6,
		z = -231,
		from = { -86, 0, -108 },
		to = { -142, 6, -188 },
	},
	{
		order = 2,
		id = "fantasy",
		theta = -165,
		x = -290,
		y = 12,
		z = -63,
		from = { -145, 0, -24 },
		to = { -240, 12, -49 },
	},
	{ order = 3, id = "scifi", theta = 165, x = -290, y = 12, z = 93, from = { -145, 0, 54 }, to = { -240, 12, 79 } },
	{ order = 4, id = "cartoon", theta = 125, x = -172, y = 6, z = 261, from = { -86, 0, 138 }, to = { -142, 6, 218 } },
	{
		order = 5,
		id = "postapoc",
		theta = -40,
		x = 230,
		y = 8,
		z = -178,
		from = { 115, 0, -81 },
		to = { 190, 8, -144 },
	},
	{ order = 6, id = "western", theta = 0, x = 300, y = 14, z = 15, from = { 150, 0, 15 }, to = { 248, 14, 15 } },
	{ order = 7, id = "cyberpunk", theta = 40, x = 230, y = 8, z = 208, from = { 115, 0, 111 }, to = { 190, 8, 174 } },
}

HubLayout.Bridges = {} :: { Bridge }
HubLayout.Factions = {} :: { Island } -- by order (index = order)
HubLayout.ByFaction = {} :: { [string]: Island }

local mainPads: { Pad } = {
	-- the Beacon plinth (14 studs across, 20 studs clear) sits just past the flat radius
	{ x = HubLayout.Beacon.x, y = 0, z = HubLayout.Beacon.z, flat = 28, blend = 12 },
}

for _, f in FACTIONS do
	local from = { x = f.from[1], y = f.from[2], z = f.from[3] }
	local to = { x = f.to[1], y = f.to[2], z = f.to[3] }
	table.insert(HubLayout.Bridges, { faction = f.id, order = f.order, from = from, to = to })
	table.insert(mainPads, pad(from.x, from.y, from.z))
	local island: Island = {
		id = f.id,
		kind = "faction",
		order = f.order,
		x = f.x,
		y = f.y,
		z = f.z,
		radius = 50,
		flatRadius = 45,
		outlineNoise = 2,
		lip = 5,
		lipDrop = 3,
		hills = 0,
		depth = 30,
		spikes = 5,
		seed = f.order * 3.17,
		pads = { pad(to.x, to.y, to.z) },
	}
	HubLayout.Factions[f.order] = island
	HubLayout.ByFaction[f.id] = island
end

HubLayout.FactionTheta = {} :: { [number]: number }
for _, f in FACTIONS do
	HubLayout.FactionTheta[f.order] = f.theta
end

HubLayout.Main = {
	id = "main",
	kind = "main",
	order = 0,
	x = 0,
	y = 0,
	z = 15,
	radius = 150,
	flatRadius = 115,
	outlineNoise = 8,
	lip = 6,
	lipDrop = 4,
	hills = 2,
	depth = 75,
	spikes = 14,
	seed = 0.5,
	pads = mainPads,
} :: Island

-- Every island, the main one first.
HubLayout.Islands = { HubLayout.Main } :: { Island }
for _, island in HubLayout.Factions do
	table.insert(HubLayout.Islands, island)
end

-- Homestead Isle (OT-184; docs/base_plots.md section 2): a terrain island south of the plaza,
-- reached by a plank bridge from behind the vault, with 14 plot slots on a ring around a small
-- commons. Built by places/hub/src/server/HubHomestead.luau (not one of `Islands`: the faction
-- code walks those). `isle` has the Island fields HubTerrainShape reads.
--
-- H13 (hub.md D3): the isle moved 55 studs closer, z 370 -> 315. Straight in it would sit 2 studs
-- from the cartoon island (needs 15) and reach into the main island's terrain chunks (its bounds
-- must start at z 192 or later), so it also moved 10 studs east, to x 10, and its radius went from
-- 128 to 122 with the flat top at 121.5 (the slot corners reach 121.34). The bridge stays straight
-- along +z: it leaves the south rim at x 10 and is about 41 studs long.
--
-- The slots: 36 x 36 build areas (40 studs high) facing the commons. On a ring of radius 90,
-- 14 of them would overlap at their inner corners (two neighbours meet once the step is under
-- 2 * atan(18 / (ring - 18))), so the ring is 102 studs and the step 25 degrees: neighbours keep
-- over a stud between them and the 35 degree gap left over faces the bridge, the way into the
-- commons. The isle's flat top reaches past every slot corner.
do
	local isle: Island = {
		id = "homestead",
		kind = "faction", -- the faction islands' materials (ground over rock); never in `Islands`
		order = 0,
		x = 10,
		y = -4,
		z = 315,
		radius = 122,
		flatRadius = 121.5,
		outlineNoise = 1,
		lip = 3,
		lipDrop = 2,
		hills = 0,
		depth = 50,
		spikes = 8,
		seed = 11.3,
		pads = {},
	}
	local ring, step, size = 102, 25, 36
	-- the bridge comes in from the main island (toward -z): angle -90 in the x-z plane (+x to +z)
	local gapCentre = -90
	local first = gapCentre + (360 - 13 * step) / 2
	local slots = {}
	for i = 1, 14 do
		local angle = first + (i - 1) * step -- degrees, from +x toward +z, around the isle centre
		local a = math.rad(angle)
		table.insert(slots, {
			index = i,
			angle = angle,
			x = isle.x + ring * math.cos(a),
			y = isle.y,
			z = isle.z + ring * math.sin(a),
			-- the slot's front faces the commons: CFrame.Angles(0, rad(yaw), 0) turns local -z
			-- toward the isle centre
			yaw = 90 - angle,
		})
	end
	HubLayout.Homestead = {
		isle = isle,
		ringRadius = ring,
		stepDegrees = step,
		slotSize = size, -- the build area is size x size
		slotHeight = 40,
		slots = slots,
		-- the plank bridge: from the crest of the main island's south rim behind the vault (its
		-- grass rises to about y 1 at z 158, then the lip drops away) to the isle's flat top
		bridge = {
			from = { x = isle.x, y = 1, z = 158 },
			to = { x = isle.x, y = isle.y, z = isle.z - isle.flatRadius + 6 },
			width = 8,
		},
		-- the commons in the middle: signpost, plot board and benches
		commons = { x = isle.x, y = isle.y, z = isle.z, radius = 30 },
		-- islands it must stay clear of (hub_clipping and the tests): cartoon and cyberpunk
		clearance = 15,
	}
end

-- Scenery counts and ranges (section 1). HubTerrainShape places them deterministically.
HubLayout.Debris = { count = 14, minRadius = 190, maxRadius = 260, minY = -60, maxY = 90, minCore = 4, maxCore = 12 }
HubLayout.FarChunks = { count = 6, minRadius = 450, maxRadius = 700, minY = -200, maxY = 150 }
HubLayout.Roots = { count = 50 }
HubLayout.Rim = { rocks = 36, bushes = 36 }

return HubLayout
