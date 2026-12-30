--!strict
-- Tests: boss tiers, pure tier, knockdown, respawn and squad-health rules.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local test, eq, check = ctx.test, ctx.eq, ctx.check
	local BossTiers = ctx.loadModule(ctx.SHARED .. "BossTiers.luau")

	print("ot-402 boss tier rules")

	local expected: { [string]: string } = {
		killer_doll = "elite",
		carnival_clown = "elite",
		butcher = "elite",
		phantom_bride = "elite",
		shade = "elite",
		jack_in_the_box = "elite",
		husk_foreman = "elite",
		oathbound_guardian = "elite",
		runebound_sorcerer = "boss",
		hound_handler = "boss",
		windup_mayor = "boss",
		masked_slasher = "region_boss",
		thornmother = "region_boss",
		trapper = "region_boss",
		hollow_knight = "region_boss",
		wyvern = "region_boss",
		warden = "region_boss",
	}

	test("ot-402: every roster id has its tier from bosses.md section 2", function()
		local count = 0
		for id, tier in expected do
			count += 1
			eq(BossTiers.tierOf(id), tier, id)
			eq(BossTiers.TierById[id], tier, "TierById " .. id)
		end
		eq(count, 17, "roster size")
		local listed = 0
		for id, tier in BossTiers.TierById do
			listed += 1
			eq(expected[id], tier, "no extra or mistiered id " .. tostring(id))
		end
		eq(listed, 17, "TierById size")
	end)

	test("ot-402: a quest boss is a variant flag that does not change the id", function()
		eq(BossTiers.tierOf("trapper", true), "quest_boss", "trapper quest variant")
		eq(BossTiers.tierOf("hollow_knight", true), "quest_boss", "hollow knight quest variant")
		eq(BossTiers.tierOf("masked_slasher", true), "quest_boss", "any known boss can be a quest variant")
		eq(BossTiers.tierOf("trapper"), "region_boss", "no flag keeps the base tier")
		eq(BossTiers.tierOf("trapper", false), "region_boss", "false flag keeps the base tier")
		eq(BossTiers.tierOf("trapper", nil), "region_boss", "nil flag keeps the base tier")
		-- The flag does not mutate the roster or rename the id.
		eq(BossTiers.TierById.trapper, "region_boss", "roster unchanged after a quest call")
		eq(BossTiers.TierById.hollow_knight, "region_boss", "roster unchanged for hollow knight")
	end)

	test("ot-402: elite knockdowns use the 750 / 751 base-health boundary", function()
		eq(BossTiers.knockdownsToFinish("elite", 0), 1, "elite at 0 health")
		eq(BossTiers.knockdownsToFinish("elite", 500), 1, "elite at 500 health")
		eq(BossTiers.knockdownsToFinish("elite", 749), 1, "elite at 749 health")
		eq(BossTiers.knockdownsToFinish("elite", 750), 1, "elite at 750 falls on the 1st knockdown")
		eq(BossTiers.knockdownsToFinish("elite", 751), 2, "elite at 751 falls on the 2nd knockdown")
		eq(BossTiers.knockdownsToFinish("elite", 752), 2, "elite at 752 health")
		eq(BossTiers.knockdownsToFinish("elite", 1100), 2, "elite at 1100 health")
	end)

	test("ot-402: knockdown and revival counts per tier", function()
		eq(BossTiers.knockdownsToFinish("boss", 750), 2, "boss knockdowns")
		eq(BossTiers.knockdownsToFinish("boss", 5000), 2, "boss knockdowns do not use health")
		eq(BossTiers.knockdownsToFinish("quest_boss", 750), 3, "quest boss knockdowns")
		eq(BossTiers.knockdownsToFinish("region_boss", 750), 4, "region boss knockdowns")
		eq(BossTiers.knockdownsToFinish("mob", 750), 1, "mob knockdowns")
		eq(BossTiers.revivals("elite"), 0, "elite revivals")
		eq(BossTiers.revivals("boss"), 1, "boss revivals")
		eq(BossTiers.revivals("quest_boss"), 2, "quest boss revivals")
		eq(BossTiers.revivals("region_boss"), 3, "region boss revivals")
		eq(BossTiers.revivals("mob"), 0, "mob revivals")
		for _, tier in { "boss", "quest_boss", "region_boss" } do
			eq(
				BossTiers.knockdownsToFinish(tier, 750),
				BossTiers.revivals(tier) + 1,
				tier .. " finishes one knockdown after its last revival"
			)
		end
	end)

	test("ot-402: respawn per tier", function()
		eq(BossTiers.respawnSeconds("elite"), 300, "elites respawn after 5 minutes")
		eq(BossTiers.respawnSeconds("boss"), nil, "bosses stay dead for the raid")
		eq(BossTiers.respawnSeconds("quest_boss"), nil, "quest bosses stay dead for the raid")
		eq(BossTiers.respawnSeconds("region_boss"), nil, "region bosses stay dead for the raid")
		eq(BossTiers.respawnSeconds("mob"), nil, "mobs have no boss respawn rule")
	end)

	test("ot-402: squad health multipliers for squads 1 to 4", function()
		local expectedBySize = { [1] = 1, [2] = 1.25, [3] = 1.5, [4] = 1.75 }
		for _, tier in { "boss", "quest_boss", "region_boss" } do
			for size = 1, 4 do
				eq(BossTiers.squadHealthMultiplier(tier, size), expectedBySize[size], tier .. " squad " .. size)
			end
		end
		for _, tier in { "elite", "mob" } do
			for size = 1, 4 do
				eq(BossTiers.squadHealthMultiplier(tier, size), 1, tier .. " squad " .. size .. " does not scale")
			end
		end
	end)

	test("ot-402: squad size is clamped to 1 to 4", function()
		for _, tier in { "boss", "quest_boss", "region_boss" } do
			eq(BossTiers.squadHealthMultiplier(tier, 0), 1, tier .. " squad 0 clamps to 1")
			eq(BossTiers.squadHealthMultiplier(tier, -3), 1, tier .. " negative squad clamps to 1")
			eq(BossTiers.squadHealthMultiplier(tier, 5), 1.75, tier .. " squad 5 clamps to 4")
			eq(BossTiers.squadHealthMultiplier(tier, 100), 1.75, tier .. " squad 100 clamps to 4")
		end
		eq(BossTiers.squadHealthMultiplier("elite", 0), 1, "elite squad 0")
		eq(BossTiers.squadHealthMultiplier("elite", 100), 1, "elite squad 100")
		eq(BossTiers.squadHealthMultiplier("mob", 100), 1, "mob squad 100")
	end)

	test("ot-402: unknown ids and unknown tiers use the documented safe defaults", function()
		eq(BossTiers.tierOf("no_such_boss"), nil, "unknown id")
		eq(BossTiers.tierOf(""), nil, "empty id")
		eq(BossTiers.tierOf("no_such_boss", true), nil, "unknown id stays unknown as a quest variant")
		eq(BossTiers.TierById.no_such_boss, nil, "unknown id is not in the roster")
		local unknown: any = "dragon"
		eq(BossTiers.knockdownsToFinish(unknown, 750), nil, "unknown tier knockdowns")
		eq(BossTiers.revivals(unknown), nil, "unknown tier revivals")
		eq(BossTiers.respawnSeconds(unknown), nil, "unknown tier respawn")
		eq(BossTiers.squadHealthMultiplier(unknown, 4), 1, "unknown tier squad multiplier is the safe default 1")
		check(BossTiers.tierOf("killer_doll") ~= nil, "a known id still resolves after unknown lookups")
	end)
end
