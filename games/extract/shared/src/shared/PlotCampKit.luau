--!strict
-- OT-216 frontier camp kit for Homestead Isle plots. Pure descriptors only: no Instances, no drawing code.
-- OT-187's PlotRenderer draws these later; OT-217 swaps materials and pieces per class genre through `slot`.
-- Plot-local coordinates match PlotTemplateSchema.PLOT_BOX (36 x 36 x 40, centred on x and z, y from 0).
-- The isle commons lies toward +z, so the palisade gate gap is in the front (+z) wall.
-- Kit tier is 0-based: kit tier = template tier - 1. Tent at kit tiers 0 and 1, cabin frame at 2 and up.

export type Vec3Spec = { x: number, y: number, z: number }

export type KitPartSpec = {
	name: string,
	partType: "Block" | "Wedge" | "CornerWedge" | "Cylinder" | "Ball",
	size: Vec3Spec,
	offset: Vec3Spec,
	material: string?,
	transparency: number?,
	colorHex: string?,
	isLight: boolean?,
	isEmitter: boolean?,
}

export type KitSlot = "fence" | "shelter" | "fire" | "lantern" | "storage" | "sign"

export type KitPieceSpec = {
	id: string,
	slot: KitSlot,
	name: string,
	minTier: number,
	maxTier: number,
	parts: { KitPartSpec },
	text: string?,
}

export type KitSpec = {
	tier: number,
	pieces: { KitPieceSpec },
	parts: { KitPartSpec },
	shellParts: { KitPartSpec },
}

local PlotCampKit = {}

PlotCampKit.SLOTS = { "fence", "shelter", "fire", "lantern", "storage", "sign" }
PlotCampKit.MAX_TIER = 4
PlotCampKit.CABIN_FROM_TIER = 2
PlotCampKit.MAX_PARTS = 40
PlotCampKit.MAX_SHELL_PARTS = 8
PlotCampKit.MAX_NEON = 2
PlotCampKit.LANTERN_GLASS_RGB = { r = 255, g = 200, b = 140 }
PlotCampKit.LANTERN_GLASS_HEX = "#FFC88C"
PlotCampKit.EMBER_HEX = "#FF8A3C"
PlotCampKit.DEFAULT_SIGN_TEXT = "Homestead"
PlotCampKit.MAX_SIGN_CHARS = 20

-- Template pieces and decor stay inside this square (fixture pads reach about 13); the kit stays outside it.
PlotCampKit.BUILD_AREA_HALF = 13
-- The gate gap in the front wall: |x| < GATE_HALF_WIDTH, z > BUILD_AREA_HALF stays empty so the plot prompt is reachable.
PlotCampKit.GATE_HALF_WIDTH = 3
PlotCampKit.GATE_CENTER = { x = 0, z = 15 }

local function part(
	name: string,
	partType: "Block" | "Wedge" | "CornerWedge" | "Cylinder" | "Ball",
	sx: number,
	sy: number,
	sz: number,
	ox: number,
	oy: number,
	oz: number,
	material: string,
	colorHex: string
): KitPartSpec
	return {
		name = name,
		partType = partType,
		size = { x = sx, y = sy, z = sz },
		offset = { x = ox, y = oy, z = oz },
		material = material,
		transparency = 0,
		colorHex = colorHex,
		isLight = false,
		isEmitter = false,
	}
end

local LOG = "#7A5230"
local STONE = "#8A8680"
local CANVAS = "#D8C9A3"
local CRATE = "#9C6B3B"

local function palisadeParts(): { KitPartSpec }
	local p: { KitPartSpec } = {}
	-- Back wall (-z), left and right walls: log bundles 5 studs tall, 1 stud thick, on the plot edge.
	for i, x in ipairs({ -12, 0, 12 }) do
		table.insert(p, part("PalisadeBack" .. i, "Block", 12, 5, 1, x, 2.5, -17.5, "Wood", LOG))
	end
	for i, z in ipairs({ -11.33, 0, 11.33 }) do
		table.insert(p, part("PalisadeLeft" .. i, "Block", 1, 5, 11.33, -17.5, 2.5, z, "Wood", LOG))
		table.insert(p, part("PalisadeRight" .. i, "Block", 1, 5, 11.33, 17.5, 2.5, z, "Wood", LOG))
	end
	-- Front wall (+z) with the gate gap between x -3 and 3.
	table.insert(p, part("PalisadeFrontLeft", "Block", 12, 5, 1, -12, 2.5, 17.5, "Wood", LOG))
	table.insert(p, part("PalisadeFrontRight", "Block", 12, 5, 1, 12, 2.5, 17.5, "Wood", LOG))
	-- Gate posts with sharpened (wedge) tips.
	table.insert(p, part("GatePostLeft", "Block", 1, 6.5, 1, -3.5, 3.25, 17.5, "Wood", LOG))
	table.insert(p, part("GatePostRight", "Block", 1, 6.5, 1, 3.5, 3.25, 17.5, "Wood", LOG))
	table.insert(p, part("GateTipLeft", "Wedge", 1, 1.5, 1, -3.5, 7.25, 17.5, "Wood", LOG))
	table.insert(p, part("GateTipRight", "Wedge", 1, 1.5, 1, 3.5, 7.25, 17.5, "Wood", LOG))
	return p
end

local function tentParts(): { KitPartSpec }
	return {
		part("TentGroundCloth", "Block", 3.6, 0.2, 3.8, -15, 0.1, -15, "Fabric", "#B9A97F"),
		part("TentCanvas", "Wedge", 3.2, 2.8, 3.6, -15, 1.6, -15, "Fabric", CANVAS),
		part("TentFlap", "Block", 1.2, 2, 0.2, -15, 1.2, -13.3, "Fabric", "#C4B48C"),
	}
end

local function cabinParts(): { KitPartSpec }
	local p: { KitPartSpec } = {
		part("CabinFloor", "Block", 3.8, 0.3, 3.8, -15, 0.15, -15, "WoodPlanks", CRATE),
		part("CabinBackWall", "Block", 3.6, 3.6, 0.3, -15, 2.1, -16.6, "WoodPlanks", CRATE),
		part("CabinRoof", "Wedge", 3.8, 1.5, 3.8, -15, 4.6, -15, "WoodPlanks", LOG),
	}
	for i, c in ipairs({ { -16.5, -16.5 }, { -13.5, -16.5 }, { -16.5, -13.5 }, { -13.5, -13.5 } }) do
		table.insert(p, part("CabinPost" .. i, "Block", 0.5, 3.8, 0.5, c[1], 2.2, c[2], "Wood", LOG))
	end
	return p
end

local function campfireParts(): { KitPartSpec }
	local p: { KitPartSpec } = {}
	for i, c in ipairs({ { 14, -15 }, { 16, -15 }, { 15, -14 }, { 15, -16 } }) do
		table.insert(p, part("FireStone" .. i, "Block", 0.8, 0.5, 0.8, c[1], 0.25, c[2], "Slate", STONE))
	end
	table.insert(p, part("FireLogA", "Block", 2.2, 0.4, 0.4, 15, 0.45, -15, "Wood", LOG))
	table.insert(p, part("FireLogB", "Block", 0.4, 0.4, 2.2, 15, 0.85, -15, "Wood", "#6B4527"))
	table.insert(p, part("CookingPot", "Cylinder", 1, 0.9, 1, 15, 1.5, -15, "Metal", "#3E4247"))
	table.insert(p, part("FireEmber", "Ball", 0.4, 0.4, 0.4, 15.2, 0.75, -14.4, "Neon", PlotCampKit.EMBER_HEX))
	return p
end

local function lanternParts(): { KitPartSpec }
	return {
		part("LanternPost", "Block", 0.4, 5, 0.4, 15, 2.5, 15, "Wood", LOG),
		part("LanternArm", "Block", 1.2, 0.2, 0.2, 14.6, 4.9, 15, "Metal", "#3E4247"),
		part("LanternGlass", "Block", 0.6, 0.8, 0.6, 14.1, 4.4, 15, "Neon", PlotCampKit.LANTERN_GLASS_HEX),
	}
end

local function storageParts(): { KitPartSpec }
	return {
		part("CrateA", "Block", 1.6, 1.6, 1.6, -15.5, 0.8, 15, "WoodPlanks", CRATE),
		part("CrateB", "Block", 1.6, 1.6, 1.6, -13.7, 0.8, 15.4, "WoodPlanks", "#8B5A2B"),
		part("CrateStacked", "Block", 1.4, 1.4, 1.4, -15.2, 2.3, 15.1, "WoodPlanks", CRATE),
		part("SackA", "Ball", 1.2, 1.1, 1.2, -16, 0.55, 16.2, "Fabric", "#C9B890"),
		part("SackB", "Ball", 1.1, 1, 1.1, -14.2, 0.5, 16.3, "Fabric", "#BBA97F"),
	}
end

-- Keeps only a short, printable version of the already filtered display name. Never free text.
function PlotCampKit.signText(filteredOwnerName: unknown): string
	if type(filteredOwnerName) ~= "string" then
		return PlotCampKit.DEFAULT_SIGN_TEXT
	end
	local cleaned = string.gsub(filteredOwnerName, "[%c]", "")
	cleaned = string.sub(cleaned, 1, PlotCampKit.MAX_SIGN_CHARS)
	cleaned = string.match(cleaned, "^%s*(.-)%s*$") or ""
	if #cleaned == 0 then
		return PlotCampKit.DEFAULT_SIGN_TEXT
	end
	return cleaned
end

function PlotCampKit.pieces(tier: number, filteredOwnerName: unknown?): { KitPieceSpec }
	local t = math.clamp(math.floor(tier), 0, PlotCampKit.MAX_TIER)
	local shelter: KitPieceSpec = if t >= PlotCampKit.CABIN_FROM_TIER
		then {
			id = "camp_cabin",
			slot = "shelter",
			name = "Cabin frame",
			minTier = PlotCampKit.CABIN_FROM_TIER,
			maxTier = PlotCampKit.MAX_TIER,
			parts = cabinParts(),
		}
		else {
			id = "camp_tent",
			slot = "shelter",
			name = "Canvas tent",
			minTier = 0,
			maxTier = PlotCampKit.CABIN_FROM_TIER - 1,
			parts = tentParts(),
		}
	return {
		{
			id = "camp_palisade",
			slot = "fence",
			name = "Palisade",
			minTier = 0,
			maxTier = PlotCampKit.MAX_TIER,
			parts = palisadeParts(),
		},
		shelter,
		{
			id = "camp_fire",
			slot = "fire",
			name = "Campfire",
			minTier = 0,
			maxTier = PlotCampKit.MAX_TIER,
			parts = campfireParts(),
		},
		{
			id = "camp_lantern",
			slot = "lantern",
			name = "Lantern post",
			minTier = 0,
			maxTier = PlotCampKit.MAX_TIER,
			parts = lanternParts(),
		},
		{
			id = "camp_storage",
			slot = "storage",
			name = "Crates and sacks",
			minTier = 0,
			maxTier = PlotCampKit.MAX_TIER,
			parts = storageParts(),
		},
		{
			id = "camp_sign",
			slot = "sign",
			name = "Signpost",
			minTier = 0,
			maxTier = PlotCampKit.MAX_TIER,
			parts = {
				part("SignPost", "Block", 0.4, 3, 0.4, -5.5, 1.5, 16, "Wood", LOG),
				part("SignBoard", "Block", 3, 1.4, 0.3, -5.5, 3.2, 16, "WoodPlanks", CRATE),
			},
			text = PlotCampKit.signText(filteredOwnerName),
		},
	}
end

-- LOD shell: five wall blocks, one shelter block, the lantern glass. Same footprint and gate gap as full detail.
function PlotCampKit.shellParts(_tier: number): { KitPartSpec }
	return {
		part("ShellWallBack", "Block", 36, 5, 1, 0, 2.5, -17.5, "Wood", LOG),
		part("ShellWallLeft", "Block", 1, 5, 34, -17.5, 2.5, 0, "Wood", LOG),
		part("ShellWallRight", "Block", 1, 5, 34, 17.5, 2.5, 0, "Wood", LOG),
		part("ShellWallFrontLeft", "Block", 14.5, 5, 1, -10.75, 2.5, 17.5, "Wood", LOG),
		part("ShellWallFrontRight", "Block", 14.5, 5, 1, 10.75, 2.5, 17.5, "Wood", LOG),
		part("ShellShelter", "Block", 3.6, 3, 3.8, -15, 1.5, -15, "Fabric", CANVAS),
		part("ShellLanternGlass", "Block", 0.6, 0.8, 0.6, 14.1, 4.4, 15, "Neon", PlotCampKit.LANTERN_GLASS_HEX),
	}
end

function PlotCampKit.build(tier: number, filteredOwnerName: unknown?, genre: string?): KitSpec
	local pieces = PlotCampKit.pieces(tier, filteredOwnerName)
	local shell = PlotCampKit.shellParts(tier)
	if genre then
		local variants = if script then require(script.Parent.PlotCampVariants) else require("./PlotCampVariants")
		local variant = variants[genre]
		if variant then
			variant(pieces, shell, part)
		end
	end
	local parts: { KitPartSpec } = {}
	for _, piece in ipairs(pieces) do
		for _, p in ipairs(piece.parts) do
			table.insert(parts, p)
		end
	end
	return {
		tier = math.clamp(math.floor(tier), 0, PlotCampKit.MAX_TIER),
		pieces = pieces,
		parts = parts,
		shellParts = shell,
	}
end

return PlotCampKit
