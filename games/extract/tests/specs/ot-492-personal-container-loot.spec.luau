-- Tests: OT-492 personal container loot (spec 05 section 7, D247, D330). Each squad member
-- gets their own roll from each container and searches it separately; one member's search
-- does not empty it for the others. Loaded by games/extract/tests/run.luau. Do not run this
-- file directly.
return function(ctx: any)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local Config = ctx.Config
	local Weighted = ctx.Weighted
	local LootTables = ctx.LootTables

	print("ot-492 personal container loot")

	local Rules = ctx.loadModule(ctx.SHARED .. "ContainerRules.luau")
	local SERVER = ctx.GAME .. "/shared/src/server/"
	local cfg = Config.Containers

	local box = {} -- a container identity, as the server's Box is
	local SECONDS = 2
	local function hold(): any
		return { container = box, began = 0, ended = SECONDS }
	end
	-- one member's finished search, the way Containers.search decides it
	local function trySearch(state: any, fully: boolean, userId: number): (boolean, string?)
		local mine = Rules.searchedBy(state, userId)
		local ok, why = Rules.mayFinish(mine or fully, hold(), box, SECONDS, SECONDS, 3, cfg)
		if ok then
			Rules.markSearched(state, userId)
		end
		return ok, why
	end
	local function seeded(seed: number): () -> number
		local x = (seed * 7919 + 12345) % 2147483647
		if x <= 0 then
			x += 2147483646
		end
		for _ = 1, 4 do -- warm up: nearby seeds start far apart
			x = (x * 16807) % 2147483647
		end
		return function(): number
			x = (x * 16807) % 2147483647
			return (x - 1) / 2147483646
		end
	end
	-- a table that always gives something, so every roll has loot to count
	local function sureTable(): any
		local t = table.clone(LootTables.common_room)
		local entries = {}
		for _, e in t.entries do
			if e.item ~= "nothing" and e.item ~= nil then
				table.insert(entries, e)
			end
		end
		t.entries = entries
		return t
	end

	test("OT-492 two members search the same container and each gets their own loot", function()
		check(Rules.PersonalLoot == true, "personal loot is on (D330)")
		local state = Rules.newSearchState()
		local squad = { 101, 202 }
		local got: { [number]: number } = {}
		for i, userId in squad do
			local fully = Rules.allSearched(state, squad)
			local ok, why = trySearch(state, fully, userId)
			check(ok, `member {userId} may search (got {tostring(why)})`)
			-- each finished search rolls the container's table once, for that member
			local roll = Weighted.roll(sureTable(), seeded(i))
			got[userId] = #roll
		end
		check(got[101] >= 1, "the first member got loot")
		check(got[202] >= 1, "the second member got loot too: the first search did not empty it")
		eq(Rules.searchCount(state), 2, "two searches")
		check(Rules.allSearched(state, squad), "now everyone has searched: it shows opened")
	end)

	test("OT-492 searched state is per player: one search each, never another's", function()
		local state = Rules.newSearchState()
		local squad = { 101, 202, 303 }
		check(trySearch(state, false, 101), "first member")
		check(not Rules.searchedBy(state, 202), "the others have not searched")
		check(not Rules.allSearched(state, squad), "not opened for the rest")
		local again, why = trySearch(state, false, 101)
		check(not again and why == "searched", "the same member cannot search twice")
		check(trySearch(state, false, 202), "the second member still can")
		check(trySearch(state, false, 303), "and the third")
		check(Rules.allSearched(state, squad), "all three")
		-- a member who left does not keep it closed for the rest
		local left = Rules.newSearchState()
		Rules.markSearched(left, 101)
		check(Rules.allSearched(left, { 101 }), "only searchers remain: opened")
		check(not Rules.allSearched(left, {}), "an empty server never opens a container by itself")
		-- bad ids are refused and change nothing
		check(not Rules.markSearched(left, 0 / 0), "NaN refused")
		check(not Rules.markSearched(left, 1.5), "fraction refused")
		check(not Rules.markSearched(left, "101"), "string refused")
		check(not Rules.markSearched(left, 101), "a second mark for the same player is refused")
		eq(Rules.searchCount(left), 1, "unchanged")
		-- the existing checks still hold: too fast and stale holds are refused per search
		local fresh = Rules.newSearchState()
		local ok, reason = Rules.mayFinish(false, { container = box, began = 0, ended = 0.1 }, box, 2, 2, 3, cfg)
		check(not ok and reason == "too_fast", "too fast")
		eq(Rules.searchCount(fresh), 0, "nothing marked")
	end)

	test("OT-492 squad loot totals rise: one roll per member per container", function()
		eq(Rules.rollsFor(1), 1, "solo: one roll")
		eq(Rules.rollsFor(2), 2, "duo: two rolls")
		eq(Rules.rollsFor(4), 4, "four: four rolls")
		eq(Rules.rollsFor(0), 1, "never below one")
		eq(Rules.rollsFor(0 / 0), 1, "junk: one")
		-- the expected squad value from one container scales with the squad
		local t = LootTables.common_room
		local solo, squad = 0, 0
		for seed = 1, 200 do
			for member = 1, Rules.rollsFor(3) do
				for _, r in Weighted.roll(t, seeded(seed * 10 + member)) do
					local v = r.count
					squad += v
					if member == 1 then
						solo += v
					end
				end
			end
		end
		check(squad > solo * 2, "a squad of three takes out more than twice a solo player's loot")
	end)

	test("OT-492 the server rolls per searcher and opens only when everyone has searched", function()
		local src = ctx.fs.readFile(SERVER .. "Containers.luau")
		local mineAt = src:find("local mine = ContainerRules.searchedBy(box.searchedBy, player.UserId)", 1, true)
		local markAt = src:find("ContainerRules.markSearched(box.searchedBy, player.UserId)", 1, true)
		local rollAt = src:find("LootSpawner.spawnRoll(", 1, true)
		check(mineAt ~= nil and markAt ~= nil and rollAt ~= nil, "per-player state and a roll")
		check(mineAt < markAt and markAt < rollAt, "check, mark, then this searcher's own roll")
		check(src:find("mine or box.searched,", 1, true) ~= nil, "a member's own search is what blocks them")
		check(src:find("searchedBy = ContainerRules.newSearchState(),", 1, true) ~= nil, "every box starts fresh")
		check(
			src:find("if not box.searched and ContainerRules.allSearched(box.searchedBy, ids) then", 1, true) ~= nil,
			"the opened look waits for every raider"
		)
		check(src:find("openIfAllSearched(box, ids)", 1, true) ~= nil, "a leaver can complete it")
		check(src:find("{ ownerUserId = player.UserId }", 1, true) ~= nil, "the roll is reserved for its searcher")
		-- the old one-search-empties-it path is gone
		check(not src:find("box.searched = true\n\topenLook(box)\n\tSoundFx", 1, true), "no shared empty")
	end)
end
