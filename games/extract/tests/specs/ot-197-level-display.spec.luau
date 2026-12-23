-- Tests: OT-197, the level display (LevelDisplay; docs/enemy_levels.md section 2): the band
-- text, the status word and colour, the "(Lv N)" suffix, the contract band and where it is shown.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local MapList = _ExtractTestCtx.MapList
	local SHARED = _ExtractTestCtx.SHARED
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-197 level display")

	local SERVER = GAME .. "/shared/src/server/"
	local mods: { [string]: any } = { Config = Config, MapList = MapList }
	local env = table.clone(buildEnv)
	env.script = {
		Parent = {
			Config = "Config",
			LevelBands = "LevelBands",
			ManifestSchema = "ManifestSchema",
			MapList = "MapList",
			UiTheme = "UiTheme",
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
	mods.UiTheme = loadModule(SHARED .. "UiTheme.luau", env)
	mods.LevelBands = loadModule(SHARED .. "LevelBands.luau", env)
	mods.ManifestSchema = loadModule(SHARED .. "ManifestSchema.luau", env)
	mods.EnemyLevel = loadModule(SHARED .. "EnemyLevel.luau", env)
	local LD = loadModule(SHARED .. "LevelDisplay.luau", env)
	local RT = loadModule(SERVER .. "RewardTaper.luau", env)
	local P = mods.UiTheme.Palette
	local band = { min = 1, max = 8 }

	local function same(a: { number }?, b: { number }, msg: string)
		check(a ~= nil and a[1] == b[1] and a[2] == b[2] and a[3] == b[3], msg)
	end

	test("ot-197: the band text and the recommended band", function()
		eq(LD.bandText(band), "Lv 1 to 8", "a band")
		eq(LD.bandText({ min = 5, max = 5 }), "Lv 5", "a one-level band")
		eq(LD.recText({ min = 7, max = 16 }), "Rec. Lv 7 to 16", "on a contract")
	end)

	test("ot-197: the status word and colour below, inside and above a band", function()
		local s, word, color = LD.status(0 + 1, { min = 3, max = 8 })
		eq(s, "under", "below the band")
		eq(word, "Under-levelled", "under word")
		same(color, P.Warn, "under is amber")
		s, word, color = LD.status(3, { min = 3, max = 8 })
		eq(s, "in_range", "the band's first level is in range")
		eq(word, "In range", "in range word")
		same(color, P.Go, "in range is Go")
		s, word = LD.status(8, { min = 3, max = 8 })
		eq(word, "In range", "the band's last level is in range")
		s, word, color = LD.status(9, { min = 3, max = 8 })
		eq(s, "outgrown", "above the band")
		eq(word, "Outgrown", "outgrown word")
		same(color, P.TextDim, "outgrown is grey")
		eq(LD.status(nil, band), nil, "no level known: no status")
		eq(LD.status(2.5, band), nil, "not a whole level: no status")
	end)

	test("ot-197: no status is ever red", function()
		for status, c in LD.Colors do
			check(not (c[1] == P.Danger[1] and c[2] == P.Danger[2] and c[3] == P.Danger[3]), status .. " is not Danger")
		end
		local source = fs.readFile(SHARED .. "LevelDisplay.luau")
		check(string.find(source, "Palette.Danger", 1, true) == nil, "LevelDisplay never uses Danger")
	end)

	test("ot-197: the warning chip only outside the band", function()
		eq(LD.chip(4, band), nil, "in range: no chip")
		eq(LD.chip(nil, band), nil, "unknown level: no chip")
		local word, color = LD.chip(12, band)
		eq(word, "Outgrown", "above: outgrown")
		same(color, P.TextDim, "grey")
		word = LD.chip(1, { min = 7, max = 16 })
		eq(word, "Under-levelled", "below: under-levelled")
	end)

	test("ot-197: the (Lv N) suffix and the chase banner", function()
		eq(LD.suffix(6), " (Lv 6)", "a level")
		eq(LD.suffix(nil), "", "no level: no tag")
		eq(LD.suffix(0), "", "level 0: no tag")
		eq(LD.chaseText("The Masked Slasher", 6), "The Masked Slasher (Lv 6) is chasing you!", "banner")
		eq(LD.chaseText("The Trapper", nil), "The Trapper is chasing you!", "banner before a level")
	end)

	test("ot-197: a contract's band is the band its reward is tapered by", function()
		local cases = {
			{ scope = { maps = { "slasher_town" } } },
			{ scope = { genre = "western" } },
			{ scope = { genre = "nothing_here" } },
			{ scope = { maps = { "dust_creek" } }, levelBand = { 7, 16 } },
		}
		local folder = SHARED .. "Quests/contracts/"
		for _, name in fs.readDir(folder) do
			local pool = loadModule(folder .. name)
			for _, c in pool.contracts or {} do
				table.insert(cases, c)
			end
		end
		check(#cases > 10, "the pools have contracts")
		for _, c in cases do
			local a, b = LD.contractBand(c, MapList), RT.contractBand(c, MapList)
			check(a.min == b.min and a.max == b.max, `{c.id or "case"}: {a.min}-{a.max} vs {b.min}-{b.max}`)
		end
		local own = LD.contractBand({ scope = { genre = "horror" }, levelBand = { 7, 16 } }, MapList)
		eq(LD.bandText(own), "Lv 7 to 16", "a contract's own band wins")
	end)

	test("ot-197: the band is shown at the gateways, Drop Select, the board, the tracker and the chase", function()
		local function has(path: string, needle: string)
			check(string.find(fs.readFile(GAME .. path), needle, 1, true) ~= nil, path .. ": " .. needle)
		end
		has("/places/hub/src/server/HubWorld.luau", "LevelDisplay.bandText(band)")
		has("/shared/src/server/HubServer.luau", "pcall(paintLevels, player, Stash.level(profile.xp))")
		has("/shared/src/client/DropSelect.luau", "bandNoteFor(state.mapId)")
		has("/shared/src/client/ContractBoard.luau", "LevelDisplay.recText(band)")
		has("/shared/src/client/QuestTracker.luau", "recOf = recOf")
		has("/shared/src/client/RaidHud.luau", "LevelDisplay.chaseText(")
	end)
end
