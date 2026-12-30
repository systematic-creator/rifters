--!strict
return function(ctx: any)
	local test, eq, check = ctx.test, ctx.eq, ctx.check
	local HiddenQuests = ctx.loadModule(ctx.SHARED .. "HiddenQuests.luau")
	print("ot-406 hidden quest rules")

	test("ot-406: constants match quests.md 7.5", function()
		eq(HiddenQuests.TellChance, 0.025, "tell chance")
		eq(HiddenQuests.MaxHidden, 10, "hidden block cap")
	end)

	test("ot-406: tell roll is deterministic and holds its odds", function()
		local hits = 0
		local n = 100000
		local horror = { genre = "horror" }
		for seed = 1, n do
			local first = HiddenQuests.rollTell(seed, horror)
			eq(HiddenQuests.rollTell(seed, horror), first, "same seed, same roll")
			if first then
				hits += 1
			end
		end
		check(math.abs(hits / n - HiddenQuests.TellChance) < 0.003, "tell odds over many seeds")
		check(hits > 0 and hits < n, "tell is neither certain nor impossible")
	end)

	test("ot-406: no tell without a genre or for an unknown genre", function()
		for seed = 1, 1000 do
			eq(HiddenQuests.rollTell(seed, {}), false, "map without a genre")
			eq(HiddenQuests.rollTell(seed, { genre = "" }), false, "empty genre")
			eq(HiddenQuests.rollTell(seed, { genre = "no_such_genre" }), false, "unknown genre")
			eq(HiddenQuests.rollTell(seed, nil), false, "no map entry")
			eq(HiddenQuests.rollTell(seed, "horror"), false, "map entry is not a table")
		end
		-- Every known Realm genre can roll, given enough seeds.
		for _, genre in { "horror", "western", "postapoc", "cartoon", "fantasy" } do
			local seen = false
			for seed = 1, 10000 do
				if HiddenQuests.rollTell(seed, { genre = genre }) then
					seen = true
					break
				end
			end
			check(seen, genre .. " can roll a tell")
		end
	end)

	test("ot-406: tell and starter per Realm", function()
		local expected: { [string]: { tell: string?, starter: string? } } = {
			horror = { tell = "chalk mark", starter = "torn_ticket_letter" },
			western = { tell = "tied red ribbon", starter = "ledger_page" },
			postapoc = { tell = "tied red ribbon", starter = "ledger_page" },
			cartoon = { tell = "painted star", starter = "wind_up_note" },
			fantasy = { tell = "carved rune", starter = nil },
			scifi = { tell = nil, starter = nil },
			cyberpunk = { tell = nil, starter = nil },
			no_such_genre = { tell = nil, starter = nil },
		}
		for genre, want in expected do
			eq(HiddenQuests.tellFor(genre), want.tell, genre .. " tell")
			eq(HiddenQuests.starterFor(genre), want.starter, genre .. " starter")
		end
		eq(HiddenQuests.tellFor(nil), nil, "no genre, no tell")
		eq(HiddenQuests.tellFor(""), nil, "empty genre, no tell")
		eq(HiddenQuests.starterFor(nil), nil, "no genre, no starter")
		eq(HiddenQuests.starterFor(""), nil, "empty genre, no starter")
	end)

	test("ot-406: an empty or malformed block can receive a starter", function()
		eq(HiddenQuests.canReceiveStarter({}, "quest_a"), true, "empty block")
		eq(HiddenQuests.canReceiveStarter(nil, "quest_a"), true, "nil block is empty")
		eq(HiddenQuests.canReceiveStarter("junk", "quest_a"), true, "string block is empty")
		eq(HiddenQuests.canReceiveStarter(42, "quest_a"), true, "number block is empty")
		eq(HiddenQuests.canReceiveStarter(true, "quest_a"), true, "boolean block is empty")
		local malformed = {
			junk = "not an entry",
			bad_step = { step = "one", found = false },
			no_fields = {},
		}
		eq(HiddenQuests.canReceiveStarter(malformed, "quest_a"), true, "malformed entries are ignored")
		eq(HiddenQuests.canReceiveStarter({}, ""), false, "empty quest id gets no starter")
	end)

	test("ot-406: one hidden quest in progress blocks every starter", function()
		local inProgress = { quest_a = { step = 1, found = true } }
		eq(HiddenQuests.canReceiveStarter(inProgress, "quest_a"), false, "the quest in progress itself")
		eq(HiddenQuests.canReceiveStarter(inProgress, "quest_b"), false, "another quest while one runs")
		local laterStep = { quest_a = { step = 3, found = true } }
		eq(HiddenQuests.canReceiveStarter(laterStep, "quest_b"), false, "a later step is still in progress")
		-- A whole quests block holding the hidden block reads the same way.
		eq(HiddenQuests.canReceiveStarter({ hidden = inProgress }, "quest_b"), false, "whole quests block wrapper")
	end)

	test("ot-406: a quest that was ever found never pays again", function()
		local finished = { quest_a = { step = 0, found = true } }
		eq(HiddenQuests.canReceiveStarter(finished, "quest_a"), false, "found marker blocks the same quest")
		eq(HiddenQuests.canReceiveStarter(finished, "quest_b"), true, "a finished quest blocks no other")
		local foundOnly = { quest_a = { found = true } }
		eq(HiddenQuests.canReceiveStarter(foundOnly, "quest_a"), false, "found without a step still counts")
		local notFound = { quest_a = { step = 0, found = false } }
		eq(HiddenQuests.canReceiveStarter(notFound, "quest_a"), true, "never found and not in progress")
	end)

	test("ot-406: the block holds at most MaxHidden entries", function()
		local function blockWith(count: number): { [string]: any }
			local block: { [string]: any } = {}
			for i = 1, count do
				block["quest_" .. i] = { step = 0, found = true }
			end
			return block
		end
		eq(HiddenQuests.canReceiveStarter(blockWith(9), "quest_new"), true, "nine entries leave room")
		eq(HiddenQuests.canReceiveStarter(blockWith(10), "quest_new"), false, "ten entries fill the block")
		eq(HiddenQuests.canReceiveStarter(blockWith(11), "quest_new"), false, "over the cap stays closed")
	end)
end
