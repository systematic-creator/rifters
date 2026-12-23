--!strict
-- How a level band and a player's place in it are shown (OT-197; docs/enemy_levels.md section 2,
-- "Where the band is shown"). Pure, for the gateways, Drop Select, the contract board, the raid
-- tracker and the boss chase banner. The status is guidance only: nothing here blocks entry.
-- Colours never use Danger (red is kept for danger, ui-style.md): in range is Go, under-levelled
-- is Warn (amber) and outgrown is TextDim (grey).
local LevelBands = require(script.Parent.LevelBands)
local UiTheme = require(script.Parent.UiTheme)

local LevelDisplay = {}

export type Band = LevelBands.Band
export type Status = LevelBands.Status

LevelDisplay.Words = table.freeze({
	in_range = "In range",
	under = "Under-levelled",
	outgrown = "Outgrown",
})

LevelDisplay.Colors = table.freeze({
	in_range = UiTheme.Palette.Go,
	under = UiTheme.Palette.Warn,
	outgrown = UiTheme.Palette.TextDim,
})

local function whole(x: any): boolean
	return type(x) == "number" and x == x and x % 1 == 0
end

-- "Lv 1 to 8" (or "Lv 5" for a one-level band).
function LevelDisplay.bandText(band: Band): string
	if band.min == band.max then
		return `Lv {band.min}`
	end
	return `Lv {band.min} to {band.max}`
end

-- "Rec. Lv 1 to 8": the recommended band on a contract.
function LevelDisplay.recText(band: Band): string
	return "Rec. " .. LevelDisplay.bandText(band)
end

-- The status of a player level against a band, with its word and RGB colour. A level that is
-- not a whole number from 1 gives nil (the player's level is not known yet).
function LevelDisplay.status(level: any, band: Band): (Status?, string?, { number }?)
	if not whole(level) or level < 1 then
		return nil, nil, nil
	end
	local s: Status = LevelBands.status(level, band)
	return s :: Status?, (LevelDisplay.Words :: any)[s] :: string?, (LevelDisplay.Colors :: any)[s] :: { number }?
end

-- The warning chip on a contract: the status word when the player is outside the band; nil in
-- range or when the level is not known.
function LevelDisplay.chip(level: any, band: Band): (string?, { number }?)
	local s, word, color = LevelDisplay.status(level, band)
	if s == nil or s == "in_range" then
		return nil, nil
	end
	return word, color
end

-- " (Lv 6)" after a boss's name; "" when the level is not a whole number from 1.
function LevelDisplay.suffix(level: any): string
	if not whole(level) or level < 1 then
		return ""
	end
	return ` (Lv {level})`
end

-- The chase banner: "The Masked Slasher (Lv 6) is chasing you!".
function LevelDisplay.chaseText(name: string, level: any): string
	return `{name}{LevelDisplay.suffix(level)} is chasing you!`
end

-- The band a contract is recommended for. The same rule as RewardTaper.contractBand (the band
-- its rewards are tapered by; the OT-197 spec checks they agree): the contract's own levelBand,
-- else the band of the highest-tier map it can be done on (a genre scope counts every map of
-- that genre). `mapList` is MapList.
function LevelDisplay.contractBand(c: any, mapList: any): Band
	local own = if type(c) == "table" then c.levelBand else nil
	if type(own) == "table" and type(own[1]) == "number" and type(own[2]) == "number" then
		return { min = own[1], max = own[2] }
	end
	local tier = 1
	local scope = if type(c) == "table" and type(c.scope) == "table" then c.scope else {}
	for _, m in mapList do
		local inScope = if scope.maps then table.find(scope.maps, m.id) ~= nil else m.genre == scope.genre
		if inScope and type(m.tier) == "number" then
			tier = math.max(tier, m.tier)
		end
	end
	return LevelBands.bandFor(tier) or (LevelBands.bandFor(1) :: Band)
end

return LevelDisplay
