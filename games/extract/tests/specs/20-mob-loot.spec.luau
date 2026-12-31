-- Tests: mob loot
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local ECON_PLAYERS = _ExtractTestCtx.ECON_PLAYERS
	local EconomySim = _ExtractTestCtx.EconomySim
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local SHARED = _ExtractTestCtx.SHARED
	local Weighted = _ExtractTestCtx.Weighted
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local econData = _ExtractTestCtx.econData
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local luau = _ExtractTestCtx.luau
	local process = _ExtractTestCtx.process
	local scan = _ExtractTestCtx.scan
	local test = _ExtractTestCtx.test

	print("mob loot")

	local mobLootRules = loadModule(SHARED .. "MobRules.luau", {
		math = math,
		table = table,
		script = { Parent = { Weighted = "Weighted" } },
		require = function()
			return Weighted
		end,
	})
	local MobCredit = loadModule(SHARED .. "MobCredit.luau", {
		math = math,
		table = table,
		type = type,
		script = { Parent = { MobRules = "MobRules" } },
		require = function()
			return mobLootRules
		end,
	})
	local function lootMob(chance: number, item: string, count: number): any
		return {
			loot = {
				chance = chance,
				table = { rolls = 1, entries = { { item = item, weight = 1, min = count, max = count } } },
			},
		}
	end
	local function always(): number
		return 0 -- every roll succeeds
	end
	local mobsConfig = Config.Mobs

	test("mob loot: the top damage dealer owns the kill (ties go to the lowest id, leavers are skipped)", function()
		eq(MobCredit.topDamager({ [10] = 20, [11] = 55, [12] = 30 }), 11, "most damage wins")
		eq(MobCredit.topDamager({ [10] = 30, [9] = 30 }), 9, "a tie goes to the lowest user id")
		eq(
			MobCredit.topDamager({ [10] = 20, [11] = 55 }, { [10] = true }),
			10,
			"only players still in the raid qualify"
		)
		eq(MobCredit.topDamager({ [11] = 55 }, {}), nil, "nobody left")
		eq(MobCredit.topDamager({}), nil, "no damage, no owner")
		eq(MobCredit.topDamager({ [5] = 0 }), nil, "zero damage is not credit")
	end)

	test("mob loot: the eleventh loot-bearing kill drops nothing and says so", function()
		local book = MobCredit.newBook()
		local mob = lootMob(1, "cloth", 1)
		for i = 1, mobsConfig.LootKillCap do
			local o = MobCredit.resolveKill(book, mob, 30, ItemDb, always, mobsConfig)
			eq(#o.drops, 1, "kill " .. i .. " drops")
			check(not o.capped, "kill " .. i .. " is not capped")
		end
		eq(book.lootKills, 10, "ten loot-bearing kills")
		local last = MobCredit.resolveKill(book, mob, 30, ItemDb, always, mobsConfig)
		eq(#last.drops, 0, "the 11th drops nothing")
		check(last.capped, "and reports the cap")
		eq(MobCredit.CAPPED_MESSAGE, "It has nothing left on it.", "player-facing text")
		eq(book.lootKills, 10, "a capped kill does not count")
		-- a missed roll does not use up the allowance
		local fresh = MobCredit.newBook()
		MobCredit.resolveKill(fresh, lootMob(0.5, "cloth", 1), 30, ItemDb, function()
			return 0.75
		end, mobsConfig)
		eq(fresh.lootKills, 0, "a kill with no drop is not loot-bearing")
		eq(fresh.kills, 1, "but it is still a kill")
	end)

	test("mob loot: the drop chance decays 0.9 per loot kill down to a quarter", function()
		local expected =
			{ 1, 0.9, 0.81, 0.729, 0.6561, 0.59049, 0.531441, 0.4782969, 0.43046721, 0.387420489, 0.3486784401 }
		for n = 0, 10 do
			check(math.abs(mobLootRules.lootChance(1, n, mobsConfig) - expected[n + 1]) < 1e-9, "n=" .. n)
		end
		eq(mobLootRules.lootChance(1, 20, mobsConfig), 0.25, "never below the floor")
		check(math.abs(mobLootRules.lootChance(0.6, 2, mobsConfig) - 0.486) < 1e-9, "scales the base chance")
		-- a roll just above the decayed chance misses, just below hits
		local book = MobCredit.newBook()
		book.lootKills = 5
		local mob = lootMob(1, "cloth", 1)
		local miss = MobCredit.resolveKill(book, mob, 30, ItemDb, function()
			return 0.6
		end, mobsConfig)
		eq(#miss.drops, 0, "0.6 >= 0.59049")
		local hit = MobCredit.resolveKill(book, mob, 30, ItemDb, function()
			return 0.59
		end, mobsConfig)
		eq(#hit.drops, 1, "0.59 < 0.59049")
	end)

	test("mob loot: the 150 coin value cap trims the drop and then stops it", function()
		local book = MobCredit.newBook()
		book.value = 130 -- 20 coins left: 4 cloth (5 each) of a roll of 6
		local o = MobCredit.resolveKill(book, lootMob(1, "cloth", 6), 30, ItemDb, always, mobsConfig)
		eq(o.drops[1].count, 4, "trimmed to what fits under the cap")
		eq(book.value, 150, "the book is at the cap")
		local after = MobCredit.resolveKill(book, lootMob(1, "cloth", 6), 30, ItemDb, always, mobsConfig)
		eq(#after.drops, 0, "nothing more once the cap is reached")
		check(after.capped, "reported as capped")
		local pricey = MobCredit.newBook()
		pricey.value = 140
		eq(
			#MobCredit.resolveKill(pricey, lootMob(1, "old_coin", 1), 30, ItemDb, always, mobsConfig).drops,
			0,
			"a 25 coin item no longer fits"
		)
	end)

	test("mob loot: a kill within 10 seconds of spawning drops nothing", function()
		local book = MobCredit.newBook()
		local mob = lootMob(1, "cloth", 1)
		eq(#MobCredit.resolveKill(book, mob, 0, ItemDb, always, mobsConfig).drops, 0, "instant kill")
		eq(#MobCredit.resolveKill(book, mob, 9.99, ItemDb, always, mobsConfig).drops, 0, "9.99 s")
		eq(book.lootKills, 0, "spawn-camped kills do not use the allowance")
		eq(#MobCredit.resolveKill(book, mob, 10, ItemDb, always, mobsConfig).drops, 1, "10 s drops")
	end)

	test("mob loot: a drop is reserved for its owner for 10 seconds, then anyone may take it", function()
		local c = mobsConfig
		check(MobCredit.mayTake(7, 7, 100, 100, c), "the owner can take it at once")
		check(not MobCredit.mayTake(7, 8, 100, 109, c), "another player is refused at 9 s")
		check(not MobCredit.mayTake(7, 8, 100, 109.99, c), "and just under 10 s")
		check(MobCredit.mayTake(7, 8, 100, 111, c), "another player may take it at 11 s")
		check(MobCredit.mayTake(7, 8, 100, 110, c), "exactly at 10 s")
		check(MobCredit.mayTake(nil, 8, nil, 0, c), "a pickup with no owner is open (map loot)")
		check(not MobCredit.mayTake(7, 8, nil, 1e9, c), "an owned pickup with no timestamp is never opened by accident")
		check(MobCredit.expired(160, 160) and not MobCredit.expired(160, 159.9), "pickups expire at ExpiresAt")
		check(not MobCredit.expired(nil, 1e9), "map loot never expires")
		eq(mobsConfig.PickupLifetime, 60, "mob pickups last a minute")
	end)

	test("mob loot: a stolen item comes back exactly once, and an escaped thief drops nothing", function()
		local store: { [number]: any } =
			{ [41] = { drop = { item = "cloth", count = 1 } }, [42] = { drop = { item = "battery", count = 1 } } }
		local first = MobCredit.takeCarried(store, 41)
		eq(first.drop.item, "cloth", "the dying thief drops its item")
		eq(MobCredit.takeCarried(store, 41), nil, "a second kill event drops nothing more")
		eq(MobCredit.takeCarried(store, 99), nil, "a mob that stole nothing drops nothing extra")
		check(store[42] ~= nil, "a thief that escaped (never killed) keeps the item: nothing is created for it")
		local book = MobCredit.newBook()
		check(MobCredit.recordSteal(book, mobsConfig), "first steal")
		check(MobCredit.recordSteal(book, mobsConfig), "second steal")
		check(not MobCredit.recordSteal(book, mobsConfig), "no third steal in one raid")
		eq(book.steals, 2, "capped at StealCapPerRaid")
	end)

	test("mob loot: more than 25 kills in a raid raises one log-only mob_farm flag", function()
		local book = MobCredit.newBook()
		local flags, firstFlag = 0, 0
		for i = 1, 60 do
			local o = MobCredit.resolveKill(book, lootMob(1, "cloth", 1), 30, ItemDb, always, mobsConfig)
			if o.farmFlag then
				flags += 1
				firstFlag = if firstFlag == 0 then i else firstFlag
			end
		end
		eq(flags, 1, "raised once")
		eq(firstFlag, 26, "on the 26th kill, not the 25th")
		check(book.flagged, "remembered for the rest of the raid")
		eq(MobCredit.newBook().kills, 0, "a new raid starts clean")
		local src = fs.readFile(GAME .. "/shared/src/server/MobLoot.luau")
		check(string.find(src, 'AntiCheat.flag(owner, "mob_farm"', 1, true) ~= nil, "MobLoot raises the soft flag")
		check(
			not string.find(src, "Kick", 1, true) and not string.find(src, "Ban", 1, true),
			"never a kick or ban (D19)"
		)
	end)

	test("mob loot: Melee wears a weapon once per mob hit; mob kills are never drive-offs", function()
		local melee = fs.readFile(GAME .. "/shared/src/server/Melee.luau")
		local _, wears = string.gsub(melee, "Combat%.wear%(", "")
		eq(wears, 1, "one wear call serves killer and mob hits")
		local _, hits = string.gsub(melee, "%.takeHit%(%{ damage = stats", "")
		eq(hits, 2, "one takeHit call per target kind, then the shared wear path")
		check(string.find(melee, "MobRuntime.list()", 1, true) ~= nil, "mobs are swing targets")
		check(string.find(melee, "isAlive()", 1, true) ~= nil, "only living mobs")
		check(
			string.find(melee, "return { hit = true, mob = mob, killed = r.killed, broke = broke }", 1, true) ~= nil,
			"SwingResult carries mob and killed, and no result"
		)
		check(string.find(melee, '"weapon_hit"', 1, true) ~= nil, "weapon_hit plays")
		check(string.find(melee, "WeaponAffix.stats", 1, true) ~= nil, "swings use scaled instance stats")
		check(
			string.find(melee, "gear.durability = Combat.wear", 1, true) ~= nil,
			"durability is stored on the instance"
		)
		for _, attribute in { "WeaponUid", "WeaponLevel", "WeaponRarity" } do
			check(string.find(melee, '"' .. attribute .. '"', 1, true) ~= nil, "publishes " .. attribute)
		end
		check(string.find(melee, "raid.gear", 1, true) ~= nil, "server resolves and removes raid gear instances")
		local raid = fs.readFile(GAME .. "/shared/src/server/RaidManager.luau")
		local _, bumps = string.gsub(raid, "driveOffs %+= 1", "")
		eq(bumps, 1, "driveOffs has one writer")
		local retreat = string.find(raid, "swing.result.retreated", 1, true)
		local bump = string.find(raid, "driveOffs += 1", 1, true)
		local mobBranch = string.find(raid, "elseif swing and swing.mob and swing.killed", 1, true)
		check(
			retreat and bump and mobBranch and retreat < bump and bump < mobBranch,
			"the mob branch is separate and after the drive-off"
		)
		check(string.find(raid, "MobLoot.onKill(swing.mob)", 1, true) ~= nil, "a kill goes to MobLoot")
		check(string.find(raid, "MobCredit.mayTake(", 1, true) ~= nil, "onPickup honours the owner reserve")
		check(string.find(raid, 'Analytics.log(credited, "mob_kill"', 1, true) ~= nil, "mob_kill is logged")
		check(string.find(raid, 'Analytics.log(victim, "mob_steal"', 1, true) ~= nil, "mob_steal is logged")
		local spawner = fs.readFile(GAME .. "/shared/src/server/LootSpawner.luau")
		for _, attr in { "OwnerUserId", "CreatedAt", "ExpiresAt" } do
			check(string.find(spawner, '"' .. attr .. '"', 1, true) ~= nil, "pickup attribute " .. attr)
		end
	end)

	test("mob loot: analytics events carry only the map and the mob id", function()
		local Events = loadModule(SHARED .. "AnalyticsEvents.luau")
		for _, name in { "mob_kill", "mob_steal" } do
			local event = Events.catalogue[name]
			check(event ~= nil, name .. " is in the catalogue")
			local keys = {}
			for key in event.fields do
				table.insert(keys, key)
			end
			table.sort(keys)
			eq(table.concat(keys, ","), "map,mob", name .. " fields")
			check(Events.validate(name, event.sample) ~= nil, name .. " sample validates")
			check(
				Events.validate(name, { map = "slasher_town", mob = "gremlin", player = "x" }) == nil,
				name .. " rejects extra fields"
			)
			check(
				Events.validate(name, { map = "slasher_town", mob = "anything goes" }) == nil,
				name .. " rejects free text"
			)
		end
		for _, id in { "gremlin", "hollowed", "thornling", "glimmer", "prospector_husk", "dust_coyote" } do
			check(Events.validate("mob_kill", { map = "forest_cabin", mob = id }) ~= nil, id .. " is a known mob")
		end
	end)

	test("mob loot: mob income stays within 15% of raid loot and moves no tier more than a day", function()
		local base = EconomySim.run(econData, ECON_PLAYERS, 30)
		local withMobs = EconomySim.run(econData, ECON_PLAYERS, 30, true)
		local rows = EconomySim.compareMobs(base, withMobs)
		eq(#rows, 3, "one row per archetype")
		local crossedAny = false
		for _, r in rows do
			check(r.mobValuePerRaid > 0, r.id .. ": mobs add some loot")
			check(r.mobShare <= 0.15, `{r.id}: mob loot is {math.floor(r.mobShare * 100)}% of raid loot (limit 15%)`)
			check(
				r.earlierDays <= 1,
				`{r.id}: a tier or offer is reached {r.earlierDays} days earlier with mobs (limit 1)`
			)
			crossedAny = crossedAny or r.crossed > 0
			check(r.coinsPerRaidMobs >= r.coinsPerRaidBase, r.id .. ": mobs never reduce income")
		end
		-- OT-514: a row that newly crosses to most players in the 30-player run is rechecked at
		-- the documented size (docs/economy.md: 300 players per archetype, 30 days). The larger
		-- run must have no crossing for any archetype and keep the same share and pace limits.
		-- No row is skipped or exempted.
		if crossedAny then
			local bigBase = EconomySim.run(econData, 300, 30)
			local bigMobs = EconomySim.run(econData, 300, 30, true)
			local big = EconomySim.compareMobs(bigBase, bigMobs)
			eq(#big, 3, "300 players: one row per archetype")
			for _, r in big do
				eq(r.crossed, 0, r.id .. ": no tier or offer that most players miss without mobs is reached with them")
				check(
					r.mobShare <= 0.15,
					`{r.id}: 300 players: mob loot is {math.floor(r.mobShare * 100)}% (limit 15%)`
				)
				check(r.earlierDays <= 1, `{r.id}: 300 players: reached {r.earlierDays} days earlier (limit 1)`)
			end
		end
		-- the same hard ceiling the doc promises: 150 coins of value per raid per player
		for _, a in withMobs.archetypes do
			check(a.mobValuePerRaid <= mobsConfig.LootValueCap, a.id .. ": mob loot per raid is under the value cap")
		end
		-- no epic or legendary can come from a mob in the simulated tables
		for _, map in econData.maps do
			for _, entry in map.mobMix do
				for _, row in entry.mob.loot.table.entries do
					local rarity = ItemDb.get(row.item).rarity
					check(rarity == "common" or rarity == "uncommon", `{entry.mob.id}: {row.item} is {rarity}`)
				end
			end
		end
	end)

	-- Client boot ------------------------------------------------------------------------------
	-- Live bug (Dec 4): Device called UserInputService:GetPlatform(), which only Roblox's own
	-- scripts may call. It threw on load, and every module that requires Device (HubHud,
	-- RaidHud, LoadingScreen, MobileControls...) failed with it: no hub menus, no raid HUD.

	-- Engine methods a game script can never call (they throw "lacking capability RobloxScript").
	local ROBLOX_SCRIPT_ONLY = { "GetPlatform" }

	test("no game script calls a RobloxScript-only engine method", function()
		local files: { string } = {}
		scan(GAME .. "/shared/src", files)
		scan(GAME .. "/places", files)
		for _, path in files do
			local src = fs.readFile(path)
			for lineNo, line in string.split(src, "\n") do
				local code = string.gsub(line, "%-%-.*$", "")
				for _, method in ROBLOX_SCRIPT_ONLY do
					check(
						not string.find(code, ":%s*" .. method .. "%s*%("),
						`{path}:{lineNo} calls {method}(), which game scripts cannot call (RobloxScript only)`
					)
				end
			end
		end
	end)

	-- A tiny fake client: services are stubs whose unknown members are no-op functions or
	-- signals; a RobloxScript-only method throws like the real engine. require() of
	-- Shared:WaitForChild(x) / script.Parent.x loads the module file.
	local function fakeClient(profile: { touch: boolean, keyboard: boolean, gamepad: boolean, buttonA: string })
		local loaded: { [string]: any } = {}
		local env: { [string]: any }
		local function stub(name: string, fields: { [string]: any }?): any
			local t = fields or {}
			return setmetatable(t, {
				__index = function(_, k)
					for _, m in ROBLOX_SCRIPT_ONLY do
						if k == m then
							return function()
								error(`The current thread cannot call '{m}' (lacking capability RobloxScript)`)
							end
						end
					end
					if type(k) == "string" and (string.sub(k, -7) == "Changed" or k == "OnClientEvent") then
						return stub(name .. "." .. k, { Connect = function() end })
					end
					return function()
						return stub(name .. "." .. tostring(k))
					end
				end,
			})
		end
		local function moduleRef(path: string): any
			return { __module = path }
		end
		local function folder(dir: string): any
			return setmetatable({
				WaitForChild = function(_, n)
					return moduleRef(dir .. n .. ".luau")
				end,
			}, {
				__index = function(_, n)
					return moduleRef(dir .. n .. ".luau")
				end,
			})
		end
		local services = {
			UserInputService = stub("UserInputService", {
				TouchEnabled = profile.touch,
				KeyboardEnabled = profile.keyboard,
				GamepadEnabled = profile.gamepad,
				GetStringForKeyCode = function()
					return profile.buttonA
				end,
			}),
			GuiService = stub("GuiService", {
				IsTenFootInterface = function()
					return false
				end,
			}),
			ReplicatedStorage = stub("ReplicatedStorage", {
				WaitForChild = function()
					return folder(SHARED)
				end,
			}),
		}
		local function load(path: string): any
			if loaded[path] == nil then
				local scriptRef = { Parent = folder(string.match(path, "^(.*/)") :: string) }
				local e: { [string]: any } = table.clone(env)
				e.script = scriptRef
				loaded[path] = luau.load(fs.readFile(path), { debugName = path, environment = e })()
			end
			return loaded[path]
		end
		env = table.clone(buildEnv)
		env.game = {
			GetService = function(_, n)
				return services[n] or stub(n)
			end,
		}
		env.workspace = stub("workspace")
		env.require = function(ref: any)
			return load(ref.__module)
		end
		return load
	end

	test("client Device loads on a phone and a PlayStation even though GetPlatform throws", function()
		local phone = fakeClient({ touch = true, keyboard = false, gamepad = false, buttonA = "ButtonA" })
		local device = phone(GAME .. "/shared/src/client/Device.luau")
		eq(device.style, "xbox", "phone glyph style")
		eq(device.mode, "touch", "phone starts in touch mode")
		local ps = fakeClient({ touch = false, keyboard = false, gamepad = true, buttonA = "ButtonCross" })
		eq(ps(GAME .. "/shared/src/client/Device.luau").style, "playstation", "PlayStation glyphs")
	end)

	test("every built place: requires resolve and nothing cycles (tools/require_graph.luau)", function()
		local which = process.exec("rojo", { "--version" })
		if not which.ok then
			print("       note: rojo not installed, require graph skipped")
			return
		end
		local r = process.exec("lune", { "run", GAME .. "/tools/require_graph.luau" })
		check(r.ok, "require graph failed:\n" .. r.stdout .. r.stderr)
	end)

	test("every built place: no buried spawns, loot, extracts or prompts (tools/clip_scan.luau)", function()
		local r = process.exec("lune", { "run", GAME .. "/tools/clip_scan.luau" })
		check(
			r.ok,
			"clip scan found errors (run: lune run games/extract/tools/clip_scan.luau --verbose):\n"
				.. r.stdout
				.. r.stderr
		)
	end)

	-- Killer knockout rules (OT-056; docs/killer-knockout.md, D31). Pure module + Config only.

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.MobCredit = MobCredit
end
