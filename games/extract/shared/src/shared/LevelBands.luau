--!strict
-- Region level bands (OT-190; docs/enemy_levels.md section 2). Pure. A region's tier gives it
-- a default band of enemy levels; a region may set its own band inside its tier. Tiers past
-- the table follow the rule in Config.Enemy (each starts TierStep after the previous one and
-- spans TierSpan levels), so a new tier needs no code change. Nothing here blocks entry: the
-- band is guidance (status) and the reward taper (EnemyLevel.taper) is the nudge.
local Config = require(script.Parent.Config)

local LevelBands = {}

export type Band = { min: number, max: number }
export type Status = "in_range" | "under" | "outgrown"

local E = Config.Enemy

local function isWhole(x: any): boolean
	return type(x) == "number" and x == x and x % 1 == 0
end

-- The default band of a tier (a whole number from 1), or nil.
function LevelBands.bandFor(tier: any): Band?
	if not isWhole(tier) or tier < 1 then
		return nil
	end
	local row = E.Tiers[tier]
	if row then
		return { min = row[1], max = row[2] }
	end
	local last = E.Tiers[#E.Tiers]
	local min = last[1] + E.TierStep * (tier - #E.Tiers)
	return { min = min, max = min + E.TierSpan }
end

-- The band's mid, (min + max) / 2.
function LevelBands.mid(band: Band): number
	return (band.min + band.max) / 2
end

-- A region's band: its own levelBand ({ min, max }) or its tier's default; a region without a
-- tier is tier 1 (every map today is a starter map).
function LevelBands.regionBand(region: any): Band?
	local tier = if region.tier == nil then 1 else region.tier
	local lb = region.levelBand
	if lb ~= nil then
		if type(lb) ~= "table" then
			return nil
		end
		return { min = lb[1], max = lb[2] }
	end
	return LevelBands.bandFor(tier)
end

-- Problems with a region's tier and levelBand (an empty list when valid): the tier is a whole
-- number from 1; a band has whole 1 <= min <= max, max - min <= 14, and lies inside
-- [tierMin - 2, tierMax + 2].
function LevelBands.validate(region: any): { string }
	local errs = {}
	if type(region) ~= "table" then
		return { "a region must be a table" }
	end
	local tier = if region.tier == nil then 1 else region.tier
	local default = LevelBands.bandFor(tier)
	if not default then
		table.insert(errs, "tier must be a whole number from 1")
		return errs
	end
	local lb = region.levelBand
	if lb == nil then
		return errs
	end
	if type(lb) ~= "table" or #lb ~= 2 or not isWhole(lb[1]) or not isWhole(lb[2]) then
		table.insert(errs, "levelBand must be { min, max } whole numbers")
		return errs
	end
	local min, max = lb[1], lb[2]
	if min < 1 or min > max then
		table.insert(errs, "levelBand needs 1 <= min <= max")
	end
	if max - min > E.BandMaxWidth then
		table.insert(errs, `levelBand spans more than {E.BandMaxWidth} levels`)
	end
	if min < default.min - E.BandSlack or max > default.max + E.BandSlack then
		table.insert(
			errs,
			`levelBand must lie inside tier {tier}'s band {default.min} to {default.max} (+/- {E.BandSlack})`
		)
	end
	return errs
end

-- The status word for a player's level against a band: under its min is "under" (amber), above
-- its max "outgrown" (grey), otherwise "in_range".
function LevelBands.status(playerLevel: number, band: Band): Status
	if playerLevel < band.min then
		return "under"
	elseif playerLevel > band.max then
		return "outgrown"
	end
	return "in_range"
end

return LevelBands
