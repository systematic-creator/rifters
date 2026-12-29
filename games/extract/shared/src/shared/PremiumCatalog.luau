--!strict
-- Premium purchase catalog (Game Bible rev 48, section 14): the fixed product definitions,
-- keyed by stable internal keys that never change. Pure data: no requires, no prices (the shop
-- reads prices from Roblox later), no platform ids (server/PremiumConfig.luau maps keys to ids
-- for Dev and Prod) and nothing live reads it yet. Every product stays off until sys_owner
-- approves it in PremiumConfig.
--
-- Rules this list follows: every offer has fixed contents or a fixed effect (no paid random
-- items or loot boxes), no FP booster, no premium kit (kits come later, after cosmetics ship),
-- and the earned faction beam colours in Cosmetics.luau are never sold. Cosmetics are passes
-- (bought once); boosters are developer products (bought again).
local PremiumCatalog = {}

export type Category = "cosmetic" | "xp_booster" | "resource_booster"
export type Kind = "pass" | "product"
export type Product = {
	key: string,
	category: Category,
	kind: Kind,
	name: string,
	definitionVersion: number,
}

PremiumCatalog.Categories = table.freeze({ "cosmetic", "xp_booster", "resource_booster" })
PremiumCatalog.Kinds = table.freeze({ "pass", "product" })

local function product(key: string, category: Category, kind: Kind, name: string): Product
	return table.freeze({ key = key, category = category, kind = kind, name = name, definitionVersion = 1 })
end

-- In display order. Boosters are personal (they apply to the buyer only).
PremiumCatalog.List = table.freeze({
	product("cosmetic_glasswing_beam", "cosmetic", "pass", "Glasswing Beam"),
	product("cosmetic_patched_wanderer_pack", "cosmetic", "pass", "Patched Wanderer Pack"),
	product("xp_booster_1", "xp_booster", "product", "XP Booster I"),
	product("xp_booster_2", "xp_booster", "product", "XP Booster II"),
	product("xp_booster_3", "xp_booster", "product", "XP Booster III"),
	product("resource_booster_1", "resource_booster", "product", "Resource Booster I"),
	product("resource_booster_2", "resource_booster", "product", "Resource Booster II"),
	product("resource_booster_3", "resource_booster", "product", "Resource Booster III"),
} :: { Product })

local byKey: { [string]: Product } = {}
for _, p in PremiumCatalog.List do
	byKey[p.key] = p
end
PremiumCatalog.ByKey = table.freeze(byKey)

-- The definition for an internal key, or nil for an unknown key.
function PremiumCatalog.get(key: any): Product?
	if type(key) ~= "string" then
		return nil
	end
	return byKey[key]
end

return table.freeze(PremiumCatalog)
