-- Tests: OT-512 genre FP multipliers after the weekly cap (spec 07 section 4, D41, D210, D292).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local Config = ctx.Config
	local ItemDb = ctx.ItemDb
	local Stash = ctx.Stash
	local SHARED = ctx.SHARED
	local Faction = ctx.loadModule(SHARED .. "Faction.luau")
	local Cap = ctx.loadModule(SHARED .. "FactionWeeklyCap.luau")
	local horror = ctx.loadModule(SHARED .. "Factions/horror.luau")
	local cyberpunk = ctx.loadModule(SHARED .. "Factions/cyberpunk.luau")

	local DAY = 86400
	local NOW = Cap.weekStart(2980) + DAY + 10 * 3600 -- a Tuesday
	local ON = table.freeze({ GenreFpMultiplier = true })

	local function profile(class: string?): any
		local p = Stash.defaultProfile(Config)
		p.stash = {}
		p.class = class
		return p
	end
	local function withFlag(on: boolean, fn: () -> ())
		local before = Faction.Config
		Faction.Config = if on then ON else Config
		local ok, err = pcall(fn)
		Faction.Config = before
		if not ok then
			error(err, 0)
		end
	end
	local function fill(p: any, id: string, n: number)
		local _, counts = Cap.pay(p.fpWeek, id, n, NOW)
		p.fpWeek = counts
	end

	test("OT-512 the flag is off by default and rewards are unchanged", function()
		eq(Config.GenreFpMultiplier, false, "Config flag off")
		withFlag(false, function()
			local p = profile("lamplighter")
			eq(Faction.genreMultiplier(p, "horror"), 1, "no multiplier")
			eq(Faction.earnCp(p, "horror", 100, NOW), 100, "base FP")
			eq(p.factions.horror.cpTotal, 100, "standing")
			local q = profile("runecaller")
			eq(Faction.earnCp(q, "cyberpunk", 100, NOW), 100, "a hostile pairing pays base FP too")
		end)
	end)

	test("OT-512 own genre 1.10 and hostile 0.60 with the flag on", function()
		withFlag(true, function()
			local own = profile("lamplighter") -- horror class
			eq(Faction.genreMultiplier(own, "horror"), 1.10, "own genre")
			eq(Faction.earnCp(own, "horror", 100, NOW), 110, "100 FP pays 110")
			eq(own.factions.horror.cpTotal, 110, "standing gets 110")
			eq(Cap.counted(own.fpWeek, "horror", NOW), 100, "the cap counts the base 100")

			local hostile = profile("runecaller") -- fantasy class
			eq(Faction.genreMultiplier(hostile, "cyberpunk"), 0.60, "hostile pairing")
			eq(Faction.earnCp(hostile, "cyberpunk", 100, NOW), 60, "100 FP pays 60")
			eq(Faction.earnCp(hostile, "cyberpunk", 7, NOW), 4, "whole FP, rounded down")
		end)
	end)

	test("OT-512 the weekly cap applies to base FP before the multiplier", function()
		withFlag(true, function()
			local own = profile("lamplighter")
			fill(own, "horror", 580)
			eq(Faction.earnCp(own, "horror", 50, NOW), 22, "20 base FP left, times 1.10")
			eq(Faction.earnCp(own, "horror", 50, NOW), 0, "capped: nothing more")
			-- a full own-genre week reaches 660, a hostile week 360 (spec 07 section 4)
			local a, b = profile("lamplighter"), profile("runecaller")
			local totalA, totalB = 0, 0
			for _ = 1, 10 do
				totalA += Faction.earnCp(a, "horror", 100, NOW)
				totalB += Faction.earnCp(b, "cyberpunk", 100, NOW)
			end
			eq(totalA, 660, "own genre week")
			eq(totalB, 360, "hostile week")
			-- a sale at the cap: full Credits, multiplied remaining FP, and the preview matches
			local id = horror.sellItems[1]
			local item = ItemDb.get(id)
			local seller = profile("lamplighter")
			seller.stash[id] = 50
			fill(seller, "horror", 590)
			local coins, full, preview = Faction.sellPreview(seller, horror, id, 20, ItemDb, nil, NOW)
			eq(coins, item.value * 20, "preview Credits")
			check(full > 10, "the sale is worth more than the 10 FP left")
			eq(preview, 11, "the preview shows 10 base FP times 1.10")
			local c2, cp2 = Faction.sell(seller, horror, id, 20, ItemDb, nil, NOW)
			eq(c2, coins, "full Credits")
			eq(cp2, preview, "the sale pays what the preview showed")
		end)
	end)

	test("OT-512 an unknown or unpicked class and Fusion use 1", function()
		withFlag(true, function()
			eq(Faction.genreMultiplier(profile(nil), "horror"), 1, "unpicked class")
			eq(Faction.genreMultiplier(profile("not_a_class"), "horror"), 1, "unknown class")
			eq(Faction.genreMultiplier(nil, "horror"), 1, "no profile")
			eq(Faction.genreMultiplier(profile("lamplighter"), "fusion"), 1, "Fusion FP is never multiplied")
			eq(Faction.genreMultiplier(profile("lamplighter"), "not_a_faction"), 1, "unknown faction")
			local p = profile("lamplighter")
			eq(Faction.earnCp(p, "fusion", 50, NOW), 50, "Fusion pays base FP")
			eq(Faction.earnCp(profile(nil), "horror", 100, NOW), 100, "an unpicked Rifter earns base FP")
		end)
	end)

	test("OT-512 faction quest claims pay the multiplied FP after the cap", function()
		withFlag(true, function()
			local hostile = profile("runecaller")
			local key, quest, at
			for d = 0, 60 do
				local now = NOW + d * DAY
				for _, a in Faction.activeQuests(cyberpunk, now, ItemDb, ctx.MapList) do
					if a.current and a.quest.kind == "extract_items" and (a.quest.rewards or {}).cp then
						key, quest, at = a.key, a.quest, now
						break
					end
				end
				if key then
					break
				end
			end
			check(key ~= nil, "the cyberpunk rotation offers an FP extract quest")
			hostile.factions.cyberpunk = hostile.factions.cyberpunk or { cp = 0, cpTotal = 0, quests = {} }
			Faction.standing(hostile, "cyberpunk").quests[key] = { progress = quest.count, claimed = false }
			local ok, err, paid = Faction.claim(hostile, cyberpunk, key, at, ItemDb, ctx.MapList, Config.StashItemCap)
			check(ok, err or "claimed")
			eq(paid.cpFull, quest.rewards.cp, "the full base FP is reported")
			eq(paid.cp, math.floor(quest.rewards.cp * 0.60 + 1e-9), "the claim pays base FP times 0.60")
		end)
	end)
end
