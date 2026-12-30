-- Tests: OT-447 the Convergence ritual tells a lone player that it needs two players
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	local Config = _ExtractTestCtx.Config
	local Evolution = _ExtractTestCtx.Evolution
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

	local SERVER = GAME .. "/shared/src/server/"
	-- HubEvolution's pure pieces, loaded with stub services as the OT-044 spec loads them
	local function loadHubEvolution(): any
		local folder = {}
		function folder.WaitForChild(_, name: string): any
			return if name == "Framework" or name == "Shared" then folder else name
		end
		local deps = {
			Config = Config,
			Evolution = Evolution,
			FactionRegistry = {
				all = function()
					return {}
				end,
			},
			ItemDb = ItemDb,
			MapList = MapList,
			RemoteArgs = loadModule(SHARED .. "RemoteArgs.luau"),
			AntiCheat = {},
			HubServer = {},
			ProfileStore = {},
			Remotes = {},
			Zones = {},
		}
		local env = table.clone(buildEnv)
		env.script = {
			Parent = {
				AntiCheat = "AntiCheat",
				HubServer = "HubServer",
				ProfileStore = "ProfileStore",
				Remotes = "Remotes",
				Zones = "Zones",
			},
		}
		env.game = {
			GameId = 0,
			GetService = function(_, _name: string)
				return folder
			end,
		}
		env.workspace = {}
		env.require = function(name: string): any
			return deps[name] or error("HubEvolution requires an unknown module " .. tostring(name))
		end
		return loadModule(SERVER .. "HubEvolution.luau", env)
	end

	local H = loadHubEvolution()
	local alice, bob = { name = "alice" }, { name = "bob" }

	test("OT-447 a lone player is told once that the ritual needs another player", function()
		local told = {}
		local first = H.ritualWaitNotices(told, { alice }, 1, true, 2)
		eq(#first, 1, "one player with minimum 2: the notice")
		eq(first[1], alice, "to that player")
		for second = 1, 10 do
			eq(#H.ritualWaitNotices(told, { alice }, 1, true, 2), 0, `staying alone: no repeat (second {second})`)
		end
		eq(#H.ritualWaitNotices(told, {}, 0, true, 2), 0, "the ring empties")
		local again = H.ritualWaitNotices(told, { alice }, 1, true, 2)
		eq(#again, 1, "leaving and returning: the notice again")
		eq(again[1], alice, "to the returning player")
	end)

	test("OT-447 two players, a minimum of 1 and a ritual that is not ready never show it", function()
		local told = {}
		eq(#H.ritualWaitNotices(told, { alice, bob }, 2, true, 2), 0, "two players: charging, no notice")
		eq(#H.ritualWaitNotices(told, { alice }, 2, true, 2), 0, "a finished helper makes two: no notice")
		eq(#H.ritualWaitNotices(told, { alice }, 1, true, 1), 0, "minimum 1 (Dev): never")
		eq(#H.ritualWaitNotices(told, { alice }, 1, false, 2), 0, "not ready: never")
		eq(#H.ritualWaitNotices(told, { alice }, 1, false, 0), 0, "a bad minimum: never")
		eq(next(told), nil, "nobody is remembered as told")
	end)

	test("OT-447 charging resets the notice, and each waiting player is told once", function()
		local told = {}
		eq(#H.ritualWaitNotices(told, { alice }, 1, true, 2), 1, "alice waits")
		eq(#H.ritualWaitNotices(told, { alice, bob }, 2, true, 2), 0, "bob joins: it charges")
		eq(#H.ritualWaitNotices(told, { alice }, 1, true, 2), 1, "bob leaves: alice is told again")
		-- a minimum of 3: two waiting players are each told once
		local three = {}
		eq(#H.ritualWaitNotices(three, { alice }, 1, true, 3), 1, "alice waits for two more")
		local joined = H.ritualWaitNotices(three, { alice, bob }, 2, true, 3)
		eq(#joined, 1, "bob joins and is told")
		eq(joined[1], bob, "only bob")
		eq(#H.ritualWaitNotices(three, { alice, bob }, 2, true, 3), 0, "no repeat for either")
		eq(#H.ritualWaitNotices(three, { alice }, 1, true, 3), 0, "bob leaves: alice was already told")
		eq(#H.ritualWaitNotices(three, { alice, bob }, 2, true, 3), 1, "bob returns: told again")
	end)

	test("OT-447 the notice text and its wiring", function()
		eq(
			H.ritualWaitText(2),
			"The Convergence ritual needs two players. Waiting for someone to join.",
			"the two-player text"
		)
		eq(H.ritualWaitText(3), "The Convergence ritual needs 3 players. Waiting for someone to join.", "3")
		local src = fs.readFile(SERVER .. "HubEvolution.luau")
		check(
			string.find(
				src,
				"H" .. "ubEvolution.ritualWaitNotices(waitTold, players, charging, ready, minPlayers)",
				1,
				true
			) ~= nil,
			"the ritual loop asks for the notices once a second"
		)
		check(
			string.find(src, "message(player, HubEvolution.ritualWaitText(minPlayers))", 1, true) ~= nil,
			"and sends them"
		)
		check(
			string.find(src, "local minPlayers = Evolution.minRitualPlayers(config,", 1, true) ~= nil,
			"with the minimum from Evolution.minRitualPlayers"
		)
		-- the ritual itself is unchanged: one player with minimum 2 still pauses
		local cfg = table.clone(Config)
		local _, _, label = H.ritualTick({ progress = 0, brokenFor = 0 }, 1, 1, true, false, cfg)
		check(label ~= "charging", "a lone player does not charge")
	end)
end
