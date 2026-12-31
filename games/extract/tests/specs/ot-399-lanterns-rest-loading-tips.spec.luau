--!strict

return function(ctx: any)
	local LoadingTips = ctx.loadModule(ctx.SHARED .. "LoadingTips.luau")

	ctx.test("Lantern's Rest shows both town tips and both Forest Cabin tips", function()
		local seen: { [string]: boolean } = {}
		for seed = 0, #LoadingTips.tips - 1 do
			seen[LoadingTips.pick("slasher_town", seed)] = true
		end
		for _, region in { "forest_cabin", "slasher_town" } do
			local count = 0
			for _, tip in LoadingTips.tips do
				if tip.place == region and seen[tip.text] then
					count += 1
				end
			end
			ctx.eq(count, 2, region .. " tips shown in Lantern's Rest")
		end
	end)

	ctx.test("Forest Cabin, hub and Dust Creek keep their original tip rotation", function()
		for _, place in { "forest_cabin", "hub", "dust_creek" } do
			local seed = 0
			for _, tip in LoadingTips.tips do
				if tip.place == nil or tip.place == place or (tip.place == "raid" and place ~= "hub") then
					ctx.eq(LoadingTips.pick(place, seed), tip.text, place .. " tip at seed " .. seed)
					seed += 1
				end
			end
			ctx.eq(LoadingTips.pick(place, seed), LoadingTips.pick(place, 0), place .. " rotation wraps")
		end
	end)
end
