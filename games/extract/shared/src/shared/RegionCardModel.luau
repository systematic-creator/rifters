--!strict
-- Region card view model for Rifters (spec 08 sections 4.2 and 13, spec 05
-- section 11, D324, D332, D383). Pure: no requires, no Roblox services and no
-- side effects, so the hub, the client and the offline tests share it. Nothing
-- requires it yet; a later screen caller builds one card per region from it.
--
-- A card carries the region name, its level band, its region tier, its three
-- favourite materials (spec 02 section 10.1), the unlock requirement text and
-- whether the tier warning applies.
--
-- Tier warning (D324): a region tier above 1 shows a soft warning that names
-- the recommended level and prestige rank from spec 05 section 11 (D332) and
-- always offers Continue. It is advice only: it never blocks entry, and region
-- access still follows the personal main-questline unlock (D167).
--
-- Locked regions (D383): a locked card names the main questline that opens
-- the region, in friendly wording that points to the quest board. The text is
-- the same for every player, existing players included: when the region locks
-- turn on they apply to everyone the same way, with no grandfathered access
-- to Forest Cabin or Rust Junction.
local RegionCardModel = {}

export type Band = { min: number, max: number }
export type Material = { id: string, name: string }
export type TierInfo = {
	tier: number,
	levelBand: Band,
	recommendedLevel: number,
	recommendedPrestige: number,
}
export type Card = {
	regionId: string,
	name: string,
	tier: number,
	levelBand: Band,
	levelBandText: string,
	favourites: { Material },
	favouritesText: string,
	unlocked: boolean,
	locked: boolean,
	unlockRequirementText: string,
	showTierWarning: boolean,
	tierWarningText: string?,
	recommendedLevel: number,
	recommendedPrestige: number,
	continueLabel: string,
	tierWarningBlocks: boolean,
}

-- Spec 05 section 11 (D332): one row per region tier 1 to 11.
local TIERS: { TierInfo } = {
	{ tier = 1, levelBand = { min = 1, max = 8 }, recommendedLevel = 1, recommendedPrestige = 0 },
	{ tier = 2, levelBand = { min = 7, max = 16 }, recommendedLevel = 8, recommendedPrestige = 0 },
	{ tier = 3, levelBand = { min = 15, max = 25 }, recommendedLevel = 16, recommendedPrestige = 0 },
	{ tier = 4, levelBand = { min = 24, max = 35 }, recommendedLevel = 25, recommendedPrestige = 0 },
	{ tier = 5, levelBand = { min = 34, max = 45 }, recommendedLevel = 35, recommendedPrestige = 1 },
	{ tier = 6, levelBand = { min = 44, max = 55 }, recommendedLevel = 45, recommendedPrestige = 1 },
	{ tier = 7, levelBand = { min = 54, max = 65 }, recommendedLevel = 55, recommendedPrestige = 2 },
	{ tier = 8, levelBand = { min = 64, max = 75 }, recommendedLevel = 65, recommendedPrestige = 3 },
	{ tier = 9, levelBand = { min = 74, max = 85 }, recommendedLevel = 75, recommendedPrestige = 3 },
	{ tier = 10, levelBand = { min = 84, max = 95 }, recommendedLevel = 85, recommendedPrestige = 4 },
	{ tier = 11, levelBand = { min = 94, max = 105 }, recommendedLevel = 95, recommendedPrestige = 5 },
}

-- Spec 02 section 10.1: each region's three favourite materials, in order.
-- Ids are ItemDb ids (`stone` is the spec 02 section 3.1 material id).
local FAVOURITES: { [string]: { string } } = {
	slasher_town = { "lumber", "cloth", "paper" },
	forest_cabin = { "lumber", "stone", "leather" },
	dust_creek = { "stone", "scrap_metal", "leather" },
	rust_junction = { "scrap_metal", "mech_parts", "wire" },
	sundered_realm = { "stone", "mech_parts", "lumber" },
	whisperwood = { "lumber", "chemicals", "leather" },
	cartoon = { "plastic", "rubber", "cloth" },
}

local MATERIAL_NAMES: { [string]: string } = {
	lumber = "Lumber",
	cloth = "Cloth",
	paper = "Paper",
	stone = "Stone",
	leather = "Leather",
	scrap_metal = "Scrap Metal",
	mech_parts = "Mechanical Parts",
	chemicals = "Chemicals",
	plastic = "Plastic",
	rubber = "Rubber",
	wire = "Wire",
	glass = "Glass",
}

local REGION_NAMES: { [string]: string } = {
	slasher_town = "Slasher Town",
	forest_cabin = "Forest Cabin",
	dust_creek = "Dust Creek",
	rust_junction = "Rust Junction",
	sundered_realm = "Ashgrove Keep",
	whisperwood = "Whisperwood",
	cartoon = "Sprinkle Square",
}

-- The region whose main questline opens a gated region (its previous region).
local OPENED_BY: { [string]: string } = {
	forest_cabin = "slasher_town",
	rust_junction = "dust_creek",
	whisperwood = "sundered_realm",
}

local REALM_NAMES: { [string]: string } = {
	slasher_town = "Lantern's Rest",
	forest_cabin = "Lantern's Rest",
	dust_creek = "Rust Lands",
	rust_junction = "Rust Lands",
	sundered_realm = "Sundered Realm",
	whisperwood = "Sundered Realm",
	cartoon = "Wacky World",
}

local function whole(value: any): number?
	if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge or value % 1 ~= 0 then
		return nil
	end
	return value
end

local function cleanTier(value: any): number
	local tier = whole(value)
	if tier == nil or tier < 1 then
		return 1
	end
	return math.min(tier, #TIERS)
end

local function cleanBand(value: any, fallback: Band): Band
	if type(value) == "table" then
		local min = whole(if value.min ~= nil then value.min else value[1])
		local max = whole(if value.max ~= nil then value.max else value[2])
		if min ~= nil and max ~= nil and min >= 1 and min <= max then
			return { min = min, max = max }
		end
	end
	return { min = fallback.min, max = fallback.max }
end

local function materialOf(raw: any): Material?
	if type(raw) == "table" then
		local id = if type(raw.id) == "string" and raw.id ~= "" then raw.id else nil
		if id == nil then
			return nil
		end
		local name = if type(raw.name) == "string" and raw.name ~= "" then raw.name else MATERIAL_NAMES[id]
		return { id = id, name = name or id }
	end
	if type(raw) == "string" and raw ~= "" then
		local id = if raw == "mechanical_parts" then "mech_parts" else raw
		return { id = id, name = MATERIAL_NAMES[id] or raw }
	end
	return nil
end

-- The tier row for a region tier (spec 05 section 11, D332). A tier that is
-- not a whole number from 1 reads as tier 1; a tier past 11 reads as tier 11.
function RegionCardModel.tierInfo(tier: any): TierInfo
	local row = TIERS[cleanTier(tier)]
	return {
		tier = row.tier,
		levelBand = { min = row.levelBand.min, max = row.levelBand.max },
		recommendedLevel = row.recommendedLevel,
		recommendedPrestige = row.recommendedPrestige,
	}
end

-- The region's three favourite materials (spec 02 section 10.1), as fresh
-- { id, name } rows. An unknown region has none: no favourites are invented.
function RegionCardModel.favouritesFor(regionId: any): { Material }
	local out: { Material } = {}
	local ids = if type(regionId) == "string" then FAVOURITES[regionId] else nil
	if ids ~= nil then
		for _, id in ids do
			local material = materialOf(id)
			if material ~= nil then
				table.insert(out, material)
			end
		end
	end
	return out
end

-- The soft tier warning text for a tier, or nil at tier 1 (D324). The text
-- names the recommended level and prestige rank and always offers Continue.
function RegionCardModel.warningText(tier: any): string?
	local info = RegionCardModel.tierInfo(tier)
	if info.tier <= 1 then
		return nil
	end
	return `Tier {info.tier} region — recommended level {info.recommendedLevel} and prestige rank {info.recommendedPrestige}. `
		.. "This is advice only and never blocks you. Tap Continue to go ahead."
end

-- The unlock requirement text for a card. An open region reads "Open"; a
-- locked one names the main questline that opens it and points to the quest
-- board, the same for every player (D383). `lockedByName` is the display
-- name of the region whose main questline opens this one.
function RegionCardModel.unlockText(regionId: any, unlocked: boolean, lockedByName: string?): string
	if unlocked then
		return "Open"
	end
	local name = if type(regionId) == "string" then REGION_NAMES[regionId] else nil
	local label = name or (if type(regionId) == "string" and regionId ~= "" then regionId else "this region")
	if type(lockedByName) == "string" and lockedByName ~= "" then
		return `Locked for now — finish the {lockedByName} main questline to open {label}. `
			.. "You can find it on the quest board in the hub."
	end
	return `Locked for now — finish the main questline to open {label}. `
		.. "You can find it on the quest board in the hub."
end

local function favouritesOf(input: { [string]: any }, regionId: string): { Material }
	local raw = input.favourites
	if type(raw) == "table" and #raw > 0 then
		local out: { Material } = {}
		for _, entry in raw do
			local material = materialOf(entry)
			if material ~= nil then
				table.insert(out, material)
				if #out >= 3 then
					break
				end
			end
		end
		if #out > 0 then
			return out
		end
	end
	return RegionCardModel.favouritesFor(regionId)
end

local function lockedByNameOf(input: { [string]: any }, regionId: string): string?
	if type(input.lockedByName) == "string" and input.lockedByName ~= "" then
		return input.lockedByName
	end
	if type(input.questlineName) == "string" and input.questlineName ~= "" then
		return input.questlineName
	end
	local lockedBy = input.lockedBy
	if type(lockedBy) == "string" and lockedBy ~= "" then
		return REGION_NAMES[lockedBy] or lockedBy
	end
	local opener = OPENED_BY[regionId]
	if opener ~= nil then
		local openerName = REGION_NAMES[opener]
		local realm = REALM_NAMES[regionId]
		if openerName ~= nil and realm ~= nil then
			return `{openerName} ({realm})`
		end
		return openerName
	end
	if type(input.realmName) == "string" and input.realmName ~= "" then
		return input.realmName
	end
	return REALM_NAMES[regionId]
end

-- Builds one region card. `input` is a plain table:
--   regionId (string), name (display override), tier (number),
--   levelBand ({ min, max } or { min, max } as an array, optional override),
--   unlocked (boolean; only false locks the card), lockedBy (previous region
--   id), lockedByName / questlineName / realmName (display overrides) and
--   favourites (up to three material ids or { id, name } rows, optional).
-- The input is never changed, and the card shares no table with it.
function RegionCardModel.build(input: any): Card
	local source: { [string]: any } = if type(input) == "table" then input else {}
	local regionId = if type(source.regionId) == "string" then source.regionId else ""
	local info = RegionCardModel.tierInfo(source.tier)
	local levelBand = cleanBand(source.levelBand, info.levelBand)
	local name = if type(source.name) == "string" and source.name ~= ""
		then source.name
		else REGION_NAMES[regionId] or (if regionId ~= "" then regionId else "Region")
	local favourites = favouritesOf(source, regionId)
	local names: { string } = {}
	for _, material in favourites do
		table.insert(names, material.name)
	end
	local unlocked = source.unlocked ~= false
	local warning = RegionCardModel.warningText(info.tier)
	return {
		regionId = regionId,
		name = name,
		tier = info.tier,
		levelBand = levelBand,
		levelBandText = if levelBand.min == levelBand.max
			then `Lv {levelBand.min}`
			else `Lv {levelBand.min} to {levelBand.max}`,
		favourites = favourites,
		favouritesText = table.concat(names, ", "),
		unlocked = unlocked,
		locked = not unlocked,
		unlockRequirementText = RegionCardModel.unlockText(regionId, unlocked, lockedByNameOf(source, regionId)),
		showTierWarning = warning ~= nil,
		tierWarningText = warning,
		recommendedLevel = info.recommendedLevel,
		recommendedPrestige = info.recommendedPrestige,
		continueLabel = "Continue",
		tierWarningBlocks = false,
	}
end

return table.freeze(RegionCardModel)
