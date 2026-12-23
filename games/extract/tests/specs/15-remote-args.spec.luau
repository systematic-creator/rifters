-- Tests: remote args
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Faction = _ExtractTestCtx.Faction
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local scan = _ExtractTestCtx.scan
	local test = _ExtractTestCtx.test

	print("remote args")

	local RemoteArgs = loadModule(SHARED .. "RemoteArgs.luau")
	local NAN = 0 / 0
	local LONG = string.rep("a", 10000)
	local withIndex = setmetatable({}, {
		__index = function()
			return 1
		end,
	})
	local thousandKeys = {}
	for i = 1, 1000 do
		thousandKeys["k" .. i] = i
	end

	test("RemoteArgs.boolean: only true and false", function()
		eq(RemoteArgs.boolean(true), true, "true")
		eq(RemoteArgs.boolean(false), false, "false")
		for _, bad in { 0, 1, "true", NAN, {}, withIndex } :: { any } do
			eq(RemoteArgs.boolean(bad), nil, `rejects {tostring(bad)}`)
		end
		eq(RemoteArgs.boolean(nil), nil, "rejects nil")
	end)

	test("RemoteArgs.integer: whole, finite, in range", function()
		eq(RemoteArgs.integer(5, 1, 10), 5, "in range")
		eq(RemoteArgs.integer(1, 1, 10), 1, "min is inclusive")
		eq(RemoteArgs.integer(10, 1, 10), 10, "max is inclusive")
		eq(RemoteArgs.integer(0, 0, 999), 0, "zero when allowed")
		for _, bad in
			{ NAN, math.huge, -math.huge, -1, 0.5, 1.0000001, 2 ^ 53, -(2 ^ 53), 11, "5", true, {}, withIndex } :: { any }
		do
			eq(RemoteArgs.integer(bad, 0, 10), nil, `rejects {tostring(bad)}`)
		end
		eq(RemoteArgs.integer(2 ^ 53, 0, math.huge), nil, "2^53 is not exact")
		eq(RemoteArgs.integer(2 ^ 53 - 1, 0, math.huge), 2 ^ 53 - 1, "largest safe integer")
	end)

	test("RemoteArgs.count: 1..max", function()
		eq(RemoteArgs.count(1, 20), 1, "one")
		eq(RemoteArgs.count(20, 20), 20, "max")
		for _, bad in { 0, -1, 21, 2 ^ 53, NAN, math.huge, 1.5, "1", {} } :: { any } do
			eq(RemoteArgs.count(bad, 20), nil, `rejects {tostring(bad)}`)
		end
	end)

	test("RemoteArgs.id: 1..maxLen of a-z 0-9 _", function()
		eq(RemoteArgs.id("crowbar"), "crowbar", "item id")
		eq(RemoteArgs.id("buy_battery_2"), "buy_battery_2", "digits and underscores")
		eq(RemoteArgs.id(string.rep("a", 64)), string.rep("a", 64), "64 chars by default")
		eq(RemoteArgs.id(string.rep("a", 65)), nil, "65 chars")
		eq(RemoteArgs.id("abcdef", 5), nil, "custom maxLen")
		for _, bad in
			{ "", LONG, "Crowbar", "crow bar", "crow-bar", "crowbar\0", "../x", "é", 5, true, {}, withIndex } :: { any }
		do
			eq(RemoteArgs.id(bad), nil, `rejects {if type(bad) == "string" then #bad .. " chars" else tostring(bad)}`)
		end
	end)

	test("RemoteArgs.questKey: <questId>@<d|w><period>", function()
		local q = { id = "salvage_run", rotation = "daily" }
		local key = Faction.questKey(q, 20791)
		eq(RemoteArgs.questKey(key), key, "a real daily key")
		local wkey = Faction.questKey({ id = "black_box", rotation = "weekly" }, 2970)
		eq(RemoteArgs.questKey(wkey), wkey, "a real weekly key")
		for _, bad in
			{
				"",
				"salvage_run",
				"salvage_run@",
				"salvage_run@x1",
				"@d1",
				"a@d1@d2",
				"Salvage@d1",
				"a@d-1",
				LONG,
				7,
				{},
			} :: { any }
		do
			eq(
				RemoteArgs.questKey(bad),
				nil,
				`rejects {if type(bad) == "string" then #bad .. " chars" else tostring(bad)}`
			)
		end
	end)

	test("RemoteArgs.enum: arrays and sets", function()
		eq(RemoteArgs.enum("next", { "next", "skip" }), "next", "array")
		eq(RemoteArgs.enum("skip", { next = true, skip = true }), "skip", "set")
		eq(RemoteArgs.enum("restart", { "next", "skip" }), nil, "not in the array")
		eq(RemoteArgs.enum("restart", { next = true }), nil, "not in the set")
		for _, bad in { "", LONG, 1, true, {}, withIndex } :: { any } do
			eq(RemoteArgs.enum(bad, { "next", "1" }), nil, `rejects {tostring(bad)}`)
		end
	end)

	test("RemoteArgs.none: no arguments at all", function()
		eq(RemoteArgs.none(), true, "nothing")
		eq(RemoteArgs.none(nil), nil, "an explicit nil counts as an argument")
		eq(RemoteArgs.none(1), nil, "a number")
		eq(RemoteArgs.none({}), nil, "a table")
	end)

	test("RemoteArgs.shallowTable: known flat fields only", function()
		local schema = { hudScale = "number", leftHanded = "boolean", name = "string" } :: { [string]: any }
		local ok = RemoteArgs.shallowTable({ hudScale = 1.2, leftHanded = true }, schema)
		check(ok ~= nil, "accepts known fields")
		eq(ok and ok.hudScale, 1.2, "keeps values")
		check(RemoteArgs.shallowTable({}, schema) ~= nil, "missing fields are fine")
		local src = { leftHanded = false }
		check(RemoteArgs.shallowTable(src, schema) ~= src, "returns a copy")
		local bads: { { any } } = {
			{ "a number", 5 },
			{ "a string", "x" },
			{ "an __index metatable", withIndex },
			{ "1000 keys", thousandKeys },
			{ "an unknown key", { hudScale = 1, extra = 1 } },
			{ "a numeric key", { [1] = true } },
			{ "a nested table", { hudScale = { 1 } } },
			{ "a wrong type", { leftHanded = "yes" } },
			{ "NaN", { hudScale = NAN } },
			{ "infinity", { hudScale = math.huge } },
			{ "a 10 000 char string", { name = LONG } },
		}
		for _, case in bads do
			eq(RemoteArgs.shallowTable(case[2], schema), nil, "rejects " .. case[1])
		end
		local copy = RemoteArgs.shallowTable({ hudScale = 1 }, schema)
		eq(copy and getmetatable(copy), nil, "the copy has no metatable")
	end)

	test("every client -> server remote is handled, and every handler validates first", function()
		local netSrc = fs.readFile(SHARED .. "Net.luau")
		local clientPart = string.match(netSrc, "%-%- client %-> server.-\n}") or ""
		local requests: { string } = {}
		for name in string.gmatch(clientPart, '\n%s*"(%u%w*)",') do
			table.insert(requests, name)
		end
		check(#requests >= 14, "found the client -> server remotes in Net.luau: " .. #requests)
		local handled: { [string]: string } = {}
		local files: { string } = {}
		scan(GAME .. "/shared/src/server", files)
		for _, path in files do
			local src = fs.readFile(path)
			local fileName = string.match(path, "[^/]+$") or path
			for name, first, second in
				string.gmatch(src, 'Remotes%.on%("(%w+)",[^\n]*function%([^\n]*%)\n([^\n]*)\n([^\n]*)')
			do
				-- the first statement (stylua may wrap `local a, b =` onto the next line)
				local rest = if string.match(first, "=%s*$") then first .. " " .. second else first
				handled[name] = fileName
				check(string.find(rest, "RemoteArgs.", 1, true) ~= nil, `{fileName}: {name} must start with RemoteArgs`)
			end
			check(
				not string.find(src, "OnServerEvent", 1, true) or fileName == "Remotes.luau",
				fileName .. " binds OnServerEvent directly (use Remotes.on)"
			)
		end
		for _, name in requests do
			check(handled[name] ~= nil, name .. " has no Remotes.on handler")
		end
		local doc = fs.readFile(GAME .. "/docs/anticheat.md")
		for _, name in requests do
			check(string.find(doc, "`" .. name .. "`", 1, true) ~= nil, name .. " has a row in docs/anticheat.md")
		end
	end)

	-- Coverage for pure modules with thin tests (OT-033). Table-driven, seeded, no clocks.

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.RemoteArgs = RemoteArgs
end
