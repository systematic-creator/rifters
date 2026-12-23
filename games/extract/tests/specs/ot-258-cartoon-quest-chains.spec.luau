-- Tests: OT-258 cartoon quest chains
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local ItemDb = _ExtractTestCtx.ItemDb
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

	-- OT-258: the Toon Brigade questlines (docs/research/quests-cartoon.md Chains A to D).
	-- Quest-boss finales stay out because the quest boss contract kind is not in
	-- Quests.Kinds yet, and finale titles, cosmetics, new wards, mobs and bosses stay out
	-- because they need their own listings. No cartoon map is registered yet (OT-145),
	-- so every step validates but none is offered today.
	local LINE_IDS = { "wind_down_the_mayor", "assembly_line_panic", "lost_and_found", "high_tea_at_the_cloud_docks" }
	local EXPECTED_STEPS =
		{ wind_down_the_mayor = 4, assembly_line_panic = 4, lost_and_found = 4, high_tea_at_the_cloud_docks = 3 }

	local function ot258Modules(): (any, any)
		local Q = loadModule(SHARED .. "Quests/init.luau")
		local pool = loadModule(SHARED .. "Quests/contracts/cartoon.luau")
		return Q, pool
	end

	local function ot258FactionData(): { any }
		local out = {}
		for _, file in fs.readDir(SHARED .. "Factions") do
			if string.sub(file, -5) == ".luau" then
				table.insert(out, loadModule(SHARED .. "Factions/" .. file))
			end
		end
		return out
	end

	local function ot258Deps(Q: any): any
		local factions = ot258FactionData()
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

	local function ot258LineContracts(pool: any): { any }
		local out = {}
		for _, c in pool.contracts do
			if c.tier == "line" then
				table.insert(out, c)
			end
		end
		return out
	end

	test("OT-258 cartoon chains: every new contract validates", function()
		local Q, pool = ot258Modules()
		local deps = ot258Deps(Q)
		local lines = ot258LineContracts(pool)
		eq(#lines, 15, "fifteen questline steps (Chains A, B, C and D without quest bosses)")
		for _, c in lines do
			local ok, problems = Q.validate(c, deps)
			check(ok, c.id .. " validates: " .. table.concat(problems, "; "))
			eq(c.faction, "cartoon", c.id .. " belongs to the Toon Brigade")
			check(table.find(Q.Kinds, c.kind) ~= nil, c.id .. " uses a supported kind: " .. c.kind)
			-- no cartoon map is registered yet, so no step can be offered today
			check(not Q.available(c, deps), c.id .. " waits for a registered cartoon map (OT-145)")
		end
		-- the pool loads with no validation errors; it offers nothing until a map exists
		local list, errs = Q.loadPools({ pool }, deps, false)
		eq(#errs, 0, "cartoon pool loads: " .. table.concat(errs, "; "))
		eq(#list, 0, "no cartoon contract is offered before a cartoon map is registered")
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

	test("OT-258 cartoon chains: steps are numbered in order with one finale each", function()
		local _, pool = ot258Modules()
		local byLine: { [string]: { any } } = {}
		for _, c in ot258LineContracts(pool) do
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

	test("OT-258 cartoon chains: reward items, mob families, killers and scavenge items exist", function()
		local Q, pool = ot258Modules()
		local deps = ot258Deps(Q)
		for _, c in ot258LineContracts(pool) do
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
			if c.kind == "scavenge" then
				for _, id in c.target.items do
					check(ItemDb.get(id) ~= nil, c.id .. " scavenge item exists: " .. id)
					check(deps.sold[id] ~= true, c.id .. " never asks for a shop item: " .. id)
				end
			end
		end
	end)

	test("OT-258 cartoon chains: rewards stay within the caps and pay no CP lump", function()
		local Q, pool = ot258Modules()
		for _, c in ot258LineContracts(pool) do
			check((c.reward.coins or 0) <= 35, c.id .. " coins at or below the cartoon daily price (35)")
			check((c.reward.cp or 0) <= 20, c.id .. " CP at or below normal contract CP (20)")
			check((c.reward.coins or 0) <= Config.Quests.MaxRewardCoins, c.id .. " coins within the config cap")
			check((c.reward.cp or 0) <= Config.Quests.MaxRewardCp, c.id .. " CP within the config cap")
			if c.finale then
				check((c.reward.cp or 0) <= 20, c.id .. " finale pays no CP lump")
			end
		end
		-- a full line claimed step by step pays once and then offers nothing
		local lines = ot258LineContracts(pool)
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
				local offers = Q.lineOffers({ c }, block, "cartoon")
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
			for _, o in Q.lineOffers(lines, block, "cartoon") do
				if o.contract.line == lineId then
					remaining += 1
				end
			end
			eq(remaining, 0, lineId .. " offers nothing once finished")
		end
	end)

	test("OT-258 cartoon chains: copy stays slapstick, never gore, and fits the board", function()
		local Q, pool = ot258Modules()
		local banned = { "blood", "wound", "corpse", "gore", "beer", "whiskey", "wine" }
		for _, c in ot258LineContracts(pool) do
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
