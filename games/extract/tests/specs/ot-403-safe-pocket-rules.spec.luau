--!strict
return function(ctx: any)
	local pocket = ctx.loadModule(ctx.SHARED .. "SafePocket.luau", {
		script = { Parent = { ItemDb = "ItemDb" } },
		require = function(name: string)
			return ctx[name]
		end,
	})
	local eq = ctx.eq

	ctx.test("Safe Pocket accepts one full slot of each non-legendary rarity", function()
		eq(pocket.Slots, 1)
		for _, id in { "scrap_metal", "electronics", "gold_watch", "gemstone" } do
			local item = ctx.ItemDb.get(id)
			eq(pocket.eligible({ id = id, count = item.stack }), true, item.rarity)
			eq(pocket.eligible({ id = id, count = item.stack + 1 }), false, id)
		end
	end)

	ctx.test("Safe Pocket refuses restricted, unknown and malformed stacks without a swap", function()
		local original = { id = "electronics", count = 7 }
		local function refuse(item: any)
			eq(pocket.eligible(item), false)
			local current, swapped = pocket.put(original, item)
			eq(current, original)
			eq(swapped, nil)
			eq(original.count, 7)
		end
		refuse(nil)
		refuse("scrap_metal")
		refuse({})
		refuse({ id = 42, count = 1 })
		refuse({ id = "scrap_metal" })
		refuse({ id = "unknown_item", count = 1 })
		refuse({ id = "strange_idol", count = 1, rarity = "common" })
		refuse({ id = "quest_item", count = 1 })
		for _, count in { "1", 0, -1, 1.5, 0 / 0, math.huge, 21 } do
			refuse({ id = "scrap_metal", count = count })
		end
	end)

	ctx.test("Safe Pocket swaps whole stacks and reports losses without consuming the stack", function()
		local first, empty = pocket.put(nil, { id = "electronics", count = 7 })
		eq(empty, nil)
		eq(first.id, "electronics")
		eq(first.count, 7)
		local current, swapped = pocket.put(first, { id = "gemstone", count = 3 })
		eq(swapped.id, "electronics")
		eq(swapped.count, 7)
		for _, result in { "died", "mia", "disconnected" } do
			eq(pocket.keptOnLoss(nil, result), nil)
			local kept = pocket.keptOnLoss(current, result)
			eq(kept.id, "gemstone", result)
			eq(kept.count, 3, result)
		end
		eq(pocket.keptOnLoss(current, "extracted"), nil)
		eq(current.count, 3)
	end)
end
