-- Tests: OT-202 rift drop
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local ManifestSchema = _ExtractTestCtx.ManifestSchema
	local Markers = _ExtractTestCtx.Markers
	local Net = _ExtractTestCtx.Net
	local SHARED = _ExtractTestCtx.SHARED
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local netServerToClient = _ExtractTestCtx.netServerToClient
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	-- OT-202: the drop at the chosen rift point (server/Rifts.luau, RaidManager, MapLoader, RiftInfo)
	local function ot202Tests()
		local riftRules = loadModule(SHARED .. "RiftRules.luau", {
			script = { Parent = { Config = "Config" } },
			require = function(_: any): any
				return Config
			end,
		})
		local sharedDeps = { ManifestSchema = ManifestSchema, Markers = Markers, RiftRules = riftRules }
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
		env.require = function(key: any): any
			return sharedDeps[key] or error("Rifts requires " .. tostring(key))
		end
		local Rifts = loadModule(GAME .. "/shared/src/server/Rifts.luau", env)
		local V3, CF = roblox.Vector3, roblox.CFrame

		local function dropWorld(): (any, { any })
			local manifest = {
				id = "fx",
				playerCap = 4,
				size = { x = 400, z = 400 },
				regions = {
					{
						id = "fx",
						unlock = { kind = "open" },
						rifts = {
							{ id = "a_gate", name = "Gate" },
							{ id = "b_yard", name = "Yard", default = true },
						},
					},
					{
						id = "fx_east",
						unlock = { kind = "open" },
						rifts = { { id = "c_dock", name = "Dock" }, { id = "d_mill", name = "Mill" } },
					},
					{
						id = "fx_north",
						unlock = { kind = "date", utc = "2099-01-01" },
						rifts = { { id = "e_tower", name = "Tower" }, { id = "f_wall", name = "Wall" } },
					},
				},
			}
			local parts = {}
			local at = { a_gate = -100, b_yard = 100, c_dock = 0, d_mill = 60, e_tower = -60, f_wall = 140 }
			for id, x in at do
				local p = roblox.Instance.new("Part")
				p.Size = V3.new(16, 10, 16)
				p.CFrame = CF.new(x, 5, 40)
				p:SetAttribute("RiftId", id)
				table.insert(parts, p)
			end
			return manifest, parts
		end
		local function floorAtZero(_x: number, _top: number, _z: number, _depth: number): number?
			return 0
		end

		test("rift drop: a valid pick lands the squad on one rift's ring, one slot each", function()
			local manifest, parts = dropWorld()
			local host = Rifts.new(manifest, parts)
			check(Rifts.hasRifts(host), "the map has rifts")
			eq(#host.list, 6, "every manifest rift with a marker")
			local td = { regionId = "fx_east", riftId = "d_mill" }
			local seenSlots, spots = {}, {}
			for i = 1, 4 do
				local drop = Rifts.resolve(host, manifest, table.clone(td))
				eq(drop.regionId, "fx_east", `player {i} region`)
				eq(drop.riftId, "d_mill", `player {i} rift`)
				local slot = Rifts.claimSlot(host, drop.riftId)
				check(not seenSlots[slot], `player {i} gets a new slot ({slot})`)
				seenSlots[slot] = true
				local pos = Rifts.landing(host, host.byId.d_mill, slot, floorAtZero)
				local d = math.sqrt((pos.X - 60) ^ 2 + (pos.Z - 40) ^ 2)
				check(math.abs(d - 4) < 1e-6, `player {i} on the ring (radius 4): {d}`)
				eq(pos.Y, 3, "root 3 studs over the floor")
				for _, other in spots do
					check((other - pos).Magnitude > 1, "slots are distinct places")
				end
				table.insert(spots, pos)
			end
			eq(Rifts.claimSlot(host, "d_mill"), 1, "a fifth arrival wraps to slot 1 (ring = playerCap)")
			eq(Rifts.claimSlot(host, "c_dock"), 1, "slots count per rift")
		end)

		test("rift drop: bad, other-region, wrong-type and missing data give the default rift", function()
			local cases: { [string]: any } = {
				unknown = { regionId = "fx", riftId = "nowhere" },
				otherRegion = { regionId = "fx", riftId = "c_dock" },
				number = { regionId = "fx", riftId = 42 },
				long = { regionId = "fx", riftId = string.rep("b", 300) },
				noRift = { regionId = "fx" },
				lockedRegion = { regionId = "fx_north", riftId = "e_tower" },
				notATable = "b_yard",
			}
			for label, td in cases do
				local manifest, parts = dropWorld()
				local host = Rifts.new(manifest, parts)
				local drop = Rifts.resolve(host, manifest, td)
				eq(drop.regionId, "fx", label .. ": default region")
				eq(drop.riftId, "b_yard", label .. ": default rift")
			end
			-- no data at all on a fresh raid: the default rift of the default region
			local manifest, parts = dropWorld()
			local host = Rifts.new(manifest, parts)
			local first = Rifts.resolve(host, manifest, nil)
			eq(first.riftId, "b_yard", "no teleport data: default rift")
			-- a squad dropped at c_dock; a rejoin without data joins that drop, not the default
			local m2, p2 = dropWorld()
			local h2 = Rifts.new(m2, p2)
			eq(Rifts.resolve(h2, m2, { regionId = "fx_east", riftId = "c_dock" }).riftId, "c_dock", "squad drop")
			local rejoin = Rifts.resolve(h2, m2, nil)
			eq(rejoin.riftId, "c_dock", "a rejoin lands at the raid's rift")
			eq(rejoin.regionId, "fx_east", "and in its region")
			-- a marker missing for the resolved rift: the default region's default instead
			local m3, p3 = dropWorld()
			for i = #p3, 1, -1 do
				if p3[i]:GetAttribute("RiftId") == "c_dock" then
					table.remove(p3, i)
				end
			end
			local h3 = Rifts.new(m3, p3)
			local d3 = Rifts.resolve(h3, m3, { regionId = "fx_east", riftId = "c_dock" })
			eq(d3.riftId, "b_yard", "missing marker: default rift")
			eq(d3.regionId, "fx", "missing marker: default region")
		end)

		test("rift drop: a map without rifts keeps EX_RaidSpawn; landing falls back to the centre", function()
			local manifest = { id = "plain", playerCap = 4, size = { x = 400, z = 400 } }
			local host = Rifts.new(manifest, {})
			check(not Rifts.hasRifts(host), "no rifts")
			local drop = Rifts.resolve(host, manifest, { regionId = "plain", riftId = "a_gate" })
			eq(drop.regionId, "plain", "region resolves as before")
			check(drop.riftId == nil, "no rift: RaidManager uses EX_RaidSpawn")
			-- no floor under the slot or the centre: the zone's bottom
			local m, parts = dropWorld()
			local h = Rifts.new(m, parts)
			local pos = Rifts.landing(h, h.byId.a_gate, 2, function()
				return nil
			end)
			eq(pos.X, -100, "centre x")
			eq(pos.Z, 40, "centre z")
			eq(pos.Y, 3, "zone bottom + 3")
			-- the RaidManager wiring: rift first, the random EX_RaidSpawn only without one
			local src = fs.readFile(GAME .. "/shared/src/server/RaidManager.luau")
			local onChar = string.match(src, "local function onCharacter.-\n\tend\n") or ""
			local landing = string.find(onChar, "Rifts.landing", 1, true)
			local spawns = string.find(onChar, "markers.spawns", 1, true)
			local allow = string.find(onChar, "AntiCheat.allowTeleport", 1, true)
			check(
				landing and spawns and allow and landing < spawns and spawns < allow,
				"rift, else spawn, then allowTeleport"
			)
			check(string.find(src, "Rifts.resolve(", 1, true) ~= nil, "the drop is resolved from the join data")
			check(not string.find(src, 'Remotes.on("Rift', 1, true), "no client -> server rift remote")
		end)

		test("rift drop: RiftInfo carries display data once; markers are labelled zones", function()
			local manifest, parts = dropWorld()
			local host = Rifts.new(manifest, parts)
			local info = Rifts.info(host)
			eq(#info.rifts, 6, "every rift")
			eq(info.rifts[1].id, "a_gate", "sorted by id")
			eq(info.rifts[1].name, "Gate", "name")
			eq(info.rifts[1].region, "fx", "region")
			eq(info.rifts[1].x, -100, "x")
			eq(info.rifts[1].state, "open", "open until OT-203 publishes states")
			parts[1]:SetAttribute("RiftState", "sealed")
			local id1 = parts[1]:GetAttribute("RiftId")
			for _, r in Rifts.info(host).rifts do
				if r.id == id1 then
					eq(r.state, "sealed", "reads RiftState")
				end
			end
			check(table.find(Net.Events, "RiftInfo") ~= nil, "RiftInfo is a Net event")
			check(table.find(netServerToClient, "RiftInfo") ~= nil, "server -> client only")
			local loader = fs.readFile(GAME .. "/shared/src/server/MapLoader.luau")
			check(string.find(loader, '"RIFT: "', 1, true) ~= nil, "rift zones get a RIFT: label")
			check(string.find(loader, "t.Extract, t.Hazard, t.RiftPoint", 1, true) ~= nil, "rift zones never collide")
			check(string.find(loader, "has no manifest rift", 1, true) ~= nil, "a stray marker breaks the contract")
			check(string.find(loader, "has no {t.RiftPoint} marker", 1, true) ~= nil, "a missing marker breaks it too")
		end)
	end
	ot202Tests()
end
