-- Tests: OT-224 player-facing renames (Credits, Rifters, Ashfall Union, Rustline)
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule

	local function ot224Tests()
		local test = _ExtractTestCtx.test
		local Strings = loadModule(SHARED .. "Strings.luau")
		local src = SHARED:gsub("shared/$", "")

		test("OT-224: the game title is Rifters; the internal id stays extract", function()
			eq(Config.GameName, "Rifters", "GameName")
			local loading = fs.readFile(src .. "client/LoadingScreen.luau")
			check(not string.find(loading, "EXTRACT  /", 1, true), "loading screen no longer says EXTRACT")
			check(string.find(loading, "RIFTERS  /", 1, true) ~= nil, "loading screen says RIFTERS")
		end)

		test("OT-224: no string table says Rust Riders, Sundown Flats or Scrapline", function()
			for key, text in Strings.en do
				check(not string.find(text, "Rust Riders", 1, true), key .. " still says Rust Riders")
				check(not string.find(text, "Sundown Flats", 1, true), key .. " still says Sundown Flats")
				check(not string.find(text, "Scrapline", 1, true), key .. " still says Scrapline")
			end
			-- placeholders (ids) are unchanged
			check(
				string.find(Strings.en["hub.evolution.tribute_confirm"], "{coins}", 1, true) ~= nil,
				"{coins} placeholder kept"
			)
		end)

		test("OT-224: player-facing messages say Credits and ids are unchanged", function()
			local messages = {
				"server/HubServer.luau",
				"server/RaidManager.luau",
				"server/KillerLoot.luau",
				"shared/Faction.luau",
				"shared/Evolution.luau",
				"client/ContractBoard.luau",
				"client/FactionPanel.luau",
			}
			for _, rel in messages do
				local text = fs.readFile(src .. rel)
				check(not string.find(text, "Not enough coins", 1, true), rel .. ": Not enough coins")
				check(not string.find(text, " coins of loot", 1, true), rel .. ": coins of loot")
				check(not string.find(text, "} coins", 1, true), rel .. ": {n} coins")
			end
			check(
				string.find(fs.readFile(src .. "shared/Stash.luau"), "coins: number", 1, true) ~= nil,
				"profile field coins kept"
			)
			check(
				string.find(fs.readFile(src .. "shared/Factions/western.luau"), 'id = "western"', 1, true) ~= nil,
				"western id kept"
			)
			check(
				string.find(fs.readFile(src .. "shared/Factions/postapoc.luau"), 'id = "postapoc"', 1, true) ~= nil,
				"postapoc id kept"
			)
		end)
	end
	ot224Tests()
end
