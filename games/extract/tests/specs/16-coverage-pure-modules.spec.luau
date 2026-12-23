-- Tests: coverage: pure modules
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local FactionSchema = _ExtractTestCtx.FactionSchema
	local GAME = _ExtractTestCtx.GAME
	local Inventory = _ExtractTestCtx.Inventory
	local ItemDb = _ExtractTestCtx.ItemDb
	local LightingPresets = _ExtractTestCtx.LightingPresets
	local LootTables = _ExtractTestCtx.LootTables
	local ManifestSchema = _ExtractTestCtx.ManifestSchema
	local MapList = _ExtractTestCtx.MapList
	local Markers = _ExtractTestCtx.Markers
	local SHARED = _ExtractTestCtx.SHARED
	local Settings = _ExtractTestCtx.Settings
	local Shop = _ExtractTestCtx.Shop
	local Sounds = _ExtractTestCtx.Sounds
	local Tutorial = _ExtractTestCtx.Tutorial
	local Weighted = _ExtractTestCtx.Weighted
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local factions = _ExtractTestCtx.factions
	local fs = _ExtractTestCtx.fs
	local killerIds = _ExtractTestCtx.killerIds
	local loadModule = _ExtractTestCtx.loadModule
	local scan = _ExtractTestCtx.scan
	local seeded = _ExtractTestCtx.seeded
	local test = _ExtractTestCtx.test

	print("coverage: pure modules")

	-- Net --------------------------------------------------------------------------------
	local NetSrc = fs.readFile(SHARED .. "Net.luau")
	local Net = loadModule(SHARED .. "Net.luau", {
		game = {
			GetService = function()
				return {}
			end,
		},
	})
	local netServerToClient: { string } = {}
	local netClientToServer: { string } = {}
	do
		local section = nil
		for line in string.gmatch(NetSrc, "[^\n]+") do
			if string.find(line, "-- server -> client", 1, true) then
				section = netServerToClient
			elseif string.find(line, "-- client -> server", 1, true) then
				section = netClientToServer
			elseif section and string.match(line, "^}") then
				section = nil
			elseif section then
				local name = string.match(line, '^%s*"(%w+)",')
				if name then
					table.insert(section, name)
				end
			end
		end
	end
	local function sourceFiles(): { string }
		local files: { string } = {}
		scan(GAME .. "/shared/src", files)
		scan(GAME .. "/places", files)
		return files
	end

	test("Net: event names are unique PascalCase, folder name is set", function()
		eq(Net.FolderName, "EX_Remotes", "folder name")
		local seenNames = {}
		for _, name in Net.Events do
			check(not seenNames[name], "duplicate event " .. name)
			seenNames[name] = true
			check(string.match(name, "^%u%l%w*$") ~= nil, name .. " is PascalCase")
		end
		check(#Net.Events >= 20, "at least 20 events")
	end)

	test("Net: both commented sections list exactly Net.Events", function()
		check(#netServerToClient >= 8, "server -> client section found: " .. #netServerToClient)
		check(#netClientToServer >= 12, "client -> server section found: " .. #netClientToServer)
		eq(#netServerToClient + #netClientToServer, #Net.Events, "every event is in one section")
		local inList = {}
		for _, name in Net.Events do
			inList[name] = true
		end
		for _, name in netServerToClient do
			check(inList[name], name .. " (server -> client) is in Net.Events")
		end
		for _, name in netClientToServer do
			check(inList[name], name .. " (client -> server) is in Net.Events")
		end
	end)

	test("Net: every remote used in code exists, and every event is used", function()
		local inList = {}
		for _, name in Net.Events do
			inList[name] = true
		end
		local fired, requested = {}, {}
		for _, path in sourceFiles() do
			local src = fs.readFile(path)
			for kind, name in string.gmatch(src, '(Remotes%.%a+)%("(%w+)"') do
				check(inList[name], `{path}: {kind}("{name}") is not in Net.Events`)
				fired[name] = true
			end
			for name, call in string.gmatch(src, 'Net%.get%("(%w+)"%)([:%.]?%a*)') do
				check(inList[name], `{path}: Net.get("{name}") is not in Net.Events`)
				if call == ":FireServer" then
					requested[name] = true
				elseif call == ":FireClient" or call == ":FireAllClients" then
					fired[name] = true -- the server may fire through Net.get too (KillerAI)
				end
			end
		end
		for _, name in netServerToClient do
			check(fired[name], name .. " is never fired by the server")
		end
		for _, name in netClientToServer do
			check(fired[name], name .. " has no server handler")
			check(requested[name], name .. " is never sent by a client")
		end
	end)

	-- FactionRegistry (loaded with a fake `script` tree; the real factions are its modules) -----
	local function fakeModuleScript(name: string, load: () -> any): any
		return {
			Name = name,
			load = load,
			IsA = function(_, class: string)
				return class == "ModuleScript"
			end,
		}
	end
	local function registryWith(modules: { any }): (any, { string })
		local warnings: { string } = {}
		local deps = { FactionSchema = FactionSchema, ItemDb = ItemDb, MapList = MapList }
		local parent = {
			WaitForChild = function(_, name: string)
				if name == "Factions" then
					return {
						GetChildren = function()
							return modules
						end,
					}
				end
				return fakeModuleScript(name, function()
					return deps[name]
				end)
			end,
		}
		local env = {
			script = { Parent = parent },
			require = function(m: any)
				return m.load()
			end,
			pcall = pcall,
			warn = function(msg: string)
				table.insert(warnings, msg)
			end,
			table = table,
			string = string,
			type = type,
			error = error,
		}
		return loadModule(SHARED .. "FactionRegistry.luau", env), warnings
	end
	local function realFactionModules(): { any }
		local out = {}
		for _, f in factions do
			table.insert(
				out,
				fakeModuleScript(f.id, function()
					return loadModule(SHARED .. "Factions/" .. f.id .. ".luau")
				end)
			)
		end
		return out
	end

	test("FactionRegistry: loads every faction, sorted by order, open and stub alike", function()
		local reg, warnings = registryWith(realFactionModules())
		local all = reg.all()
		eq(#all, #factions, "every faction file loads")
		eq(#warnings, 0, "no warnings: " .. table.concat(warnings, " | "))
		local statuses = {}
		for i, f in all do
			if i > 1 then
				check(all[i - 1].order < f.order, `sorted by order at {f.id}`)
			end
			statuses[f.status] = true
			eq(reg.get(f.id), f, "get(" .. f.id .. ")")
		end
		check(statuses.open, "at least one open faction")
		check(reg.all() == all, "the list is cached")
		eq(reg.get("nope"), nil, "unknown id")
		eq(reg.get(5), nil, "non-string id")
		eq(reg.get(nil), nil, "nil id")
	end)

	test("FactionRegistry: genre and order are unique, statuses are valid", function()
		local reg = registryWith(realFactionModules())
		local genres, orders = {}, {}
		for _, f in reg.all() do
			check(not genres[f.genre], "one faction per genre: " .. f.genre)
			genres[f.genre] = true
			check(not orders[f.order], "unique order " .. f.order)
			orders[f.order] = true
			check(table.find(FactionSchema.Statuses, f.status) ~= nil, f.id .. " status " .. tostring(f.status))
		end
	end)

	test("FactionRegistry: skips broken, misnamed, duplicate and invalid modules", function()
		local function good(): any
			return loadModule(SHARED .. "Factions/horror.luau")
		end
		local reg, warnings = registryWith({
			fakeModuleScript("horror", good),
			fakeModuleScript("horror", good), -- duplicate id
			fakeModuleScript("not_horror", good), -- file name differs from the id
			fakeModuleScript("broken", function()
				error("syntax error")
			end),
			fakeModuleScript("invalid", function()
				return { id = "invalid" }
			end),
			{
				Name = "folder",
				IsA = function()
					return false
				end,
			}, -- not a ModuleScript
		})
		local all = reg.all()
		eq(#all, 1, "only the first horror loads")
		eq(all[1].id, "horror", "horror")
		eq(#warnings, 4, "one warning per skipped module")
	end)

	-- Weighted -------------------------------------------------------------------------------
	test("Weighted.pick: distribution follows the weights (seeded)", function()
		local entries = { { item = "a", weight = 1 }, { item = "b", weight = 3 }, { item = "c", weight = 6 } }
		local r = seeded(12345)
		local n = 20000
		local hits = { a = 0, b = 0, c = 0 }
		for _ = 1, n do
			local e = Weighted.pick(entries, r)
			hits[(e :: any).item] += 1
		end
		for _, e in entries do
			local share = hits[e.item :: string] / n
			local want = e.weight / 10
			check(math.abs(share - want) < 0.02, `{e.item}: {share} vs {want}`)
		end
	end)

	test("Weighted.pick: zero, negative and empty", function()
		local r = seeded(3)
		eq(Weighted.pick({}, r), nil, "empty list")
		eq(Weighted.pick({ { item = "x", weight = -5 } }, r), nil, "only negative weights")
		eq(Weighted.pick({ { item = "x", weight = 0 }, { item = "y", weight = -1 } }, r), nil, "zero and negative")
		for _ = 1, 300 do
			local e = Weighted.pick({ { item = "neg", weight = -10 }, { item = "pos", weight = 1 } }, r)
			eq(e and e.item, "pos", "a negative weight is never picked")
		end
		local edge = Weighted.pick({ { item = "a", weight = 1 }, { item = "b", weight = 1 } }, function()
			return 0.9999999999
		end)
		eq(edge and edge.item, "b", "a draw just under 1 picks the last entry")
		local first = Weighted.pick({ { item = "a", weight = 1 }, { item = "b", weight = 1 } }, function()
			return 0
		end)
		eq(first and first.item, "a", "a draw of 0 picks the first entry")
	end)

	test("Weighted.roll: rolls, empty slots and count ranges", function()
		local r = seeded(99)
		for _ = 1, 200 do
			local out = Weighted.roll({ rolls = 3, entries = { { item = "x", weight = 1, min = 2, max = 4 } } }, r)
			eq(#out, 3, "3 rolls")
			for _, o in out do
				check(o.count >= 2 and o.count <= 4, "count in 2..4: " .. o.count)
			end
		end
		eq(#Weighted.roll({ rolls = 5, entries = { { weight = 1 } } }, r), 0, "an itemless entry is an empty slot")
		eq(#Weighted.roll({ entries = { { item = "x", weight = 1 } } }, r), 1, "rolls default to 1")
		local one = Weighted.roll({ entries = { { item = "x", weight = 1 } } }, r)
		eq(one[1].count, 1, "count defaults to 1")
		local fixed = Weighted.roll({ entries = { { item = "x", weight = 1, min = 3 } } }, r)
		eq(fixed[1].count, 3, "max defaults to min")
		eq(#Weighted.roll({ rolls = 2, entries = {} }, r), 0, "empty table rolls nothing")
	end)

	-- Shop -----------------------------------------------------------------------------------
	test("Shop: offers are well formed (kinds, ids, prices)", function()
		local ids, backpacks = {}, 0
		for _, o in Shop do
			check(type(o.id) == "string" and string.match(o.id, "^[a-z][a-z0-9_]*$") ~= nil, "snake_case id")
			check(not ids[o.id], "unique id " .. tostring(o.id))
			ids[o.id] = true
			check(type(o.price) == "number" and o.price > 0 and o.price == math.floor(o.price), o.id .. ": whole price")
			if o.kind == "item" then
				check(ItemDb.get(o.itemId) ~= nil, o.id .. ": item exists")
				eq(o.priceStep, nil, o.id .. ": items have no priceStep")
			elseif o.kind == "backpack" then
				backpacks += 1
				eq(o.itemId, nil, o.id .. ": a backpack is not an item")
				check(type(o.priceStep) == "number" and o.priceStep >= 0, o.id .. ": priceStep")
			else
				error(o.id .. ": unknown kind " .. tostring(o.kind))
			end
		end
		eq(backpacks, 1, "exactly one backpack upgrade offer")
	end)

	-- LightingPresets ------------------------------------------------------------------------
	local LIGHTING_FIELDS = {
		ClockTime = { 0, 24 },
		Brightness = { 0, 10 },
		FogStart = { 0, 100000 },
		FogEnd = { 1, 100000 },
		ExposureCompensation = { -3, 3 },
	}
	local LIGHTING_COLORS = { "Ambient", "OutdoorAmbient", "FogColor" }

	local function lightingProblems(p: any): { string }
		local out = {}
		for field, range in LIGHTING_FIELDS do
			local v = p[field]
			if type(v) ~= "number" or v ~= v or v < range[1] or v > range[2] then
				table.insert(out, field)
			end
		end
		for _, field in LIGHTING_COLORS do
			local c = p[field]
			local ok = type(c) == "table" and #c == 3
			if ok then
				for _, x in c do
					if type(x) ~= "number" or x < 0 or x > 255 or x ~= math.floor(x) then
						ok = false
					end
				end
			end
			if not ok then
				table.insert(out, field)
			end
		end
		if type(p.FogStart) == "number" and type(p.FogEnd) == "number" and p.FogStart >= p.FogEnd then
			table.insert(out, "FogStart < FogEnd")
		end
		for field in p do
			if LIGHTING_FIELDS[field] == nil and not table.find(LIGHTING_COLORS, field) then
				table.insert(out, "unknown field " .. tostring(field))
			end
		end
		return out
	end

	test("LightingPresets: every preset has every field, in sane ranges", function()
		local n = 0
		for name, p in LightingPresets do
			n += 1
			local problems = lightingProblems(p)
			check(#problems == 0, `{name}: {table.concat(problems, ", ")}`)
		end
		check(n >= 4, "at least 4 presets")
		-- the checker itself catches each kind of mistake
		local base = table.clone(LightingPresets.night_fog)
		for _, bad in
			{
				{ ClockTime = 25 },
				{ Brightness = -1 },
				{ FogColor = { 1, 2 } },
				{ Ambient = { 0, 0, 300 } },
				{ FogStart = 500, FogEnd = 100 },
				{ ExposureCompensation = 0 / 0 },
				{ Extra = 1 },
			} :: { any }
		do
			local p = table.clone(base)
			for k, v in bad do
				p[k] = v
			end
			check(#lightingProblems(p) > 0, "catches a bad preset")
		end
	end)

	-- ManifestSchema: one bad manifest per rule ---------------------------------------------
	local function validManifest(): any
		return {
			id = "test_map",
			name = "Test Map",
			theme = "horror",
			author = "tests",
			version = "1.0.0",
			size = { x = 256, z = 256 },
			playerCap = 4,
			raidSeconds = 600,
			lighting = "night_fog",
			killers = { { archetype = "masked_slasher", count = 1 } },
		}
	end
	local function validateManifest(m: any): (boolean, { string })
		return ManifestSchema.validate(m, ItemDb, LootTables, LightingPresets, killerIds, Sounds)
	end
	local MANIFEST_CASES: { { any } } = {
		-- { rule (start of the error message), edit }
		{ "id:", { id = "Bad Id" } },
		{ "name:", { name = string.rep("x", 41) } },
		{ "theme:", { theme = "romance" } },
		{ "author:", { author = 5 } },
		{ "version:", { version = 1 } },
		{ "size: { x", { size = { x = 256 } } },
		{ "size: 64-2048", { size = { x = 32, z = 256 } } },
		{ "playerCap:", { playerCap = 9 } },
		{ "raidSeconds:", { raidSeconds = 60 } },
		{ "extractSeconds:", { extractSeconds = 2 } },
		{ "lootLevel:", { lootLevel = 0 } },
		{ "lighting:", { lighting = "neon" } },
		{ "lootTableOverrides: table", { lootTableOverrides = "x" } },
		{ "lootTableOverrides.empty: needs entries", { lootTableOverrides = { empty = { entries = {} } } } },
		{ "lootTableOverrides.neg[1]: weight", { lootTableOverrides = { neg = { entries = { { weight = -1 } } } } } },
		{
			"lootTableOverrides.ghost[1]: unknown item",
			{ lootTableOverrides = { ghost = { entries = { { item = "ghost_item", weight = 1 } } } } },
		},
		{ "defaultLootTable:", { defaultLootTable = "no_such_table" } },
		{ "threats:", { threats = {} } },
		{ "ambientSoundId:", { ambientSoundId = 123 } },
		{ "ambience: list", { ambience = "wind" } },
		{ "ambience: unknown sound", { ambience = { "no_such_sound" } } },
		{ "killers: table", { killers = "masked_slasher" } },
		{ "killers[1]: unknown archetype", { killers = { { archetype = "ghost", count = 1 } } } },
		{ "killers[1]: count 0-4", { killers = { { archetype = "masked_slasher", count = 5 } } } },
		{
			"killers: at most 6",
			{
				killers = {
					{ archetype = "masked_slasher", count = 4 },
					{ archetype = "carnival_clown", count = 3 },
				},
			},
		},
	}

	test("ManifestSchema: the base manifest is valid", function()
		local ok, errs = validateManifest(validManifest())
		check(ok, table.concat(errs, "; "))
		local notTable, errs2 = validateManifest("map")
		check(not notTable and #errs2 == 1, "a non-table is rejected")
	end)

	test("ManifestSchema: each rule rejects a bad manifest with its own message", function()
		for _, case in MANIFEST_CASES do
			local m = validManifest()
			for k, v in case[2] do
				m[k] = v
			end
			local ok, errs = validateManifest(m)
			check(not ok, case[1] .. ": accepted")
			local hit = false
			for _, e in errs do
				if string.sub(e, 1, #case[1]) == case[1] then
					hit = true
				end
			end
			check(hit, `{case[1]}: got {table.concat(errs, "; ")}`)
			eq(#errs, 1, case[1] .. ": only that rule fails")
		end
		-- every check(...) in the file has a case (keeps this table in step with new rules)
		local src = fs.readFile(SHARED .. "ManifestSchema.luau")
		local _, calls = string.gsub(src, "\n%s+check%(", "")
		eq(#MANIFEST_CASES, calls, "one case per check() in ManifestSchema.luau")
	end)

	-- Markers --------------------------------------------------------------------------------
	test("Markers: tags are EX_-prefixed and unique, MinCounts name real tags", function()
		local seenNames = {}
		local n = 0
		for key, tag in Markers.Tags do
			n += 1
			check(string.match(tag, "^EX_%u%a+$") ~= nil, tag .. " is EX_ + PascalCase")
			eq(tag, "EX_" .. key, key .. " maps to EX_" .. key)
			check(not seenNames[tag], "duplicate tag " .. tag)
			seenNames[tag] = true
		end
		check(n >= 7, "at least 7 tags")
		for tag, min in Markers.MinCounts do
			check(seenNames[tag], "MinCounts names a real tag: " .. tag)
			check(type(min) == "number" and min >= 1, tag .. " min >= 1")
		end
	end)

	-- Inventory: slot and weight edges (a small fake item database) -------------------------
	local fakeItems = {
		pebble = { stack = 5, weight = 1, value = 2 },
		anvil = { stack = 1, weight = 10, value = 50 },
		feather = { stack = 100, weight = 0.1, value = 1 },
	}
	local fakeDb = {
		get = function(id: string)
			return fakeItems[id]
		end,
	}

	test("Inventory: slots fill by stack, the last free slot and one more", function()
		local inv = Inventory.new({ slots = 2, maxWeight = 1000 })
		eq(Inventory.add(inv, fakeDb, "pebble", 10), 10, "10 pebbles fill 2 slots exactly")
		eq(Inventory.slotsUsed(inv, fakeDb), 2, "2 slots used")
		local ok, why = Inventory.canAdd(inv, fakeDb, "pebble", 1)
		check(not ok and why == "backpack full", "the 11th needs a third slot")
		local added, reason = Inventory.add(inv, fakeDb, "anvil", 1)
		eq(added, 0, "no slot for an anvil")
		eq(reason, "backpack full", "reason")
		check(Inventory.remove(inv, "pebble", 1), "remove one")
		check((Inventory.canAdd(inv, fakeDb, "pebble", 1)), "a partial stack has room again")
		check(not (Inventory.canAdd(inv, fakeDb, "anvil", 1)), "but no free slot for another item")
	end)

	test("Inventory: weight limit is exact (inclusive), partial adds report why", function()
		local inv = Inventory.new({ slots = 10, maxWeight = 30 })
		eq(Inventory.add(inv, fakeDb, "anvil", 3), 3, "30 of 30")
		eq(Inventory.weight(inv, fakeDb), 30, "weight")
		local ok, why = Inventory.canAdd(inv, fakeDb, "feather", 1)
		check(not ok and why == "too heavy", "0.1 over the limit")
		local inv2 = Inventory.new({ slots = 10, maxWeight = 1 })
		eq(Inventory.add(inv2, fakeDb, "feather", 10), 10, "ten 0.1 feathers weigh 1 (float tolerance)")
		local n, reason = Inventory.add(inv2, fakeDb, "pebble", 3)
		eq(n, 0, "no pebble fits")
		eq(reason, "too heavy", "reason")
		local inv3 = Inventory.new({ slots = 10, maxWeight = 25 })
		local m, r3 = Inventory.add(inv3, fakeDb, "anvil", 5)
		eq(m, 2, "adds as many as fit")
		eq(r3, "too heavy", "and says why")
	end)

	test("Inventory: bad counts, unknown items and removes", function()
		local inv = Inventory.new({ slots = 5, maxWeight = 100 })
		for _, c in { 0, -1, 1.5 } do
			local ok, why = Inventory.canAdd(inv, fakeDb, "pebble", c)
			check(not ok and why == "bad count", "count " .. c)
		end
		local ok, why = Inventory.canAdd(inv, fakeDb, "unobtainium", 1)
		check(not ok and why == "unknown item", "unknown item")
		Inventory.add(inv, fakeDb, "pebble", 3)
		check(not Inventory.remove(inv, "pebble", 4), "cannot remove more than held")
		check(not Inventory.remove(inv, "pebble", 0), "cannot remove 0")
		check(Inventory.remove(inv, "pebble", 3), "remove all")
		eq(inv.items.pebble, nil, "an emptied stack is gone")
		eq(Inventory.value({ pebble = 2, anvil = 1, unobtainium = 9 }, fakeDb), 54, "value ignores unknown items")
		local cap = { slots = 1, maxWeight = 100 }
		local from = Inventory.fromCounts({ pebble = 9, anvil = 1, [5] = 1, junk = "x", feather = -3 }, cap, fakeDb)
		eq(Inventory.slotsUsed(from, fakeDb), 1, "fromCounts keeps only what fits")
		eq(from.items.anvil, 1, "sorted ids: anvil first, then no room for pebbles")
		eq(from.items.pebble, nil, "no pebbles")
		eq(next(Inventory.fromCounts("garbage", cap, fakeDb).items), nil, "non-table counts give an empty bag")
	end)

	test("Inventory.remove rejects non-integer, NaN, infinite and non-positive counts", function()
		local inv = Inventory.new({ slots = 5, maxWeight = 100 })
		Inventory.add(inv, fakeDb, "pebble", 3)
		check(not Inventory.remove(inv, "pebble", 0 / 0), "rejects NaN")
		eq(inv.items.pebble, 3, "NaN does not wipe the stack")
		check(not Inventory.remove(inv, "pebble", 1.5), "rejects 1.5")
		eq(inv.items.pebble, 3, "a fractional count does not change the stack")
		check(not Inventory.remove(inv, "pebble", math.huge), "rejects infinity")
		check(not Inventory.remove(inv, "pebble", -math.huge), "rejects -infinity")
		eq(inv.items.pebble, 3, "infinity does not change the stack")
		check(not Inventory.remove(inv, "pebble", 0), "rejects 0")
		check(not Inventory.remove(inv, "pebble", -1), "rejects -1")
		check(Inventory.remove(inv, "pebble", 1), "still accepts a whole positive count")
		eq(inv.items.pebble, 2, "one pebble removed")
	end)

	-- Settings and Tutorial sanitize: garbage in, valid out ----------------------------------
	local GARBAGE: { any } = {
		nil,
		0 / 0,
		math.huge,
		-math.huge,
		1e308,
		-1,
		"x",
		true,
		{},
		{ 1, 2, 3 },
		setmetatable({}, {
			__index = function()
				return 0 / 0
			end,
		}),
	}

	test("Settings.sanitize: every field is valid whatever comes in", function()
		local function valid(s: any, label: string)
			for key, lim in Settings.Limits do
				local v = s[key]
				check(type(v) == "number" and v == v and v >= lim[1] and v <= lim[2], `{label}: {key} = {v}`)
			end
			for _, key in { "leftHanded", "haptics", "showHints" } do
				check(type(s[key]) == "boolean", `{label}: {key} boolean`)
			end
			for key in s do
				check(Settings.Defaults[key] ~= nil, `{label}: unknown key {key} kept`)
			end
		end
		for i = 1, 11 do
			local g = GARBAGE[i]
			valid(Settings.sanitize(g), "whole value #" .. i)
			valid(
				Settings.sanitize({
					buttonScale = g,
					hudScale = g,
					leftHanded = g,
					haptics = g,
					showHints = g,
					extra = g,
				}),
				"fields #" .. i
			)
		end
		eq(Settings.sanitize({ hudScale = math.huge }).hudScale, 1.25, "infinity clamps to the max")
		eq(Settings.sanitize({ hudScale = -math.huge }).hudScale, 0.75, "-infinity clamps to the min")
	end)

	test("Tutorial.sanitize: every field is valid whatever comes in", function()
		local function valid(t: any, label: string)
			check(Tutorial.index(t.step) ~= nil, `{label}: step {t.step}`)
			for _, key in { "skipped", "starterKit", "raidTips" } do
				check(type(t[key]) == "boolean", `{label}: {key}`)
			end
			for key in t do
				check(Tutorial.default()[key] ~= nil, `{label}: unknown key {key} kept`)
			end
		end
		for i = 1, 11 do
			local g = GARBAGE[i]
			valid(Tutorial.sanitize(g, g), "whole value #" .. i)
			valid(
				Tutorial.sanitize({ step = g, skipped = g, starterKit = g, raidTips = g, extra = g }, nil),
				"fields #" .. i
			)
			valid(Tutorial.sanitize(nil, { stats = g }), "record stats #" .. i)
			valid(Tutorial.sanitize(nil, { stats = { raids = g } }), "record raids #" .. i)
		end
		eq(Tutorial.sanitize({ starterKit = 1 }, nil).starterKit, false, "only true counts as true")
		eq(Tutorial.sanitize(nil, { stats = { raids = 0 / 0 } }).step, "welcome", "NaN raids do not skip the tour")
		eq(Tutorial.sanitize(nil, { stats = { raids = 3 } }).step, "done", "a veteran skips the tour")
	end)

	-- Movement anti-cheat rules (OT-029): fly, rise, teleport and stamina-free sprint. Each rule
	-- gets true positives and, more importantly, normal play that must pass. A small simulator
	-- mirrors the wiring in server/AntiCheat.luau's step() so whole sequences can be replayed.

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.Net = Net
	_ExtractTestCtx.netServerToClient = netServerToClient
	_ExtractTestCtx.sourceFiles = sourceFiles
	_ExtractTestCtx.validManifest = validManifest
	_ExtractTestCtx.validateManifest = validateManifest
end
