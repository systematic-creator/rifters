-- Tests: localization
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local LightingPresets = _ExtractTestCtx.LightingPresets
	local LootTables = _ExtractTestCtx.LootTables
	local MAPS_DIR = _ExtractTestCtx.MAPS_DIR
	local ManifestSchema = _ExtractTestCtx.ManifestSchema
	local MapList = _ExtractTestCtx.MapList
	local Markers = _ExtractTestCtx.Markers
	local SHARED = _ExtractTestCtx.SHARED
	local Sounds = _ExtractTestCtx.Sounds
	local Weapons = _ExtractTestCtx.Weapons
	local Weighted = _ExtractTestCtx.Weighted
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local factions = _ExtractTestCtx.factions
	local fs = _ExtractTestCtx.fs
	local killerIds = _ExtractTestCtx.killerIds
	local loadModule = _ExtractTestCtx.loadModule
	local luau = _ExtractTestCtx.luau
	local mapDirs = _ExtractTestCtx.mapDirs
	local roblox = _ExtractTestCtx.roblox
	local seeded = _ExtractTestCtx.seeded
	local test = _ExtractTestCtx.test

	print("localization")

	local Strings = loadModule(SHARED .. "Strings.luau")
	local StringsCsv =
		luau.load(fs.readFile(GAME .. "/tools/strings_csv.luau"), { debugName = "strings_csv" })("module")
	local STRING_MAX = 120

	test("Strings: keys are unique, dotted and lowercase; placeholders are identifiers; lengths capped", function()
		-- duplicates: a Luau table literal silently keeps the last one, so read the source
		local src = fs.readFile(SHARED .. "Strings.luau")
		local seenKeys = {}
		for key in string.gmatch(src, '%[%"([^"]+)%"%]%s*=%s*"') do
			check(not seenKeys[key], "duplicate key " .. key)
			seenKeys[key] = true
		end
		local n = 0
		for key, text in Strings.en do
			n += 1
			check(seenKeys[key], key .. " found in the source")
			check(string.match(key, "^[a-z0-9_]+%.[a-z0-9_]+[%.a-z0-9_]*$") ~= nil, "key format: " .. key)
			check(not string.find(key, "%.%.") and not string.find(key, "%.$"), "key format: " .. key)
			check(type(text) == "string" and #text > 0, key .. " is a non-empty string")
			check(utf8.len(text) ~= nil and (utf8.len(text) :: number) < STRING_MAX, key .. " is under 120 characters")
			for inner in string.gmatch(text, "{([^}]*)}") do
				check(
					string.match(inner, "^[%a_][%w_]*$") ~= nil,
					`{key}: placeholder \{{inner}\} is not an identifier`
				)
			end
			check(not string.find(string.gsub(text, "{[%a_][%w_]*}", ""), "[{}]"), key .. ": stray brace")
		end
		check(n >= 10, "the settings strings are there: " .. n)
		for id, tbl in Strings.locales do
			for key in tbl do
				check(Strings.en[key] ~= nil, `{id}: {key} has no English source`)
			end
		end
	end)

	test("Strings.get: fallback order and placeholder substitution", function()
		eq(Strings.get("settings.title"), "Settings", "English")
		eq(Strings.get("no.such_key"), "no.such_key", "unknown key falls back to the key")
		Strings.locales.xx = { ["settings.title"] = "Réglages" }
		eq(Strings.get("settings.title", nil, "xx"), "Réglages", "the locale's own string")
		eq(Strings.get("settings.on", nil, "xx"), "On", "missing in the locale: English")
		eq(Strings.get("settings.on", nil, "zz"), "On", "unknown locale: English")
		eq(Strings.get("nope.key", nil, "xx"), "nope.key", "missing everywhere: the key")
		Strings.setLocale("xx")
		eq(Strings.locale(), "xx", "setLocale")
		eq(Strings.get("settings.title"), "Réglages", "current locale used by default")
		Strings.setLocale("zz")
		eq(Strings.locale(), "en", "an unknown locale falls back to English")
		Strings.locales.xx = nil
		eq(Strings.get("settings.scale_value", { name = "HUD", percent = 125 }), "HUD 125%", "two args")
		eq(Strings.format("{a} and {a}", { a = 1 }), "1 and 1", "a repeated placeholder")
		eq(Strings.format("{a} {b}", { a = "x" }), "x {b}", "a missing arg stays visible")
		eq(Strings.format("{a} {b}"), "{a} {b}", "no args at all")
		eq(Strings.format("{a}", { a = "%1" }), "%1", "args are not patterns")
		eq(Strings.format("100%", { a = 1 }), "100%", "a literal percent")
	end)

	test("Strings.localeFor: Roblox locale ids", function()
		eq(Strings.localeFor("en-us"), "en", "en-us")
		eq(Strings.localeFor("EN-GB"), "en", "case-insensitive")
		eq(Strings.localeFor("pt-br"), "en", "no Portuguese yet: English")
		eq(Strings.localeFor(""), "en", "empty")
		eq(Strings.localeFor(nil), "en", "nil")
		Strings.locales["pt-br"] = {}
		Strings.locales.de = {}
		eq(Strings.localeFor("pt-br"), "pt-br", "an exact table wins")
		eq(Strings.localeFor("de-de"), "de", "then the language part")
		Strings.locales["pt-br"] = nil
		Strings.locales.de = nil
	end)

	test("Strings: the settings panel shows the same text as before OT-030", function()
		local before = {
			["settings.title"] = "Settings",
			["settings.close"] = "X",
			["settings.decrease"] = "-",
			["settings.increase"] = "+",
			["settings.button_scale"] = "Buttons",
			["settings.hud_scale"] = "HUD",
			["settings.left_handed"] = "Left-handed",
			["settings.haptics"] = "Vibration",
			["settings.show_hints"] = "Button hints",
			["settings.on"] = "On",
			["settings.off"] = "Off",
			["settings.restart_tutorial"] = "Restart tutorial",
			["settings.open"] = "⚙",
		}
		for key, text in before do
			eq(Strings.get(key), text, key)
		end
		-- the old label was `{text} {math.floor(scale * 100 + 0.5)}%`
		eq(Strings.get("settings.scale_value", { name = "Buttons", percent = 75 }), "Buttons 75%", "stepper label")
		local panel = fs.readFile(GAME .. "/shared/src/client/SettingsPanel.luau")
		for key in string.gmatch(panel, 'Strings%.get%("([^"]+)"') do
			check(Strings.en[key] ~= nil, "SettingsPanel uses an unknown key " .. key)
		end
	end)

	test("strings_csv: every key, Roblox columns, and the committed CSV is current", function()
		local csv = StringsCsv.build(Strings)
		local lines = string.split(csv, "\n")
		eq(lines[1], "Key,Source,Context,Example,en", "Roblox localization table header")
		for key in Strings.en do
			check(string.find(csv, "\n" .. key .. ",", 1, true) ~= nil, "CSV has " .. key)
		end
		eq(StringsCsv.field('say "hi", now'), '"say ""hi"", now"', "quotes and commas are escaped")
		eq(StringsCsv.field("plain"), "plain", "plain field")
		check(StringsCsv.build(Strings) == csv, "deterministic")
		eq(
			fs.readFile(GAME .. "/docs/localization-en.csv"),
			csv,
			"docs/localization-en.csv is up to date (re-run the tool)"
		)
	end)

	-- Touch icon art is checked in and uploaded; TouchIcons holds the Roblox image IDs.
	test("touch icons cover exactly the six bound raid actions and their PNGs", function()
		local TouchIcons = loadModule(SHARED .. "TouchIcons.luau")
		local hud = fs.readFile(GAME .. "/shared/src/client/RaidHud.luau")
		local expected = {
			EX_Swing = "hit.png",
			EX_Sprint = "run.png",
			EX_Flashlight = "light.png",
			EX_Interact = "use.png",
			EX_Drop = "drop.png",
			EX_Bag = "bag.png",
		}
		for action, file in expected do
			local entry = assert(TouchIcons.icons[action], "missing touch icon: " .. action)
			check(entry.file == file, "wrong PNG for " .. action)
			local quoted = '%s*%(%s*"' .. action .. '"'
			check(
				string.find(hud, "%f[%w]bind" .. quoted) ~= nil or string.find(hud, ":BindAction" .. quoted) ~= nil,
				action .. " not bound in RaidHud"
			)
			check(type(entry.id) == "number" and entry.id > 0 and entry.id % 1 == 0, "image ID for " .. action)
			local png = fs.readFile(GAME .. "/art/touch-icons/" .. entry.file)
			check(string.sub(png, 1, 8) == string.char(137, 80, 78, 71, 13, 10, 26, 10), entry.file .. " is not a PNG")
		end
		for action in TouchIcons.icons do
			check(expected[action] ~= nil, "unexpected touch icon: " .. action)
		end
	end)

	test("touch icon URLs require a finite, positive integer", function()
		local TouchIcons = loadModule(SHARED .. "TouchIcons.luau")
		local icon = TouchIcons.icons.EX_Swing
		local original = icon.id
		check(TouchIcons.imageFor("EX_Unknown") == nil, "unmapped actions should not have an image")
		check(
			TouchIcons.imageFor("EX_Swing") == string.format("rbxassetid://%.0f", original),
			"uploaded ID is formatted"
		)
		icon.id = nil
		check(TouchIcons.imageFor("EX_Swing") == nil, "unset IDs should not have an image")
		for _, badId in { 0, -42, 1.5, "42", false, math.huge, 0 / 0 } do
			icon.id = badId
			check(TouchIcons.imageFor("EX_Swing") == nil, "invalid ID produced a URL: " .. tostring(badId))
		end
		-- Synthetic number for formatting only; never submitted to Roblox.
		icon.id = 42
		check(TouchIcons.imageFor("EX_Swing") == "rbxassetid://42", "positive integer ID was not formatted")
		icon.id = 12345678901234
		check(
			TouchIcons.imageFor("EX_Swing") == "rbxassetid://12345678901234",
			"long integer ID must not use scientific notation"
		)
		icon.id = original
	end)

	test("loading tips are unique, short, place-aware and cover the catalogue", function()
		local LoadingTips = loadModule(SHARED .. "LoadingTips.luau")
		local allowed = { hub = true, raid = true }
		for _, mapId in mapDirs do
			allowed[mapId] = true
		end
		check(#LoadingTips.tips >= 25, "loading tips catalogue should have at least 25 entries")
		local covered: { [string]: boolean } = {}
		for _, place in { "hub", "raid", table.unpack(mapDirs) } do
			for seed = -60, 60 do
				local picked = LoadingTips.pick(place, seed)
				eq(picked, LoadingTips.pick(place, seed), "loading tip choice is deterministic")
				local match = false
				for _, tip in LoadingTips.tips do
					if picked == tip.text then
						match = tip.place == nil
							or tip.place == place
							or (tip.place == "raid" and place ~= "hub")
							or (place == "slasher_town" and tip.place == "forest_cabin")
						break
					end
				end
				check(match, "loading tip had a mismatched place tag")
				covered[picked] = true
			end
		end
		local unique: { [string]: boolean } = {}
		local raidTips = loadModule(SHARED .. "Tutorial.luau").RaidTips
		for _, tip in LoadingTips.tips do
			check(type(tip.text) == "string" and #tip.text > 0 and #tip.text < 100, "bad loading tip length")
			check(not unique[tip.text], "duplicate loading tip: " .. tip.text)
			unique[tip.text] = true
			check(tip.place == nil or allowed[tip.place] == true, "unknown loading tip place")
			check(covered[tip.text], "unreachable loading tip: " .. tip.text)
			for _, raidTip in raidTips do
				check(tip.text ~= raidTip.body, "loading tip repeats raid tutorial copy")
			end
		end
	end)

	test("loading cards match manifests and every client place starts the screen once", function()
		local LoadingTips = loadModule(SHARED .. "LoadingTips.luau")
		local function hasStart(path: string, expected: string)
			local src = fs.readFile(path)
			local _, total = string.gsub(src, "LoadingScreen%.start%s*%(", "")
			eq(total, 1, path .. ": exactly one loading screen start call")
			local place = string.match(src, 'LoadingScreen%.start%s*%(%s*"([%w_]+)"')
			eq(place, expected, path .. ": loading place kind")
		end
		hasStart(GAME .. "/places/hub/src/client/Main.client.luau", "hub")
		for _, mapId in mapDirs do
			local path = MAPS_DIR .. "/" .. mapId
			local manifest = loadModule(path .. "/src/map/Manifest.luau")
			local card = assert(LoadingTips.mapCards[mapId], "missing loading card for " .. mapId)
			check(type(manifest.name) == "string" and #manifest.name > 0, "missing map name")
			check(type(manifest.description) == "string" and #manifest.description > 0, "missing map description")
			eq(card.name, manifest.name, "fallback card name for " .. mapId)
			eq(card.description, manifest.description, "card description for " .. mapId)
			hasStart(path .. "/src/client/Main.client.luau", mapId)
		end
	end)

	test("analytics accepts only catalogue keys with finite, bounded values", function()
		local Events = loadModule(SHARED .. "AnalyticsEvents.luau")
		eq(Events.validate("unknown", {}), nil, "unknown event")
		eq(Events.validate(string.rep("a", Events.maxString + 1), {}), nil, "overlong event name")
		eq(Events.validate("raid_start", setmetatable({ map = "forest_cabin" }, {})), nil, "metatable")
		eq(Events.validate("raid_start", "forest_cabin"), nil, "payload must be a plain table")
		for name, spec in Events.catalogue do
			local clean = assert(Events.validate(name, spec.sample), name .. " sample rejected")
			check(clean ~= spec.sample, name .. " returns a fresh instance")
			eq(Events.validate(name, {}), nil, name .. " empty record")
			local rogue: { [string]: any } = table.clone(spec.sample)
			rogue.user_id = 123
			eq(Events.validate(name, rogue), nil, name .. " extra identifier")
			rogue.user_id = nil
			rogue.chat = "test text"
			eq(Events.validate(name, rogue), nil, name .. " extra free text")
			for key, rule in spec.fields do
				check(rule.kind == "enum" or rule.kind == "integer", name .. " has a free-text field")
				local sample = spec.sample[key]
				eq(clean[key], sample, name .. " clean value is unchanged")
				local payload: { [string]: any } = table.clone(spec.sample)
				payload[key] = nil
				eq(Events.validate(name, payload), nil, name .. " missing " .. key)
				payload[key] = {}
				eq(Events.validate(name, payload), nil, name .. " nested value")
				if rule.kind == "enum" then
					for value in rule.values do
						check(#value <= Events.maxString, "enum values must be short")
					end
					payload[key] = "not_in_enum"
					eq(Events.validate(name, payload), nil, name .. " must reject a non-enum value")
					payload[key] = string.rep("x", Events.maxString + 1)
					eq(Events.validate(name, payload), nil, name .. " must reject a long value")
				else
					for _, invalid in { rule.min - 1, rule.max + 1, rule.min + 0.5, 0 / 0, math.huge, "1" } do
						payload[key] = invalid
						eq(Events.validate(name, payload), nil, name .. " invalid " .. key)
					end
				end
			end
		end
	end)

	test("analytics gameplay calls use only catalogue events", function()
		local Events = loadModule(SHARED .. "AnalyticsEvents.luau")
		local used: { [string]: boolean } = {}
		for _, file in { "RaidManager.luau", "HubServer.luau", "Onboarding.luau", "QuestService.luau" } do
			local src = fs.readFile(GAME .. "/shared/src/server/" .. file)
			local calls = 0
			for line in string.gmatch(src, "[^\r\n]+") do
				if string.find(line, "Analytics.log(", 1, true) then
					local name = assert(
						string.match(line, 'Analytics%.log%([^,]+, "([a-z_]+)", .+%)$'),
						file .. " must keep a literal event and a one-line call"
					)
					check(Events.catalogue[name] ~= nil, file .. " references an unknown analytics event")
					used[name] = true
					calls += 1
				end
			end
			check(calls > 0, file .. " missing analytics wiring")
		end
		for name in Events.catalogue do
			check(used[name], name .. " is in the catalogue but not wired")
		end
	end)

	test("analytics sink fails open and caps attempts per player in a rolling minute", function()
		local Events = loadModule(SHARED .. "AnalyticsEvents.luau")
		local now = 0
		local calls = {}
		local serviceAvailable = true
		local service: any = {
			LogCustomEvent = function(_, ...)
				table.insert(calls, { kind = "custom", args = table.pack(...) })
			end,
			LogEconomyEvent = function(_, ...)
				table.insert(calls, { kind = "economy", args = table.pack(...) })
			end,
			LogFunnelStepEvent = function(_, ...)
				table.insert(calls, { kind = "funnel", args = table.pack(...) })
			end,
		}
		local storage = {
			WaitForChild = function()
				return {
					WaitForChild = function(_, key)
						return key
					end,
				}
			end,
		}
		local function sink(studio: boolean)
			local services = {
				ReplicatedStorage = storage,
				RunService = {
					IsStudio = function()
						return studio
					end,
				},
			}
			return loadModule(GAME .. "/shared/src/server/Analytics.luau", {
				game = {
					GetService = function(_, name)
						if name == "AnalyticsService" then
							assert(serviceAvailable, "analytics unavailable")
							return service
						end
						return services[name]
					end,
				},
				require = function()
					return Events
				end,
				Enum = roblox.Enum,
				os = {
					clock = function()
						return now
					end,
				},
				task = {
					defer = function(fn)
						fn()
					end,
				},
			})
		end
		local Analytics = sink(false)
		local player, second = { Parent = true }, { Parent = true }
		sink(true).log(player, "raid_start", Events.catalogue.raid_start.sample)
		eq(#calls, 0, "Studio makes no requests")
		Analytics.log(player, "raid_start", { map = "forest_cabin", chat = "test" })
		eq(#calls, 0, "invalid payload never reaches native service")
		for _ = 1, 20 do
			Analytics.log(player, "raid_start", Events.catalogue.raid_start.sample)
		end
		now = 59.99
		Analytics.log(player, "raid_start", Events.catalogue.raid_start.sample)
		eq(#calls, 20, "21st event in the rolling window is dropped")
		Analytics.log(second, "shop_buy", Events.catalogue.shop_buy.sample)
		eq(#calls, 21, "second player has an independent allowance")
		local buy = calls[21].args
		eq(calls[21].kind, "economy", "purchase is a native economy event")
		eq(buy[2], roblox.Enum.AnalyticsEconomyFlowType.Sink, "purchase sink")
		eq(buy[4], 30, "purchase amount")
		eq(buy[5], 42, "genuine ending balance")
		now = 60
		Analytics.log(player, "tutorial_step", Events.catalogue.tutorial_step.sample)
		eq(#calls, 22, "allowance expires after a full minute")
		eq(calls[22].kind, "funnel", "tutorial uses native funnel")
		eq(calls[22].args[3], nil, "no session identifier")
		eq(calls[22].args[4], 4, "deploy board is fourth step")
		service.LogCustomEvent = nil
		Analytics.log(player, "raid_start", Events.catalogue.raid_start.sample)
		serviceAvailable = false
		Analytics.log(player, "raid_start", Events.catalogue.raid_start.sample)
		eq(#calls, 22, "missing method or service cannot disrupt gameplay")
	end)

	test("procedural mob sounds have valid entries and small Ogg assets", function()
		local expected = {
			mob_hit = false,
			mob_death = false,
			mob_step_light = false,
			mob_step_heavy = false,
			mob_gremlin_chitter = true,
			mob_gremlin_squeal = false,
			mob_hollowed_mutter = true,
			mob_hollowed_groan = false,
			mob_thorn_creak = false,
			mob_thorn_dart = false,
			mob_wisp_hum = true,
			mob_wisp_pop = false,
			mob_husk_clank = false,
			mob_husk_grunt = false,
			mob_coyote_yip = false,
			mob_coyote_growl = false,
		}
		local dir = GAME .. "/art/sfx/"
		local files: { [string]: boolean } = {}
		for _, name in fs.readDir(dir) do
			files[name] = true
		end
		for name, looped in expected do
			local entry = assert(Sounds[name], name .. ": missing sound entry")
			eq(entry.name, "Extract SFX " .. name .. " (procedural)", name .. ": display name")
			eq(entry.category, "mob", name .. ": mob category")
			eq(entry.looped, looped, name .. ": looping flag")
			check(type(entry.use) == "string" and #entry.use > 0, name .. ": needs a use")
			check(type(entry.volume) == "number" and entry.volume >= 0.3 and entry.volume <= 0.8, name .. ": volume")
			local file = name .. ".ogg"
			check(files[file], file .. " is missing")
			local audio = fs.readFile(dir .. file)
			check(#audio <= 150000 and string.sub(audio, 1, 4) == "OggS", file .. ": must be a small Ogg file")
		end
	end)

	test("mobs: each registered data module is valid and uses its filename", function()
		local Schema = loadModule(SHARED .. "MobSchema.luau")
		local dir = SHARED .. "Mobs/"
		local files, dependencies =
			{}, {
				MobSchema = Schema,
				Config = Config,
				ItemDb = ItemDb,
				Sounds = Sounds,
				Weapons = Weapons,
			}
		for _, file in fs.readDir(dir) do
			if string.sub(file, -5) ~= ".luau" then
				continue
			end
			local name = string.sub(file, 1, -6)
			local mob = loadModule(dir .. file)
			local valid, problems = Schema.validate(mob, ItemDb, Sounds, Weapons, Config, Schema.BehaviorTypes)
			check(valid, table.concat(problems, "; "))
			eq(mob.id, name, "filename")
			table.insert(files, {
				Name = name,
				IsA = function(_, class)
					return class == "ModuleScript"
				end,
				data = mob,
			})
		end
		-- Also check the runtime refuses a malformed module, not just the validator.
		table.insert(files, {
			Name = "invalid",
			IsA = function(_, class)
				return class == "ModuleScript"
			end,
			data = {},
		})
		local fakeShared = setmetatable({
			WaitForChild = function(_, name)
				if name == "Mobs" then
					return {
						GetChildren = function()
							return files
						end,
					}
				end
				return nil
			end,
		}, { __index = dependencies })
		local warnings = {}
		local env = table.clone(buildEnv)
		env.script = { Parent = fakeShared }
		env.pcall = pcall
		env.require = function(mod)
			return if mod.data then mod.data else mod
		end
		env.warn = function(msg)
			table.insert(warnings, msg)
		end
		local registry = loadModule(SHARED .. "MobRegistry.luau", env)
		eq(#registry.all() + 1, #files, "skips invalid modules")
		eq(#warnings, 1, "warns about invalid modules")
		eq(registry.get("training_dummy").spawn.weight, 0, "fixture excluded from spawning")
		eq(registry.get("invalid"), nil, "invalid data not registered")
		check(table.find(registry.ids(), "training_dummy") ~= nil, "dummy id present")
	end)

	test("mobs: schema rejects unsafe balance, malformed records and unknown references", function()
		local Schema = loadModule(SHARED .. "MobSchema.luau")
		local cases = {
			{
				"health",
				function(m)
					m.stats.health = 120
				end,
			},
			{
				"health",
				function(m)
					m.stats.health = 14
				end,
			},
			{
				"damage",
				function(m)
					m.attacks[1].damage = 12
				end,
			},
			{
				"damage",
				function(m)
					m.attacks[1].damage = 0 / 0
				end,
			},
			{
				"windup",
				function(m)
					m.attacks[1].windup = 0.2
				end,
			},
			{
				"cooldown",
				function(m)
					m.attacks[1].cooldown = 1
				end,
			},
			{
				"chaseSpeed",
				function(m)
					m.stats.chaseSpeed = 18
				end,
			},
			{
				"fleeSpeed",
				function(m)
					m.stats.fleeSpeed = 18
				end,
			},
			{
				"chaseSpeed",
				function(m)
					m.stats.health = 70
					m.stats.chaseSpeed = 12
				end,
			},
			{
				".kind",
				function(m)
					m.attacks[1].kind = "lunge"
				end,
			},
			{
				"effect.kind",
				function(m)
					m.attacks[1].effect = { kind = "poison" }
				end,
			},
			{
				"effect",
				function(m)
					m.attacks[1].effect = { kind = "slow", factor = 0.2, seconds = 1 }
				end,
			},
			{
				"effect",
				function(m)
					m.attacks[1].effect = { kind = "slow", factor = 0.6, seconds = 2.1 }
				end,
			},
			{
				"effect.studs",
				function(m)
					m.attacks[1].effect = { kind = "knockback", studs = 14.1 }
				end,
			},
			{
				"effect.seconds",
				function(m)
					m.attacks[1].effect = { kind = "drain_battery", seconds = 31 }
				end,
			},
			{
				"rarity",
				function(m)
					m.loot.table.entries[1].item = "gemstone"
				end,
			},
			{
				"rarity",
				function(m)
					m.loot.table.entries[1].item = "strange_idol"
				end,
			},
			{
				"2%",
				function(m)
					m.loot.table.entries[1].item = "gold_watch"
				end,
			},
			{
				"2%",
				function(m)
					m.loot.table.entries = {
						{ item = "cloth", weight = 98 },
						{ item = "gold_watch", weight = 1 },
						{ item = "data_drive", weight = 1 },
					}
				end,
			},
			{
				"expected value",
				function(m)
					m.loot.table.entries[1].max = 15
				end,
			},
			{
				"alert.radius",
				function(m)
					m.noise = { alert = { radius = 40, cooldown = 20 } }
				end,
			},
			{
				"alert.cooldown",
				function(m)
					m.noise = { alert = { radius = 15, cooldown = 14 } }
				end,
			},
			{
				"look.height",
				function(m)
					m.look.height = 9
				end,
			},
			{
				"look.extras",
				function(m)
					m.look.extras = { "unlisted" }
				end,
			},
			{
				"sounds",
				function(m)
					m.sounds.attack = "not_registered"
				end,
			},
			{
				"behavior.type",
				function(m)
					m.behavior.type = "unsupported"
				end,
			},
			{
				"spawn.respawn",
				function(m)
					m.spawn.respawn = { 120, 70 }
				end,
			},
			{
				"pack",
				function(m)
					m.pack = { min = 5, max = 3, tether = 25 }
				end,
			},
		}
		for _, case in cases do
			local mob = loadModule(SHARED .. "Mobs/training_dummy.luau")
			case[2](mob)
			local ok, errs = Schema.validate(mob, ItemDb, Sounds, Weapons, Config, Schema.BehaviorTypes)
			check(not ok and string.find(table.concat(errs, "; "), case[1], 1, true) ~= nil, "expected " .. case[1])
		end
		local mob = loadModule(SHARED .. "Mobs/training_dummy.luau")
		mob.stats.health = 60
		local ok, errs =
			Schema.validate(mob, ItemDb, Sounds, { crowbar = { damage = 10 } }, Config, Schema.BehaviorTypes)
		check(not ok and string.find(table.concat(errs), "crowbar", 1, true) ~= nil, "weapon-relative cap")
		local localConfig = table.clone(Config)
		localConfig.SprintSpeed = 7
		ok = Schema.validate(mob, ItemDb, Sounds, Weapons, localConfig, Schema.BehaviorTypes)
		check(not ok, "cannot match the configured sprint speed")
		mob.loot.table.entries = { { item = "cloth", weight = 98 }, { item = "gold_watch", weight = 2 } }
		check(
			Schema.validate(mob, ItemDb, Sounds, Weapons, Config, Schema.BehaviorTypes),
			"exact rare boundary is legal"
		)
	end)

	test("mobs: exact config, clamps, steals, alert interval and deterministic drops", function()
		local env = table.clone(buildEnv)
		env.script = { Parent = { Weighted = "Weighted" } }
		env.require = function(name)
			eq(name, "Weighted", "pure loot dependency")
			return Weighted
		end
		local Rules = loadModule(SHARED .. "MobRules.luau", env)
		local mob = loadModule(SHARED .. "Mobs/training_dummy.luau")
		local c = Config.Mobs
		local expected = {
			PlayerHealthFloor = 15,
			MaxAttackersPerTarget = 3,
			LootKillCap = 10,
			LootDecay = 0.9,
			LootDecayFloor = 0.25,
			LootValueCap = 150,
			NoDropIfKilledWithin = 10,
			OwnerReserveSeconds = 10,
			PickupLifetime = 60,
			StealCapPerRaid = 2,
			FarmFlagKills = 25,
			StepSeconds = 0.2,
			DormantRadius = 120,
			DespawnRadius = 150,
			DespawnSeconds = 20,
			PathBudgetPerSecond = 3,
			PathNearRadius = 60,
			AlertMaxRadius = 25,
			AlertMinCooldown = 15,
			SpawnClearRadius = 40,
			MarkerCooldown = 90,
			MaxAlive = 20,
			MaxAliveDefault = 14,
			MaxPartsPerMob = 18,
			MaxExpectedDropValue = 30,
			MaxLightRange = 16, -- OT-091
			MaxLightBrightness = 1.5,
			MaxLitMobs = 6,
		}
		for k, v in expected do
			eq(c[k], v, k)
		end
		for k in c do
			check(expected[k] ~= nil, "unexpected config key " .. k)
		end
		local health = 100
		for _ = 1, 100 do
			health -= Rules.clampDamage(health, 8, c.PlayerHealthFloor)
		end
		eq(health, 15, "floor")
		eq(Rules.clampDamage(8, 6, 15), 0, "already below floor")
		eq(Rules.clampDamage(90, -5, 15), 0, "no healing")
		check(Rules.attackersAllowed(2, 3) and not Rules.attackersAllowed(3, 3), "attacker cap")
		eq(Rules.hitsToKill(mob, Weapons.crowbar), 2, "rounds up hits")
		eq(
			Rules.respawnDelay(mob, function()
				return 0.5
			end),
			95,
			"respawn midpoint"
		)
		check(Rules.stealEligible("cloth", ItemDb, nil, 1, c), "common item")
		check(not Rules.stealEligible("cloth", ItemDb, "cloth", 1, c), "equipped item")
		check(not Rules.stealEligible("cloth", ItemDb, nil, 2, c), "steal cap")
		check(not Rules.stealEligible("crowbar", ItemDb, nil, 0, c), "weapon")
		check(not Rules.stealEligible("gold_watch", ItemDb, nil, 0, c), "rare")
		check(not Rules.stealEligible("missing", ItemDb, nil, 0, c), "unknown item")
		check(
			Rules.alertAllowed(nil, 0, c) and not Rules.alertAllowed(10, 24.9, c) and Rules.alertAllowed(10, 25, c),
			"alert clock"
		)
		eq(Rules.lootChance(0.5, 0, c), 0.5, "base chance")
		eq(Rules.lootChance(0.5, 2, c), 0.5 * 0.9 ^ 2, "decay")
		eq(Rules.lootChance(0.5, 50, c), 0.125, "decay floor")
		mob.loot.chance = 1
		mob.loot.table.entries[1].min = 3
		mob.loot.table.entries[1].max = 3
		local zero = function()
			return 0
		end
		eq(#Rules.dropRoll(mob, 10, 0, 20, ItemDb, zero, c), 0, "kill cap")
		eq(#Rules.dropRoll(mob, 0, 0, 9.99, ItemDb, zero, c), 0, "spawn-camp guard")
		eq(#Rules.dropRoll(mob, 0, 150, 20, ItemDb, zero, c), 0, "spent cap")
		eq(Rules.dropRoll(mob, 0, 142, 10, ItemDb, zero, c)[1].count, 1, "trim to cap")
		eq(#Rules.dropRoll(mob, 0, 146, 10, ItemDb, zero, c), 0, "cannot afford a unit")
		eq(#Rules.dropRoll(mob, 3, 0, 20, ItemDb, function()
			return 0.8
		end, c), 0, "chance diminished")
		local a = Rules.dropRoll(mob, 0, 0, 10, ItemDb, seeded(23), c)
		local b = Rules.dropRoll(mob, 0, 0, 10, ItemDb, seeded(23), c)
		eq(#a, 1, "seeded drop")
		eq(a[1].item, b[1].item, "seeded item")
		eq(a[1].count, b[1].count, "seeded count")
	end)

	test("mobs: spawn checks both caps, pack size, marker timing, distance and line of sight", function()
		local env = table.clone(buildEnv)
		env.script = { Parent = { Weighted = "Weighted" } }
		env.require = function()
			return Weighted
		end
		local Rules = loadModule(SHARED .. "MobRules.luau", env)
		local state = { alive = 12, total = 25, cap = 14, raidTotalCap = 30, count = 2 }
		local marker = { uses = 2, perMarkerMax = 3, lastSpawnAt = 10 }
		local pos = { { distance = 40, inSight = false } }
		local c = Config.Mobs
		check(Rules.spawnAllowed(state, marker, pos, 100, c), "legal boundary")
		local _, reason = Rules.spawnAllowed(state, marker, pos, 99.5, c)
		eq(reason, "marker_cooldown", "marker cooldown")
		pos[1].distance = 39.99
		_, reason = Rules.spawnAllowed(state, marker, pos, 100, c)
		eq(reason, "player_near", "near player")
		pos[1].distance, pos[1].inSight = 90, true
		_, reason = Rules.spawnAllowed(state, marker, pos, 100, c)
		eq(reason, "player_sight", "visible position")
		pos[1].inSight = false
		marker.uses = 3
		_, reason = Rules.spawnAllowed(state, marker, pos, 100, c)
		eq(reason, "marker_uses", "marker uses")
		marker.uses, state.total = 2, 29
		_, reason = Rules.spawnAllowed(state, marker, pos, 100, c)
		eq(reason, "raid_cap", "pack exceeds raid cap")
		state.total, state.alive = 25, 13
		_, reason = Rules.spawnAllowed(state, marker, pos, 100, c)
		eq(reason, "alive_cap", "pack exceeds alive cap")
		state.cap, state.alive = 25, 19
		_, reason = Rules.spawnAllowed(state, marker, pos, 100, c)
		eq(reason, "alive_cap", "absolute cap")
	end)

	test("mobs: brain sees lit players, loses them, leashes, staggers and sleeps", function()
		local Brain = loadModule(SHARED .. "MobBrain.luau", buildEnv)
		local mob = loadModule(SHARED .. "Mobs/training_dummy.luau")
		local b = Brain.new(mob, seeded(50))
		local v = roblox.Vector3
		local p = {
			now = 0,
			pos = v.zero,
			home = v.zero,
			nearestPlayerDistance = 26,
			config = Config.Mobs,
			visible = { { id = 7, pos = v.new(26, 0, 0), dist = 26, lit = false } },
			wanderPoints = { v.new(0, 0, 8) },
		}
		eq(Brain.step(b, p).state, "wander", "unlit target outside aggro")
		p.visible[1].lit = true
		local intent = Brain.step(b, p)
		eq(intent.state, "chase", "lit target acquired")
		eq(intent.targetId, 7, "target id")
		p.visible, p.now = {}, 5.9
		eq(Brain.step(b, p).state, "chase", "briefly chases last sighting")
		p.now = 6
		eq(Brain.step(b, p).state, "wander", "dropped lost target at six seconds")
		p.pos, p.now = v.new(44, 0, 0), 7
		eq(Brain.step(b, p).moveTo, p.home, "returns home past leash")
		p.pos, p.now, p.staggered = p.home, 8, true
		eq(Brain.step(b, p).state, "stagger", "hit staggers")
		p.now, p.staggered = 8.39, false
		eq(Brain.step(b, p).state, "stagger", "stagger holds for 0.4")
		p.now = 8.41
		eq(Brain.step(b, p).state, "wander", "stagger ends")
		p.nearestPlayerDistance = 121
		eq(Brain.step(b, p).state, "dormant", "out of range")
		p.nearestPlayerDistance = 120
		eq(Brain.step(b, p).state, "wander", "wakes at the boundary")
	end)

	test("mobs: attack is a single pulse after windup, canceled by stagger; behavior can steer", function()
		local Brain = loadModule(SHARED .. "MobBrain.luau", buildEnv)
		local mob = loadModule(SHARED .. "Mobs/training_dummy.luau")
		local b = Brain.new(mob, seeded(10))
		local v = roblox.Vector3
		local p = {
			now = 0,
			pos = v.zero,
			home = v.zero,
			nearestPlayerDistance = 2,
			config = Config.Mobs,
			visible = { { id = 8, pos = v.new(2, 0, 0), dist = 2, lit = false } },
		}
		local i = Brain.step(b, p)
		eq(i.state, "attack", "windup phase")
		eq(i.attack, nil, "no early attack")
		p.now = 0.81
		eq(Brain.step(b, p).attack.id, "slow_grab", "impact pulse")
		p.now = 1
		eq(Brain.step(b, p).attack, nil, "recovery does not strike again")
		p.now = 2
		eq(Brain.step(b, p).state, "chase", "cooldown holds")
		p.now = 4
		Brain.step(b, p)
		p.now, p.staggered = 4.3, true
		eq(Brain.step(b, p).attack, nil, "interrupts attack")
		p.now, p.staggered = 4.82, false
		i = Brain.step(b, p, function(_, _, intention, params)
			eq(params, mob.behavior.params, "behavior gets its own params")
			intention.state = "flee"
			return intention
		end)
		eq(i.state, "flee", "behavior can choose a different state")
		eq(i.attack, nil, "interrupted attack did not fire")
	end)

	test("mob manifests: optional, bounded, known ids and no unknown keys", function()
		local mp = GAME .. "/places/maps/forest_cabin/src/map/Manifest.luau"
		local function validate(block, ids)
			local m = loadModule(mp)
			m.mobs = block
			return ManifestSchema.validate(m, ItemDb, LootTables, LightingPresets, killerIds, Sounds, ids)
		end
		local function block()
			return {
				cap = 14,
				raidTotalCap = 30,
				respawnSeconds = { 30, 60 },
				spawns = { { mob = "dummy", weight = 0 } },
			}
		end
		check(validate(nil), "legacy six-argument manifest")
		check(validate(block()), "optional id list preserves old callers")
		check(validate(block(), { "dummy" }), "known mob and zero weight")
		local cases = {
			{
				"expected table",
				function()
					return false
				end,
			},
			{
				"mobs.cap",
				function(b)
					b.cap = 30
				end,
			},
			{
				"mobs.cap",
				function(b)
					b.cap = 4.5
				end,
			},
			{
				"mobs.raidTotalCap",
				function(b)
					b.raidTotalCap = 81
				end,
			},
			{
				"respawnSeconds",
				function(b)
					b.respawnSeconds = { 19, 25 }
				end,
			},
			{
				"respawnSeconds",
				function(b)
					b.respawnSeconds = { 40, 30 }
				end,
			},
			{
				"respawnSeconds",
				function(b)
					local r: any = { 20, 30 }
					r.other = 1
					b.respawnSeconds = r
				end,
			},
			{
				"unknown key",
				function(b)
					b.unknown = true
				end,
			},
			{
				"unknown entry key",
				function(b)
					b.spawns[1].unknown = true
				end,
			},
			{
				"unknown mob",
				function(b)
					b.spawns[1].mob = "bad"
				end,
			},
			{
				"entry must be a table",
				function(b)
					b.spawns[1] = false
				end,
			},
			{
				"weight",
				function(b)
					b.spawns[1].weight = -1
				end,
			},
			{
				"weight",
				function(b)
					b.spawns[1].weight = math.huge
				end,
			},
			{
				"nonempty",
				function(b)
					b.spawns = {}
				end,
			},
			{
				"array indices",
				function(b)
					b.spawns.extra = { mob = "dummy", weight = 1 }
				end,
			},
			{
				"duplicate mob",
				function(b)
					b.spawns[2] = { mob = "dummy", weight = 1 }
				end,
			},
		}
		for _, row in cases do
			local b = block()
			local returned = row[2](b)
			if returned ~= nil then
				b = returned
			end
			local ok, problems = validate(b, { "dummy" })
			check(not ok and string.find(table.concat(problems, ","), row[1], 1, true), "expected " .. row[1])
		end
	end)

	test("map loader collects, hides and preserves optional mob markers", function()
		local world = roblox.Instance.new("Folder")
		local env = table.clone(buildEnv)
		env.workspace = world
		env.game = {
			GetService = function()
				return {
					WaitForChild = function()
						return {
							WaitForChild = function(_, n)
								return n
							end,
						}
					end,
				}
			end,
		}
		env.require = function()
			return Markers
		end
		env.pcall = pcall
		local Loader = loadModule(GAME .. "/shared/src/server/MapLoader.luau", env)
		local function make(parent, tag)
			local p = roblox.Instance.new("Part")
			p:AddTag(tag)
			p.Parent = parent
			return p
		end
		local collected
		local result = Loader.load({ id = "fixture", killers = {} }, function(root)
			make(root, Markers.Tags.RaidSpawn)
			make(root, Markers.Tags.Extract)
			for _ = 1, 4 do
				make(root, Markers.Tags.LootSpawn)
			end
			collected = make(root, Markers.Tags.MobSpawn)
			collected:SetAttribute("Mob", "fixture")
		end)
		eq(#result.mobs, 1, "collected")
		eq(result.mobs[1], collected, "same marker")
		eq(collected:GetAttribute("Mob"), "fixture", "attributes preserved")
		check(
			collected.Anchored and not collected.CanCollide and not collected.CanQuery and not collected.CanTouch,
			"hidden, does not affect physics"
		)
		eq(collected.Transparency, 1, "invisible")
		world:Destroy()
	end)

	test("mob runtime builds four bounded, asset-free primitive rigs", function()
		local env = table.clone(buildEnv)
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
		env.require = function()
			return Config
		end
		local Runtime = loadModule(GAME .. "/shared/src/server/MobRuntime.luau", env)
		local Schema = loadModule(SHARED .. "MobSchema.luau")
		for _, shape in { "biped", "crawler", "quadruped", "orb" } do
			local mob = loadModule(SHARED .. "Mobs/training_dummy.luau")
			mob.look.shape, mob.look.extras = shape, Schema.Extras
			local model = Runtime.buildRig(mob)
			eq(model.PrimaryPart.Name, "HumanoidRootPart", "root part")
			check(model:FindFirstChildOfClass("Humanoid") ~= nil, "humanoid")
			local count, colliders = 0, 0
			for _, inst in model:GetDescendants() do
				check(inst:IsA("Part") or inst:IsA("Motor6D") or inst:IsA("Humanoid"), "asset-free " .. inst.ClassName)
				if inst:IsA("BasePart") then
					count += 1
					if inst.CanCollide then
						colliders += 1
					end
				end
			end
			check(count >= 3 and count <= Config.Mobs.MaxPartsPerMob, shape .. " part cap")
			eq(colliders, 1, "only the narrow root collides")
			model:Destroy()
		end
	end)

	test("mob director: clear and occluded spawn, death and respawn, dormancy and stop", function()
		local clock, visible, active = 0, true, false
		local space = roblox.Instance.new("Folder")
		local character = roblox.Instance.new("Model")
		local v = roblox.Vector3
		local root = roblox.Instance.new("Part")
		root.Name, root.Parent = "HumanoidRootPart", character
		local hum = roblox.Instance.new("Humanoid")
		hum.Health, hum.Parent = 100, character
		local players = { { Character = character } }
		local data = loadModule(SHARED .. "Mobs/training_dummy.luau")
		data.id, data.spawn.weight, data.spawn.perMarkerMax = "fixture", 1, 5
		data.spawn.respawn = { 20, 20 }
		local made = {}
		local function spawn(o)
			local model = roblox.Instance.new("Model")
			local rp = roblox.Instance.new("Part")
			rp.Position, rp.Parent = o.position, model
			model.Parent = o.worldFolder
			model:SetAttribute("MobUid", #made + 1)
			local mob = {
				uid = #made + 1,
				model = model,
				root = rp,
				home = o.position,
				data = o.data,
				humanoid = { MoveTo = function() end },
				dormant = false,
				staggerUntil = -math.huge,
				dead = false,
			}
			mob.isAlive = function()
				return not mob.dead and model.Parent ~= nil
			end
			mob.despawn = function()
				model.Parent = nil
			end
			table.insert(made, mob)
			return mob
		end
		local env = table.clone(buildEnv)
		local pure = table.clone(buildEnv)
		pure.script = { Parent = { Weighted = "Weighted" } }
		pure.require = function()
			return Weighted
		end
		local deps = {
			Config = Config,
			Weighted = Weighted,
			MobRegistry = {
				get = function(id)
					return if id == data.id then data else nil
				end,
			},
			MobRules = loadModule(SHARED .. "MobRules.luau", pure),
			MobBrain = loadModule(SHARED .. "MobBrain.luau", buildEnv),
			MobRuntime = { spawn = spawn, stepEffects = function() end },
		}
		env.game = {
			GetService = function()
				local shared = {
					WaitForChild = function(_, k)
						return k
					end,
				}
				return {
					WaitForChild = function()
						return shared
					end,
				}
			end,
		}
		env.require = function(key)
			return deps[key]
		end
		env.RaycastParams = {
			new = function()
				return {}
			end,
		}
		env.script = { Parent = { MobRuntime = "MobRuntime" } }
		env.os = os
		local Director = loadModule(GAME .. "/shared/src/server/MobDirector.luau", env)
		local marker = roblox.Instance.new("Part")
		marker.Position = v.new(66, 0, 0)
		local context = {
			manifest = {
				mobs = {
					cap = 2,
					raidTotalCap = 2,
					respawnSeconds = { 20, 20 },
					spawns = { { mob = "fixture", weight = 1 } },
				},
			},
			markers = { mobs = { marker } },
			alivePlayers = function()
				return players
			end,
			worldFolder = space,
			isActive = function()
				return active
			end,
		}
		local hooks = {
			manual = true,
			now = function()
				return clock
			end,
			random = function()
				return 0.5
			end,
			visible = function()
				return visible
			end,
		}
		local empty = Director.start({ manifest = {}, markers = { mobs = { marker } } })
		empty.step()
		eq(empty.stats().total, 0, "legacy manifest has no mob work")
		local director = Director.start(context, hooks)
		director.step()
		eq(director.stats().total, 0, "not before raid")
		active = true
		root.Position = v.new(35, 0, 0)
		director.step()
		eq(director.stats().sightRays, 0, "near player refused before raycast")
		root.Position = v.zero
		director.step()
		eq(director.stats().total, 0, "visible spawn refused")
		eq(director.stats().sightRays, 1, "one ray for a singleton/player")
		visible = false
		director.step()
		eq(director.stats().alive, 1, "half-cap first wave")
		eq(director.stats().total, 1, "budget charged")
		director.step()
		eq(director.stats().steps, 1, "one brain tick")
		made[1].dead = true
		made[1].model:SetAttribute("MobState", "defeated")
		director.step()
		eq(director.stats().alive, 0, "death frees alive budget")
		clock = 89.9
		director.step()
		eq(director.stats().total, 1, "marker cooldown applies to replacement")
		clock = 90
		director.step()
		eq(director.stats().total, 2, "replacement charges the remaining budget")
		root.Position = v.new(500, 0, 0)
		director.step()
		eq(director.stats().steps, 0, "dormant skips brain")
		check(made[2].dormant, "dormant flag")
		clock = 109.9
		director.step()
		eq(director.stats().alive, 1, "despawn timer not reached")
		clock = 110
		director.step()
		eq(director.stats().alive, 0, "distant mob despawns")
		eq(director.stats().total, 2, "despawn never refunds budget")
		director.stop()
		eq(#space:GetChildren(), 0, "stop also removes outstanding death visuals and rigs")
		-- Mobile-budget fixture: a single pack of 14, four players, no per-mob rays.
		data.pack = { min = 14, max = 14, tether = 12 }
		context.manifest.mobs.cap, context.manifest.mobs.raidTotalCap = 14, 14
		players = table.create(4, { Character = character })
		root.Position = v.zero
		local pack = Director.start(context, hooks)
		pack.step()
		eq(pack.stats().alive, 14, "pack spawns together at cap")
		check(pack.stats().sightRays <= 4 * 15, "sight work bounded while creating a pack")
		pack.step()
		eq(pack.stats().steps, 14, "one step per mob at cap")
		eq(pack.stats().sightRays, 0, "no per-mob rays")
		pack.stop()
		eq(#space:GetChildren(), 0, "active pack cleanup")
		space:Destroy()
		character:Destroy()
		marker:Destroy()
	end)

	-- Hub world terrain and layout (OT-035, docs/hub-world.md sections 1, 3 and 10) ---------------
	local HubLayout = loadModule(SHARED .. "HubLayout.luau")
	local HubShape = loadModule(SHARED .. "HubTerrainShape.luau")

	local function dist2(a: any, b: any): number
		return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
	end

	test("hub layout: seven faction islands, bridges and the Beacon as in section 3", function()
		local expected = {
			{ "horror", -172, 6, -231, -86, 0, -108, -142, 6, -188 },
			{ "fantasy", -290, 12, -63, -145, 0, -24, -240, 12, -49 },
			{ "scifi", -290, 12, 93, -145, 0, 54, -240, 12, 79 },
			{ "cartoon", -172, 6, 261, -86, 0, 138, -142, 6, 218 },
			{ "postapoc", 230, 8, -178, 115, 0, -81, 190, 8, -144 },
			{ "western", 300, 14, 15, 150, 0, 15, 248, 14, 15 },
			{ "cyberpunk", 230, 8, 208, 115, 0, 111, 190, 8, 174 },
		}
		eq(#HubLayout.Factions, 7, "seven faction islands")
		eq(#HubLayout.Bridges, 7, "seven bridges")
		for order, e in expected do
			local island = HubLayout.Factions[order]
			eq(island.id, e[1], `order {order} id`)
			eq(island.order, order, `order {order}`)
			check(island.x == e[2] and island.y == e[3] and island.z == e[4], `{e[1]} centre`)
			eq(island.radius, 50, `{e[1]} radius`)
			eq(HubLayout.ByFaction[e[1]], island, `{e[1]} by id`)
			local br = HubLayout.Bridges[order]
			eq(br.faction, e[1], `bridge {order} faction`)
			check(br.from.x == e[5] and br.from.y == e[6] and br.from.z == e[7], `{e[1]} bridge main end`)
			check(br.to.x == e[8] and br.to.y == e[9] and br.to.z == e[10], `{e[1]} bridge island end`)
			-- the centre is on the ring at the table's angle
			local theta = math.rad(HubLayout.FactionTheta[order])
			local rx = HubLayout.RingCentre.x + HubLayout.RingRadius * math.cos(theta)
			local rz = HubLayout.RingCentre.z + HubLayout.RingRadius * math.sin(theta)
			check(math.abs(rx - island.x) < 1.5 and math.abs(rz - island.z) < 1.5, `{e[1]} on the ring at theta`)
		end
		local m = HubLayout.Main
		check(m.x == 0 and m.y == 0 and m.z == 15 and m.radius == 150 and m.flatRadius == 115, "main island")
		check(HubLayout.Beacon.x == 0 and HubLayout.Beacon.y == 0 and HubLayout.Beacon.z == -105, "Beacon position")
		check(HubLayout.Spawn.x == 0 and HubLayout.Spawn.y == 0.5 and HubLayout.Spawn.z == 30, "spawn")
		eq(HubLayout.VoidY, -140, "VoidY")
		eq(Config.Hub.VoidY, HubLayout.VoidY, "Config.Hub.VoidY matches the layout")
		-- every faction has its island by order, open or stub
		for _, f in factions do
			local island = HubLayout.Factions[f.order]
			check(island ~= nil and island.id == f.id, `{f.id} has the island of order {f.order}`)
		end
	end)

	test("hub layout: islands apart, bridges 90-115 studs and under 9 degrees", function()
		local islands = HubLayout.Islands
		eq(#islands, 8, "main plus seven")
		for i = 1, #islands do
			for j = i + 1, #islands do
				local d = dist2(islands[i], islands[j])
				check(d >= 130, `{islands[i].id} - {islands[j].id} {math.floor(d)} studs apart`)
			end
		end
		for _, br in HubLayout.Bridges do
			local span = dist2(br.from, br.to)
			local len = math.sqrt(span * span + (br.to.y - br.from.y) ^ 2)
			check(len >= 90 and len <= 115, `{br.faction} bridge {math.floor(len)} studs`)
			local slope = math.deg(math.atan2(math.abs(br.to.y - br.from.y), span))
			check(slope < 9, `{br.faction} bridge slope {slope}`)
		end
	end)

	test("hub layout: the existing hub stands on the flat area and the Beacon is clear", function()
		local m = HubLayout.Main
		for _, s in HubLayout.Structures do
			check(dist2(s, m) <= m.flatRadius, `{s.name} centre inside the flat radius`)
			eq(HubShape.topY(m, s.x, s.z), 0, `{s.name} centre on flat ground`)
			for _, c in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
				local x, z = s.x + c[1] * s.hx, s.z + c[2] * s.hz
				local top = HubShape.topY(m, x, z)
				check(top ~= nil and math.abs(top) < 0.1, `{s.name} corner ({x}, {z}) flat (top {top})`)
				check(HubShape.materialAt(m, x, -1, z) ~= "Air", `{s.name} corner on solid ground`)
			end
		end
		-- the stalls and the gateways really are where the layout says
		local hubWorld = fs.readFile(GAME .. "/places/hub/src/server/HubWorld.luau")
		check(string.find(hubWorld, "CFrame.new(x, 2, -20)", 1, true) ~= nil, "stalls at z = -20")
		check(string.find(hubWorld, "HubWorld.GatewayZ = -62", 1, true) ~= nil, "gateway thresholds at z = -62")
		check(string.find(hubWorld, "HubWorld.GatewaySpacing = 26", 1, true) ~= nil, "gateways 26 studs apart")
		local booths = fs.readFile(GAME .. "/places/hub/src/server/FactionBooths.luau")
		for _, s in HubLayout.Structures do
			if string.match(s.name, "^Booth") then
				check(
					string.find(booths, `CFrame.new({s.x}, 0, {s.z})`, 1, true) ~= nil,
					`{s.name} slot in FactionBooths`
				)
			end
		end
		check(#MapList <= 4, "the gateway footprint covers up to 4 maps")

		-- the Beacon: 20 studs clear of every booth, pad and board, on flat ground
		local b = HubLayout.Beacon
		for _, s in HubLayout.Structures do
			local dx = math.max(0, math.abs(b.x - s.x) - s.hx)
			local dz = math.max(0, math.abs(b.z - s.z) - s.hz)
			local gap = math.sqrt(dx * dx + dz * dz) - b.radius
			check(gap >= b.clearance, `Beacon {math.floor(gap)} studs from {s.name}`)
		end
		for r = 0, b.radius + b.clearance, 3 do
			for a = 0, 330, 30 do
				local x, z = b.x + r * math.cos(math.rad(a)), b.z + r * math.sin(math.rad(a))
				local top = HubShape.topY(m, x, z)
				check(top ~= nil and math.abs(top) < 0.01, `Beacon ground flat at r {r}, {a} deg (top {top})`)
			end
		end
	end)

	test("hub terrain shape: deterministic, flat centre, bottom below top, solid bridge ends", function()
		local again = loadModule(SHARED .. "HubTerrainShape.luau")
		local m = HubLayout.Main
		for x = -180, 180, 7 do
			for z = -170, 200, 7 do
				local t1, b1 = HubShape.column(m, x, z)
				local t2, b2 = again.column(m, x, z)
				if t1 ~= t2 or b1 ~= b2 then
					check(false, `same output twice at ({x}, {z})`)
					return
				end
				local d = math.sqrt(x * x + (z - 15) ^ 2)
				if d <= 115 then
					if t1 ~= 0 then
						check(false, `topY = 0 at d {d} ({x}, {z}), got {t1}`)
						return
					end
				end
				if t1 then
					if not (b1 and b1 < t1) then
						check(false, `bottom below top at ({x}, {z})`)
						return
					end
					check(t1 <= 7.01, `hills at most +7 at ({x}, {z})`)
					eq(HubShape.materialAt(m, x, t1 - 1, z), "Grass", `grass on top at ({x}, {z})`)
				else
					eq(HubShape.materialAt(m, x, -10, z), "Air", `air outside at ({x}, {z})`)
				end
			end
		end
		eq(HubShape.topY(m, 0, 400), nil, "nothing far away")
		eq(HubShape.inside(m, 0, 15), true, "the centre is inside")
		eq(HubShape.inside(m, 0, 200), false, "beyond the rim is outside")
		-- the centre is deep (the tapered cone) and layered Grass / Ground / Slate-Rock / Basalt
		local bottom = HubShape.bottomY(m, 0, 15) :: number
		check(bottom < -55 and bottom > -95, `centre underside near -75 ({bottom})`)
		eq(HubShape.materialAt(m, 0, -1, 15), "Grass", "grass under the spawn")
		eq(HubShape.materialAt(m, 0, -5, 15), "Ground", "dirt below the grass")
		local deep = HubShape.materialAt(m, 0, -30, 15)
		check(deep == "Slate" or deep == "Rock", "rock in the middle")
		eq(HubShape.materialAt(m, 0, bottom + 1, 15), "Basalt", "basalt at the bottom")
		-- faction islands: bare ground, flat at their own height
		for _, f in HubLayout.Factions do
			eq(HubShape.topY(f, f.x, f.z), f.y, `{f.id} flat at its height`)
			eq(HubShape.topY(f, f.x + 44, f.z), f.y, `{f.id} still flat at 44`)
			eq(HubShape.materialAt(f, f.x, f.y - 1, f.z), "Ground", `{f.id} bare ground`)
			eq(HubShape.materialAt(f, f.x, f.y - 5, f.z), "Rock", `{f.id} rock below`)
			local fb = HubShape.bottomY(f, f.x, f.z) :: number
			check(f.y - fb > 20 and f.y - fb < 40, `{f.id} about 30 thick ({f.y - fb})`)
		end
		-- every voxel around each bridge end is solid and level with the end
		for _, br in HubLayout.Bridges do
			local island = HubLayout.ByFaction[br.faction]
			for _, e in { { m, br.from }, { island, br.to } } do
				local isl, p = e[1], e[2]
				for dx = -4, 4, 4 do
					for dz = -4, 4, 4 do
						local top = HubShape.topY(isl, p.x + dx, p.z + dz)
						check(top ~= nil and math.abs(top - p.y) < 0.05, `{br.faction} end level at {isl.id} ({top})`)
						for _, depth in { 1, 3, 6, 10 } do
							check(
								HubShape.materialAt(isl, p.x + dx, p.y - depth, p.z + dz) ~= "Air",
								`{br.faction} end solid {depth} below on {isl.id}`
							)
						end
					end
				end
			end
		end
		-- occupancy gives a smooth top
		eq(HubShape.occupancy(0, -10, -4, 4), 1, "full cell")
		eq(HubShape.occupancy(0, -10, 0, 4), 0, "empty cell")
		eq(HubShape.occupancy(2, -10, 0, 4), 0.5, "half cell")
	end)

	test("hub terrain shape: debris, far chunks, roots and rim stay where section 1 puts them", function()
		local debris = HubShape.debris(HubLayout)
		check(#debris >= 12 and #debris <= 16, `12-16 debris chunks ({#debris})`)
		for i, c in debris do
			local r = dist2(c, HubLayout.RingCentre)
			check(r >= 190 and r <= 260, `debris {i} radius {r}`)
			check(c.y >= -60 and c.y <= 90, `debris {i} height`)
			check(c.core >= 4 and c.core <= 12, `debris {i} core`)
			check(#c.rocks >= 2 and #c.rocks <= 4, `debris {i} has 2-4 slate parts`)
			for _, island in HubLayout.Islands do
				check(not HubShape.inside(island, c.x, c.z), `debris {i} is not over {island.id}`)
			end
			for _, br in HubLayout.Bridges do
				check(
					HubShape.segmentDistance(c.x, c.z, br.from, br.to) > c.core + 10,
					`debris {i} clear of {br.faction} bridge`
				)
			end
		end
		local far = HubShape.farChunks(HubLayout)
		eq(#far, 6, "six far chunks")
		for i, c in far do
			local r = dist2(c, HubLayout.RingCentre)
			check(r >= 450 and r <= 700 and c.y >= -200 and c.y <= 150, `far chunk {i} placement`)
			check(#c.rocks >= 4 and #c.rocks <= 8, `far chunk {i} has 4-8 wedges`)
		end
		local roots = HubShape.roots(HubLayout)
		check(#roots >= 40 and #roots <= 60, `40-60 roots ({#roots})`)
		for i, r in roots do
			local bottom = HubShape.bottomY(HubLayout.Main, r.x, r.z)
			check(bottom ~= nil and math.abs(r.y - (bottom + 0.5)) < 1e-6, `root {i} hangs from the underside`)
			check(r.material == "Wood" or r.material == "Mud", `root {i} material`)
		end
		local rim = HubShape.rim(HubLayout)
		check(#rim >= 30, `a rim of rocks and bushes ({#rim})`)
		for i, p in rim do
			check(dist2(p, HubLayout.Main) > HubLayout.Main.flatRadius + 15, `rim prop {i} out on the lip`)
			check(p.size <= 3, `rim prop {i} is low`)
			for _, pad in HubLayout.Main.pads do
				check(dist2(p, pad) >= pad.flat + pad.blend, `rim prop {i} clear of the landings`)
			end
		end
		-- same layout every time
		local d2 = HubShape.debris(HubLayout)
		check(d2[1].x == debris[1].x and d2[#d2].y == debris[#debris].y, "debris is deterministic")
	end)

	test("hub terrain builder: central chunk first, voxels under the spawn, scenery parts", function()
		local env = table.clone(buildEnv)
		local shared = { HubLayout = HubLayout, HubTerrainShape = HubShape }
		env.game = {
			GetService = function(_, name: string)
				eq(name, "ReplicatedStorage", "only ReplicatedStorage")
				return {
					WaitForChild = function()
						return {
							WaitForChild = function(_, mod: string)
								return mod
							end,
						}
					end,
				}
			end,
		}
		env.require = function(mod: string)
			return shared[mod] or error("unexpected require " .. tostring(mod))
		end
		local HubTerrain = loadModule(GAME .. "/places/hub/src/server/HubTerrain.luau", env)
		local chunks = HubTerrain.chunks()
		local first = chunks[1]
		local s = HubLayout.Spawn
		check(first.main, "the first chunk is the main island's")
		check(
			s.x >= first.x0 and s.x < first.x0 + 128 and s.z >= first.z0 and s.z < first.z0 + 128,
			"it holds the spawn"
		)
		local seenFaction = false
		for _, c in chunks do
			if not c.main then
				seenFaction = true
			else
				check(not seenFaction, "main-island chunks come before the faction islands")
			end
			check(c.x0 % 4 == 0 and c.z0 % 4 == 0, "chunks on the voxel grid")
		end
		check(#chunks <= 40, `a small number of chunks ({#chunks})`)
		local v = HubTerrain.voxels(first)
		check(v ~= nil and v.yMin % 4 == 0 and v.yMax % 4 == 0, "voxel range on the grid")
		eq(#v.materials, 32, "32 voxels across a 128-stud chunk")
		-- the voxel column under the spawn is full up to y = 0 and empty above
		local ix = math.floor((s.x - first.x0) / 4) + 1
		local iz = math.floor((s.z - first.z0) / 4) + 1
		local iy0 = (0 - v.yMin) // 4 -- the cell [-4, 0]
		eq(v.occupancy[ix][iy0][iz], 1, "solid under the spawn")
		eq(v.materials[ix][iy0][iz], "Grass", "grass under the spawn")
		local above = v.occupancy[ix][iy0 + 1] -- nil when the chunk's terrain tops out at y = 0
		eq(if above then above[iz] else 0, 0, "air at the spawn")
		for _, plane in v.materials do
			for _, line in plane do
				for _, name in line do
					if name == "Water" then
						check(false, "no water")
						return
					end
				end
			end
		end

		-- scenery parts (no Terrain in Lune)
		local root = roblox.Instance.new("Folder")
		local disc = HubTerrain.buildPlaza(root)
		eq(disc.Shape, roblox.Enum.PartType.Cylinder, "the plaza is a disc")
		check(math.abs(disc.Size.Y - 200) < 1e-3 and math.abs(disc.Size.X - 0.4) < 1e-3, "radius 100, 0.4 thick")
		check(
			math.abs(disc.CFrame.Position.Y + disc.Size.X / 2 - HubLayout.Plaza.top) < 1e-3,
			"disc top just over the terrain"
		)
		HubTerrain.buildScenery(root)
		local counts: { [string]: number } = {}
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") then
				local group = d:FindFirstAncestorOfClass("Folder")
				local name = if group then group.Name else "?"
				counts[name] = (counts[name] or 0) + 1
				check(d.Anchored, `{d.Name} anchored`)
				if d.CanCollide then
					check(
						d.Name == "PlazaDisc" or string.match(d.Name, "^Rock") ~= nil,
						`{d.Name} is the only kind that collides`
					)
					check(d.Size.Y <= 3 or d.Name == "PlazaDisc", `{d.Name} is low`)
				end
			end
		end
		eq(counts.Roots, #HubShape.roots(HubLayout) * 3, "three segments per root")
		check((counts.Debris or 0) >= 24, "2-4 slate parts per debris chunk")
		check((counts.FarChunks or 0) >= 24, "4-8 wedges per far chunk")
		check((counts.Rim or 0) >= 30, "the rim")
	end)

	test("hub: the Plaza part is gone, the spawn stays, Main builds terrain first", function()
		local project = fs.readFile(GAME .. "/places/hub/default.project.json")
		check(string.find(project, '"Plaza"', 1, true) == nil, "Plaza removed")
		check(string.find(project, '"SpawnLocation"', 1, true) ~= nil, "SpawnLocation kept")
		local main = fs.readFile(GAME .. "/places/hub/src/server/Main.server.luau")
		local a = string.find(main, 'step("HubTerrain"', 1, true)
		local b = string.find(main, 'step("HubServer"', 1, true)
		local c = string.find(main, 'SetAttribute("EX_HubReady", true)', 1, true)
		check(a ~= nil and b ~= nil and c ~= nil and a < b and b < c, "terrain, then the hub, then EX_HubReady")
		local e = Config.Hub.Evolution
		check(
			Config.Hub.RefreshSeconds == 2
				and Config.Hub.StageDownDelay == 15
				and Config.Hub.EvolutionStage == 4
				and Config.Hub.MinOpenFactions == 5,
			"Config.Hub"
		)
		check(
			e.MinRitualPlayers == 2
				and e.DevMinRitualPlayers == 1
				and e.DevGameId == 10781154263
				and e.RitualSeconds == 45
				and e.TributeCoins == 20000
				and e.TributeItems == 3
				and e.TributeRarity == "rare"
				and e.HoldTheLine == 8
				and e.RewardCp == 150,
			"Config.Hub.Evolution"
		)
	end)

	-- Mob loot and anti-farm (OT-050): the pure rules in MobCredit/MobRules, the economy limits
	-- from docs/mobs.md, and source checks for the server wiring (Melee, RaidManager, MobLoot).

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.HubLayout = HubLayout
	_ExtractTestCtx.HubShape = HubShape
	_ExtractTestCtx.Strings = Strings
	_ExtractTestCtx.dist2 = dist2
end
