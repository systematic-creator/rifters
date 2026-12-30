--!strict
-- First premium cosmetics as pure data with equip and display rules (Game Bible
-- rev 70, section 14): Glasswing Beam and Patched Wanderer Pack. Pure data only:
-- no profile, UI, pass check or MarketplaceService, no asset ids and no prices.
-- Every product stays disabled until sys_owner approves it; nothing live calls
-- this module yet. Ids match PremiumCatalog keys and never collide with the
-- earned faction beam ids in Cosmetics.luau. Beam entries carry the same
-- brightness and range as the default beam, so they expose no gameplay value.
local PremiumCosmetics = {}

export type Kind = "beam" | "backpack"

export type PremiumCosmetic = {
	id: string,
	name: string,
	kind: Kind,
	color: { number },
	brightness: number?,
	range: number?,
	material: string?,
}

-- The default beam look from Cosmetics.luau and the server SpotLight settings
-- (Brightness 3, Range 60) that every beam cosmetic must match.
PremiumCosmetics.DefaultBeam = table.freeze({ 255, 244, 205 })
PremiumCosmetics.BeamBrightness = 3
PremiumCosmetics.BeamRange = 60

local function beam(id: string, name: string, color: { number }): PremiumCosmetic
	return table.freeze({
		id = id,
		name = name,
		kind = "beam" :: Kind,
		color = table.freeze(color),
		brightness = PremiumCosmetics.BeamBrightness,
		range = PremiumCosmetics.BeamRange,
	})
end

local function backpack(id: string, name: string, color: { number }, material: string): PremiumCosmetic
	return table.freeze({
		id = id,
		name = name,
		kind = "backpack" :: Kind,
		color = table.freeze(color),
		material = material,
	})
end

-- In display order. Primitive looks only: a colour, plus a material name for
-- the backpack. Glasswing is a pale mint green, distinct from the default beam
-- and from all seven earned faction beams.
PremiumCosmetics.List = table.freeze({
	beam("cosmetic_glasswing_beam", "Glasswing Beam", { 140, 240, 190 }),
	backpack("cosmetic_patched_wanderer_pack", "Patched Wanderer Pack", { 150, 125, 85 }, "Fabric"),
} :: { PremiumCosmetic })

local byId: { [string]: PremiumCosmetic } = {}
for _, cosmetic in PremiumCosmetics.List do
	byId[cosmetic.id] = cosmetic
end
PremiumCosmetics.ById = table.freeze(byId)

-- The cosmetic for an internal id, or nil for an unknown or malformed id.
function PremiumCosmetics.get(id: any): PremiumCosmetic?
	if type(id) ~= "string" then
		return nil
	end
	return byId[id]
end

function PremiumCosmetics.isPremiumCosmetic(id: any): boolean
	return PremiumCosmetics.get(id) ~= nil
end

-- True only when the entitlement for that id is present. Entitlements may be a
-- set (`{ [id] = true }`) or a list of owned ids (`{ id, ... }`); any other
-- shape, a missing entry or a non-true value refuses the equip.
function PremiumCosmetics.canEquip(id: any, entitlements: any): boolean
	if PremiumCosmetics.get(id) == nil then
		return false
	end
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

-- The look for an id (its frozen entry), or nil for an unknown or malformed
-- id. Display never requires an entitlement: previewing grants nothing.
function PremiumCosmetics.display(id: any): PremiumCosmetic?
	return PremiumCosmetics.get(id)
end

local function isColor(value: any): boolean
	if type(value) ~= "table" or #value ~= 3 then
		return false
	end
	for _, channel in value do
		if type(channel) ~= "number" or channel ~= channel or channel < 0 or channel > 255 then
			return false
		end
	end
	return true
end

local function copyColor(color: { number }): { number }
	return { color[1], color[2], color[3] }
end

-- Resolve the beam colour to show: the premium colour only when a premium
-- beam is equipped and entitled, otherwise the earned beam colour, otherwise
-- the default beam. `earnedBeam` may be a colour (`{ r, g, b }`) or an earned
-- cosmetic entry with a `color` field. A colour passed in place of the
-- entitlements argument is treated as the earned beam, with no entitlement.
function PremiumCosmetics.resolveBeam(equippedPremium: any, entitlements: any, earnedBeam: any): { number }
	local earned = earnedBeam
	local owned = entitlements
	if earned == nil and type(owned) == "table" and type(owned[1]) == "number" then
		earned = owned
		owned = nil
	end
	local cosmetic = PremiumCosmetics.get(equippedPremium)
	if cosmetic ~= nil and cosmetic.kind == "beam" and PremiumCosmetics.canEquip(equippedPremium, owned) then
		return copyColor(cosmetic.color)
	end
	if isColor(earned) then
		return copyColor(earned)
	end
	if type(earned) == "table" and isColor(earned.color) then
		return copyColor(earned.color)
	end
	return copyColor(PremiumCosmetics.DefaultBeam)
end

return table.freeze(PremiumCosmetics)
