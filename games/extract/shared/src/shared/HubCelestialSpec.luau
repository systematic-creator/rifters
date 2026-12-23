--!strict
-- Hub celestial bodies (Game Bible rev 12, docs/hub_redesign.md section 11, owner t103u): the
-- starry void's light sources, as pure data plus pure placement maths. No requires and no
-- Roblox types, so tools/hub_budget.luau and the Lune tests load it bare. The client
-- (places/hub/src/client/HubCelestialFx.luau) builds every part locally, places the bodies
-- from Lighting:GetMoonDirection() and runs the slow tweens; the server builds nothing.
--
-- How they light the hub: at the hub's ClockTime the directional light IS the Roblox moon.
-- The Crown (the key body) is placed exactly on the moon's direction and is big enough to
-- hide the moon disc (even the evolved hub's 1.5x moon), so the key light visibly comes
-- from it. VisualPresets.hub_void.lighting.ColorShift_Top is its colour (key),
-- ColorShift_Bottom is the Shattered Moon's rift glow (rim, from the opposite side of the
-- sky) and the hub_void Ambient / OutdoorAmbient lean toward the Candy Aurora (fill).
--
-- Descriptor fields (one record = one part), body-local studs:
--   name, shape ("Block" | "Ball" | "Cylinder"), size { x, y, z }, pos { x, y, z },
--   ry, rx, rz: degrees, applied as CFrame.Angles(0, ry, 0) * CFrame.Angles(rx, 0, rz)
--   color { r, g, b }, material (an Enum.Material name), transparency (only 1: an invisible
--   anchor; nothing here is see-through, so the hub's transparency budget is untouched),
--   emitter = true on the one part that hosts the debris-dust emitter.

export type Descriptor = {
	name: string,
	shape: string,
	size: { number },
	pos: { number },
	ry: number?,
	rx: number?,
	rz: number?,
	color: { number },
	material: string,
	transparency: number?,
	emitter: boolean?,
}

export type Body = {
	id: string,
	title: string,
	world: string, -- the game world it belongs to (genre id)
	role: string, -- "key" | "rim" | "fill" | "accent"
	-- "key": on the key (moon) direction; "sky": azimuth relative to the key, elevation and
	-- distance; "orbit": circles the hub; "band": each anchor has its own sky point.
	placement: string,
	distance: number?,
	azimuth: number?, -- degrees, added to the key's azimuth
	elevation: number?, -- degrees above the horizon
	tiltX: number?, -- degrees, body tilt after facing the hub
	tiltZ: number?,
	radius: number, -- bounding radius in studs (clearance tests)
	spinSeconds: number?, -- one full turn about the body's own axis (client tween)
	orbit: { radius: number, height: number, tilt: number, seconds: number, phase: number }?,
	anchors: { { azimuth: number, elevation: number, distance: number } }?,
	parts: { Descriptor },
}

local Spec = {}

-- The point every body is placed around: the main island's centre (HubLayout.Main).
Spec.Centre = { 0, 0, 15 }
-- Used when Lighting:GetMoonDirection() is unavailable or the moon is below this.
Spec.MinKeyElevation = 15
Spec.FallbackKey = { 0.36, 0.74, 0.57 }
-- The moon the Crown must cover: Sky.MoonAngularSize 11 (Roblox default), x1.5 when evolved.
Spec.MoonAngularSize = 11
Spec.EvolvedMoonScale = 1.5

-- Lighting the bodies set (VisualPresets.hub_void.lighting uses these exact values).
Spec.KeyColor = { 255, 206, 150 } -- the Crown's gold: ColorShift_Top
Spec.RimColor = { 58, 96, 122 } -- the Shattered Moon's rift teal: ColorShift_Bottom

-- Budget (tools/hub_budget.luau "Celestial bodies"): every part below plus the orbit pivots.
Spec.MaxParts = 50
Spec.MaxEmitters = 1
Spec.MinPeriodSeconds = 600 -- nothing turns faster than once per 10 minutes

local GOLD = { 236, 176, 108 }
local GOLD_LIGHT = { 252, 222, 168 }
local GOLD_DEEP = { 206, 132, 92 }
local RING_SILVER = { 196, 186, 255 }
local RING_GOLD = { 255, 226, 170 }
local RIFT_TEAL = { 120, 255, 228 }
local BONE = { 214, 220, 230 }

-- A closed annulus of flat Neon blocks in the body's XZ plane. Each block is a little
-- longer than its chord so neighbours overlap and no gap shows.
local function ring(out: { Descriptor }, name: string, radius: number, width: number, count: number, color: { number })
	local chord = 2 * radius * math.tan(math.pi / count)
	for i = 1, count do
		local theta = (i - 1) * 360 / count
		local t = math.rad(theta)
		table.insert(out, {
			name = name .. i,
			shape = "Block",
			size = { math.ceil(chord * 1.06), 1.5, width },
			pos = { radius * math.cos(t), 0, radius * math.sin(t) },
			ry = -(theta + 90),
			color = color,
			material = "Neon",
		})
	end
end

-- A belt on a ball: a thin cylinder (axis along body Y) a stud proud of the surface at
-- height y, so it reads as a coloured band.
local function belt(name: string, ballRadius: number, y: number, height: number, color: { number }): Descriptor
	local r = math.sqrt(ballRadius * ballRadius - y * y) + 1
	return {
		name = name,
		shape = "Cylinder",
		size = { height, r * 2, r * 2 },
		pos = { 0, y, 0 },
		rz = 90,
		color = color,
		material = "Neon",
	}
end

local crownParts: { Descriptor } = {
	{ name = "Globe", shape = "Ball", size = { 270, 270, 270 }, pos = { 0, 0, 0 }, color = GOLD, material = "Neon" },
	belt("BeltEquator", 135, 0, 26, GOLD_LIGHT),
	belt("BeltNorth", 135, 62, 14, GOLD_DEEP),
}
ring(crownParts, "InnerRing", 178, 26, 10, RING_GOLD)
ring(crownParts, "OuterRing", 228, 40, 14, RING_SILVER)

local shatteredParts: { Descriptor } = {
	{ name = "Core", shape = "Ball", size = { 110, 110, 110 }, pos = { 0, 0, 0 }, color = BONE, material = "Slate" },
	-- the broken-off pieces, drifting a little apart from the core
	{
		name = "Shard1",
		shape = "Block",
		size = { 46, 30, 38 },
		pos = { 70, 22, -8 },
		ry = 24,
		rx = 18,
		rz = -12,
		color = BONE,
		material = "Slate",
	},
	{
		name = "Shard2",
		shape = "Block",
		size = { 34, 26, 30 },
		pos = { 64, -30, 18 },
		ry = -30,
		rx = -10,
		rz = 22,
		color = { 196, 204, 216 },
		material = "Slate",
	},
	{
		name = "Shard3",
		shape = "Block",
		size = { 22, 18, 20 },
		pos = { 102, 4, 10 },
		ry = 50,
		rx = 30,
		color = { 186, 194, 208 },
		material = "Slate",
	},
	-- the rift scar: a glowing crack across the face where the pieces broke away
	{
		name = "RiftScar1",
		shape = "Block",
		size = { 4, 64, 3 },
		pos = { 50, 2, 0 },
		rz = 8,
		color = RIFT_TEAL,
		material = "Neon",
	},
	{
		name = "RiftScar2",
		shape = "Block",
		size = { 30, 3, 3 },
		pos = { 38, -18, 12 },
		ry = -40,
		rz = -18,
		color = RIFT_TEAL,
		material = "Neon",
	},
}
-- the debris trail: rocks strung out behind the broken side, the last one hosts the dust
for i = 1, 5 do
	local s = 18 - i * 2
	table.insert(shatteredParts, {
		name = "Debris" .. i,
		shape = "Block",
		size = { s, s * 0.8, s * 0.9 },
		pos = { 110 + i * 26, -8 - i * 9, 14 + i * 7 },
		ry = i * 37,
		rx = i * 23,
		color = { 172, 178, 192 },
		material = "Rock",
		emitter = i == 5,
	})
end

local function anchor(name: string): Descriptor
	return {
		name = name,
		shape = "Block",
		size = { 2, 2, 2 },
		pos = { 0, 0, 0 },
		color = { 255, 255, 255 },
		material = "SmoothPlastic",
		transparency = 1,
	}
end

Spec.bodies = {
	{
		id = "crown",
		title = "The Crown of Fallen Reach",
		world = "fantasy",
		role = "key",
		placement = "key",
		distance = 800,
		tiltX = 20, -- the rings open 20 degrees toward the hub
		tiltZ = 16,
		radius = 252, -- outer ring edge
		parts = crownParts,
	},
	{
		id = "shattered",
		title = "The Shattered Moon",
		world = "horror",
		role = "rim",
		placement = "sky",
		azimuth = 180, -- opposite the Crown: it rims what the Crown lights
		elevation = 28,
		distance = 760,
		tiltX = 0,
		tiltZ = -10,
		radius = 260, -- core plus the debris trail
		spinSeconds = 1500,
		parts = shatteredParts,
	},
	{
		id = "aurora",
		title = "The Candy Aurora",
		world = "cartoon",
		role = "fill",
		placement = "band",
		radius = 0,
		-- a band arching across the sky behind the Shattered Moon (it sits in front)
		anchors = {
			{ azimuth = 110, elevation = 20, distance = 900 },
			{ azimuth = 160, elevation = 52, distance = 900 },
			{ azimuth = 225, elevation = 26, distance = 900 },
		},
		parts = { anchor("AuroraA"), anchor("AuroraB"), anchor("AuroraC") },
	},
	{
		id = "dust_moon",
		title = "The Dust Moon",
		world = "western",
		role = "accent",
		placement = "orbit",
		radius = 30,
		orbit = { radius = 380, height = 210, tilt = 8, seconds = 960, phase = 30 },
		parts = {
			{
				name = "Body",
				shape = "Ball",
				size = { 56, 56, 56 },
				pos = { 0, 0, 0 },
				color = { 214, 160, 104 },
				material = "Sand",
			},
			{
				name = "MesaBand",
				shape = "Cylinder",
				size = { 8, 57, 57 },
				pos = { 0, 6, 0 },
				rz = 90,
				color = { 176, 112, 74 },
				material = "Sandstone",
			},
		},
	},
	{
		id = "scrap_moon",
		title = "The Scrap Moon",
		world = "postapoc",
		role = "accent",
		placement = "orbit",
		radius = 30,
		orbit = { radius = 330, height = 300, tilt = -6, seconds = 1380, phase = 210 },
		parts = {
			{
				name = "Body",
				shape = "Ball",
				size = { 44, 44, 44 },
				pos = { 0, 0, 0 },
				color = { 128, 100, 84 },
				material = "CorrodedMetal",
			},
			{
				name = "Plate1",
				shape = "Block",
				size = { 26, 3, 20 },
				pos = { 0, 21, 4 },
				rx = 12,
				color = { 150, 150, 146 },
				material = "DiamondPlate",
			},
			{
				name = "Plate2",
				shape = "Block",
				size = { 18, 16, 3 },
				pos = { -14, -4, 20 },
				ry = 20,
				color = { 120, 90, 70 },
				material = "Metal",
			},
		},
	},
} :: { Body }

-- The orbiting moons hang off an invisible pivot at the hub centre (one per orbit).
Spec.pivots = { anchor("DustMoonPivot"), anchor("ScrapMoonPivot") }

-- The Candy Aurora's two Beams (between anchors 1-2 and 2-3): Beam properties only, no
-- texture (no asset id), so it renders as a soft glowing ribbon.
Spec.AuroraBeams = {
	{
		from = 1,
		to = 2,
		width0 = 70,
		width1 = 130,
		colors = { { 255, 128, 214 }, { 120, 228, 255 } },
	},
	{
		from = 2,
		to = 3,
		width0 = 130,
		width1 = 60,
		colors = { { 120, 228, 255 }, { 255, 236, 128 } },
	},
}

-- Dust off the Shattered Moon's debris: default sprite, gated by graphics quality.
Spec.DebrisDust = { rate = 4, lifetime = 4, size = 10, speed = 6, color = { 206, 214, 236 } }

function Spec.allParts(): { Descriptor }
	local out: { Descriptor } = {}
	for _, body in Spec.bodies do
		for _, p in body.parts do
			table.insert(out, p)
		end
	end
	for _, p in Spec.pivots do
		table.insert(out, p)
	end
	return out
end

function Spec.body(id: string): Body?
	for _, body in Spec.bodies do
		if body.id == id then
			return body
		end
	end
	return nil
end

local function unit(v: { number }): { number }
	local m = math.sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3])
	if m < 1e-6 then
		return { 0, 1, 0 }
	end
	return { v[1] / m, v[2] / m, v[3] / m }
end

-- The key direction: the moon's, unless it is missing or too low (then the fallback).
function Spec.keyDirection(moon: { number }?): { number }
	if moon == nil then
		return unit(Spec.FallbackKey)
	end
	local d = unit(moon)
	if d[2] < math.sin(math.rad(Spec.MinKeyElevation)) then
		return unit(Spec.FallbackKey)
	end
	return d
end

-- A point in the sky: azimuth (degrees) relative to the key's azimuth, elevation, distance.
function Spec.skyPoint(key: { number }, azimuth: number, elevation: number, distance: number): { number }
	local keyAz = math.atan2(key[3], key[1])
	local az = keyAz + math.rad(azimuth)
	local el = math.rad(elevation)
	local c = Spec.Centre
	return {
		c[1] + math.cos(el) * math.cos(az) * distance,
		c[2] + math.sin(el) * distance,
		c[3] + math.cos(el) * math.sin(az) * distance,
	}
end

-- Where an orbiting body is after `angle` degrees: the same maths as the client's
-- pivot CFrame (Centre * Angles(tilt, 0, 0) * Angles(0, phase + angle, 0)) * (radius, height, 0).
function Spec.orbitPoint(body: Body, angle: number): { number }
	local o = assert(body.orbit, "not an orbiting body")
	local a = math.rad(o.phase + angle)
	local t = math.rad(o.tilt)
	local x, y, z = o.radius * math.cos(a), o.height, -o.radius * math.sin(a)
	local y2, z2 = y * math.cos(t) - z * math.sin(t), y * math.sin(t) + z * math.cos(t)
	local c = Spec.Centre
	return { c[1] + x, c[2] + y2, c[3] + z2 }
end

-- H9, hub.md §7. Studio command bar with hub_void applied (ClockTime 0.5):
-- local m = game.Lighting:GetMoonDirection() print(math.deg(math.atan2(m.X,-m.Z)) % 360)
-- Compare with the fantasy axis (288° with D164). The signed difference is the
-- rotation needed in shared terrain data. Never rotate just the camera zones.
function Spec.moonAzimuth(key: { number }): number
	return math.deg(math.atan2(key[1], -key[3])) % 360
end

function Spec.ringRotation(key: { number }, fantasyAxis: number): number
	return (Spec.moonAzimuth(key) - fantasyAxis + 180) % 360 - 180
end

export type Wedge = { axis: number, genreIds: { string } }
-- Resolve by genre so both the original seven sectors and merged districts work.
local function districtSpots(wedges: { Wedge }): { [string]: { { number } } }
	local axes: { [string]: number } = {}
	for _, wedge in wedges do
		for _, genre in wedge.genreIds do
			axes[genre] = wedge.axis
		end
	end
	local north = { 0, 0, -1 }
	local out: { [string]: { { number } } } = {}
	for _, body in Spec.bodies do
		if body.placement == "key" then
			continue
		end
		local axis = assert(axes[body.world], body.world)
		local points = {}
		if body.anchors then
			for i, a in body.anchors do
				table.insert(
					points,
					Spec.skyPoint(north, axis + (i - 2) * 0.38 * 360 / #wedges, a.elevation, a.distance)
				)
			end
		elseif body.orbit then
			local o = body.orbit
			-- Split the two moons across Rustline only when they share a district.
			if axes.western == axes.postapoc then
				axis += if body.world == "western" then 12 else -12
			end
			table.insert(
				points,
				Spec.skyPoint(
					north,
					axis,
					math.deg(math.atan2(o.height, o.radius)),
					math.sqrt(o.radius ^ 2 + o.height ^ 2)
				)
			)
		else
			table.insert(
				points,
				Spec.skyPoint(north, axis, assert(body.elevation, "elevation"), (assert(body.distance, "distance")))
			)
		end
		out[body.id] = points
	end
	return out
end

-- World positions of the non-orbiting bodies' origins (and the aurora anchors).
function Spec.place(key: { number }, wedges: { Wedge }?): { [string]: { { number } } }
	local out: { [string]: { { number } } } = if wedges then districtSpots(wedges) else {}
	local c = Spec.Centre
	for _, body in Spec.bodies do
		if body.placement == "key" then
			local d = assert(body.distance, "distance")
			out[body.id] = { { c[1] + key[1] * d, c[2] + key[2] * d, c[3] + key[3] * d } }
		elseif wedges then
			continue
		elseif body.placement == "sky" then
			local azimuth: number = assert(body.azimuth, "azimuth")
			local elevation: number = assert(body.elevation, "elevation")
			local distance: number = assert(body.distance, "distance")
			out[body.id] = { Spec.skyPoint(key, azimuth, elevation, distance) }
		elseif body.placement == "band" then
			local points = {}
			for _, a in assert(body.anchors, "anchors") do
				table.insert(points, Spec.skyPoint(key, a.azimuth, a.elevation, a.distance))
			end
			out[body.id] = points
		end
	end
	return out
end

-- Angular diameter (degrees) of a ball of `radius` at `distance`, seen from the centre.
function Spec.angularSize(radius: number, distance: number): number
	return math.deg(2 * math.atan(radius / distance))
end

return Spec
