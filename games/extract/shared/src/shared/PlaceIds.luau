--!strict
-- Runtime teleport destinations, selected by the current experience (game.GameId).
-- Zero means unavailable. Never fall back from an unknown experience to Dev.
-- Only the lead should fill real Prod values, matching the corresponding CI variables.

type Places = {
	hub: number,
	maps: { [string]: number },
}

local DEV_UNIVERSE_ID = 10781154263
-- TODO(lead): set from RBX_EXTRACT_UNIVERSE_ID_PROD after creating the Prod experience.
local PROD_UNIVERSE_ID = 0

local DEV: Places = {
	hub = 86461897014183,
	maps = {
		slasher_town = 101203462784230,
		forest_cabin = 108261530688573,
		dust_creek = 119437572634299,
	} :: { [string]: number },
}

local UNAVAILABLE: Places = {
	hub = 0,
	maps = {
		slasher_town = 0,
		forest_cabin = 0,
		dust_creek = 0,
	},
}

-- TODO(lead): use RBX_EXTRACT_HUB_PROD_PLACE_ID and the three map PROD place variables.
local PROD: Places = {
	hub = 0,
	maps = {
		slasher_town = 0,
		forest_cabin = 0,
		dust_creek = 0,
	},
}

local universeId = if game then game.GameId else 0 -- no DataModel in offline tests
if universeId == DEV_UNIVERSE_ID then
	return DEV
elseif PROD_UNIVERSE_ID > 0 and universeId == PROD_UNIVERSE_ID then
	return PROD
end
return UNAVAILABLE
