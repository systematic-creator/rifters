-- Tests: OT-044 convergence ritual
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local Evolution = _ExtractTestCtx.Evolution
	local EvolutionConfig = _ExtractTestCtx.EvolutionConfig
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local MapList = _ExtractTestCtx.MapList
	local SHARED = _ExtractTestCtx.SHARED
	local Stash = _ExtractTestCtx.Stash
	local Strings = _ExtractTestCtx.Strings
	local UiTheme = _ExtractTestCtx.UiTheme
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local seeded = _ExtractTestCtx.seeded
	local test = _ExtractTestCtx.test

	-- Convergence ritual loop (OT-044): HubEvolution's pure pieces, loaded with stub services.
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
		return loadModule(GAME .. "/shared/src/server/HubEvolution.luau", env)
	end

	local function readyForRitual(): any
		local p = Stash.defaultProfile(EvolutionConfig)
		Evolution.start(p, true, 10)
		for _, map in MapList do
			p.hub.evolution.chapters.three_fronts[map.id] = true
		end
		p.hub.evolution.chapters.hold_the_line = 8
		p.hub.evolution.chapters.tribute = true
		return p
	end

	test("Convergence pillars light open evoFactions at the evolution stage; stubs stay dark", function()
		local HubEvolution = loadHubEvolution()
		local evoFactions = {
			{ id = "horror", status = "open" },
			{ id = "western", status = "open" },
			{ id = "scifi", status = "stub" },
		}
		local lit = HubEvolution.litPillars(evoFactions, { horror = 4, western = 3, scifi = 5 }, 4)
		eq(lit.horror, true, "at the threshold")
		eq(lit.western, false, "below the threshold")
		eq(lit.scifi, false, "a stub stays dark at any stage")
		eq(HubEvolution.litPillars(evoFactions, {}, 4).horror, false, "a missing island is dark")
	end)

	test("Convergence ring count: finished players help only while someone still qualifies", function()
		local HubEvolution = loadHubEvolution()
		eq(HubEvolution.chargeCount(1, 1), 2, "a finished helper adds to the count")
		eq(HubEvolution.chargeCount(0, 3), 0, "finished players alone do not charge")
		eq(HubEvolution.chargeCount(2, 0), 2, "qualifying players count")
	end)

	test("Convergence ritual states and the charge reset after completion", function()
		local HubEvolution = loadHubEvolution()
		local config = table.clone(EvolutionConfig)
		config.GameId = 0 -- live rules: two players
		local ritual = { progress = 0, brokenFor = 0 }
		local _, _, label = HubEvolution.ritualTick(ritual, 1, 2, false, false, config)
		eq(label, "idle", "not ready")
		_, _, label = HubEvolution.ritualTick(ritual, 1, 1, true, false, config)
		eq(label, "paused", "one player is not enough in the live game")
		_, _, label = HubEvolution.ritualTick(ritual, 1, 2, true, false, config)
		eq(label, "charging", "two players charge")
		local surges, complete = {}, false
		for _ = 1, config.RitualSeconds do
			local s
			ritual, s, label, complete = HubEvolution.ritualTick(ritual, 1, 2, true, false, config)
			for _, v in s do
				table.insert(surges, v)
			end
			if complete then
				break
			end
		end
		check(complete, "45 s of two players completes the ritual")
		eq(label, "complete", "completion state")
		eq(#surges, 3, "three surges")
		eq(ritual.progress, 0, "the charge resets for the next ritual")
		_, _, label = HubEvolution.ritualTick(ritual, 1, 0, true, true, config)
		eq(label, "complete", "an evolved server with nobody charging shows complete")
		config.GameId = Config.Hub.Evolution.DevGameId
		_, _, label = HubEvolution.ritualTick(ritual, 1, 1, true, true, config)
		eq(label, "charging", "Dev: one player charges")
	end)

	test("Convergence: a second player can finish their own ritual after the server evolves", function()
		local HubEvolution = loadHubEvolution()
		local config = table.clone(EvolutionConfig)
		config.GameId = 0
		local evoFactions = { { id = "horror", status = "open" } }
		local first, partner, late = readyForRitual(), readyForRitual(), readyForRitual()
		local function ritualRun(qualifying: { any }, helpers: number, evolved: boolean): boolean
			local ritual = { progress = 0, brokenFor = 0 }
			for _ = 1, config.RitualSeconds + 5 do
				local count = HubEvolution.chargeCount(#qualifying, helpers)
				local complete
				ritual, _, _, complete = HubEvolution.ritualTick(ritual, 1, count, true, evolved, config)
				if complete then
					for _, p in qualifying do
						check(
							Evolution.complete(p, ItemDb, seeded(7), config, evoFactions, 100),
							"reward on completion"
						)
					end
					return true
				end
			end
			return false
		end
		check(ritualRun({ first, partner }, 0, false), "the first ritual completes and evolves the server")
		eq(Evolution.view(first, MapList, config).state, "done", "first player done")
		check(Evolution.view(late, MapList, config).ritualOpen, "the late player's ritual is still open")
		check(not ritualRun({ late }, 0, true), "alone in the live game the late player cannot charge")
		check(ritualRun({ late }, 1, true), "with a finished helper the late player finishes after the evolve")
		eq(Evolution.view(late, MapList, config).state, "done", "late player done")
		eq(late.factions.horror.cpTotal, 150, "late player gets their own CP reward")
		eq(first.factions.horror.cpTotal, 150, "the helper is not paid twice")
		check(not Evolution.complete(first, ItemDb, seeded(7), config, evoFactions, 101), "no double reward")
	end)

	test("Convergence hub.evolution strings are all in the localization CSV", function()
		local csv = fs.readFile(GAME .. "/docs/localization-en.csv")
		local n = 0
		for key in Strings.en do
			if string.sub(key, 1, 14) == "hub.evolution." then
				n += 1
				check(string.find(csv, "\n" .. key .. ",", 1, true) ~= nil, key .. " is in the CSV")
			end
		end
		check(n >= 17, "every hub.evolution key was checked")
	end)

	test("OT-062 shared UI components keep the phone-first contract", function()
		check(UiTheme.Components.PanelPadding == 12, "panels use 12px padding")
		eq(UiTheme.Components.Tab, 44, "tabs meet touch target")
		eq(UiTheme.Components.ToggleWidth, 48, "toggle width")
		eq(UiTheme.Components.ToggleHeight, 28, "toggle height")
		local ui = fs.readFile(GAME .. "/shared/src/client/Ui.luau")
		for _, component in { "function Ui.chip", "function Ui.tab", "function Ui.toggle" } do
			check(string.find(ui, component, 1, true) ~= nil, component .. " exists")
		end
		for _, file in { "HubHud", "FactionPanel", "SettingsPanel", "Guide" } do
			local src = fs.readFile(`{GAME}/shared/src/client/{file}.luau`)
			check(not string.find(src, "Color3.fromRGB", 1, true), `{file} uses shared palette tokens`)
			check(
				not string.find(src, "TextScaled = true", 1, true),
				`{file} delegates text constraints to shared helpers`
			)
		end
		local loading = fs.readFile(GAME .. "/shared/src/client/LoadingScreen.luau")
		check(string.find(loading, "UiTheme", 1, true) ~= nil, "LoadingScreen uses shared theme tokens")
		check(string.find(loading, "UITextSizeConstraint", 1, true) ~= nil, "LoadingScreen constrains scaled text")
	end)
end
