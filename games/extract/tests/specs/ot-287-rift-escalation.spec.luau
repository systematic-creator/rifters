-- Tests: OT-287 (D169), Rift Escalation: past the raid timer the Rift escalates (stronger
-- enemies, rarer drops) instead of the old instant wipe, and collapses only much later.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local MapList = _ExtractTestCtx.MapList
	local SHARED = _ExtractTestCtx.SHARED
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-287 rift escalation")

	local E = loadModule(SHARED .. "RiftEscalation.luau")
	local SERVER = GAME .. "/shared/src/server/"

	test("ot-287: tiers start at 0:00, step every TierSeconds and stop at the cap", function()
		local step = E.TierSeconds
		eq(E.tier(-30), 0, "before the timer: no escalation")
		eq(E.tier(0 / 0), 0, "NaN: no escalation")
		eq(E.tier(0), 1, "0:00 is tier 1")
		eq(E.tier(step - 0.01), 1, "still tier 1 just before the step")
		eq(E.tier(step), 2, "tier 2 one step past")
		eq(E.tier(step * 3 + 5), 4, "tier 4")
		eq(E.tier((E.MaxTier - 1) * step), E.MaxTier, "the cap")
		eq(E.tier(1e9), E.MaxTier, "never past the cap")
		eq(E.nextIn(0), step, "the next tier is a step away")
		eq(E.nextIn(step + 30), step - 30, "counts down to the next step")
		eq(E.nextIn((E.MaxTier - 1) * step), nil, "no next tier at the cap")
		eq(E.nextIn(-1), nil, "no next tier before the timer")
		check(E.CollapseSeconds > (E.MaxTier - 1) * step, "the cap is reached before the collapse")
		check(not E.collapsed(E.CollapseSeconds - 0.01), "not collapsed just before")
		check(E.collapsed(E.CollapseSeconds), "collapsed at CollapseSeconds")
		check(E.CollapseWarnSeconds > 0 and E.CollapseWarnSeconds < E.CollapseSeconds, "a warning first")
	end)

	test("ot-287: each tier adds enemy levels and a rarity bonus, capped", function()
		eq(E.levelBonus(0), 0, "no levels at tier 0")
		local last = 0
		for t = 1, E.MaxTier do
			local lv = E.levelBonus(t)
			check(lv > last, `tier {t} adds more levels than tier {t - 1}`)
			last = lv
		end
		eq(E.levelBonus(E.MaxTier + 4), last, "levels capped at MaxTier")
		eq(E.levelBonus(-2), 0, "never negative")
		eq(E.rarityBonus(0), 0, "no rarity bonus at tier 0")
		check(E.rarityBonus(E.MaxTier) > E.rarityBonus(1), "the rarity bonus grows")
		eq(E.rarityBonus(99), E.rarityBonus(E.MaxTier), "rarity capped at MaxTier")
		for t = 1, E.MaxTier do
			local text = E.message(t)
			check(#text > 0 and #text <= 120, `tier {t} message fits one line`)
			check(not string.find(string.lower(text), "coin", 1, true), "Credits wording, never coins")
		end
		check(string.find(E.collapseWarning(59.2), "60 s", 1, true) ~= nil, "the warning rounds up")
	end)

	-- Every mob's drop table, from its data file.
	local function mobTables(): { { id: string, table: any } }
		local out = {}
		local dir = SHARED .. "Mobs/"
		for _, name in fs.readDir(dir) do
			if string.sub(name, -5) == ".luau" then
				local ok, data = pcall(loadModule, dir .. name, buildEnv)
				if ok and type(data) == "table" and type(data.loot) == "table" and type(data.loot.table) == "table" then
					table.insert(out, { id = data.id or name, table = data.loot.table })
				end
			end
		end
		return out
	end

	local function totals(t: any): (number, number, number)
		local items, empty, value = 0, 0, 0
		for _, e in t.entries do
			if e.item then
				items += e.weight
				local info = ItemDb.ById[e.item]
				local count = ((e.min or 1) + (e.max or e.min or 1)) / 2
				value += e.weight * (if info then info.value else 0) * count
			else
				empty += e.weight
			end
		end
		return items, empty, value
	end

	local ORDER = { common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5 }
	local function rareShare(t: any): number
		local items, rare = 0, 0
		for _, e in t.entries do
			if e.item then
				items += e.weight
				local info = ItemDb.ById[e.item]
				if info and (ORDER[info.rarity] or 1) > 1 then
					rare += e.weight
				end
			end
		end
		return if items > 0 then rare / items else 0
	end

	test("ot-287: escalated drops are rarer, never more frequent, and stay bounded", function()
		local tables = mobTables()
		check(#tables >= 5, `mob drop tables found ({#tables})`)
		local shifted = 0
		for _, m in tables do
			local base = m.table
			check(E.lootTable(base, 0, ItemDb) == base, `{m.id}: tier 0 leaves the table alone`)
			local items0, empty0, value0 = totals(base)
			local lastShare = rareShare(base)
			for t = 1, E.MaxTier do
				local out = E.lootTable(base, t, ItemDb)
				local items, empty, value = totals(out)
				check(math.abs(items - items0) < 1e-6, `{m.id} tier {t}: total item weight unchanged`)
				eq(empty, empty0, `{m.id} tier {t}: empty weight unchanged`)
				eq(#out.entries, #base.entries, `{m.id} tier {t}: same entries`)
				eq(out.rolls, base.rolls, `{m.id} tier {t}: same rolls`)
				local share = rareShare(out)
				check(share >= lastShare - 1e-9, `{m.id} tier {t}: never less rare than tier {t - 1}`)
				lastShare = share
				if value0 > 0 then
					check(value <= value0 * 1.6 + 1e-6, `{m.id} tier {t}: drop value at most 1.6x`)
				end
			end
			if lastShare > rareShare(base) + 1e-9 then
				shifted += 1
			end
		end
		check(shifted >= 1, "some mob tables gain rarer drops")
		-- a common-only table, or none, comes back unchanged
		local commons = { rolls = 1, entries = { { item = "scrap_metal", weight = 5 }, { weight = 5 } } }
		if ItemDb.ById.scrap_metal and ItemDb.ById.scrap_metal.rarity == "common" then
			eq(E.lootTable(commons, E.MaxTier, ItemDb), commons, "commons only: unchanged")
		end
		eq(E.lootTable(nil, 3, ItemDb), nil, "no table: nothing to shift")
	end)

	test("ot-287: EnemyLevelService adds the escalation levels to new spawns only", function()
		local mods: { [string]: any } = { Config = Config, MapList = MapList }
		local env = table.clone(buildEnv)
		env.script = {
			Parent = {
				Config = "Config",
				LevelBands = "LevelBands",
				ManifestSchema = "ManifestSchema",
				MapList = "MapList",
				EnemyLevel = "EnemyLevel",
			},
		}
		env.require = function(name: string): any
			return mods[name] or error("unexpected require " .. tostring(name))
		end
		env.game = {
			GetService = function()
				return {
					WaitForChild = function()
						return {
							WaitForChild = function(_, key)
								return key
							end,
						}
					end,
				}
			end,
		}
		env.print = function() end
		mods.LevelBands = loadModule(SHARED .. "LevelBands.luau", env)
		mods.ManifestSchema = loadModule(SHARED .. "ManifestSchema.luau", env)
		mods.EnemyLevel = loadModule(SHARED .. "EnemyLevel.luau", env)
		local Service = loadModule(SERVER .. "EnemyLevelService.luau", env)
		local map = {
			id = "slasher_town",
			name = "Fixture",
			size = { x = 512, z = 512 },
			regions = {
				{
					id = "west",
					name = "West",
					origin = { 0, 0, 0 },
					size = { 512, 512 },
					unlock = { kind = "open" },
					neighbors = {},
					tier = 2,
				},
			},
		}
		local function levels(bonus: number?): { number }
			local raid = Service.start("raid-287", map, 6)
			if bonus then
				Service.setEscalation(bonus)
			end
			local out = {}
			for i = 1, 6 do
				table.insert(out, Service.levelAt(raid, if i % 2 == 0 then "killer" else "mob", "gremlin", 0, 0))
			end
			Service.stop()
			return out
		end
		local base = levels(nil)
		local lifted = levels(E.levelBonus(3))
		for i = 1, #base do
			eq(lifted[i], base[i] + E.levelBonus(3), `spawn {i}: + the tier-3 levels`)
		end
		local zero = levels(E.levelBonus(0))
		eq(table.concat(zero, ","), table.concat(base, ","), "tier 0 changes nothing")
		Service.stop()
		Service.setEscalation(4) -- no raid: a no-op, no error
		eq(Service.current(), nil, "still no raid")
		-- the level's scale moves health and damage only: speed, windup and recovery stay 1
		local s = mods.EnemyLevel.mobScale(base[1] + E.levelBonus(E.MaxTier))
		eq(s.speed, 1, "speed never changes")
		eq(s.windup, 1, "telegraphs never change")
		eq(s.recovery, 1, "recovery never changes")
	end)

	test("ot-287: the timeout escalates instead of finishing players as mia", function()
		local raid = fs.readFile(SERVER .. "RaidManager.luau")
		local at = string.find(raid, "task.delay(raidSeconds, function()", 1, true)
		check(at ~= nil, "the raid timer is still scheduled")
		local body = string.sub(raid, at :: number, (at :: number) + 2400)
		local collapse = string.find(body, "RiftEscalation.collapsed(past)", 1, true)
		local ended = string.find(body, 'phase = "ended"', 1, true)
		local mia = string.find(body, 'finish(player, "mia")', 1, true)
		check(collapse ~= nil, "the timer checks for the collapse")
		check(ended ~= nil and mia ~= nil, "the collapse still ends the raid")
		check(
			(collapse :: number) < (ended :: number) and (collapse :: number) < (mia :: number),
			"nobody is finished as mia before the Rift collapses"
		)
		for _, needle in
			{
				"EnemyLevelService.setEscalation(RiftEscalation.levelBonus(tier))",
				"MobLoot.setEscalation(tier)",
				"RiftEscalation.message(tier)",
				"RiftEscalation.collapseWarning(left)",
			}
		do
			check(string.find(body, needle, 1, true) ~= nil, "the timer loop calls " .. needle)
		end
		check(string.find(raid, "escalation = escalationTier", 1, true) ~= nil, "RaidState carries the tier")
		local loot = fs.readFile(SERVER .. "MobLoot.luau")
		local shift = string.find(loot, "escalation.lootTable(data.loot.table, escalationTier, ItemDb)", 1, true)
		local taper = string.find(loot, "taper.lootTable(", 1, true)
		check(shift ~= nil and taper ~= nil and (shift :: number) < (taper :: number), "rarity shift, then taper")
	end)
end
