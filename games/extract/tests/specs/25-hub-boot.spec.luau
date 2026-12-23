-- Tests: hub boot
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local scan = _ExtractTestCtx.scan
	local test = _ExtractTestCtx.test

	-- Hub boot ---------------------------------------------------------------------------------
	-- Live bug (Dec 4): HubSky wrote workspace.FallenPartsDestroyHeight, which game scripts may
	-- not write. The error killed the hub's Main before the terrain, the hub content and the
	-- remotes existed: players spawned on the bare SpawnLocation in an empty sky, and the client
	-- HUD waited forever on EX_Remotes.

	-- Engine properties a game script cannot write (they throw "lacking capability ...").
	local CAPABILITY_GATED_WRITES = { "FallenPartsDestroyHeight" }

	test("no game script writes a capability-gated engine property", function()
		local files: { string } = {}
		scan(GAME .. "/shared/src", files)
		scan(GAME .. "/places", files)
		for _, path in files do
			for lineNo, line in string.split(fs.readFile(path), "\n") do
				local code = string.gsub(line, "%-%-.*$", "")
				for _, prop in CAPABILITY_GATED_WRITES do
					check(
						not string.find(code, "%." .. prop .. "%s*=[^=]"),
						`{path}:{lineNo} writes {prop}, which game scripts cannot write (set it in the project file instead)`
					)
				end
			end
		end
	end)

	-- Runs the real hub Main.server.luau against fake modules. `failing` makes those modules'
	-- method throw. Returns the call order, the warnings and the attributes set on workspace.
	local function bootHub(failing: { [string]: boolean }): ({ string }, { string }, { [string]: any })
		local calls: { string } = {}
		local warnings: { string } = {}
		local attrs: { [string]: any } = {}
		local function fake(name: string, method: string, ret: any?): any
			return {
				__fake = name,
				[method] = function()
					table.insert(calls, name .. "." .. method)
					if failing[name] then
						error(name .. " exploded")
					end
					return ret
				end,
			}
		end
		local place = {
			HubTerrain = fake("HubTerrain", "build"),
			HubWorld = fake("HubWorld", "build", "world"),
			HubSky = fake("HubSky", "apply"),
			HubSafety = fake("HubSafety", "start"),
			HubBridges = fake("HubBridges", "build"),
			HubBeacon = fake("HubBeacon", "build"),
			HubIslands = fake("HubIslands", "build"),
			HubStageService = fake("HubStageService", "start"),
			HubEvolved = fake("HubEvolved", "start"),
		}
		local framework = {
			Remotes = fake("Remotes", "init"),
			HubServer = fake("HubServer", "start"),
			HubEvolution = fake("HubEvolution", "start"),
		}
		local function container(children: { [string]: any }): any
			return {
				WaitForChild = function(_, name: string)
					local c = children[name]
					if c == nil then
						error("infinite yield on " .. name)
					end
					return c
				end,
			}
		end
		local env = {
			pcall = pcall,
			warn = function(...: any)
				table.insert(warnings, table.concat({ ... }, " "))
			end,
			tostring = tostring,
			require = function(m: any)
				return m
			end,
			game = {
				GetService = function(_, _name: string)
					return container({ Framework = container(framework) })
				end,
			},
			script = { Parent = container(place) },
			workspace = {
				SetAttribute = function(_, k: string, v: any)
					attrs[k] = v
					table.insert(calls, "ready:" .. k)
				end,
			},
		}
		loadModule(GAME .. "/places/hub/src/server/Main.server.luau", env)
		return calls, warnings, attrs
	end

	local function indexOf(list: { string }, value: string): number
		for i, v in list do
			if v == value then
				return i
			end
		end
		return math.huge
	end

	test("hub boot: remotes are created first, the core before the extras, ready last", function()
		local calls, warnings, attrs = bootHub({})
		eq(#warnings, 0, "no warnings on a clean boot")
		eq(calls[1], "Remotes.init", "remotes before anything else")
		eq(calls[#calls], "ready:EX_HubReady", "ready flag last")
		eq(attrs.EX_HubReady, true, "EX_HubReady set")
		local core = math.max(indexOf(calls, "HubTerrain.build"), indexOf(calls, "HubServer.start"))
		for _, extra in { "HubBridges.build", "HubBeacon.build", "HubIslands.build", "HubStageService.start" } do
			check(indexOf(calls, extra) > core, extra .. " runs after the terrain and HubServer")
		end
		check(indexOf(calls, "HubSafety.start") < indexOf(calls, "HubTerrain.build"), "void safety before the terrain")
		for _, name in { "HubSky.apply", "HubWorld.build" } do
			check(indexOf(calls, name) < math.huge, name .. " ran")
		end
	end)

	test("hub boot: any one failing subsystem leaves everything else running", function()
		for failingName in
			{
				HubSky = true,
				HubSafety = true,
				HubBridges = true,
				HubBeacon = true,
				HubIslands = true,
				HubStageService = true,
				HubTerrain = true,
				Remotes = true,
			}
		do
			local calls, warnings, attrs = bootHub({ [failingName] = true })
			eq(#warnings, 1, failingName .. " failure is reported once")
			check(
				string.find(warnings[1], failingName .. " exploded", 1, true),
				failingName .. " warning names the error"
			)
			eq(attrs.EX_HubReady, true, failingName .. ": hub still reports ready")
			for _, must in { "HubTerrain.build", "HubWorld.build", "HubServer.start" } do
				check(indexOf(calls, must) < math.huge, `{failingName} failing must not stop {must}`)
			end
			for _, extra in
				{ "HubSky.apply", "HubBridges.build", "HubBeacon.build", "HubIslands.build", "HubStageService.start" }
			do
				if
					extra
					~= failingName
						.. "."
						.. (
							if failingName == "HubStageService"
								then "start"
								elseif failingName == "HubSky" then "apply"
								else "build"
						)
				then
					check(indexOf(calls, extra) < math.huge, `{failingName} failing must not stop {extra}`)
				end
			end
		end
		-- the hub world failing still sets ready, and later extras still run
		local calls, _, attrs = bootHub({ HubServer = true })
		eq(attrs.EX_HubReady, true, "ready even when HubServer fails")
		check(indexOf(calls, "HubIslands.build") < math.huge, "extras still run when HubServer fails")
	end)

	test("hub client Main keeps the HUD up when a cosmetic module fails", function()
		local src = fs.readFile(GAME .. "/places/hub/src/client/Main.client.luau")
		local hud = string.find(src, "HubHud.start()", 1, true)
		local pcallAt = string.find(src, "(pcall :: any)(", 1, true)
		check(hud and pcallAt and hud < pcallAt, "HubHud starts before the guarded cosmetic extras")
		check(string.find(src, "HubSkyFx", 1, true) and string.find(src, "HubVisuals", 1, true), "extras still started")
	end)

	test("Lantern Wake and Gilded Oath: five distinct stages, valid parts and open crown sockets", function()
		local schema = loadModule(SHARED .. "HubStageSchema.luau")
		local landmarks = {
			horror = { "LeaningTarp", "VigilBack", "ChapelBell", "WatchtowerStone", "SpireLantern" },
			fantasy = { "PavilionFrontRoof", "RoundTable0", "GreatHallRear", "KeepTower", "GoldenCrest" },
		}
		local allowedFx = { sway = true, spin = true, bob = true, flicker = true }
		for factionId, want in landmarks do
			local spec = loadModule(SHARED .. "HubStageSpecs/" .. factionId .. ".luau")
			local faction = loadModule(SHARED .. "Factions/" .. factionId .. ".luau")
			local ok, reasons = schema.validate(spec, faction)
			check(ok, factionId .. ": " .. table.concat(reasons, "; "))
			local active, allParts = {}, {}
			for stage = 1, 5 do
				for _, group in spec.groups do
					if group.stage == stage then
						active[group.id] = group
						for _, id in group.remove or {} do
							active[id] = nil
						end
						for _, part in group.parts do
							check(not allParts[part.name], factionId .. " duplicate animation target " .. part.name)
							allParts[part.name] = part
						end
					end
				end
				local current, partCount, lightCount = {}, 3, 0 -- common turf, beacon and plaque
				local primary, accent = false, false
				for _, group in active do
					for _, part in group.parts do
						current[part.name] = part
						partCount += 1
						if part.glow then
							lightCount += 1
						end
						primary = primary or part.color == "primary"
						accent = accent or part.color == "accent"
						local a = part.cf.rotY or 0
						local ca, sa = math.cos(a), math.sin(a)
						for _, x in { -part.size[1] / 2, part.size[1] / 2 } do
							for _, z in { -part.size[3] / 2, part.size[3] / 2 } do
								local px = part.cf.x + x * ca + z * sa
								local pz = part.cf.z - x * sa + z * ca
								check(px * px + pz * pz <= 46 ^ 2, factionId .. ": rotated bounds " .. part.name)
							end
						end
					end
				end
				check(partCount <= schema.Budgets[stage] and lightCount <= 12, factionId .. " active render budget")
				check(primary and accent, factionId .. " booth tint tokens at each stage")
				check(current[want[stage]] ~= nil, factionId .. " stage landmark " .. stage)
				if stage > 1 then
					check(current[want[stage - 1]] == nil, factionId .. " previous main structure replaced")
				end
				if stage == 5 then
					local socket = current.CrownSocket
					check(socket ~= nil, factionId .. ": exact CrownSocket name")
					local top = socket.cf.y + socket.size[2] / 2
					for name, part in current do
						if name ~= "CrownSocket" and not string.find(name, "CrownRim", 1, true) then
							check(part.cf.y + part.size[2] / 2 <= top, factionId .. " socket is on the highest roof")
						end
					end
				end
			end
			for _, fx in spec.fx do
				check(allParts[fx.part] and allowedFx[fx.kind], factionId .. " valid animation cue " .. fx.part)
			end
		end
	end)

	test("Orbital Salvage and Neon Syndicate: five fresh stage silhouettes within render budgets", function()
		local schema = loadModule(SHARED .. "HubStageSchema.luau")
		local landmarks = {
			scifi = { "BuriedPod", "PrefabHabShell", "GreenhouseDome", "HangarRoof", "DockingSpire" },
			cyberpunk = { "TerminalBody", "Container2", "DataVault", "HoloBillboard", "ArcologyTier4" },
		}
		for factionId, mustSee in landmarks do
			local spec = loadModule(SHARED .. "HubStageSpecs/" .. factionId .. ".luau")
			local faction = loadModule(SHARED .. "Factions/" .. factionId .. ".luau")
			local valid, errorsFound = schema.validate(spec, faction)
			check(valid, factionId .. ": " .. table.concat(errorsFound, "; "))
			local active, descriptors = {}, {}
			for stage = 1, 5 do
				for _, group in spec.groups do
					if group.stage == stage then
						active[group.id] = group
						for _, obsolete in group.remove or {} do
							active[obsolete] = nil
						end
						for _, part in group.parts do
							check(not descriptors[part.name], factionId .. " duplicate " .. part.name)
							descriptors[part.name] = part
						end
					end
				end
				local built = {}
				local partsCount, neonCount, lightsCount, glassCount = 3, 1, 0, 0 -- shared turf, plaque and beacon
				local usedPrimary, usedAccent = false, false
				for _, group in active do
					for _, part in group.parts do
						built[part.name] = part
						partsCount += 1
						neonCount += if part.material == "Neon" then 1 else 0
						lightsCount += if part.glow then 1 else 0
						glassCount += if part.material == "Glass" then 1 else 0
						usedPrimary = usedPrimary or part.color == "primary"
						usedAccent = usedAccent or part.color == "accent"
						local ca, sa = math.cos(part.cf.rotY or 0), math.sin(part.cf.rotY or 0)
						for _, x in { -part.size[1] / 2, part.size[1] / 2 } do
							for _, z in { -part.size[3] / 2, part.size[3] / 2 } do
								check(
									(part.cf.x + ca * x + sa * z) ^ 2 + (part.cf.z - sa * x + ca * z) ^ 2 <= 46 ^ 2,
									factionId .. " rotated bounds " .. part.name
								)
							end
						end
					end
				end
				check(
					partsCount <= schema.Budgets[stage] and neonCount <= 40 and lightsCount <= 12 and glassCount <= 8,
					factionId .. " render budget"
				)
				check(usedPrimary and usedAccent, factionId .. " faction palette")
				check(
					built[mustSee[stage]] ~= nil and (stage == 1 or built[mustSee[stage - 1]] == nil),
					factionId .. " silhouette replacement"
				)
				if stage == 5 then
					local socket = built.CrownSocket
					check(socket ~= nil, factionId .. " crown socket")
					local roof = socket.cf.y + socket.size[2] / 2
					for name, part in built do
						if name ~= "CrownSocket" and not string.find(name, "Cradle", 1, true) then
							check(
								part.cf.y + part.size[2] / 2 <= roof,
								factionId .. " empty highest rooftop for the crown"
							)
						end
					end
				end
			end
			local spin, bob, flicker = 0, 0, 0
			for _, fx in spec.fx do
				check(descriptors[fx.part] ~= nil, factionId .. " animation target " .. fx.part)
				if fx.kind == "spin" then
					spin += 1
					check(fx.pivot ~= nil, "segments share the ring pivot")
				elseif fx.kind == "bob" then
					bob += 1
				elseif fx.kind == "flicker" then
					flicker += 1
				else
					error("unexpected animation kind: " .. fx.kind)
				end
			end
			check(
				spin == 12 and bob >= 2 and (factionId ~= "cyberpunk" or flicker >= 1),
				factionId .. " optional motion cues"
			)
		end
	end)

	test("Toon Brigade, Rust Caravan and Dust Creek: stages replace silhouettes within mobile budgets", function()
		local schema = loadModule(SHARED .. "HubStageSchema.luau")
		local focal = {
			cartoon = { "UmbrellaPole", "StagePlatform", "MarqueeBoard", "BigTopFlag", "StudioDome" },
			postapoc = { "WreckedWagonBed", "ScrapLookout", "WorkshopAnvil", "WatchCab", "FortressGate" },
			western = { "HitchRail", "StoreNameboard", "JailWindow", "TownSquareBell", "ClockTower" },
		}
		local motion = { cartoon = "StudioStar", postapoc = "TurbineBlade1_1", western = "ClockMinute" }
		for factionId, stages in focal do
			local spec = loadModule(SHARED .. "HubStageSpecs/" .. factionId .. ".luau")
			local faction = loadModule(SHARED .. "Factions/" .. factionId .. ".luau")
			local ok, errorsFound = schema.validate(spec, faction)
			check(ok, factionId .. ": " .. table.concat(errorsFound, "; "))
			local active, named = {}, {}
			for stage = 1, 5 do
				for _, group in spec.groups do
					if group.stage == stage then
						active[group.id] = group.parts
						for _, replaced in group.remove or {} do
							active[replaced] = nil
						end
						for _, p in group.parts do
							check(named[p.name] == nil, factionId .. " duplicate target: " .. p.name)
							named[p.name] = p
						end
					end
				end
				local visible, partCount, lights = {}, 3, 0 -- common turf, plaque and far beacon
				local primary, accent = false, false
				for _, pieces in active do
					for _, p in pieces do
						visible[p.name] = p
						partCount += 1
						lights += if p.glow then 1 else 0
						primary = primary or p.color == "primary"
						accent = accent or p.color == "accent"
						local angle = p.cf.rotY or 0
						local ca, sa = math.cos(angle), math.sin(angle)
						for _, x in { -p.size[1] / 2, p.size[1] / 2 } do
							for _, z in { -p.size[3] / 2, p.size[3] / 2 } do
								local px, pz = p.cf.x + x * ca + z * sa, p.cf.z - x * sa + z * ca
								check(px * px + pz * pz <= 46 ^ 2, factionId .. " rotated island bounds: " .. p.name)
							end
						end
					end
				end
				check(
					partCount <= schema.Budgets[stage] and lights <= 12,
					factionId .. " capped rendered parts and lights"
				)
				check(primary and accent, factionId .. " palette tokens")
				check(visible[stages[stage]] ~= nil, factionId .. " distinct stage " .. stage)
				if stage > 1 then
					check(visible[stages[stage - 1]] == nil, factionId .. " replaced previous focus")
				end
				if stage == 5 then
					local socket = visible.CrownSocket
					check(socket ~= nil, factionId .. " empty crown socket")
					for name, p in visible do
						if not string.find(name, "CrownCradle", 1, true) then
							check(
								p.cf.y + p.size[2] / 2 <= socket.cf.y + socket.size[2] / 2,
								factionId .. " socket on highest roof"
							)
						end
					end
				end
			end
			local finalMotion = false
			for _, fx in spec.fx do
				check(named[fx.part] ~= nil, factionId .. " declared FX target " .. fx.part)
				if fx.part == motion[factionId] and fx.kind == "spin" then
					finalMotion = true
				end
			end
			check(finalMotion, factionId .. " final stage has its spin cue")
		end
	end)

	test("inventory icon files: every ItemDb id has an original 256px RGBA image", function()
		local art = loadModule(SHARED .. "ItemIcons.luau")
		local dir = GAME .. "/art/item-icons/"
		local pendingList = loadModule(dir .. "pending-icons.luau")
		local pending = {}
		for _, id in pendingList do
			check(type(id) == "string" and ItemDb.isItem(id), "pending-icons names a known item: " .. tostring(id))
			pending[id] = true
		end
		local known = {}
		local function dimension(png, offset)
			local a, b, c, d = string.byte(png, offset, offset + 3)
			return ((a * 256 + b) * 256 + c) * 256 + d
		end
		for _, item in ItemDb.List do
			known[item.id] = true
			if pending[item.id] then
				if art.files[item.id] == nil then
					eq(art.imageFor(item.id), nil, "pending item keeps initials fallback")
				end
				continue
			end
			local filename = art.files[item.id]
			eq(filename, item.id .. ".png", "one corresponding icon file")
			local png = fs.readFile(dir .. filename)
			eq(string.sub(png, 1, 8), "\137PNG\r\n\26\n", item.id .. " PNG signature")
			eq(string.sub(png, 13, 16), "IHDR", item.id .. " PNG header")
			eq(dimension(png, 17), 256, item.id .. " width")
			eq(dimension(png, 21), 256, item.id .. " height")
			eq(string.byte(png, 26), 6, item.id .. " RGBA")
			local id = art.icons[item.id]
			if id == nil then
				eq(art.imageFor(item.id), nil, "unuploaded item keeps initials fallback")
			else
				check(type(id) == "number" and id > 0 and id < math.huge and id % 1 == 0, "positive integer image id")
			end
		end
		for id in art.files do
			check(known[id], "icon file registry names an unknown item: " .. id)
		end
		for id in art.icons do
			check(known[id], "image registry names an unknown item: " .. id)
		end
		for _, filename in fs.readDir(dir) do
			if string.sub(filename, -4) == ".png" and filename ~= "preview.png" then
				check(known[string.sub(filename, 1, -5)], "PNG has no ItemDb entry: " .. filename)
			end
		end
		check(fs.isFile(dir .. "preview.png"), "48-pixel contact sheet")
	end)

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.bootHub = bootHub
	_ExtractTestCtx.indexOf = indexOf
end
