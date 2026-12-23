-- Tests: OT-203 rift exfil
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local ManifestSchema = _ExtractTestCtx.ManifestSchema
	local Markers = _ExtractTestCtx.Markers
	local SHARED = _ExtractTestCtx.SHARED
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	-- OT-203: rift exfil rules (Rifts state host, Extraction gate and noise, Escort, RaidManager)
	local function ot203Tests()
		local riftRules = loadModule(SHARED .. "RiftRules.luau", {
			script = { Parent = { Config = "Config" } },
			require = function(_: any): any
				return Config
			end,
		})
		local sharedDeps: { [string]: any } =
			{ ManifestSchema = ManifestSchema, Markers = Markers, RiftRules = riftRules }
		local function fakeServices(): any
			return {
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
		end
		local renv = table.clone(buildEnv)
		renv.game = fakeServices()
		renv.require = function(key: any): any
			return sharedDeps[key] or error("Rifts requires " .. tostring(key))
		end
		local Rifts = loadModule(GAME .. "/shared/src/server/Rifts.luau", renv)
		local V3, CF = roblox.Vector3, roblox.CFrame

		local noiseLog: { any } = {}
		local xdeps: { [string]: any } = {
			Config = Config,
			Noise = {
				emit = function(pos, radius, kind)
					table.insert(noiseLog, { pos = pos, radius = radius, kind = kind })
				end,
			},
			Zones = {
				rootOf = function(player)
					return if player.at then { Position = player.at } else nil
				end,
				contains = function(zone, point)
					local d = point - zone.CFrame.Position
					return math.abs(d.X) <= zone.Size.X / 2 and math.abs(d.Z) <= zone.Size.Z / 2
				end,
			},
		}
		local xenv = table.clone(buildEnv)
		xenv.game = fakeServices()
		xenv.script = { Parent = { Noise = "Noise", Zones = "Zones" } }
		xenv.require = function(key: any): any
			return xdeps[key] or error("Extraction requires " .. tostring(key))
		end
		xenv.task = { spawn = function() end, wait = function() end }
		local Extraction = loadModule(GAME .. "/shared/src/server/Extraction.luau", xenv)

		local function exitWorld(): (any, any, { any }, any)
			local manifest = {
				id = "fx",
				playerCap = 4,
				regions = {
					{
						id = "fx",
						unlock = { kind = "open" },
						rifts = { { id = "home", name = "Home", default = true }, { id = "far", name = "Far" } },
					},
					{
						id = "fx_locked",
						unlock = { kind = "date", utc = "2099-01-01" },
						rifts = { { id = "l1", name = "Locked One" }, { id = "l2", name = "Locked Two" } },
					},
				},
			}
			local parts = {}
			local xs = { home = -100, far = 100, l1 = 0, l2 = 60 }
			for id, x in xs do
				local p = roblox.Instance.new("Part")
				p.Size = V3.new(16, 10, 16)
				p.CFrame = CF.new(x, 5, 0)
				p:SetAttribute("RiftId", id)
				p:SetAttribute("RiftName", id)
				table.insert(parts, p)
			end
			local field = roblox.Instance.new("Part")
			field.Size = V3.new(16, 10, 16)
			field.CFrame = CF.new(0, 5, 150)
			field:SetAttribute("ExtractName", "Field Gate")
			local host = Rifts.new(manifest, parts)
			Rifts.resolve(host, manifest, nil) -- the squad drops at "home"
			return manifest, host, parts, field
		end
		local function partOf(host: any, id: string): any
			return host.byId[id].part
		end

		test("rift exfil: settle, home lock, final call and locked regions gate every exit", function()
			local _, host, _, field = exitWorld()
			local raid = 900
			eq(host.drop.riftId, "home", "the squad's home rift")
			local function open(zone: any, t: number, len: number?): boolean
				return (Rifts.gate(host, zone, t, len or raid))
			end
			check(not open(partOf(host, "far"), 59), "no rift at 59 s")
			check(not open(field, 59), "no field exit at 59 s")
			local _, left = Rifts.gate(host, field, 20, raid)
			eq(left, 40, "seconds left to the settle")
			check(open(partOf(host, "far"), 60), "an ordinary rift at 60 s")
			check(open(field, 60), "a field exit at 60 s")
			check(not open(partOf(host, "home"), 149), "home rift sealed at 149 s")
			check(open(partOf(host, "home"), 150), "home rift open at 150 s")
			check(not open(partOf(host, "l1"), 400), "a locked region's rift is sealed")
			check(not open(partOf(host, "l1"), 895), "even in the final call")
			-- a 150 s raid: the final call starts at 30 s and lifts the settle and the home lock
			check(not open(partOf(host, "far"), 29, 150), "settling before the final call")
			check(open(partOf(host, "far"), 30, 150), "final call lifts the settle")
			check(open(partOf(host, "home"), 30, 150), "final call lifts the home lock")
			check(open(field, 30, 150), "and the field exits' settle")
		end)

		test("rift exfil: states are published as RiftState and RiftSealedLeft", function()
			local _, host = exitWorld()
			check(Rifts.publish(host, 10, 900), "first publish changes states")
			eq(partOf(host, "far"):GetAttribute("RiftState"), "sealed", "far sealed while settling")
			eq(partOf(host, "far"):GetAttribute("RiftSealedLeft"), 50, "50 s left")
			eq(partOf(host, "home"):GetAttribute("RiftSealedLeft"), 140, "home lock 140 s left")
			check(not Rifts.publish(host, 11, 900), "only the seconds changed")
			eq(partOf(host, "far"):GetAttribute("RiftSealedLeft"), 49, "seconds tick")
			check(Rifts.publish(host, 60, 900), "far opens")
			eq(partOf(host, "far"):GetAttribute("RiftState"), "open", "open")
			eq(partOf(host, "far"):GetAttribute("RiftSealedLeft"), 0, "no countdown when open")
			Rifts.noteExit(host, "far", 300)
			Rifts.publish(host, 301, 900)
			eq(partOf(host, "far"):GetAttribute("RiftState"), "closing", "closing after an exit")
			eq(partOf(host, "l1"):GetAttribute("RiftState"), "sealed", "locked region")
			local info = Rifts.info(host)
			for _, r in info.rifts do
				if r.id == "far" then
					eq(r.state, "closing", "RiftInfo carries the state")
				end
			end
		end)

		test("rift exfil: closing blocks a new countdown, not one in progress; rifts are louder", function()
			local _, host, _, field = exitWorld()
			local now = 300
			local far = partOf(host, "far")
			local progress: { [any]: { any } } = {}
			local extracted: { any } = {}
			local a = { name = "a", at = V3.new(100, 3, 0) }
			local b = { name = "b", at = nil :: any }
			local c = { name = "c", at = nil :: any }
			local f = { name = "f", at = V3.new(0, 3, 150) }
			local players = { a, b, c, f }
			local state = Extraction.new({
				zones = { field, far },
				isActive = function()
					return true
				end,
				raiders = function()
					return table.clone(players)
				end,
				onProgress = function(p, info)
					progress[p] = progress[p] or {}
					table.insert(progress[p], info)
				end,
				onExtract = function(p, name, zone)
					table.insert(extracted, { p = p, name = name, zone = zone })
					if host.byPart[zone] then
						Rifts.noteExit(host, host.byPart[zone].id, now)
					end
					table.remove(players, table.find(players, p))
				end,
				gate = function(zone)
					return Rifts.gate(host, zone, now, 900)
				end,
				noiseRadius = function(zone)
					return if host.byPart[zone] then Config.RiftNoiseRadius else Extraction.FieldNoiseRadius
				end,
			})
			table.clear(noiseLog)
			-- a starts, b starts 1 s later
			for _ = 1, 5 do
				Extraction.step(state, 0.2)
				now += 0.2
			end
			b.at = V3.new(102, 3, 2)
			local radii = {}
			for _, n in noiseLog do
				radii[n.radius] = true
				eq(n.kind, "extract", "extract noise")
			end
			check(radii[45] and radii[35], "rift countdowns are 45, field exits 35")
			-- run until a extracts at the rift (8 s): b is mid-countdown when the rift closes
			local guard = 0
			while #extracted == 0 and guard < 100 do
				Extraction.step(state, 0.2)
				now += 0.2
				guard += 1
			end
			eq(extracted[1].zone, far, "first exit at the rift")
			eq(extracted[1].name, "far", "rift zones are named by RiftName")
			eq((Rifts.stateOf(host, "far", now, 900)), "closing", "the rift is closing")
			-- c walks in now: blocked, with the seconds left
			c.at = V3.new(98, 3, -2)
			Extraction.step(state, 0.2)
			now += 0.2
			local last = progress[c][#progress[c]]
			check(last.active == false and last.sealed == true, "c gets a sealed message")
			check(type(last.remaining) == "number" and last.remaining > 0, "with seconds left")
			local count = #progress[c]
			Extraction.step(state, 0.2) -- same whole second: no repeat
			eq(#progress[c], count, "the sealed message is not repeated every tick")
			-- b, already counting, still gets out
			guard = 0
			while table.find(players, b) and guard < 100 do
				Extraction.step(state, 0.2)
				now += 0.2
				guard += 1
			end
			local bOut = false
			for _, e in extracted do
				bOut = bOut or e.p == b
			end
			check(bOut, "b finished the countdown it started before the closing")
			local cOut = false
			for _, e in extracted do
				cOut = cOut or e.p == c
			end
			check(not cOut, "c did not start while the rift was closing")
		end)

		test("rift exfil: escort counts rifts, RaidManager feeds rifts and records the exit kind", function()
			local escort = fs.readFile(GAME .. "/shared/src/server/QuestObjectives/Escort.luau")
			check(string.find(escort, "rifts: { BasePart }?", 1, true) ~= nil, "Escort takes rift zones")
			check(string.find(escort, "for _, part in opts.rifts do", 1, true) ~= nil, "rifts are extract goals")
			local raid = fs.readFile(GAME .. "/shared/src/server/RaidManager.luau")
			check(string.find(raid, "table.insert(exitZones, part)", 1, true) ~= nil, "rift zones are exits")
			check(string.find(raid, "Rifts.gate(rifts, zone", 1, true) ~= nil, "every exit is gated")
			check(string.find(raid, "Config.RiftNoiseRadius", 1, true) ~= nil, "rift noise radius")
			check(string.find(raid, 'r.exitKind = if rift then "rift" else "field"', 1, true) ~= nil, "exit kind")
			check(string.find(raid, "r.exitHome =", 1, true) ~= nil, "home exit")
			check(string.find(raid, "Rifts.noteExit(", 1, true) ~= nil, "an exit closes the rift")
			check(not string.find(raid, 'Remotes.on("Rift', 1, true), "no new client remote")
			local x = fs.readFile(GAME .. "/shared/src/server/Extraction.luau")
			check(string.find(x, "sealed = true", 1, true) ~= nil, "the sealed message rides on ExtractProgress")
		end)
	end
	ot203Tests()
end
