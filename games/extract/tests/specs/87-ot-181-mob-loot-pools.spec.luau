-- Tests: OT-181 mob loot pools (related items and 1 or 2 components per mob family)
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local ItemDb = _ExtractTestCtx.ItemDb
	local SHARED = _ExtractTestCtx.SHARED
	local Weapons = _ExtractTestCtx.Weapons
	local Weighted = _ExtractTestCtx.Weighted
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	local function ot181Tests()
		local env = table.clone(buildEnv)
		env.script = { Parent = { Weighted = "Weighted" } }
		env.require = function()
			return Weighted
		end
		local MobRules = loadModule(SHARED .. "MobRules.luau", env)
		local MobSchema = loadModule(SHARED .. "MobSchema.luau")
		local Sounds = loadModule(SHARED .. "Sounds.luau")
		local mobs: { [string]: any } = {}
		for _, file in fs.readDir(SHARED .. "Mobs") do
			if string.sub(file, -5) == ".luau" then
				local m = loadModule(SHARED .. "Mobs/" .. file)
				mobs[m.id] = m
			end
		end
		-- Expected value per kill on main before OT-181 (chance x weighted value per drop).
		local before = {
			dust_coyote = 4.05,
			glimmer = 2.70,
			gremlin = 6.00,
			hollowed = 9.205,
			prospector_husk = 13.286,
			thornling = 4.0975,
			training_dummy = 2.50,
			-- OT-161: new cartoon mobs, at their first loot tables (not placed on a map yet)
			jelly_heckler = 2.62,
			clockwork_chick = 5.70,
		}
		local function evPerKill(m: any): number
			local total, value = 0, 0
			for _, e in m.loot.table.entries do
				local lo = e.min or 1
				local hi = e.max or lo
				total += e.weight
				value += e.weight * (ItemDb.get(e.item) :: any).value * (lo + hi) / 2
			end
			return m.loot.chance * value / total * (m.loot.table.rolls or 1)
		end

		test("OT-181 every mob family: known items, valid, 1 or 2 components, chance unchanged", function()
			local chance = {
				dust_coyote = 0.5,
				glimmer = 0.4,
				gremlin = 0.6,
				hollowed = 0.7,
				prospector_husk = 0.7,
				thornling = 0.55,
				training_dummy = 0.5,
			}
			for id, m in mobs do
				local ok, errs = MobSchema.validate(m, ItemDb, Sounds, Weapons, Config, MobSchema.BehaviorTypes)
				check(ok, id .. ": " .. table.concat(errs or {}, "; "))
				local components = 0
				for _, e in m.loot.table.entries do
					local item = ItemDb.get(e.item)
					check(item ~= nil, `{id}: {e.item} is in ItemDb`)
					if item and item.category == "component" then
						components += 1
					end
				end
				check(components >= 1 and components <= 2, `{id}: {components} components (1 or 2)`)
				if chance[id] then
					eq(m.loot.chance, chance[id], id .. ": drop chance unchanged")
				end
			end
		end)

		test("OT-181 expected value per kill within 5 % of today for every mob", function()
			for id, m in mobs do
				local was = before[id]
				check(was ~= nil, id .. ": has a baseline (a new mob needs one)")
				if was then
					local now = evPerKill(m)
					check(math.abs(now / was - 1) <= 0.05, string.format("%s: %.2f vs %.2f", id, now, was))
				end
			end
		end)

		test("OT-181 mobs drop what fits them (loot_layers.md section 1)", function()
			local function has(id: string, item: string)
				local found = false
				for _, e in mobs[id].loot.table.entries do
					found = found or e.item == item
				end
				check(found, `{id} drops {item}`)
			end
			has("gremlin", "wire")
			has("gremlin", "gnawed_button")
			has("gremlin", "battery")
			has("prospector_husk", "scrap_metal")
			has("prospector_husk", "old_coin")
			has("dust_coyote", "leather")
			has("thornling", "bramble_knot")
			has("glimmer", "wisp_glass")
		end)

		test("OT-181 amendment: minTier rows and the lootTier roll (default tier 1)", function()
			local base = mobs.gremlin
			check(rawequal(MobRules.tierTable(base.loot.table, nil), base.loot.table), "no minTier: same table")
			local m = table.clone(base)
			m.loot = table.clone(base.loot)
			m.loot.table = table.clone(base.loot.table)
			m.loot.table.entries = table.clone(base.loot.table.entries)
			table.insert(m.loot.table.entries, { item = "electronics", weight = 1000, min = 1, max = 1, minTier = 3 })
			local ok, errs = MobSchema.validate(m, ItemDb, Sounds, Weapons, Config, MobSchema.BehaviorTypes)
			local tierErrs = 0
			for _, e in errs or {} do
				tierErrs += if string.find(e, "minTier", 1, true) then 1 else 0
			end
			check(ok or tierErrs == 0, "a minTier of 3 is valid")
			eq(#MobRules.tierTable(m.loot.table, 1).entries, #base.loot.table.entries, "tier 1 holds it back")
			eq(#MobRules.tierTable(m.loot.table, 2).entries, #base.loot.table.entries, "tier 2 too")
			eq(#MobRules.tierTable(m.loot.table, 3).entries, #base.loot.table.entries + 1, "tier 3 rolls it")
			-- the roll: with weight 1000 the electronics would almost always win if it were allowed
			local function rolls(tier: number?): number
				local seen, state = 0, 7
				for _ = 1, 200 do
					local drops = MobRules.dropRoll(m, 0, 0, 999, ItemDb, function(): number
						state = (state * 48271) % 2147483647
						return state / 2147483647 * 0.5 -- always under the drop chance
					end, Config.Mobs, tier)
					for _, d in drops do
						seen += if d.item == "electronics" then 1 else 0
					end
				end
				return seen
			end
			eq(rolls(nil), 0, "no tier given: tier 1, never the minTier row")
			check(rolls(3) > 0, "tier 3: the row is rolled")
			for _, bad in { 0, 7, 1.5, "2" } :: { any } do
				m.loot.table.entries[#m.loot.table.entries].minTier = bad
				local _, e2 = MobSchema.validate(m, ItemDb, Sounds, Weapons, Config, MobSchema.BehaviorTypes)
				local found = false
				for _, e in e2 or {} do
					found = found or string.find(e, "minTier", 1, true) ~= nil
				end
				check(found, `minTier {tostring(bad)} is refused`)
			end
			local only = table.clone(m)
			only.loot =
				{ chance = 0.5, table = { rolls = 1, entries = { { item = "wire", weight = 1, minTier = 2 } } } }
			local okOnly = MobSchema.validate(only, ItemDb, Sounds, Weapons, Config, MobSchema.BehaviorTypes)
			check(not okOnly, "a table with nothing at tier 1 is refused")
		end)
	end
	ot181Tests()
end
