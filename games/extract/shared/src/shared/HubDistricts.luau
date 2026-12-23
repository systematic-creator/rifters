--!strict
-- H1: pure layout data for the future hub. Nothing here builds or enables the layout.
local MapList = require(script.Parent.MapList)

export type Wedge = {
	id: string,
	districtId: string,
	genreIds: { string },
	fogLineFactionIds: { string }?,
	name: string,
	order: number,
	axis: number,
	rotation: number,
	startAngle: number,
	endAngle: number,
	innerRadius: number,
	outerRadius: number,
	open: boolean,
	locked: boolean,
}

export type Seam = {
	angle: number,
	before: string,
	after: string,
	isDistrictBoundary: boolean,
}

type Seed = {
	id: string,
	name: string,
	genreIds: { string },
	fogLineFactionIds: { string }?,
}

local highTechIds = table.freeze({ "scifi", "cyberpunk" })
local seeds: { Seed } = {
	{ id = "cartoon", name = "Toonfield", genreIds = table.freeze({ "cartoon" }) },
	-- One gate and wedge, but keep both distinct faction counters at the fog line.
	{ id = "scifi", name = "Neon Spire", genreIds = highTechIds, fogLineFactionIds = highTechIds },
	{ id = "horror", name = "Hollow Lane", genreIds = table.freeze({ "horror" }) },
	{ id = "western", name = "Rustline", genreIds = table.freeze({ "postapoc", "western" }) },
	{ id = "fantasy", name = "Lumenwild", genreIds = table.freeze({ "fantasy" }) },
}

local HubDistricts = {}
local innerRadius = 60
local outerRadius = 140
local width = 360 / #seeds
-- Keep points reconstructed from polar coordinates on their intended half-open boundary.
local angleEpsilon = 1e-9

local registeredGenres: { [string]: boolean } = {}
for _, entry in MapList do
	registeredGenres[entry.genre] = true
end

local wedges: { Wedge } = {}
local seams: { Seam } = {}
-- Angles are degrees, north (-Z) at 0, increasing clockwise toward +X.
-- Rotation is the matching Roblox yaw in radians.
for order, seed in seeds do
	local axis = (order - 1) * width
	local open = false
	for _, genreId in seed.genreIds do
		if registeredGenres[genreId] then
			open = true
			break
		end
	end
	wedges[order] = table.freeze({
		id = seed.id,
		districtId = seed.id,
		genreIds = seed.genreIds,
		fogLineFactionIds = seed.fogLineFactionIds,
		name = seed.name,
		order = order,
		axis = axis,
		rotation = -math.rad(axis),
		startAngle = (axis - width / 2) % 360,
		endAngle = (axis + width / 2) % 360,
		innerRadius = innerRadius,
		outerRadius = outerRadius,
		open = open,
		locked = not open,
	})
end

for order, wedge in wedges do
	local nextWedge = wedges[order % #wedges + 1]
	seams[order] = table.freeze({
		angle = wedge.endAngle,
		before = wedge.id,
		after = nextWedge.id,
		isDistrictBoundary = wedge.districtId ~= nextWedge.districtId,
	})
end

HubDistricts.wedges = table.freeze(wedges)
HubDistricts.seams = table.freeze(seams)
HubDistricts.innerRadius = innerRadius
HubDistricts.outerRadius = outerRadius

-- Shared by point lookup and tools that already have an azimuth.
function HubDistricts.forAngle(angle: number): Wedge
	local offset = (angle + width / 2 + angleEpsilon) % 360
	return wedges[math.floor(offset / width) + 1]
end

-- Returns nil for the neutral core and for points beyond the district ring.
-- Every in-ring point uses an inclusive start angle and exclusive end angle.
function HubDistricts.forPoint(point: Vector3, centre: Vector3): Wedge?
	local dx = point.X - centre.X
	local dz = point.Z - centre.Z
	local radiusSquared = dx * dx + dz * dz
	if radiusSquared < innerRadius * innerRadius or radiusSquared > outerRadius * outerRadius then
		return nil
	end
	return HubDistricts.forAngle(math.deg(math.atan2(dx, -dz)))
end

return table.freeze(HubDistricts)
