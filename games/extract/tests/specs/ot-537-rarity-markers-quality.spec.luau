--!strict
return function(ctx: any)
	local ItemPanelFormat = ctx.loadModule(ctx.SHARED .. "ItemPanelFormat.luau")
	local test, eq = ctx.test, ctx.eq

	test("item markers use no external asset references", function()
		local source = ctx.fs.readFile(ctx.SHARED .. "ItemPanelFormat.luau")
		eq(string.find(source, "://", 1, true), nil)
		eq(string.find(source, "%d%d%d%d%d%d"), nil)
	end)

	test("item panels distinguish every rarity by shape and tag without colour", function()
		local expected: { [string]: { string } } = {
			common = { "dot", "C", "● C" },
			uncommon = { "diamond", "U", "◆ U" },
			rare = { "triangle", "R", "▲ R" },
			epic = { "star", "E", "★ E" },
			legendary = { "hexagon", "L", "⬡ L" },
		}
		for rarity, marker in expected do
			local panel = ItemPanelFormat.format(rarity, nil)
			eq(panel.shape, marker[1])
			eq(panel.tag, marker[2])
			eq(panel.quality, "Average")
			eq(panel.text, marker[3] .. " Average")
		end
	end)

	test("item panels place each quality label directly beside rarity", function()
		for _, label in { "Terrible", "Bad", "Poor", "Average", "Decent", "Good", "Great" } do
			local panel = ItemPanelFormat.format("rare", string.lower(label))
			eq(panel.quality, label)
			eq(panel.text, "▲ R " .. label)
			eq(ItemPanelFormat.format("rare", label).text, panel.text)
		end
	end)
end
