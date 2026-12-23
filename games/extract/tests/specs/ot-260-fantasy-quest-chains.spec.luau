-- Tests: OT-260 fantasy quest chains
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

	-- OT-260: the Gilded Oath questlines (docs/research/quests-fantasy.md Chains A, B and C).
	-- Steps that would need a kind, item, mob or ward that is not in the repo data are left
	-- out; the steps below use only existing items and generic targets.
	local LINE_IDS = { "fallen_vigil", "stones_that_remember", "market_of_emberfall" }
	local EXPECTED_STEPS = { fallen_vigil = 4, stones_that_remember = 4, market_of_emberfall = 4 }

	local function ot260Modules(): (any, any)
		local Q = loadModule(SHARED .. "Quests/init.luau")
		local pool = loadModule(SHARED .. "Quests/contracts/fantasy.luau")
		return Q, pool
	end

	local function ot260FactionData(): { any }
		local out = {}
		for _, file in fs.readDir(SHARED .. "Factions") do
			if string.sub(file, -5) == ".luau" then
				table.insert(out, loadModule(SHARED .. "Factions/" .. file))
			end
		end
		return out
	end

	local function ot260Deps(Q: any): any
		local factions = ot260FactionData()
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

	local function ot260LineContracts(pool: any): { any }
		local out = {}
		for _, c in pool.contracts do
			if c.tier == "line" then
				table.insert(out, c)
			end
		end
		return out
	end

	-- Items a scavenge step can actually find in the Sundered Realm loot tables.
	local function ot260Findable(): { [string]: boolean }
		local found: { [string]: boolean } = {}
		local function addTable(t: any)
			for _, e in (t and t.entries or {}) :: { any } do
				if e.item then
					found[e.item] = true
				end
			end
		end
		addTable(LootTables.fantasy_room)
		addTable(LootTables.fantasy_cache)
		addTable(LootTables.fantasy_reliquary)
		return found
	end

	test("OT-260 fantasy chains: every new contract validates", function()
		local Q, pool = ot260Modules()
		local deps = ot260Deps(Q)
		eq(pool.id, "fantasy", "pool id is the fantasy faction id")
		local lines = ot260LineContracts(pool)
		eq(#lines, 12, "twelve questline steps (Chains A, B and C)")
		for _, c in lines do
			local ok, problems = Q.validate(c, deps)
			check(ok, c.id .. " validates: " .. table.concat(problems, "; "))
			eq(c.faction, "fantasy", c.id .. " belongs to the Gilded Oath")
			check(table.find(Q.Kinds, c.kind) ~= nil, c.id .. " uses a supported kind: " .. c.kind)
		end
		-- the whole pool loads with no errors; the Sundered Realm is not in MapList yet,
		-- so its contracts are simply not offered until the lead registers the map
		local list, errs = Q.loadPools({ pool }, deps, false)
		eq(#errs, 0, "fantasy pool loads: " .. table.concat(errs, "; "))
		local offered = 0
		for _, c in list do
			if c.tier == "line" then
				offered += 1
			end
		end
		eq(offered, 0, "no line step is offered before the Sundered Realm is registered")
		for _, c in lines do
			check(not Q.available(c, deps), c.id .. " waits for a registered fantasy map")
		end
		-- objective-specific rules: hunted, defend, escort and scavenge shapes are well formed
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

	test("OT-260 fantasy chains: steps are numbered in order with one finale each", function()
		local _, pool = ot260Modules()
		local byLine: { [string]: { any } } = {}
		for _, c in ot260LineContracts(pool) do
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

	test("OT-260 fantasy chains: reward items, mob families, killers and maps all exist", function()
		local Q, pool = ot260Modules()
		local deps = ot260Deps(Q)
		local manifest = loadModule(GAME .. "/places/maps/sundered_realm/src/map/Manifest.luau")
		eq(manifest.id, "sundered_realm", "the Sundered Realm manifest keeps its map id")
		local findable = ot260Findable()
		for _, c in ot260LineContracts(pool) do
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
				eq(id, manifest.id, c.id .. " scope names the Sundered Realm manifest map")
			end
			-- scavenge targets exist, are not sold anywhere, and drop in the Realm loot tables
			if c.kind == "scavenge" then
				for _, id in c.target.items do
					check(ItemDb.get(id) ~= nil, c.id .. " scavenge item exists: " .. id)
					check(deps.sold[id] ~= true, c.id .. " never asks for a shop item: " .. id)
					check(findable[id] == true, c.id .. " can be found in the Sundered Realm: " .. id)
				end
			end
		end
	end)

	test("OT-260 fantasy chains: rewards stay within the caps and pay no CP lump", function()
		local Q, pool = ot260Modules()
		for _, c in ot260LineContracts(pool) do
			check((c.reward.coins or 0) <= 150, c.id .. " coins at or below the quest template (150)")
			check((c.reward.cp or 0) >= 15 and (c.reward.cp or 0) <= 30, c.id .. " CP in the normal band (15 to 30)")
			check((c.reward.coins or 0) <= Config.Quests.MaxRewardCoins, c.id .. " coins within the config cap")
			check((c.reward.cp or 0) <= Config.Quests.MaxRewardCp, c.id .. " CP within the config cap")
			if c.finale then
				-- a finale gives an existing item, never extra CP beyond a normal step
				check((c.reward.cp or 0) <= 30, c.id .. " finale pays no CP lump")
			end
		end
		-- a full line claimed day by day records its finale once and then offers nothing
		local lines = ot260LineContracts(pool)
		local byLine: { [string]: { any } } = {}
		for _, c in lines do
			byLine[c.line] = byLine[c.line] or {}
			table.insert(byLine[c.line], c)
		end
		for lineId, steps in byLine do
			table.sort(steps, function(a: any, b: any): boolean
				return a.step < b.step
			end)
			local profile = Stash.defaultProfile(Config)
			local block = Q.block(profile)
			local now = 20430 * 86400 + 100
			for i, c in steps do
				local offers = Q.lineOffers({ c }, block, "fantasy")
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
			for _, o in Q.lineOffers(lines, block, "fantasy") do
				if o.contract.line == lineId then
					remaining += 1
				end
			end
			eq(remaining, 0, lineId .. " offers nothing once finished")
		end
	end)

	test("OT-260 fantasy chains: copy stays noble and mythic, and fits the board", function()
		local Q, pool = ot260Modules()
		local banned =
			{ "blood", "wound", "corpse", "gore", "beer", "whiskey", "wine", "alcohol", "tavern", "slapstick" }
		for _, c in ot260LineContracts(pool) do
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
