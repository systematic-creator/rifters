--!strict
-- Presentation only. The server remains authoritative for claims and purchases.
local Catalog = require(script.Parent.PremiumCatalog)
local Cosmetics = require(script.Parent.PremiumCosmetics)
local Grants = require(script.Parent.FreePremiumGrants)

local PremiumShopModel = {}

export type Context = {
	requested: boolean,
	inHub: boolean,
	inRaid: boolean,
	deathScreen: boolean,
	failureScreen: boolean,
	completedSessions: number,
}

export type Paid = {
	-- Snapshot of server PremiumConfig.isOfferEnabled results, never raw approval flags.
	enabledByKey: { [string]: boolean },
	priceFor: (string) -> number?,
	xpPercent: number?,
	raidSeconds: number?,
	boundCloth: number?,
	clothRecipes: { string }?,
}

export type Offer = {
	key: string,
	name: string,
	priceRobux: number,
	contents: string,
	recipes: { string }?,
	action: string,
}

export type Tab = {
	id: string,
	label: string,
	offers: { Offer },
	rewards: { Grants.Entry }?,
	focusOrder: { string },
}

local navigation = table.freeze({
	phone = table.freeze({ width = 1024, height = 473, touchTabs = true, minTarget = 44 }),
	xbox = table.freeze({
		minText = 18,
		safeMargin = 0.05,
		previousTab = "LB",
		nextTab = "RB",
		move = "D-pad / stick",
		activate = "A",
		close = "B",
		trapFocus = true,
	}),
})

function PremiumShopModel.canOpen(context: Context): boolean
	return context.requested == true
		and context.inHub == true
		and context.completedSessions >= 1
		and context.inRaid == false
		and context.deathScreen == false
		and context.failureScreen == false
end

local function positiveWhole(value: number?): boolean
	return type(value) == "number" and value > 0 and value % 1 == 0
end

-- Only Tier I has a disclosure. Missing effects or recipes keep the offer hidden.
local function preview(key: string, paid: Paid): (string?, { string }?)
	local cosmetic = Cosmetics.get(key)
	if cosmetic then
		return if cosmetic.kind == "beam"
			then "Permanent flashlight colour. Brightness and range stay the same."
			else "Permanent backpack appearance. Storage stays the same.",
			nil
	elseif key == "xp_booster_1" and positiveWhole(paid.xpPercent) and positiveWhole(paid.raidSeconds) then
		return `+{paid.xpPercent}% character XP for {paid.raidSeconds} active raid seconds.`, nil
	elseif key == "resource_booster_1" and positiveWhole(paid.boundCloth) then
		local recipes = paid.clothRecipes
		if recipes and #recipes > 0 then
			for _, name in recipes do
				if not string.find(name, "%S") then
					return nil, nil
				end
			end
			return `{paid.boundCloth} bound Cloth. For crafting only.`, table.clone(recipes)
		end
	end
	return nil, nil
end

local function addPaidTabs(tabs: { Tab }, paid: Paid)
	local cosmetics: Tab = { id = "cosmetics", label = "Cosmetics", offers = {}, focusOrder = {} }
	local boosters: Tab = { id = "boosters", label = "Boosters", offers = {}, focusOrder = {} }
	for _, product in Catalog.List do
		local key = product.key
		if paid.enabledByKey[key] ~= true then
			continue
		end
		local contents, recipes = preview(key, paid)
		if not contents then
			continue
		end
		local ok, price = pcall(paid.priceFor, key)
		if not ok or not price or not positiveWhole(price) then
			continue
		end
		local tab = if product.category == "cosmetic" then cosmetics else boosters
		table.insert(tab.offers, {
			key = key,
			name = product.name,
			priceRobux = price,
			contents = contents,
			recipes = recipes,
			action = "inspect",
		})
		table.insert(tab.focusOrder, key)
	end
	for _, tab in { cosmetics, boosters } do
		if #tab.offers > 0 then
			table.insert(tabs, tab)
		end
	end
end

export type View = {
	tabs: { Tab },
	initialTab: string,
	initialFocus: string,
	restore: { id: string, label: string },
	rewardLabels: { [string]: string },
	statusLabels: { [string]: string },
	navigation: typeof(navigation),
}

-- Pass the current FreePremiumGrants.view snapshot. Opening never claims a reward.
function PremiumShopModel.open(context: Context, rewards: { Grants.Entry }, paid: Paid?): View?
	if not PremiumShopModel.canOpen(context) then
		return nil
	end
	local free: Tab = { id = "free", label = "Free Rewards", rewards = rewards, offers = {}, focusOrder = {} }
	for _, reward in rewards do
		if reward.available then
			table.insert(free.focusOrder, "claim_" .. reward.kind)
		end
	end
	local tabs = { free }
	if paid then
		addPaidTabs(tabs, paid)
	end
	for _, tab in tabs do
		table.insert(tab.focusOrder, "restore")
	end
	return {
		tabs = tabs,
		initialTab = free.id,
		initialFocus = free.focusOrder[1],
		restore = { id = "restore", label = "Restore Purchases" },
		rewardLabels = {
			xp_booster = "Weekly XP Booster I",
			resource_booster = "Weekly Resource Booster I",
			cosmetic = "Monthly cosmetic",
		},
		statusLabels = {
			all_owned = "All rotation cosmetics owned",
			no_rotation = "No cosmetic available",
			claimed = "Claimed",
		},
		navigation = navigation,
	}
end

return table.freeze(PremiumShopModel)
