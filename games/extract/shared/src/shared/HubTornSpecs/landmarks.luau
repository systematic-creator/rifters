--!strict
-- H8 (OT-238, hub.md section 7): landmark seed descriptors for the five hub
-- wedges, plus the rim band each seed stands in. Pure data: no Roblox objects,
-- no asset IDs, no lights. Each seed is at most 8 parts, primitives only, so a
-- seed can grow into a full landmark later without moving the hub.
-- Offsets/sizes are studs in seed-local space: +Y up, the seed faces the camp
-- (its local -Z points back to the rift). HubLandmarks places one seed on each
-- HubDistricts wedge axis, inside its rim band.
type Piece = {
	name: string,
	offset: { number },
	size: { number },
	color: { number },
	material: string,
	shape: string?,
	angles: { number }?,
}

type Seed = {
	id: string,
	wedgeId: string,
	name: string,
	genreIds: { string },
	parts: { Piece },
}

type RimBand = {
	innerRadius: number,
	outerRadius: number,
}

local function piece(
	name: string,
	ox: number,
	oy: number,
	oz: number,
	w: number,
	h: number,
	d: number,
	color: { number },
	material: string,
	shape: string?,
	angles: { number }?
): Piece
	return {
		name = name,
		offset = { ox, oy, oz },
		size = { w, h, d },
		color = color,
		material = material,
		shape = shape,
		angles = angles,
	}
end

-- One seed per HubDistricts wedge, in wedge order. Keep every seed at 8 parts
-- or fewer (H8 acceptance) and at most one Neon part per seed.
local seeds: { Seed } = {
	{
		id = "toonfield_seed",
		wedgeId = "cartoon",
		name = "Toonfield Seed",
		genreIds = { "cartoon" },
		parts = {
			piece("Base", 0, 0.25, 0, 5, 0.5, 5, { 110, 183, 56 }, "Grass"),
			piece("Stem", 0, 1.8, 0, 1.1, 2.6, 1.1, { 253, 231, 181 }, "Wood"),
			piece("Cap", 0, 3.6, 0, 4.4, 1.8, 4.4, { 227, 66, 82 }, "Fabric", "Ball"),
			piece("Spot", 1.1, 4.3, -1, 1, 0.5, 1, { 255, 246, 220 }, "Fabric", "Ball"),
			piece("SignPost", -3, 1.2, -2, 0.4, 2.4, 0.4, { 124, 88, 54 }, "Wood"),
		},
	},
	{
		id = "neon_spire_seed",
		wedgeId = "scifi",
		name = "Neon Spire Seed",
		genreIds = { "scifi", "cyberpunk" },
		parts = {
			piece("Base", 0, 0.25, 0, 5, 0.5, 5, { 44, 52, 64 }, "Metal"),
			piece("Pylon", 0, 2.2, 0, 1.2, 3.9, 1.2, { 72, 74, 80 }, "Metal"),
			piece("BeaconTip", 0, 4.6, 0, 0.8, 0.8, 0.8, { 80, 220, 255 }, "Neon", "Ball"),
			piece("FinL", -1.4, 2.8, 0, 0.4, 2.2, 1.4, { 44, 52, 64 }, "Metal"),
			piece("FinR", 1.4, 2.8, 0, 0.4, 2.2, 1.4, { 44, 52, 64 }, "Metal"),
		},
	},
	{
		id = "hollow_lane_seed",
		wedgeId = "horror",
		name = "Hollow Lane Seed",
		genreIds = { "horror" },
		parts = {
			piece("Base", 0, 0.25, 0, 5, 0.5, 5, { 89, 97, 94 }, "Slate"),
			piece("Post", 0, 2, 0, 0.7, 3.5, 0.7, { 57, 62, 60 }, "Metal"),
			piece("Arm", -0.5, 3.9, -0.6, 0.35, 0.35, 1.8, { 57, 62, 60 }, "Metal"),
			piece("Lamp", -0.5, 3.2, -1.4, 0.9, 1, 0.9, { 255, 176, 70 }, "Neon"),
			piece("Stone", 2, 0.8, 1, 1.4, 1.6, 0.5, { 115, 118, 109 }, "Slate", nil, { 0, 0, -8 }),
		},
	},
	{
		id = "rustline_seed",
		wedgeId = "western",
		name = "Rustline Seed",
		genreIds = { "postapoc", "western" },
		parts = {
			piece("Base", 0, 0.25, 0, 6, 0.5, 5, { 150, 110, 72 }, "WoodPlanks"),
			piece("PostL", -2.2, 1.9, 0, 0.6, 3.3, 0.6, { 128, 92, 60 }, "Wood"),
			piece("PostR", 2.2, 1.9, 0, 0.6, 3.3, 0.6, { 128, 92, 60 }, "Wood"),
			piece("Crossbar", 0, 3.6, 0, 5.6, 0.5, 0.6, { 128, 92, 60 }, "WoodPlanks"),
			piece("Skull", 0, 3.5, -0.6, 1.2, 1, 0.8, { 232, 224, 204 }, "SmoothPlastic"),
			piece("Wheel", 3.2, 1.1, 1, 0.4, 2.2, 2.2, { 84, 87, 89 }, "Metal", "Cylinder"),
		},
	},
	{
		id = "lumenwild_seed",
		wedgeId = "fantasy",
		name = "Lumenwild Seed",
		genreIds = { "fantasy" },
		parts = {
			piece("Base", 0, 0.25, 0, 5.4, 0.5, 5, { 122, 113, 117 }, "Slate"),
			piece("PierL", -1.8, 1.6, 0, 1.1, 2.7, 1.1, { 170, 157, 139 }, "Cobblestone"),
			piece("PierR", 1.8, 1.6, 0, 1.1, 2.7, 1.1, { 170, 157, 139 }, "Cobblestone"),
			piece("ArchTop", 0, 3.4, 0, 4.8, 0.9, 1.2, { 200, 184, 155 }, "Limestone"),
			piece("Keystone", 0, 3.4, -0.7, 0.9, 1.1, 0.4, { 117, 158, 168 }, "Neon"),
		},
	},
}

return table.freeze({
	seeds = table.freeze(seeds),
	-- The rim band of a wedge: seeds and torn rim dressing sit in this ring,
	-- between the booths on the axes and the outer edge of the district ring.
	rimBand = table.freeze({ innerRadius = 108, outerRadius = 132 } :: RimBand),
	maxPartsPerSeed = 8,
})
