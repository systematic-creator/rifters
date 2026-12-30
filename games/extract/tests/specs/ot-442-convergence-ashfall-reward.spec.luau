--!strict
return function(ctx: any)
	local Merge = ctx.loadModule(ctx.SHARED .. "RustLandsMerge.luau")
	ctx.test("Convergence pays Ashfall Union once across both open ledgers", function()
		local config = ctx.EvolutionConfig
		local profile = ctx.Stash.defaultProfile(config)
		ctx.Evolution.start(profile, true, 10)
		local chapters = profile.hub.evolution.chapters
		for _, map in ctx.MapList do
			chapters.three_fronts[map.id] = true
		end
		chapters.hold_the_line = config.HoldTheLine
		chapters.tribute = true

		local factions = {
			{ id = "western", status = "open" },
			{ id = "horror", status = "open" },
			{ id = "postapoc", status = "open" },
			{ id = "fantasy", status = "open" },
			{ id = "scifi", status = "open" },
			{ id = "cyberpunk", status = "open" },
			{ id = "cartoon", status = "stub" },
		}
		for _, faction in factions do
			profile.factions[faction.id] = { cp = 10, cpTotal = 40, quests = {} }
		end
		local before = Merge.combinedStanding(profile.factions)
		for attempt = 1, 2 do
			local paid = ctx.Evolution.complete(profile, ctx.ItemDb, ctx.seeded(7), config, factions, 100 + attempt)
			ctx.eq(paid, attempt == 1, "only the first completion succeeds")
			local after = Merge.combinedStanding(profile.factions)
			ctx.eq(after.cp - before.cp, 150, "Ashfall Union spendable FP")
			ctx.eq(after.cpTotal - before.cpTotal, 150, "Ashfall Union lifetime FP")
			for _, faction in factions do
				if not Merge.isMergedId(faction.id) then
					local standing = profile.factions[faction.id]
					local gain = if faction.status == "open" then 150 else 0
					ctx.eq(standing.cp, 10 + gain, faction.id .. " spendable FP")
					ctx.eq(standing.cpTotal, 40 + gain, faction.id .. " lifetime FP")
				end
			end
		end
	end)
end
