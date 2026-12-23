--!strict
-- The neutral General Store. Prices are in coins (earned in game only, never bought with Robux).
-- kind = "item" gives itemId; kind = "backpack" raises the backpack level by one.
local offers: { { [string]: any } } = {
	{ id = "buy_battery", section = "supplies", kind = "item", itemId = "battery", price = 40 },
	{ id = "buy_bandage", section = "supplies", kind = "item", itemId = "bandage", price = 30 },
	{ id = "buy_canned_food", section = "supplies", kind = "item", itemId = "canned_food", price = 30 },
	{ id = "buy_medkit", section = "supplies", kind = "item", itemId = "medkit", price = 120 },
	{ id = "buy_crowbar", section = "gear", kind = "item", itemId = "crowbar", price = 110, tier = 1 },
	{ id = "buy_nail_bat", section = "gear", kind = "item", itemId = "nail_bat", price = 180, tier = 1 },
	{ id = "buy_machete", section = "gear", kind = "item", itemId = "machete", price = 240, tier = 1 },
	{ id = "buy_fire_axe", section = "gear", kind = "item", itemId = "fire_axe", price = 460, tier = 1 },
	{ id = "backpack_upgrade", section = "bags", kind = "backpack", price = 2000, priceStep = 1950 },
}

return offers
