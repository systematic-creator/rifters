-- Tests: OT-230, the OT-050 mob loot rules pinned to Config and to the code that applies them
-- (docs/mobs.md section 6, D143). A change to any of these numbers or call sites must be a
-- reviewed decision that updates the docs and this file, never a silent drift.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local Weighted = _ExtractTestCtx.Weighted
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-230 mob loot cleanup")

	local Rules = loadModule(SHARED .. "MobRules.luau", {
		math = math,
		table = table,
		script = { Parent = { Weighted = "Weighted" } },
		require = function()
			return Weighted
		end,
	})
	local Credit = loadModule(SHARED .. "MobCredit.luau", {
		math = math,
		table = table,
		type = type,
		script = { Parent = { MobRules = "MobRules" } },
		require = function()
			return Rules
		end,
	})
	local mobs = Config.Mobs
	local items = { scrap = { value = 10 } }
	local itemDb = {
		get = function(id: string): any
			return items[id]
		end,
	}
	local function mob(count: number): any
		return {
			loot = {
				chance = 1,
				table = { rolls = 1, entries = { { item = "scrap", weight = 1, min = count, max = count } } },
			},
		}
	end
	local function always(): number
		return 0
	end
	local function source(path: string): string
		return fs.readFile(GAME .. "/shared/src/" .. path)
	end
	-- the text between `from` and the next `until` (or the end), for call-site checks
	local function section(text: string, from: string, untilText: string): string
		local a = string.find(text, from, 1, true)
		check(a ~= nil, "found " .. from)
		local b = string.find(text, untilText, (a :: number) + #from, true)
		return string.sub(text, a :: number, if b then b - 1 else #text)
	end

	test("ot-230: Config.Mobs holds the reviewed OT-050 and D143 numbers", function()
		eq(mobs.LootValueCap, 150, "150 Credits of mob loot a raid per player (D143)")
		eq(mobs.LootKillCap, 10, "10 loot-bearing kills a raid per player")
		eq(mobs.PickupLifetime, 60, "mob drops despawn after 60 s")
		eq(mobs.OwnerReserveSeconds, 10, "the credited player has the drop for 10 s")
		eq(mobs.FarmFlagKills, 25, "more than 25 kills raises the mob_farm flag")
		eq(mobs.NoDropIfKilledWithin, 10, "no drop for a kill within 10 s of spawning")
		local raid = fs.readFile(GAME .. "/shared/src/server/RaidManager.luau")
		check(
			string.find(raid, "Config.Mobs.PlayerHealthFloor", 1, true) == nil,
			"mob hits are no longer clamped to a health floor (OT-553, D384)"
		)
	end)

	test("ot-230: the value cap trims the last drop to 150 and then nothing drops", function()
		local book = Credit.newBook()
		local total = 0
		for _ = 1, 4 do
			local o = Credit.resolveKill(book, mob(4), 30, itemDb, always, mobs)
			for _, d in o.drops do
				total += d.count * items[d.item].value
			end
		end
		eq(total, mobs.LootValueCap, "four drops of 40 stop at the cap")
		eq(book.value, mobs.LootValueCap, "the book holds the cap")
		local after = Credit.resolveKill(book, mob(1), 30, itemDb, always, mobs)
		eq(#after.drops, 0, "a kill at the cap drops nothing")
		check(after.capped, "and says it has nothing left")
	end)

	test("ot-230: kill credit goes to the top damage dealer still in the raid", function()
		eq(Credit.topDamager({ [1] = 50, [2] = 40 }, { [1] = true, [2] = true }), 1, "most damage")
		eq(Credit.topDamager({ [1] = 50, [2] = 40 }, { [2] = true }), 2, "a player who left is skipped")
		eq(Credit.topDamager({ [1] = 50 }, {}), nil, "nobody in the raid: nobody")
		local loot = source("server/MobLoot.luau")
		check(
			string.find(loot, "MobCredit.topDamager(mob.damageByUserId, eligible)", 1, true) ~= nil,
			"MobLoot credits the kill among the players it is given"
		)
		local raid = source("server/RaidManager.luau")
		check(
			string.find(section(raid, "MobLoot.start({", "})"), "players = alivePlayers", 1, true) ~= nil,
			"RaidManager gives MobLoot the players still alive in the raid"
		)
	end)

	test("ot-230: a mob drop lasts 60 s and is reserved 10 s for its owner", function()
		local loot = source("server/MobLoot.luau")
		check(
			string.find(loot, "lifetime = Config.Mobs.PickupLifetime", 1, true) ~= nil,
			"mob pickups use Config.Mobs.PickupLifetime"
		)
		local spawner = source("server/LootSpawner.luau")
		check(string.find(spawner, "Debris:AddItem(p, options.lifetime)", 1, true) ~= nil, "the pickup removes itself")
		check(not Credit.mayTake(7, 8, 100, 100 + mobs.OwnerReserveSeconds - 0.1, mobs), "another player waits")
		check(Credit.mayTake(7, 8, 100, 100 + mobs.OwnerReserveSeconds, mobs), "then anyone may take it")
		check(Credit.mayTake(7, 7, 100, 100, mobs), "the owner may take it at once")
	end)

	test("ot-230: the mob_farm flag is raised once, on the kill after FarmFlagKills", function()
		local book = Credit.newBook()
		local raisedAt = {}
		for kill = 1, mobs.FarmFlagKills + 5 do
			local o = Credit.resolveKill(book, mob(1), 30, itemDb, always, mobs)
			if o.farmFlag then
				table.insert(raisedAt, kill)
			end
		end
		eq(#raisedAt, 1, "raised exactly once a raid")
		eq(raisedAt[1], mobs.FarmFlagKills + 1, "on the 26th kill")
		local loot = source("server/MobLoot.luau")
		local flag = section(loot, "if outcome.farmFlag then", "end")
		check(string.find(flag, 'AntiCheat.flag(owner, "mob_farm"', 1, true) ~= nil, "a log-only AntiCheat flag")
		check(string.find(flag, "Kick", 1, true) == nil, "never a kick (D19)")
	end)

	test("ot-230: a mob kill is never a drive-off and every landed hit wears the weapon once", function()
		local raid = source("server/RaidManager.luau")
		local mobBranch = section(raid, "elseif swing and swing.mob and swing.killed then", "Remotes.on(")
		check(string.find(mobBranch, "MobLoot.onKill(swing.mob)", 1, true) ~= nil, "a mob kill goes to MobLoot")
		check(string.find(mobBranch, "driveOffs", 1, true) == nil, "and adds no drive-off")
		local melee = source("server/Melee.luau")
		local _, wears = string.gsub(melee, "Combat%.wear%(", "")
		eq(wears, 1, "Melee.swing wears the weapon in one place, after the hit landed")
		local combat = source("shared/Combat.luau")
		check(string.find(combat, "math.max(0, durability - 1)", 1, true) ~= nil, "one durability a hit")
	end)
end
