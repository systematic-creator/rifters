-- Tests: OT-254 horror quest chains
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local LootTables = _ExtractTestCtx.LootTables
	local MapList = _ExtractTestCtx.MapList
	local SHARED = _ExtractTestCtx.SHARED
	local Shop = _ExtractTestCtx.Shop
	local Stash = _ExtractTestCtx.Stash
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local killerIds = _ExtractTestCtx.killerIds
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	-- OT-254: the Lantern Wake questlines (docs/research/quests-horror.md Chains A, B and C).
	-- Chain D waits for the Hollow Asylum region, and the quest-boss finales stay out because
	-- the quest boss contract kind is not in Quests.Kinds yet.
	local LINE_IDS = { "lamplighters_round", "bramble_vigil", "echoes_on_the_tape" }
	local EXPECTED_STEPS = { lamplighters_round = 3, bramble_vigil = 3, echoes_on_the_tape = 4 }

	local function ot254Modules(): (any, any)
		local Q = loadModule(SHARED .. "Quests/init.luau")
		local pool = loadModule(SHARED .. "Quests/contracts/horror.luau")
		return Q, pool
	end

	local function ot254FactionData(): { any }
		local out = {}
		for _, file in fs.readDir(SHARED .. "Factions") do
			if string.sub(file, -5) == ".luau" then
				table.insert(out, loadModule(SHARED .. "Factions/" .. file))
			end
		end
		return out
	end

	local function ot254Deps(Q: any): any
		local factions = ot254FactionData()
		local known: { [string]: boolean } = {}
		for _, f in factions do
			known[f.id] = true
		end
		local mobs: { [string]: boolean } = {}
		for _, file in fs.readDir(SHARED .. "Mobs") do
			if string.sub(file, -5) == ".luau" then
				mobs[string.gsub(file, "%.luau$", "")] = true
			end
		end
		return {
			itemDb = ItemDb,
			mapList = MapList,
			config = Config,
			factions = known,
			mobs = mobs,
			sold = Q.soldItems(Shop, factions),
		}
	end

	local function ot254LineContracts(pool: any): { any }
		local out = {}
		for _, c in pool.contracts do
			if c.tier == "line" then
				table.insert(out, c)
			end
		end
		return out
	end

	-- Items a scavenge step can actually find on a map: its mobs' loot, its loot tables
	-- (the map default, manifest overrides and the shared horror tables).
	local function ot254Findable(mapId: string): { [string]: boolean }
		local found: { [string]: boolean } = {}
		local manifest = loadModule(GAME .. "/places/maps/" .. mapId .. "/src/map/Manifest.luau")
		for _, sp in (manifest.mobs and manifest.mobs.spawns or {}) :: { any } do
			local mob = loadModule(SHARED .. "Mobs/" .. sp.mob .. ".luau")
			for _, e in (mob.loot and mob.loot.table and mob.loot.table.entries or {}) :: { any } do
				if e.item then
					found[e.item] = true
				end
			end
		end
		local function addTable(t: any)
			for _, e in (t and t.entries or {}) :: { any } do
				if e.item then
					found[e.item] = true
				end
			end
			for _, band in { "epic", "legendary", "lesser" } do
				for _, id in (t and t[band] or {}) :: { any } do
					found[id] = true
				end
			end
		end
		addTable(LootTables[manifest.defaultLootTable])
		for _, t in (manifest.lootTableOverrides or {}) :: { any } do
			addTable(t)
		end
		addTable(LootTables.horror_room)
		addTable(LootTables.horror_cache)
		addTable(LootTables.common_room)
		return found
	end

	test("OT-254 horror chains: every new contract validates and is offered", function()
		local Q, pool = ot254Modules()
		local deps = ot254Deps(Q)
		local lines = ot254LineContracts(pool)
		eq(#lines, 10, "ten questline steps (Chains A, B and C)")
		for _, c in lines do
			local ok, problems = Q.validate(c, deps)
			check(ok, c.id .. " validates: " .. table.concat(problems, "; "))
			check(Q.available(c, deps), c.id .. " is available (real maps, items and mobs)")
			eq(c.faction, "horror", c.id .. " belongs to the Lantern Wake")
			check(table.find(Q.Kinds, c.kind) ~= nil, c.id .. " uses a supported kind: " .. c.kind)
			check(c.kind ~= "eliminate" and c.kind ~= "capture", c.id .. " keeps the OT-139/OT-140 counts")
		end
		-- the whole pool still loads with no errors and every line step is offerable
		local list, errs = Q.loadPools({ pool }, deps, false)
		eq(#errs, 0, "horror pool loads: " .. table.concat(errs, "; "))
		local offered = 0
		for _, c in list do
			if c.tier == "line" then
				offered += 1
			end
		end
		eq(offered, 10, "all ten line steps survive loadPools")
		-- objective-specific rules: hunted, defend and escort shapes are well formed
		for _, c in lines do
			if c.kind == "survive" then
				eq(#Q.huntProblems(c), 0, c.id .. " hunt shape")
			elseif c.kind == "defend" then
				eq(#Q.defendProblems(c), 0, c.id .. " defend shape")
			elseif c.kind == "escort" then
				eq(#Q.escortProblems(c), 0, c.id .. " escort shape")
			elseif c.kind == "scavenge" then
				eq(#Q.scavengeProblems(c, deps), 0, c.id .. " scavenge shape")
			end
		end
	end)

	test("OT-254 horror chains: steps are numbered in order with one finale each", function()
		local _, pool = ot254Modules()
		local byLine: { [string]: { any } } = {}
		for _, c in ot254LineContracts(pool) do
			check(table.find(LINE_IDS, c.line) ~= nil, c.id .. " names a known line")
			byLine[c.line] = byLine[c.line] or {}
			table.insert(byLine[c.line], c)
		end
		for _, lineId in LINE_IDS do
			local steps = byLine[lineId]
			check(steps ~= nil, lineId .. " exists")
			eq(#steps, EXPECTED_STEPS[lineId], lineId .. " step count (3 to 5 per quests.md)")
			table.sort(steps, function(a: any, b: any): boolean
				return a.step < b.step
			end)
			local finales = 0
			for i, c in steps do
				eq(c.step, i, lineId .. " steps are numbered in order")
				if c.finale then
					finales += 1
					eq(i, #steps, lineId .. " finale is the last step")
					check(c.reward.items ~= nil and #c.reward.items >= 1, lineId .. " finale gives an item")
				end
			end
			eq(finales, 1, lineId .. " has exactly one finale")
		end
	end)

	test("OT-254 horror chains: reward items, mob families, killers and maps all exist", function()
		local Q, pool = ot254Modules()
		local deps = ot254Deps(Q)
		local mapIds: { [string]: boolean } = {}
		for _, m in MapList do
			mapIds[m.id] = true
		end
		for _, c in ot254LineContracts(pool) do
			for _, it in (c.reward.items or {}) :: { any } do
				check(ItemDb.get(it.id) ~= nil, c.id .. " reward item exists in ItemDb: " .. it.id)
				local item = ItemDb.get(it.id)
				check(item ~= nil and item.category ~= "weapon", c.id .. " finale item is not a weapon")
			end
			if c.target.family then
				check(deps.mobs[c.target.family] == true, c.id .. " mob family exists: " .. c.target.family)
			end
			if c.target.killer then
				check(table.find(killerIds, c.target.killer) ~= nil, c.id .. " killer exists: " .. c.target.killer)
			end
			for _, id in (c.scope.maps or {}) :: { any } do
				check(mapIds[id] == true, c.id .. " map exists: " .. id)
			end
			-- scavenge targets exist, are not sold anywhere, and can be found on the scoped map
			if c.kind == "scavenge" then
				local findable = ot254Findable(c.scope.maps[1])
				for _, id in c.target.items do
					check(ItemDb.get(id) ~= nil, c.id .. " scavenge item exists: " .. id)
					check(deps.sold[id] ~= true, c.id .. " never asks for a shop item: " .. id)
					check(findable[id] == true, c.id .. " can be found on " .. c.scope.maps[1] .. ": " .. id)
				end
			end
		end
	end)

	test("OT-254 horror chains: rewards stay within the caps and pay no CP lump", function()
		local Q, pool = ot254Modules()
		for _, c in ot254LineContracts(pool) do
			check((c.reward.coins or 0) <= 56, c.id .. " coins at or below the horror daily price (56)")
			check((c.reward.cp or 0) <= 23, c.id .. " CP at or below normal contract CP (23)")
			check((c.reward.coins or 0) <= Config.Quests.MaxRewardCoins, c.id .. " coins within the config cap")
			check((c.reward.cp or 0) <= Config.Quests.MaxRewardCp, c.id .. " CP within the config cap")
			if c.finale then
				-- a finale gives an existing item, never extra CP beyond a normal step
				check((c.reward.cp or 0) <= 23, c.id .. " finale pays no CP lump")
			end
		end
		-- a full line claimed day by day never beats the daily contract caps
		local deps = ot254Deps(Q)
		local list = Q.loadPools({ pool }, deps, false)
		local byLine: { [string]: { any } } = {}
		for _, c in list do
			if c.tier == "line" then
				byLine[c.line] = byLine[c.line] or {}
				table.insert(byLine[c.line], c)
			end
		end
		for lineId, steps in byLine do
			table.sort(steps, function(a: any, b: any): boolean
				return a.step < b.step
			end)
			local profile = Stash.defaultProfile(Config)
			local block = Q.block(profile)
			local now = 20430 * 86400 + 100
			for i, c in steps do
				local offers = Q.lineOffers({ c }, block, "horror")
				if i == 1 then
					eq(#offers, 1, lineId .. " offers step 1 first")
				end
				local key = Q.offerKey(c, 0)
				block.active[key] = { acceptedAt = now, progress = c.target.count, state = "ready", shared = false }
				local ok, why = Q.claim(profile, key, c, now + (i - 1) * 86400, Config, ItemDb, Config.StashItemCap)
				check(ok, lineId .. " step " .. i .. " claims: " .. tostring(why))
			end
			eq(block.lines[lineId].claimed, true, lineId .. " finale recorded once per profile")
			local remaining = 0
			for _, o in Q.lineOffers(list, block, "horror") do
				if o.contract.line == lineId then
					remaining += 1
				end
			end
			eq(remaining, 0, lineId .. " offers nothing once finished")
		end
	end)

	test("OT-254 horror chains: copy stays mood, never gore, and fits the board", function()
		local Q, pool = ot254Modules()
		local banned = { "blood", "wound", "corpse", "gore", "beer", "whiskey", "wine" }
		for _, c in ot254LineContracts(pool) do
			check(#c.story <= Q.MaxStory, c.id .. " story fits 140 characters")
			check(c.title ~= nil and #c.title <= Q.MaxTitle, c.id .. " title fits the board")
			local copy = string.lower((c.title or "") .. " " .. c.story)
			for _, word in banned do
				check(string.find(copy, word, 1, true) == nil, c.id .. " has no banned copy: " .. word)
			end
			if c.kind == "survive" then
				eq(c.warn, "hunted", c.id .. " hunted steps carry the warning")
			end
		end
	end)
end
