--!strict
-- First premium emotes as pure data with pose/caption fallback (Game Bible
-- rev 70, section 14; spec 11 section 4, D368): permanent emote keys, a short
-- pose/motion spec using existing character poses or primitive props, an
-- optional 13+ alcohol-free caption line and a cooldown. Pure data only: no
-- profile, UI, pass check or MarketplaceService, no animation asset ids, no
-- product ids and no prices. Every emote stays disabled by default until
-- sys_owner approves it; nothing live calls this module yet. Ids use the
-- `emote_` prefix so they never collide with the cosmetic ids in
-- PremiumCatalog.luau, PremiumCosmetics.luau or Cosmetics.luau. An emote is
-- bound to its owner and exposes no gameplay advantage: it changes no speed,
-- damage, loot, Credits, FP or any other gameplay value.
local PremiumEmotes = {}

export type PremiumEmote = {
	id: string,
	name: string,
	pose: string,
	caption: string?,
	cooldownSeconds: number,
	bound: boolean,
	enabledByDefault: boolean,
}

local function emote(id: string, name: string, pose: string, caption: string?, cooldownSeconds: number): PremiumEmote
	return table.freeze({
		id = id,
		name = name,
		pose = pose,
		caption = caption,
		cooldownSeconds = cooldownSeconds,
		bound = true,
		enabledByDefault = false,
	})
end

-- In display order. Pose specs name only an existing standing character pose
-- or a primitive prop, described in words: no animation asset is referenced.
-- Captions are optional; an emote without one simply shows no line.
PremiumEmotes.List = table.freeze({
	emote("emote_rift_wave", "Rift Wave", "standing pose: raise the right arm and wave twice", "Hello, Rifters!", 3),
	emote(
		"emote_realm_point",
		"Realm Point",
		"standing pose: point forward with the right arm, then lower it",
		"Over there, Rifters!",
		3
	),
	emote("emote_lantern_bow", "Lantern Bow", "standing pose: bow from the waist with both arms at the sides", nil, 4),
	emote(
		"emote_victory_twirl",
		"Victory Twirl",
		"standing pose: turn in place once holding a primitive star prop",
		"We made it back to the Realm!",
		5
	),
} :: { PremiumEmote })

local byId: { [string]: PremiumEmote } = {}
for _, entry in PremiumEmotes.List do
	byId[entry.id] = entry
end
PremiumEmotes.ById = table.freeze(byId)

-- The emote for an internal id, or nil for an unknown or malformed id.
function PremiumEmotes.get(id: any): PremiumEmote?
	if type(id) ~= "string" then
		return nil
	end
	return byId[id]
end

function PremiumEmotes.isPremiumEmote(id: any): boolean
	return PremiumEmotes.get(id) ~= nil
end

local function isEntitled(id: string, entitlements: any): boolean
	if type(entitlements) ~= "table" then
		return false
	end
	if entitlements[id] == true then
		return true
	end
	for _, value in entitlements do
		if value == id then
			return true
		end
	end
	return false
end

local function isTime(value: any): boolean
	return type(value) == "number" and value == value and value >= 0 and value < math.huge
end

-- Whether the emote may be performed at `now`: the id must be a known emote,
-- the entitlement for that id must be present, and the cooldown since
-- `lastUsed` (nil when never used) must have elapsed. Entitlements may be a
-- set (`{ [id] = true }`) or a list of owned ids (`{ id, ... }`); any other
-- shape, a missing entry or a non-true value refuses. Malformed times refuse.
-- This checks entitlement and cooldown only: `enabledByDefault` stays false
-- for every emote and is the shop gate sys_owner lifts separately, so a true
-- result here never turns a sale or an offer on by itself.
function PremiumEmotes.canPerform(id: any, entitlements: any, now: any, lastUsed: any): boolean
	local entry = PremiumEmotes.get(id)
	if entry == nil then
		return false
	end
	if not isEntitled(entry.id, entitlements) then
		return false
	end
	if not isTime(now) then
		return false
	end
	if lastUsed == nil then
		return true
	end
	if not isTime(lastUsed) then
		return false
	end
	return now - lastUsed >= entry.cooldownSeconds
end

return table.freeze(PremiumEmotes)
