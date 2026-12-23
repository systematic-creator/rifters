--!strict
local Sheet = require(script.Parent.CharacterSheetModel)

local Menu = {}
Menu.Tabs = table.freeze({ "character", "loadout", "inventory", "skills" })
Menu.Labels = table.freeze({
	character = "Character",
	loadout = "Loadout",
	inventory = "Inventory",
	skills = "Skills",
})

function Menu.step(tab: string, delta: number): string
	local index = table.find(Menu.Tabs, tab) or 1
	return Menu.Tabs[(index - 1 + delta) % #Menu.Tabs + 1]
end

function Menu.build(tab: string, snapshot: any, class: any?)
	-- Keep every sheet page (including extra Titles pages) under Character
	-- until the dedicated gear and skill views are available.
	if tab == "character" then
		local sheet = Sheet.build(snapshot, class)
		return sheet.pages, sheet.progress
	end
	return { { name = Menu.Labels[tab], rows = { "Coming soon" } } }, nil
end

return Menu
