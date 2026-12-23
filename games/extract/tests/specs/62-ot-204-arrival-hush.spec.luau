-- Tests: OT-204 arrival hush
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

	-- OT-204: the arrival hush (Rifts hush host, KillerPressure, KillerAI and MobDirector guards)
	local function ot204Tests()
		local riftRules = loadModule(SHARED .. "RiftRules.luau", {
			script = { Parent = { Config = "Config" } },
			require = function(_: any): any
				return Config
			end,
		})
		local deps: { [string]: any } = { ManifestSchema = ManifestSchema, Markers = Markers, RiftRules = riftRules }
		local renv = table.clone(buildEnv)
		renv.game = {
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
		renv.require = function(key: any): any
			return deps[key] or error("Rifts requires " .. tostring(key))
		end
		local Rifts = loadModule(GAME .. "/shared/src/server/Rifts.luau", renv)
		local Pressure = loadModule(SHARED .. "KillerPressure.luau", buildEnv)
		local V3, CF = roblox.Vector3, roblox.CFrame

		local function hushWorld(): (any, any)
			local manifest = {
				id = "fx",
				playerCap = 4,
				regions = {
					{
						id = "fx",
						unlock = { kind = "open" },
						rifts = {
							{ id = "landing", name = "Landing", default = true },
							{ id = "other", name = "Other" },
						},
					},
				},
			}
			local parts = {}
			for id, x in { landing = 0, other = 200 } do
				local p = roblox.Instance.new("Part")
				p.Size = V3.new(16, 10, 16)
				p.CFrame = CF.new(x, 5, 0)
				p:SetAttribute("RiftId", id)
				table.insert(parts, p)
			end
			return Rifts.new(manifest, parts), roblox.Instance.new("Folder")
		end
		local H = Config.RiftHushSeconds

		test("arrival hush: starts at landing, lasts its time, then a short grace", function()
			local host, player = hushWorld()
			local at = V3.new(2, 3, 2)
			local function pos(_: any): any
				return at
			end
			Rifts.startHush(host, player, "landing", 100)
			eq(player:GetAttribute("RiftHush"), true, "hushed on landing")
			eq(player:GetAttribute("RiftHushGrace"), true, "grace flag with it")
			check(Rifts.isHushed(host, player), "isHushed")
			Rifts.stepHush(host, 100 + H - 0.5, pos)
			eq(player:GetAttribute("RiftHush"), true, "still hushed before the end")
			Rifts.stepHush(host, 100 + H, pos)
			eq(player:GetAttribute("RiftHush"), nil, "ends after RiftHushSeconds")
			check(not Rifts.isHushed(host, player), "no longer hushed")
			eq(player:GetAttribute("RiftHushGrace"), true, "the grace lasts a little longer")
			Rifts.stepHush(host, 100 + H + Rifts.HushGraceSeconds, pos)
			eq(player:GetAttribute("RiftHushGrace"), nil, "grace over")
			Rifts.startHush(host, player, "landing", 200)
			eq(player:GetAttribute("RiftHush"), nil, "one hush per raid (a respawn does not get another)")
		end)

		test("arrival hush: an attack or leaving the zone by 15 studs ends it early", function()
			local host, player = hushWorld()
			local at = V3.new(0, 3, 0)
			local function pos(_: any): any
				return at
			end
			Rifts.startHush(host, player, "landing", 0)
			Rifts.noteAttack(host, player)
			Rifts.stepHush(host, 1, pos)
			eq(player:GetAttribute("RiftHush"), nil, "an attack ends it")
			local host2, p2 = hushWorld()
			Rifts.startHush(host2, p2, "landing", 0)
			at = V3.new(8 + 14, 3, 0) -- 14 studs outside the 16-stud zone
			Rifts.stepHush(host2, 1, pos)
			eq(p2:GetAttribute("RiftHush"), true, "14 studs out: still hushed")
			at = V3.new(8 + 15, 3, 0)
			Rifts.stepHush(host2, 2, pos)
			eq(p2:GetAttribute("RiftHush"), nil, "15 studs out: over")
			local host3, p3 = hushWorld()
			Rifts.startHush(host3, p3, "landing", 0)
			Rifts.stepHush(host3, 1, function()
				return nil
			end)
			eq(p3:GetAttribute("RiftHush"), nil, "a player without a body is not hushed")
			eq(Rifts.outside(host3.byId.landing.part, V3.new(3, 0, -4)), 0, "inside the zone is 0")
		end)

		test("arrival hush: killer pressure never lures toward a hushed player", function()
			local cfg = Config.Pressure
			local killers = {
				{
					pos = V3.new(0, 0, 0),
					home = V3.new(0, 0, 0),
					radius = cfg.MinRoamRadius + 50,
					reach = 1000,
					state = "wander",
					present = true,
				},
			}
			local function rng(): number
				return 0
			end
			local far = V3.new(cfg.CalmDistance + 40, 0, 0)
			local farther = V3.new(cfg.CalmDistance + 80, 0, 0)
			-- control: the same player unhushed is lured toward
			local open = Pressure.new(rng, cfg)
			local order = Pressure.step(open, open.nextAt, killers, { far }, rng, cfg, { false })
			check(order ~= nil, "an open player is lured toward")
			-- hushed: never, at any tick
			local s = Pressure.new(rng, cfg)
			for t = 0, 600, 5 do
				check(Pressure.step(s, t, killers, { far }, rng, cfg, { true }) == nil, `no lure at {t}`)
			end
			-- the nearest player is hushed: the lure goes to the other one
			local s2 = Pressure.new(rng, cfg)
			local o2 = Pressure.step(s2, s2.nextAt, killers, { far, farther }, rng, cfg, { true, false })
			check(o2 ~= nil and o2.goal == farther, "lured toward the player who is not hushed")
			-- without the argument nothing changes
			local s3 = Pressure.new(rng, cfg)
			local o3 = Pressure.step(s3, s3.nextAt, killers, { far, farther }, rng, cfg)
			check(o3 ~= nil and o3.goal == far, "the old call still picks the nearest")
		end)

		test("arrival hush: killers and mobs skip hushed targets; ring spawns stay clear of rifts", function()
			local killer = fs.readFile(GAME .. "/shared/src/server/KillerAI.luau")
			check(
				string.find(killer, 'player:GetAttribute("RiftHush") ~= true', 1, true) ~= nil,
				"KillerAI sense skips"
			)
			local mob = fs.readFile(GAME .. "/shared/src/server/MobDirector.luau")
			check(string.find(mob, 'hushFlag(targets[pi], "RiftHush")', 1, true) ~= nil, "mob percepts skip")
			check(string.find(mob, "HUSH_CLEARANCE = 40", 1, true) ~= nil, "40-stud rift clearance")
			check(string.find(mob, "nearestGraced", 1, true) ~= nil, "no first ring spawn for a hushed player")
			local raid = fs.readFile(GAME .. "/shared/src/server/RaidManager.luau")
			check(string.find(raid, "Rifts.startHush(", 1, true) ~= nil, "hush starts at landing")
			check(string.find(raid, "Rifts.noteAttack(", 1, true) ~= nil, "a swing ends it")
			check(string.find(raid, "Rifts.stepHush(", 1, true) ~= nil, "stepped on the server")
			check(
				string.find(raid, "Config.Pressure,\n\t\t\t\t\thushed", 1, true) ~= nil,
				"pressure gets the hushed list"
			)
		end)
	end
	ot204Tests()
end
