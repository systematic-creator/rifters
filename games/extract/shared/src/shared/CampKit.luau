--!strict
-- Free Camp Kit pure rules (D89, D107). Nothing live calls this yet.
-- A kit item is one of the kit contents by catalog id, or an entry marked
-- with `camp = true`. Live wiring combines these answers with the shop,
-- salvage and storage rules of the system it calls into.

local CampKit = {}

export type Counts = { [string]: number }

local CONTENTS: Counts = { crowbar = 1, bandage = 2, battery = 1, zip_soda = 1 }
CampKit.Contents = table.freeze(CONTENTS)

local CAMP_IDS: { [string]: boolean } = {}
for id in CONTENTS do
	CAMP_IDS[id] = true
end

-- Weapon catalog ids, mirroring Weapons.luau. A loadout holding any of
-- these already has a weapon, so it cannot claim a kit.
local WEAPON_IDS: { [string]: boolean } = {
	crowbar = true,
	nail_bat = true,
	machete = true,
	fire_axe = true,
	sexton_spade = true,
	oath_blade = true,
	arc_cutter = true,
	squeak_mallet = true,
	road_hook = true,
	prospectors_pick = true,
	neon_baton = true,
	ritual_dagger = true,
}

local function itemId(item: any): string?
	if type(item) == "string" then
		return if item ~= "" then item else nil
	end
	if type(item) == "table" then
		if type(item.id) == "string" and item.id ~= "" then
			return item.id
		end
		if type(item.itemId) == "string" and item.itemId ~= "" then
			return item.itemId
		end
	end
	return nil
end

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Returns (isWellFormed, hasWeapon) for a counts table such as Profile.loadout.
local function countsWeapon(raw: any): (boolean, boolean)
	if type(raw) ~= "table" then
		return false, false
	end
	local hasWeapon = false
	for id, count in raw do
		if type(id) ~= "string" or id == "" then
			return false, false
		end
		if not isFiniteNumber(count) or count < 0 or count ~= math.floor(count) then
			return false, false
		end
		if count >= 1 and WEAPON_IDS[id] then
			hasWeapon = true
		end
	end
	return true, hasWeapon
end

-- Returns (isWellFormed, hasWeapon) for a list of item ids or gear entries.
local function listWeapon(raw: any): (boolean, boolean)
	if type(raw) ~= "table" then
		return false, false
	end
	local hasWeapon = false
	for key, entry in raw do
		if type(key) ~= "number" or key < 1 or key ~= math.floor(key) then
			return false, false
		end
		local id = itemId(entry)
		if id == nil then
			return false, false
		end
		if WEAPON_IDS[id] then
			hasWeapon = true
		end
	end
	return true, hasWeapon
end

-- Packed gear uids (Profile.loadoutGear). Every packed entry is a weapon.
local function packedWeapon(raw: any): (boolean, boolean)
	if type(raw) ~= "table" then
		return false, false
	end
	for key, entry in raw do
		if type(key) ~= "number" or key < 1 or key ~= math.floor(key) then
			return false, false
		end
		if type(entry) ~= "string" or entry == "" then
			return false, false
		end
	end
	return true, #raw > 0
end

-- True only when the loadout holds no weapon. Accepts the shapes the stash
-- uses: a counts table, a list of ids or gear entries, and the combined
-- counts-plus-gear shapes (`loadout`/`loadoutGear` on a profile, `items`/
-- `gear` on a raid). Malformed input is false.
function CampKit.canClaim(loadout: any): boolean
	if type(loadout) ~= "table" then
		return false
	end
	local combined = loadout.loadout ~= nil
		or loadout.loadoutGear ~= nil
		or loadout.items ~= nil
		or loadout.counts ~= nil
		or loadout.gear ~= nil
	if combined then
		local hasWeapon = false
		for _, key in { "loadout", "items", "counts" } do
			if loadout[key] ~= nil then
				local ok, has = countsWeapon(loadout[key])
				if not ok then
					return false
				end
				hasWeapon = hasWeapon or has
			end
		end
		if loadout.loadoutGear ~= nil then
			local ok, has = packedWeapon(loadout.loadoutGear)
			if not ok then
				return false
			end
			hasWeapon = hasWeapon or has
		end
		-- A profile's `gear` is the stash, not the loadout, so gear only
		-- counts beside raid `items`/`counts` or on its own.
		if loadout.gear ~= nil and loadout.loadout == nil and loadout.loadoutGear == nil then
			local ok, has = listWeapon(loadout.gear)
			if not ok then
				return false
			end
			hasWeapon = hasWeapon or has
		end
		return not hasWeapon
	end
	local isList = false
	for key in loadout do
		if type(key) == "number" then
			isList = true
			break
		end
	end
	if isList then
		local ok, has = listWeapon(loadout)
		return ok and not has
	end
	local ok, has = countsWeapon(loadout)
	return ok and not has
end

function CampKit.isCampItem(item: any): boolean
	if type(item) == "table" and item.camp == true then
		return true
	end
	local id = itemId(item)
	return id ~= nil and CAMP_IDS[id] == true
end

-- Camp items are worth 0. Any other item keeps the given base value.
function CampKit.value(item: any, baseValue: any): number
	if CampKit.isCampItem(item) then
		return 0
	end
	if isFiniteNumber(baseValue) then
		return baseValue
	end
	if type(item) == "table" and isFiniteNumber(item.value) then
		return item.value
	end
	return 0
end

function CampKit.canSell(item: any): boolean
	return itemId(item) ~= nil and not CampKit.isCampItem(item)
end

function CampKit.canSalvage(item: any): boolean
	return itemId(item) ~= nil and not CampKit.isCampItem(item)
end

-- Camp items may go in the stash, never in the vault. Other items may use
-- either. Unknown destinations and malformed items are refused.
function CampKit.canStore(item: any, where: any): boolean
	if itemId(item) == nil then
		return false
	end
	if type(where) ~= "string" then
		return false
	end
	local dest = string.lower(string.match(where, "^%s*(.-)%s*$") or "")
	if dest ~= "stash" and dest ~= "vault" then
		return false
	end
	if CampKit.isCampItem(item) then
		return dest == "stash"
	end
	return true
end

return CampKit
