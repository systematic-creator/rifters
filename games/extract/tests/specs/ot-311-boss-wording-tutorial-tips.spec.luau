--!strict

return function(ctx: any)
	local Tutorial = ctx.loadModule(ctx.SHARED .. "Tutorial.luau")
	local LoadingTips = ctx.loadModule(ctx.SHARED .. "LoadingTips.luau")

	local function checkCopy(text: string, limit: number)
		ctx.check(not string.find(string.lower(text), "killer", 1, true), "Outdated boss wording: " .. text)
		ctx.check(#text <= limit, "Copy too long: " .. text)
	end

	ctx.test("Tutorial steps and raid tips use current boss wording and fit within 140 characters", function()
		for _, entries in { Tutorial.Copy, Tutorial.RaidTips } do
			for _, entry in entries do
				checkCopy(entry.title, 140)
				checkCopy(entry.body, 140)
			end
		end
	end)

	ctx.test("Loading tips use current boss wording and stay under 100 characters", function()
		for _, tip in LoadingTips.tips do
			checkCopy(tip.text, 99)
		end
		for _, card in LoadingTips.mapCards do
			ctx.check(not string.find(string.lower(card.name .. " " .. card.description), "killer", 1, true), card.name)
		end
	end)
end
