-- Tests: OT-418 premium purchases part 5 (spec 11 B2): every place (the hub and each map)
-- starts the shared receipt handler from its own PurchasesBoot script, wired to the real
-- services, wrapped in pcall so a failure never stops the place, and no other script sets
-- ProcessReceipt. Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local fs = ctx.fs
	local GAME = ctx.GAME
	local serde = require("@lune/serde")
	local luau = require("@lune/luau")

	print("ot-418 receipt handler in every place")

	-- every place's project file and the folder its ServerScriptService.Place maps to
	local function places(): { { project: string, server: string } }
		local out = {}
		local function add(dir: string)
			local file = dir .. "/default.project.json"
			if fs.isDir(dir) and fs.isFile(file) then
				local project = serde.decode("json", fs.readFile(file))
				local sss = project.tree and project.tree.ServerScriptService
				local place = sss and sss.Place
				table.insert(out, { project = file, server = if place then dir .. "/" .. place["$path"] else "" })
			end
		end
		for _, name in fs.readDir(GAME .. "/places") do
			add(GAME .. "/places/" .. name)
		end
		for _, name in fs.readDir(GAME .. "/places/maps") do
			add(GAME .. "/places/maps/" .. name)
		end
		table.sort(out, function(a, b)
			return a.project < b.project
		end)
		return out
	end

	test("OT-418 every place's server folder has a PurchasesBoot that calls Purchases.start", function()
		local list = places()
		check(#list >= 6, "the hub and every map (found " .. #list .. ")")
		local first: string? = nil
		for _, p in list do
			check(p.server ~= "", p.project .. ": has a server Place folder")
			local boot = p.server .. "/PurchasesBoot.server.luau"
			check(fs.isFile(boot), boot .. " exists")
			if fs.isFile(boot) then
				local src = fs.readFile(boot)
				check(src:find("Purchases.start(", 1, true) ~= nil, boot .. ": calls Purchases.start")
				check(src:find("local ok, err = pcall(function()", 1, true) ~= nil, boot .. ": wrapped in pcall")
				check(src:find("warn(", 1, true) ~= nil, boot .. ": a failure is logged")
				if first == nil then
					first = src
				else
					eq(src, first, boot .. ": the same boot in every place")
				end
			end
		end
	end)

	test("OT-418 no other script sets ProcessReceipt", function()
		local found: { string } = {}
		local function scan(dir: string)
			for _, name in fs.readDir(dir) do
				local path = dir .. "/" .. name
				if fs.isDir(path) then
					scan(path)
				elseif name:sub(-5) == ".luau" then
					local src = fs.readFile(path)
					if src:find("ProcessReceipt%s*=") then
						table.insert(found, path)
					end
				end
			end
		end
		scan(GAME .. "/shared/src")
		scan(GAME .. "/places")
		eq(#found, 1, "exactly one script sets ProcessReceipt: " .. table.concat(found, ", "))
		check(found[1] ~= nil and found[1]:find("shared/src/server/Purchases.luau", 1, true) ~= nil, "Purchases")
	end)

	-- runs a boot script with fake services and a fake require
	local function runBoot(path: string, failRequire: boolean): (any, { string }, any)
		local started: any = nil
		local warned: { string } = {}
		local services = {
			MarketplaceService = { name = "market" },
			Players = { name = "players" },
			ServerScriptService = {
				WaitForChild = function(_self: any, name: string): any
					return {
						name = name,
						WaitForChild = function(_s: any, child: string): any
							return child
						end,
					}
				end,
			},
		}
		local modules = {
			Purchases = {
				start = function(adapters: any)
					started = adapters
				end,
			},
			PremiumConfig = { name = "config" },
			ProfileStore = { name = "profiles" },
		}
		local env = {
			game = {
				GameId = 12345,
				GetService = function(_self: any, name: string): any
					return services[name]
				end,
			},
			require = function(name: string): any
				if failRequire then
					error("no " .. name)
				end
				return modules[name]
			end,
			warn = function(...)
				local parts = {}
				for i = 1, select("#", ...) do
					table.insert(parts, tostring((select(i, ...))))
				end
				table.insert(warned, table.concat(parts, " "))
			end,
			os = os,
			pcall = pcall,
			error = error,
			tostring = tostring,
		}
		local fn = luau.load(fs.readFile(path), { debugName = path, environment = env })
		local ok, err = pcall(fn)
		check(ok, path .. ": the place keeps starting (" .. tostring(err) .. ")")
		return started, warned, services
	end

	test("OT-418 the boot wires the real services and never stops the place", function()
		for _, p in places() do
			local boot = p.server .. "/PurchasesBoot.server.luau"
			if fs.isFile(boot) then
				local adapters, warned, services = runBoot(boot, false)
				check(adapters ~= nil, boot .. ": Purchases.start was called")
				if adapters then
					check(adapters.marketplace == services.MarketplaceService, "MarketplaceService")
					check(adapters.players == services.Players, "Players")
					eq(adapters.profileStore and adapters.profileStore.name, "profiles", "ProfileStore")
					eq(adapters.config and adapters.config.name, "config", "PremiumConfig")
					eq(adapters.universeId, 12345, "this universe (game.GameId)")
					local now = adapters.clock:Now()
					check(type(now) == "number" and math.abs(now - os.time()) <= 2, "a real clock")
					eq(adapters.decisions, nil, "the real ProductPurchaseDecision enum")
				end
				eq(#warned, 0, "no warning when it starts")
				-- a failing require is logged and the place still starts
				local none, warns = runBoot(boot, true)
				eq(none, nil, "nothing started")
				eq(#warns, 1, "one warning")
				check(warns[1] ~= nil and warns[1]:find("[EX] purchases failed", 1, true) ~= nil, "logged")
			end
		end
	end)

	test("OT-418 every product stays disabled and no product id is invented", function()
		local src = fs.readFile(GAME .. "/places/hub/src/server/PurchasesBoot.server.luau")
		check(not src:find("%d%d%d%d%d%d"), "no ids in the boot script")
		check(not src:find("PromptProductPurchase", 1, true), "no prompt is opened")
		check(not src:find("Enabled%s*=%s*true"), "nothing is turned on")
		local cfg = fs.readFile(GAME .. "/shared/src/server/PremiumConfig.luau")
		check(cfg:find("PremiumConfig.Default", 1, true) ~= nil, "products keep their default flags")
	end)
end
