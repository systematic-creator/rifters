--!strict
local PlotState = require(script.Parent.PlotState)
local BaseRules = {}

-- Phase 1 splits the basic build budget across ten purchases. Order here is
-- the sim's shopping order. Only tiers and pedestal numbers must be sequential.
BaseRules.Upgrades = {
	{ action = "station", id = "stash", coins = 1500, scrap = 30 },
	{ action = "station", id = "craft", coins = 3000, scrap = 60 },
	{ action = "pocket", id = "2", coins = 6000, scrap = 120 },
	{ action = "pocket", id = "3", coins = 12000, scrap = 300 },
}
local pedestalPrices = { 500, 750, 1000, 1500, 2000, 2500 }
for i = 1, PlotState.MaxPedestals do
	table.insert(BaseRules.Upgrades, { action = "pedestal", id = tostring(i), coins = pedestalPrices[i], scrap = 10 })
end

function BaseRules.state(base: any, slot: number?)
	-- The renderer fixture starts with Stash. New owners earn both stations.
	local realm = if type(base) == "table" and type(base.realm) == "table" then base.realm else {}
	if slot and realm.theme == nil then
		realm = table.clone(realm)
		realm.theme = PlotState.fixture(slot).theme
	end
	return PlotState.clean(realm)
end

function BaseRules.apply(
	base: any,
	action: string,
	id: string,
	coins: number,
	scrap: number,
	slot: number?
): ({ realm: PlotState.State, coins: number, scrap: number }?, string)
	local state = BaseRules.state(base, slot)
	local price, material = 0, 0
	if action == "theme" and PlotState.RealmOf[id] and state.theme ~= id then
		state.theme = id
	elseif action == "color" and table.find(PlotState.Themes, id) and state.color ~= PlotState.DefaultColor[id] then
		state.color = PlotState.DefaultColor[id]
	else
		local cost = nil
		for _, entry in BaseRules.Upgrades do
			if entry.action == action and entry.id == id then
				cost = entry
				break
			end
		end
		if not cost then
			return nil, "Choose another Realm upgrade or style."
		end
		if action == "station" and not state.stations[id] then
			state.stations[id] = true
		elseif action == "pocket" and id == tostring(state.pocketTier + 1) then
			state.pocketTier += 1
			state.anchorTier = state.pocketTier
		elseif action == "pedestal" and id == tostring(state.pedestals + 1) then
			state.pedestals += 1
		else
			return nil, "That Realm upgrade is unavailable."
		end
		price, material = cost.coins, cost.scrap
		if coins < price or scrap < material then
			return nil, `Requires {price} Credits and {material} Scrap Metal.`
		end
	end
	return { realm = state, coins = coins - price, scrap = scrap - material }, "Personal Realm updated."
end
return BaseRules
