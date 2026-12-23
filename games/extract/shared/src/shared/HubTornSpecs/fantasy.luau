--!strict
-- The Gilded Oath: cut limestone from an old keep, not a new stage building.
-- The damaged outer curtain follows the north rim away from the bridge.
type Vec = { number }
type Piece = { name: string, at: Vec, size: Vec, color: Vec, material: string, shape: string?, angles: Vec? }
type Assembly = { name: string, zone: string, at: Vec, foot: Vec?, parts: { Piece } }

local LIMESTONE = { 170, 157, 139 }
local PALE = { 200, 184, 155 }
local SHADE = { 122, 113, 117 }
local SEAM = { 150, 133, 120 }
local MOSS = { 103, 126, 83 }
local BARK = { 84, 64, 51 }
local BARK_LIGHT = { 116, 89, 66 }
local PURPLE = { 92, 63, 125 }
local GOLD = { 201, 155, 77 }
local RUNE = { 117, 158, 168 }

local function p(name: string, at: Vec, size: Vec, color: Vec, mat: string, shape: string?, angles: Vec?): Piece
	return { name = name, at = at, size = size, color = color, material = mat, shape = shape, angles = angles }
end

local function beam(name: string, a: Vec, b: Vec, width: number, depth: number, color: Vec, mat: string): Piece
	local x, y, z = b[1] - a[1], b[2] - a[2], b[3] - a[3]
	local len = math.sqrt(x * x + y * y + z * z)
	return p(
		name,
		{ (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, (a[3] + b[3]) / 2 },
		{ width, len + 0.06, depth },
		color,
		mat,
		nil,
		{ math.deg(math.atan2(z, y)), 0, math.deg(math.asin(-x / len)) }
	)
end

-- Two exposed sides with one corner missing, not a second intact keep.
local tower = {
	p("Footing", { 0, 0.26, 0 }, { 5.4, 0.52, 4.42 }, SHADE, "Slate"),
	p("TowerFaceLower", { 0, 1.46, -1.51 }, { 4.56, 1.91, 0.77 }, LIMESTONE, "Cobblestone"),
	p("TowerFaceBrokenLeft", { -1.53, 3.16, -1.51 }, { 1.51, 1.5, 0.78 }, PALE, "Limestone"),
	p("TowerFaceBrokenRight", { 1.47, 3.86, -1.51 }, { 1.62, 2.96, 0.78 }, LIMESTONE, "Limestone"),
	p("TowerReturn", { 2.08, 2.29, -0.09 }, { 0.74, 3.65, 3.18 }, SHADE, "Cobblestone"),
	p("TowerRearStub", { 1.33, 1.7, 1.45 }, { 2.1, 2.42, 0.65 }, LIMESTONE, "Limestone"),
	p("CutWallCap", { 1.42, 5.42, -1.51 }, { 1.91, 0.24, 1.03 }, PALE, "Limestone"),
	p("LastMerlon", { 1.75, 5.93, -1.51 }, { 0.77, 0.85, 0.83 }, PALE, "Limestone", nil, { 0, 0, -5 }),
	p("InnerScar", { 1.89, 3.84, -0.63 }, { 0.44, 0.49, 1.16 }, SEAM, "Rock", "Wedge", { 0, 0, -14 }),
	p("DislodgedCoping", { -0.74, 0.77, 0.59 }, { 1.36, 0.49, 0.96 }, PALE, "Limestone", nil, { -8, 23, 5 }),
	p("TowerCornerButtress", { 2.26, 1.86, -0.75 }, { 1.12, 2.7, 1.2 }, SEAM, "Limestone", "Wedge", { 0, -90, 0 }),
	p("TowerBrokenRearPillar", { 1.64, 3.29, 1.45 }, { 1.44, 0.85, 0.62 }, LIMESTONE, "Limestone", nil, { 0, -4, -8 }),
	p("MortarShade", { 0.12, 1.35, -1.91 }, { 4.39, 0.075, 0.055 }, SHADE, "Slate"),
	p("MossOnCoping", { 1.28, 5.58, -1.58 }, { 0.9, 0.12, 0.75 }, MOSS, "Ground", "Wedge", { 0, -17, 0 }),
}

-- Stepped courses drop away toward the missing section.
local wall = {
	p("WallBed", { 0, 0.24, 0 }, { 6.5, 0.48, 2.1 }, SHADE, "Slate"),
	p("BottomCourse", { 0, 0.88, 0 }, { 6.4, 0.82, 1.03 }, LIMESTONE, "Cobblestone"),
	p("MiddleCourse", { 0.61, 1.64, 0 }, { 5.07, 0.72, 0.9 }, PALE, "Limestone"),
	p("HighCourse", { 1.38, 2.34, 0 }, { 3.57, 0.7, 0.92 }, LIMESTONE, "Limestone"),
	p("Coping", { 1.51, 2.86, 0 }, { 3.89, 0.34, 1.12 }, PALE, "Limestone"),
	p("MerlonA", { 0.55, 3.28, 0 }, { 0.82, 0.58, 0.92 }, PALE, "Limestone"),
	p("MerlonB", { 2.68, 3.42, 0 }, { 0.88, 0.83, 0.96 }, PALE, "Limestone"),
	p("BrokenCourseEnd", { -2.37, 1.32, 0.34 }, { 1.0, 0.52, 0.7 }, SEAM, "Rock", "Wedge", { 0, 90, 0 }),
}

local arch: { Piece } = {
	p("ArchBed", { 0, 0.16, 0 }, { 6.42, 0.32, 1.98 }, SHADE, "Slate"),
}
for i, x in { -2.34, 2.34 } do
	table.insert(arch, p("LowerPier" .. i, { x, 0.99, 0 }, { 1.36, 1.34, 1.24 }, LIMESTONE, "Cobblestone"))
	table.insert(arch, p("Springer" .. i, { x, 2.05, 0 }, { 1.16, 0.83, 1.11 }, PALE, "Limestone"))
	table.insert(
		arch,
		p("MossAtFoot" .. i, { x + 0.29, 0.4, -0.48 }, { 0.71, 0.17, 0.6 }, MOSS, "Ground", "Wedge", { 0, 24 * i, 0 })
	)
end
local function circle(a: number): Vec
	return { 2.31 * math.cos(a), 2.35 + 2.31 * math.sin(a), 0 }
end
for i = 0, 6 do
	local a = i * math.pi / 7
	-- Stone spans overlap just enough to retain mortar contact with the
	-- next segment. Change alternating stone depth to expose worn joints.
	table.insert(
		arch,
		beam(
			"ArchStone" .. i,
			circle(a),
			circle(a + math.pi / 7),
			0.73,
			1.05 + i % 2 * 0.12,
			if i % 2 == 0 then LIMESTONE else PALE,
			"Limestone"
		)
	)
end
table.insert(
	arch,
	p("MossOnCrown", { -0.54, 4.84, -0.19 }, { 0.81, 0.2, 0.67 }, MOSS, "Ground", "Wedge", { 0, -31, 6 })
)

local function rune(name: string, x: number, z: number, height: number, reversed: boolean): Assembly
	local glyphZ = -0.37
	local d = if reversed then -1 else 1
	return {
		name = name,
		zone = "Rim",
		at = { x, 0, z },
		foot = { 0.67, 0.57 },
		parts = {
			p("MossPlinth", { 0, 0.13, 0 }, { 1.28, 0.26, 1.13 }, MOSS, "Rock"),
			p("StandingSlate", { 0, 0.26 + height / 2, 0 }, { 1.02, height, 0.72 }, SHADE, "Slate"),
			p(
				"RoughTop",
				{ -0.03, height + 0.39, 0.03 },
				{ 1.03, 0.42, 0.73 },
				LIMESTONE,
				"Limestone",
				"Wedge",
				{ 0, 90 * d, 0 }
			),
			beam(
				"RuneSpine",
				{ -0.13 * d, height * 0.5, glyphZ },
				{ -0.13 * d, height * 0.85, glyphZ },
				0.10,
				0.04,
				RUNE,
				"Neon"
			),
			beam(
				"RuneBranch",
				{ -0.13 * d, height * 0.7, glyphZ },
				{ 0.25 * d, height * (if reversed then 0.55 else 0.8), glyphZ },
				0.095,
				0.04,
				RUNE,
				"Neon"
			),
		},
	}
end

local rootA, bowA, crown = { 0, 0.17, 0 }, { -0.64, 3.18, -0.34 }, { 0.1, 5.9, -0.69 }
local tree: { Piece } = {
	p("RootBole", { 0, 0.18, 0 }, { 1.75, 0.36, 1.54 }, BARK, "Wood", nil, { 0, -14, 0 }),
	beam("BowTrunk", rootA, bowA, 1.08, 0.88, BARK, "Wood"),
	beam("HookTrunk", bowA, crown, 0.78, 0.67, BARK_LIGHT, "Wood"),
	beam("RightCrownBough", crown, { 1.96, 6.93, -0.62 }, 0.53, 0.46, BARK, "Wood"),
	beam("RightCrownTwig", { 1.96, 6.93, -0.62 }, { 2.34, 8.2, -0.48 }, 0.26, 0.21, BARK_LIGHT, "Wood"),
	beam("LeftCrownBough", { -0.22, 4.78, -0.52 }, { -2.44, 6.47, 0.07 }, 0.57, 0.48, BARK, "Wood"),
	beam("LeftCrownTwig", { -2.44, 6.47, 0.07 }, { -2.91, 7.5, 0.29 }, 0.23, 0.22, BARK_LIGHT, "Wood"),
	beam("CrownReach", crown, { -0.38, 7.61, -1.43 }, 0.35, 0.32, BARK, "Wood"),
	p("WeatheredCanopyMoss", { 0.94, 6.39, -0.72 }, { 1.57, 0.29, 0.45 }, MOSS, "Ground", "Wedge", { 1, 0, 25 }),
	beam("LowOakFork", { -1.55, 5.79, -0.17 }, { -2.4, 5.96, -1.04 }, 0.28, 0.23, BARK, "Wood"),
	beam("ExposedButtressRoot", { 0, 0.28, 0 }, { 0.95, 0.22, -0.21 }, 0.26, 0.37, BARK_LIGHT, "Wood"),
}

local function strata(name: string, x: number, y: number, z: number, yaw: number, flag: boolean): Assembly
	local parts = {
		p("LimestoneShelf", { 0, 0, 0 }, { 8, 3.64, 4.9 }, LIMESTONE, "Limestone", nil, { 5, yaw, -5 }),
		p("PaleFracture", { -0.44, -0.61, -1.1 }, { 7, 1.66, 4.52 }, PALE, "Limestone", "Wedge", { 0, yaw + 180, 4 }),
		p("BrokenMortarBed", { 0.17, -2.66, -0.35 }, { 5.89, 2.31, 4.16 }, SEAM, "Rock", nil, { -4, yaw - 19, 9 }),
		p("LowStonePoint", { -0.58, -4.34, -0.59 }, { 3.53, 1.77, 3.13 }, SHADE, "Slate", "Wedge", { 4, yaw + 19, -5 }),
		beam("HangingRoot", { 1.6, -2.04, -1.32 }, { 1.23, -6.66, -2.39 }, 0.45, 0.43, BARK, "Wood"),
		beam("RootTip", { 1.23, -6.66, -2.39 }, { 1.85, -8.43, -2.4 }, 0.2, 0.23, BARK_LIGHT, "Wood"),
	}
	if flag then
		table.insert(
			parts,
			p("BannerCrossbar", { -1.24, -2.73, -2.31 }, { 2.53, 0.24, 0.25 }, GOLD, "Metal", nil, { 0, 0, 8 })
		)
		table.insert(
			parts,
			p("TrailingBanner", { -1.01, -4.35, -2.36 }, { 1.77, 3.48, 0.14 }, PURPLE, "Fabric", nil, { 0, 0, 8 })
		)
		table.insert(
			parts,
			p("BannerGoldEdge", { -0.9, -4.42, -2.45 }, { 0.24, 2.91, 0.08 }, GOLD, "Fabric", nil, { 0, 0, 8 })
		)
		table.insert(
			parts,
			p("FrayedBannerTail", { -0.82, -6.22, -2.36 }, { 1.45, 0.66, 0.14 }, PURPLE, "Fabric", "Wedge", { 0, 0, 8 })
		)
	end
	return { name = name, zone = "Underside", at = { x, y, z }, parts = parts }
end

local function debris(name: string, at: Vec, pieces: { Piece }): Assembly
	return { name = name, zone = "Debris", at = at, parts = pieces }
end

local spec: { Assembly } = {
	{ name = "BrokenTower", zone = "Rim", at = { 37.6, 0, -25.5 }, foot = { 2.69, 2.2 }, parts = tower },
	{ name = "CurtainWall", zone = "Rim", at = { 32, 0, -32.5 }, foot = { 3.27, 1.07 }, parts = wall },
	{ name = "MossyArch", zone = "Rim", at = { 14.5, 0, -43.1 }, foot = { 3.22, 1 }, parts = arch },
	rune("RuneStoneHigh", 5.17, -45.2, 3.18, false),
	rune("RuneStoneLow", 0.48, -45.95, 2.35, true),
	{ name = "TwistedOak", zone = "Rim", at = { -13.9, 0, -43.5 }, foot = { 0.98, 0.96 }, parts = tree },
	strata("PaleCliffAtKeep", 36.1, -7.8, -27.1, 9, true),
	strata("PaleCliffAtArch", 13.4, -7.4, -43.3, -18, false),
	strata("PaleCliffAtOak", -12.1, -9.4, -43.2, 12, false),
	debris(
		"LooseMasonry",
		{ -32.5, -9.1, -55.7 },
		{ p("Stone", { 0, 0, 0 }, { 1.86, 1.11, 2.28 }, LIMESTONE, "Limestone", nil, { 14, -28, 24 }) }
	),
	debris("BrokenStair", { -13.5, -4.3, -60.8 }, {
		p("StairTreadLower", { 0, 0, 0 }, { 2.52, 0.47, 2.49 }, LIMESTONE, "Limestone", nil, { 7, 18, 9 }),
		p("StairTreadHigher", { 0.16, 0.41, 0.56 }, { 2.41, 0.39, 1.42 }, PALE, "Limestone", nil, { 7, 18, 9 }),
	}),
	debris("BannerOnPole", { 6.1, -6.9, -62.8 }, {
		beam("BrokenPole", { 0.76, 1.31, 0 }, { -0.72, -1.33, 0 }, 0.18, 0.2, GOLD, "Metal"),
		p("LooseBanner", { 0.37, 0.09, 0.03 }, { 1.17, 1.56, 0.12 }, PURPLE, "Fabric", nil, { 0, 0, -29 }),
		p("LooseGoldEdge", { 0.36, -0.03, -0.05 }, { 0.19, 1.23, 0.065 }, GOLD, "Fabric", nil, { 0, 0, -29 }),
	}),
	debris(
		"SplitCornerstone",
		{ 28, -1.75, -55.3 },
		{ p("Stone", { 0, 0, 0 }, { 2.03, 1.39, 1.68 }, SHADE, "Slate", "Wedge", { -14, 25, 17 }) }
	),
	debris(
		"FallenMerlon",
		{ 43, 1.1, -46.1 },
		{ p("Coping", { 0, 0, 0 }, { 0.95, 1.53, 1.19 }, PALE, "Limestone", nil, { 21, -24, 39 }) }
	),
	debris(
		"StrayPaving",
		{ 47.1, -6.7, -32.9 },
		{ p("Stone", { 0, 0, 0 }, { 2.03, 0.4, 1.23 }, SEAM, "Rock", nil, { 29, 36, -20 }) }
	),
}

return spec
