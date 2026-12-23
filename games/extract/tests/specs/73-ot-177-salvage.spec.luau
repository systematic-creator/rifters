-- Tests: OT-177 salvage
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local ECON_PLAYERS = _ExtractTestCtx.ECON_PLAYERS
	local EconomySim = _ExtractTestCtx.EconomySim
	local ItemDb = _ExtractTestCtx.ItemDb
	local SHARED = _ExtractTestCtx.SHARED
	local Shop = _ExtractTestCtx.Shop
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local econData = _ExtractTestCtx.econData
	local econReport = _ExtractTestCtx.econReport
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	-- OT-177: salvage rules and yields (docs/loot_layers.md section 3) -----------------------------
	local function ot177Tests()
		local function salvageModule(): any
			local env = table.clone(buildEnv)
			env.script = { Parent = { ItemDb = "ItemDb" } }
			env.require = function(name: string): any
				return if name == "ItemDb" then ItemDb else error("unexpected require " .. tostring(name))
			end
			return loadModule(SHARED .. "Salvage.luau", env)
		end

		test("OT-177 salvage: yields stay under 60 % of value and 50 % of the lowest shop price", function()
			local S = salvageModule()
			-- the lowest coin price anything can be bought for: the General Store and faction shops
			local lowest: { [string]: number } = {}
			local function offer(itemId: any, price: any)
				if type(itemId) == "string" and type(price) == "number" and price > 0 then
					lowest[itemId] = math.min(lowest[itemId] or math.huge, price)
				end
			end
			for _, o in Shop do
				offer(o.itemId, o.price)
			end
			for _, file in fs.readDir(SHARED .. "Factions") do
				if string.sub(file, -5) == ".luau" then
					for _, o in loadModule(SHARED .. "Factions/" .. file).shop or {} do
						offer(o.itemId, o.price)
					end
				end
			end
			check(lowest.crowbar ~= nil and lowest.medkit ~= nil, "the store prices are read")
			local count = 0
			for id, e in S.Yields do
				count += 1
				local item = ItemDb.get(id)
				check(item ~= nil, id .. " is an item")
				check(e.per >= 1 and e.per % 1 == 0, id .. ": a whole per")
				local n = 0
				for c, k in e.gives do
					n += 1
					local comp = ItemDb.get(c)
					check(comp ~= nil and comp.category == "component", `{id} gives a component ({c})`)
					check(k >= 1 and k % 1 == 0, `{id}: whole counts of {c}`)
				end
				check(n >= 1, id .. " gives something")
				local each = S.value(e.gives) / e.per
				check(each <= S.MaxShareOfValue * item.value + 1e-9, `{id}: yield {each} over 60 % of {item.value}`)
				if lowest[id] then
					check(each <= S.MaxShareOfPrice * lowest[id] + 1e-9, `{id}: yield {each} over 50 % of {lowest[id]}`)
				end
			end
			check(count >= 40, "a yield for every salvageable item")
			eq(S.MaxShareOfValue, 0.6, "rule 1 is 60 %")
			eq(S.MaxShareOfPrice, 0.5, "rule 2 is 50 %")
			-- the doc's examples that already obey rule 1 are kept as written
			local music = S.yield("music_box")
			eq(music and music.mech_parts, 1, "music box: mechanical parts")
			local watch = S.yield("gold_watch")
			eq(watch and watch.precious_metal, 1, "gold watch: precious metal")
		end)

		test("OT-177 salvage: who can be salvaged (components, bound, crafted and exclusive cannot)", function()
			local S = salvageModule()
			for _, item in ItemDb.List do
				local bound = item.category == "component" or item.exclusiveTo ~= nil
				if bound then
					eq(S.canSalvage(item.id), false, item.id .. " cannot be salvaged")
					eq((S.yield(item.id)), nil, item.id .. " has no yield")
				else
					eq(S.canSalvage(item.id), true, item.id .. " can be salvaged")
					check(S.yield(item.id) ~= nil, item.id .. " has a yield")
				end
			end
			-- instances and stash entries
			eq(S.canSalvage({ id = "machete" }), true, "a found weapon instance")
			eq(S.canSalvage({ id = "machete", bound = true }), false, "a bound (faction-bought) instance")
			eq(S.canSalvage({ id = "ritual_dagger", bound = true }), false, "the CP-bought Ritual Dagger")
			eq(S.canSalvage({ id = "ritual_dagger" }), true, "a world-found Ritual Dagger")
			eq(S.canSalvage({ id = "music_box", crafted = true }), false, "crafted items")
			for _, junk in { "nope", 5, {}, { id = 3 }, "cloth", "essence_brass" } do
				eq(S.canSalvage(junk), false, "refuses " .. tostring(junk))
			end
			eq(S.canSalvage(nil), false, "refuses nil")
			local gives, per = S.yield("carnival_token")
			eq(per, 2, "cheap keepsakes break down in pairs")
			eq(gives and gives.plastic, 1, "two carnival tokens give one plastic")
			eq(select(2, S.yield("nope")), 0, "no yield: per 0")
		end)

		test("OT-177 economy: salvaging instead of selling never raises coins or CP", function()
			local salvaged = EconomySim.run(EconomySim.withSalvage(econData, 0.25), ECON_PLAYERS, 30)
			local rows = EconomySim.compareSalvage(econReport, salvaged)
			eq(#rows, 3, "one row per archetype")
			for _, r in rows do
				check(r.coinsAfter <= r.coinsBefore + 1e-9, `{r.id}: coins/day {r.coinsAfter} above {r.coinsBefore}`)
				check(r.cpAfter <= r.cpBefore + 1e-6, `{r.id}: CP/day {r.cpAfter} above {r.cpBefore}`)
				check(r.salvagedPerDay > 0, r.id .. ": the model salvages something")
				check(r.componentsPerDay > 0, r.id .. ": and gets components")
			end
			for _, a in econReport.archetypes do
				eq(a.totals.salvagedItems, 0, a.id .. ": the baseline salvages nothing")
			end
		end)
	end
	ot177Tests()
end
