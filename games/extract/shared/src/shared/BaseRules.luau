--!strict
local PlotState = require(script.Parent.PlotState)
local BaseRules = {}

-- Phase 1 splits the basic build budget across ten purchases. Order here is
-- the sim's shopping order. Only tiers and pedestal numbers must be sequential.
BaseRules.Upgrades = {
	{ action = "station", id = "stash", coins = 2000, scrap = 40 },
	{ action = "station", id = "craft", coins = 4000, scrap = 80 },
	{ action = "pocket", id = "2", coins = 9000, scrap = 180 },
	{ action = "pocket", id = "3", coins = 18000, scrap = 360 },
}
for i = 1, PlotState.MaxPedestals do
	table.insert(BaseRules.Upgrades, { action = "pedestal", id = tostring(i), coins = 2000, scrap = 40 })
end

function BaseRules.state(base: any)
	-- The renderer fixture starts with Stash. New owners earn both stations.
	return PlotState.clean(if type(base) == "table" then base.realm or {} else {})
end

function BaseRules.apply(
	base: any,
	action: string,
	id: string,
	coins: number,
	scrap: number
): ({ realm: PlotState.State, coins: number, scrap: number }?, string)
	local state = BaseRules.state(base)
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
