--!strict
-- Premium purchase switches and platform ids (Game Bible rev 48, section 14). Server only.
--
-- Every product stays OFF until sys_owner approves it: the global switch, each category switch
-- and each product's approval switch ship as false, and every Dev and Prod id ships as nil.
-- Product ids are created by sys_owner on the Creator Dashboard, separately for Dev and Prod,
-- and are never invented: until an id exists here the offer stays off. A merge to main
-- publishes to Dev, so nothing in this file may turn sales on by itself.
--
-- The environment is chosen by universe id (game.GameId) the same way PlaceIds.luau chooses
-- destinations: Dev, Prod (only once its id is set) or nothing, never a fallback to Dev.
-- Nothing calls MarketplaceService here. Every function takes an optional config table so the
-- tests can try enabled states without changing the shipped defaults.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PremiumCatalog = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PremiumCatalog"))

local PremiumConfig = {}

-- The same universe ids as PlaceIds.luau (copied: that file stays the destinations' owner).
PremiumConfig.DevUniverseId = 10781154263
PremiumConfig.ProdUniverseId = 0 -- not created yet; 0 means no Prod environment

export type Environment = "dev" | "prod"
export type Config = {
	enabled: boolean, -- the global switch
	categories: { [string]: boolean }, -- per category (PremiumCatalog.Categories)
	approved: { [string]: boolean }, -- per product key: sys_owner's approval
	ids: { dev: { [string]: any }, prod: { [string]: any } }, -- key -> platform id
}

-- The shipped defaults: everything off, no ids. The id tables are empty on purpose: a key that
-- is not listed has a nil id. Fill an id only with the value sys_owner created for that
-- environment.
PremiumConfig.Default = table.freeze({
	enabled = false,
	categories = table.freeze({
		cosmetic = false,
		xp_booster = false,
		resource_booster = false,
	}),
	approved = table.freeze({
		cosmetic_glasswing_beam = false,
		cosmetic_patched_wanderer_pack = false,
		xp_booster_1 = false,
		xp_booster_2 = false,
		xp_booster_3 = false,
		resource_booster_1 = false,
		resource_booster_2 = false,
		resource_booster_3 = false,
	}),
	ids = table.freeze({
		dev = table.freeze({}),
		prod = table.freeze({}),
	}),
}) :: Config

local function other(env: string): string
	return if env == "dev" then "prod" else "dev"
end

-- "dev", "prod" or nil for an unknown experience, an offline run (0 or nil) or a Prod id that
-- is not set yet. Never falls back to Dev.
function PremiumConfig.environment(universeId: any): Environment?
	if type(universeId) ~= "number" or universeId <= 0 then
		return nil
	end
	if universeId == PremiumConfig.DevUniverseId then
		return "dev"
	elseif PremiumConfig.ProdUniverseId > 0 and universeId == PremiumConfig.ProdUniverseId then
		return "prod"
	end
	return nil
end

-- A platform id is a positive whole number (not NaN, not infinite, not a string).
function PremiumConfig.isValidId(id: any): boolean
	return type(id) == "number" and id == id and id > 0 and id < math.huge and math.floor(id) == id
end

local function idOf(cfg: Config, env: string, key: string): any
	local ids = if type(cfg.ids) == "table" then (cfg.ids :: any)[env] else nil
	return if type(ids) == "table" then ids[key] else nil
end

-- Whether a key's id in `env` is usable: valid, not shared with another product of the same
-- kind in that environment, and not the same id as the other environment's for this key (an id
-- copied between Dev and Prod).
local function idUsable(cfg: Config, env: string, key: string): boolean
	local p = PremiumCatalog.get(key)
	local id = idOf(cfg, env, key)
	if p == nil or not PremiumConfig.isValidId(id) then
		return false
	end
	if idOf(cfg, other(env), key) == id then
		return false
	end
	for _, q in PremiumCatalog.List do
		if q.key ~= key and q.kind == p.kind and idOf(cfg, env, q.key) == id then
			return false
		end
	end
	return true
end

-- True only when the environment is known, the global, category and product approval switches
-- are all on, and the product's id in that environment is usable. Anything else is off.
function PremiumConfig.isOfferEnabled(key: any, universeId: any, config: Config?): boolean
	local cfg: Config = config or PremiumConfig.Default
	local p = PremiumCatalog.get(key)
	local env = PremiumConfig.environment(universeId)
	if p == nil or env == nil then
		return false
	end
	if cfg.enabled ~= true then
		return false
	end
	if type(cfg.categories) ~= "table" or cfg.categories[p.category] ~= true then
		return false
	end
	if type(cfg.approved) ~= "table" or cfg.approved[p.key] ~= true then
		return false
	end
	return idUsable(cfg, env, p.key)
end

-- The internal key for a receipt's platform id of `kind` ("pass" or "product") in this
-- environment, or nil when the environment is unknown or no single product has a usable id
-- equal to it. The switches are not checked here: a purchase Roblox already took must still
-- be recognised, and the receipt handler decides what a disabled product's receipt means.
function PremiumConfig.productKeyForId(id: any, universeId: any, kind: any, config: Config?): string?
	local cfg: Config = config or PremiumConfig.Default
	local env = PremiumConfig.environment(universeId)
	if env == nil or not PremiumConfig.isValidId(id) then
		return nil
	end
	for _, p in PremiumCatalog.List do
		if p.kind == kind and idOf(cfg, env, p.key) == id and idUsable(cfg, env, p.key) then
			return p.key
		end
	end
	return nil
end

return table.freeze(PremiumConfig)
