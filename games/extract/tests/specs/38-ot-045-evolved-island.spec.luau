-- Tests: OT-045 evolved island
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local HubLayout = _ExtractTestCtx.HubLayout
	local HubShape = _ExtractTestCtx.HubShape
	local SHARED = _ExtractTestCtx.SHARED
	local bootHub = _ExtractTestCtx.bootHub
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local dist2 = _ExtractTestCtx.dist2
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local indexOf = _ExtractTestCtx.indexOf
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	-- OT-045 the evolved island (docs/hub-world.md section 9) -------------------------------------
	do
		local EvolvedSpec = loadModule(SHARED .. "HubEvolvedSpec.luau")
		local HUB_SERVER = GAME .. "/places/hub/src/server/"
		local ALLOWED_MATERIALS = { Neon = true, Glass = true, SmoothPlastic = true, Metal = true }
		local ALLOWED_SHAPES = { Block = true, Wedge = true, Ball = true, Cylinder = true }

		-- Load HubEvolved (and HubBridges) against Lune's Instance API, a fake Terrain whose
		-- initial voxels are the real hub islands, and fake island models with a CrownSocket.
		local function evolvedWorld(opts: { evolved: boolean?, stages: { [string]: number }? }?)
			local options = opts or {}
			local layout = loadModule(SHARED .. "HubLayout.luau")
			local factionList, byId = {}, {}
			for _, entry in layout.Bridges do
				local f = loadModule(SHARED .. "Factions/" .. entry.faction .. ".luau")
				byId[f.id] = f
				table.insert(factionList, f)
			end
			local registry = {
				all = function()
					return factionList
				end,
				get = function(id)
					return byId[id]
				end,
			}
			local deps = {
				FactionRegistry = registry,
				HubLayout = layout,
				HubTerrainShape = HubShape,
				HubEvolvedSpec = EvolvedSpec,
			}
			local world = roblox.Instance.new("Folder")
			local root = roblox.Instance.new("Folder")
			root.Name, root.Parent = "HubWorld", world
			local env = table.clone(buildEnv)
			env.workspace = world
			env.os = os
			env.task = require("@lune/task")
			env.game = {
				GetService = function(_, name)
					return {
						WaitForChild = function()
							return {
								WaitForChild = function(_, key)
									return key
								end,
							}
						end,
						GetPlayers = function()
							return {}
						end,
						FindFirstChild = function()
							return nil
						end,
						Create = function()
							error("no tweens in an instant build (" .. tostring(name) .. ")")
						end,
					}
				end,
			}
			env.require = function(key)
				return deps[key] or error("unmapped dependency " .. tostring(key))
			end
			-- Terrain: sparse cells keyed by their min corner, seeded from the real islands.
			local cells: { [string]: { any } } = {}
			local columns: { [string]: any } = {}
			local writes: { any } = {}
			local function seedColumn(x: number, z: number): any
				local key = x .. "," .. z
				local col = columns[key]
				if col == nil then
					col = false
					for _, island in layout.Islands do
						local top, bottom = HubShape.column(island, x, z)
						if top and bottom then
							col = { island = island, top = top, bottom = bottom }
							break
						end
					end
					columns[key] = col
				end
				return col
			end
			local function cell(x0: number, y0: number, z0: number): { any }
				local key = x0 .. "," .. y0 .. "," .. z0
				local c = cells[key]
				if not c then
					local x, z = x0 + 2, z0 + 2
					local col = seedColumn(x, z)
					local o = if col then HubShape.occupancy(col.top, col.bottom, y0, 4) else 0
					if o > 0 then
						local y = math.clamp(y0 + 2, col.bottom + 0.01, col.top - 0.01)
						c = { HubShape.materialIn(col.island, x, y, z, col.top, col.bottom), o }
					else
						c = { "Air", 0 }
					end
					cells[key] = c
				end
				return c
			end
			local terrainIO = {
				read = function(box)
					local mats, occ = {}, {}
					for ix = 1, box.nx do
						mats[ix], occ[ix] = {}, {}
						for iy = 1, box.ny do
							mats[ix][iy], occ[ix][iy] = {}, {}
							for iz = 1, box.nz do
								local c = cell(box.x0 + (ix - 1) * 4, box.y0 + (iy - 1) * 4, box.z0 + (iz - 1) * 4)
								mats[ix][iy][iz], occ[ix][iy][iz] = c[1], c[2]
							end
						end
					end
					return mats, occ
				end,
				write = function(box, mats, occ)
					table.insert(writes, box)
					for ix = 1, box.nx do
						for iy = 1, box.ny do
							for iz = 1, box.nz do
								cells[(box.x0 + (ix - 1) * 4) .. "," .. (box.y0 + (iy - 1) * 4) .. "," .. (box.z0 + (iz - 1) * 4)] =
									{ mats[ix][iy][iz], occ[ix][iy][iz] }
							end
						end
					end
				end,
			}
			local Bridges = loadModule(HUB_SERVER .. "HubBridges.luau", env)
			Bridges.build()
			-- island models: a building and a CrownSocket, as HubIslands builds them
			local islands = roblox.Instance.new("Folder")
			islands.Name, islands.Parent = "Islands", root
			for _, island in layout.Factions do
				local model = roblox.Instance.new("Model")
				model.Name = island.id
				model:SetAttribute("Stage", (options.stages or {})[island.id] or 3)
				local content = roblox.Instance.new("Folder")
				content.Name, content.Parent = "Content", model
				local group = roblox.Instance.new("Model")
				group.Name, group.Parent = "hq", content
				local hut = roblox.Instance.new("Part")
				hut.Name, hut.Size = "Hut", roblox.Vector3.new(6, 6, 6)
				hut.CFrame = roblox.CFrame.new(island.x + 10, island.y + 3, island.z - 4)
				hut.Parent = group
				local socket = roblox.Instance.new("Part")
				socket.Name, socket.Size = "CrownSocket", roblox.Vector3.new(3.8, 0.24, 3.8)
				socket.CFrame = roblox.CFrame.new(island.x - 3, island.y + 28.11, island.z + 14)
				socket.Parent = group
				model.Parent = islands
			end
			if options.evolved then
				root:SetAttribute("Evolved", true)
			end
			local Evolved = loadModule(HUB_SERVER .. "HubEvolved.luau", env)
			Evolved.terrainIO = terrainIO
			return {
				Evolved = Evolved,
				root = root,
				layout = layout,
				byId = byId,
				cell = cell,
				writes = writes,
			}
		end

		local function countParts(container: any): (number, number)
			local parts, lights = 0, 0
			for _, d in container:GetDescendants() do
				if d:IsA("BasePart") then
					parts += 1
				elseif d:IsA("Light") then
					lights += 1
				end
			end
			return parts, lights
		end

		local function grown(): any
			local g = table.clone(HubLayout.Main)
			g.radius += EvolvedSpec.Ring.grow
			return g
		end

		test("OT-045 evolved spec: copies of the layout match HubLayout and HubBeacon", function()
			eq(EvolvedSpec.Centre.x, HubLayout.Main.x, "centre x")
			eq(EvolvedSpec.Centre.z, HubLayout.Main.z, "centre z")
			for _, key in { "x", "y", "z", "radius" } do
				eq(EvolvedSpec.Beacon[key], HubLayout.Beacon[key], "Beacon " .. key)
			end
			eq(#EvolvedSpec.Bridges, #HubLayout.Bridges, "one bridge record per bridge")
			for i, b in HubLayout.Bridges do
				local s = EvolvedSpec.Bridges[i]
				eq(s.faction, b.faction, "bridge order")
				eq(s.from[1], b.from.x, b.faction .. " from x")
				eq(s.from[3], b.from.z, b.faction .. " from z")
				eq(s.to[1], b.to.x, b.faction .. " to x")
				eq(s.to[3], b.to.z, b.faction .. " to z")
			end
			local beacon = fs.readFile(HUB_SERVER .. "HubBeacon.luau")
			check(
				string.find(beacon, "base + Vector3.yAxis * 0.9, layout.radius - 0.6, 0.6", 1, true),
				"plinth top 1.2"
			)
		end)

		test("OT-045 evolved spec: budget, lights, 60 clusters of 3-5 wedges, crowns of 6-10", function()
			local parts, lights, transparent = 0, 0, 0
			for _, d in EvolvedSpec.parts do
				parts += 1
				lights += if d.glow then 1 else 0
				transparent += if d.material == "Glass" or (d.transparency or 0) > 0 then 1 else 0
				check(ALLOWED_MATERIALS[d.material], d.name .. ": material " .. tostring(d.material))
				check(ALLOWED_SHAPES[d.shape], d.name .. ": primitive shape")
				check(#d.size == 3 and d.size[1] > 0 and d.size[2] > 0 and d.size[3] > 0, d.name .. ": size")
			end
			check(parts <= 320, "at most 320 evolved parts, got " .. parts)
			check(lights <= 8, "at most 8 evolved lights, got " .. lights)
			eq(EvolvedSpec.maxParts, 320, "owner cap")
			eq(#EvolvedSpec.Clusters, 60, "sixty crystal clusters")
			local wedges = 0
			for i, c in EvolvedSpec.Clusters do
				check(c.count >= 3 and c.count <= 5, "cluster " .. i .. " has 3-5 wedges")
				wedges += c.count
			end
			eq(#EvolvedSpec.groups.crystal, wedges, "one wedge part per crystal record")
			local base, halo = 0, 0
			for _, d in EvolvedSpec.Crown.parts do
				if d.halo then
					halo += 1
				else
					base += 1
				end
			end
			check(base >= 6 and base + halo <= 10, "crown is 6 parts, 10 with the halo")
			eq(#EvolvedSpec.groups.crown, 7 * (base + halo), "seven crowns counted at their maximum")
			eq(#EvolvedSpec.groups.aurora, 3, "three aurora curtains")
			for _, d in EvolvedSpec.groups.aurora do
				eq(d.transparency, 0.85, "aurora transparency")
				check(d.client, "aurora is local")
			end
			local canopy = 0
			for _, d in EvolvedSpec.groups.tree do
				if d.shape == "Ball" then
					canopy += 1
					check(d.material == "Neon" and d.transparency > 0, "translucent Neon canopy")
				end
			end
			eq(canopy, 30, "30 canopy spheres")
			check(transparent + 70 + 25 <= 150, "transparent parts stay in the hub's 150")
		end)

		test("OT-045 evolved spec: positions sit on the evolved island, clear of the hub", function()
			local g = grown()
			for _, d in EvolvedSpec.parts do
				if d.group == "crystal" or d.group == "flower" then
					local x, z = d.ground[1], d.ground[2]
					check(HubShape.inside(g, x, z), d.name .. " is on the evolved island")
					check(EvolvedSpec.bridgeDistance(x, z) >= 10, d.name .. " is clear of the bridges")
					check(dist2({ x = x, z = z }, HubLayout.Beacon) >= 25, d.name .. " is clear of the Beacon")
					for _, s in HubLayout.Structures do
						check(
							math.abs(x - s.x) > s.hx + 2 or math.abs(z - s.z) > s.hz + 2,
							d.name .. " clear of " .. s.name
						)
					end
				elseif d.group == "vein" then
					local r = math.sqrt(d.pos[1] ^ 2 + d.pos[3] ^ 2)
					check(r + d.size[3] / 2 < HubLayout.Plaza.radius, d.name .. " lies on the plaza disc")
					for _, s in HubLayout.Structures do
						for _, t in { -0.5, 0, 0.5 } do
							local a = math.rad(90 - d.ry)
							local x = d.pos[1] + math.sin(math.rad(d.ry)) * d.size[3] * t
							local z = d.pos[3] + math.cos(math.rad(d.ry)) * d.size[3] * t
							check(
								math.abs(x - s.x) > s.hx + 1 or math.abs(z - s.z) > s.hz + 1,
								d.name .. " clear of " .. s.name .. " " .. a
							)
						end
					end
				end
			end
			for _, f in EvolvedSpec.Flowers do
				check(math.sqrt(f.x ^ 2 + f.z ^ 2) >= 101, "flower field off the paved plaza")
			end
			for _, path in
				{
					SHARED .. "HubEvolvedSpec.luau",
					HUB_SERVER .. "HubEvolved.luau",
					GAME .. "/places/hub/src/client/HubEvolvedFx.luau",
				}
			do
				local src = string.lower(fs.readFile(path))
				for _, banned in { "rbxassetid", "http", "meshpart", "unionoperation", "soundid" } do
					check(not string.find(src, banned, 1, true), path .. ": no " .. banned)
				end
			end
		end)

		test("OT-045 crystal wave: nearest the Beacon first, never over 60 parts a tick", function()
			local order = EvolvedSpec.waveOrder(EvolvedSpec.groups.crystal)
			local last = -1
			for _, d in order do
				local p = d.ground
				local dd = (p[1] - HubLayout.Beacon.x) ^ 2 + (p[2] - HubLayout.Beacon.z) ^ 2
				check(dd >= last, "wave moves outward")
				last = dd
			end
			local revealed = 0
			for _, batch in EvolvedSpec.waveBatches(order) do
				check(#batch <= EvolvedSpec.Wave.perTick, "configured batch size")
				revealed += #batch
			end
			eq(revealed, #order, "every part revealed once")
			for _, batch in EvolvedSpec.waveBatches(order, 1000) do
				check(#batch <= 60, "batch never over 60 even when asked")
			end
			check(EvolvedSpec.Wave.tick == 0.2, "0.2 s tick")
		end)

		test("OT-045 evolved ring: walkable, no gap or wall, the old surface unchanged", function()
			local w = evolvedWorld()
			local g = w.Evolved.grownIsland()
			local main = HubLayout.Main
			for k = 0, 71 do
				local theta = k * math.pi / 36
				local edgeOld = HubShape.edgeRadius(main, theta)
				local edgeNew = HubShape.edgeRadius(g, theta)
				local outline = HubShape.outlineRadius(g, theta) - HubShape.outlineRadius(main, theta)
				check(math.abs(outline - 25) < 1e-6 and edgeNew >= edgeOld, "the island grows 25 studs at " .. k)
				local previous
				for d = 100, edgeNew - g.lip, 2 do
					local x, z = main.x + d * math.cos(theta), main.z + d * math.sin(theta)
					local top = HubShape.topY(g, x, z)
					check(top ~= nil, "no gap at " .. k .. "/" .. d)
					if previous then
						check(math.abs(top - previous) <= 1.5, "no wall at " .. k .. "/" .. d)
					end
					previous = top
					if d < edgeOld - main.lip - 1 and EvolvedSpec.bridgeDistance(x, z) > 36 then
						local old = HubShape.topY(main, x, z)
						check(old and math.abs(old - top) < 1e-6, "old surface unchanged at " .. k .. "/" .. d)
					end
				end
			end
			eq(#w.Evolved.ringJobs(), 4, "the ring is written in 4 chunks")
		end)

		test("OT-045 islands: 10 per cent closer, bridges connect under 9 degrees, nothing overlaps", function()
			local w = evolvedWorld()
			local E = w.Evolved
			local g = E.grownIsland()
			local movedList = {}
			for _, island in HubLayout.Factions do
				local o = E.islandOffset(island)
				local d = dist2(island, HubLayout.Main)
				check(math.abs(math.sqrt(o.x ^ 2 + o.z ^ 2) - d * 0.1) < 1e-6, island.id .. " moves 10 per cent")
				check(o.y <= 0, island.id .. " never rises")
				local moved = E.movedIsland(island)
				table.insert(movedList, moved)
				local reachMain = HubShape.bounds(g)[2] - g.x
				check(
					dist2(moved, g) - 55 > HubLayout.Main.radius + EvolvedSpec.Ring.grow + 10,
					island.id .. " clear of the ring"
				)
				check(reachMain > 0, "bounds")
			end
			for i = 1, #movedList do
				for j = i + 1, #movedList do
					check(dist2(movedList[i], movedList[j]) > 2 * 57, "moved islands do not touch")
				end
			end
			for _, b in HubLayout.Bridges do
				local a, z = E.bridgeEnds(b)
				local island = HubLayout.ByFaction[b.faction]
				local moved = E.movedIsland(island)
				check(HubShape.inside(moved, z.X, z.Z), b.faction .. ": landing on the moved island")
				check(math.abs(HubShape.topY(moved, z.X, z.Z) - z.Y) < 0.01, b.faction .. ": landing level")
				check(HubShape.inside(g, a.X, a.Z), b.faction .. ": main end on the island")
				local horizontal = math.sqrt((z.X - a.X) ^ 2 + (z.Z - a.Z) ^ 2)
				check(math.deg(math.atan(math.abs(z.Y - a.Y) / horizontal)) < 9, b.faction .. ": gentle slope")
			end
		end)

		test("OT-045 HubEvolved builds nothing until Evolved, then once", function()
			local w = evolvedWorld({ evolved = false })
			eq(w.Evolved.build(w.root), nil, "Evolved false builds nothing")
			eq(w.root:FindFirstChild("Evolved"), nil, "no evolved folder")
			eq(#w.writes, 0, "no terrain written")
			local deck = w.root.Bridges.Bridge_horror.Deck_1
			eq(deck.Material, roblox.Enum.Material.WoodPlanks, "bridges untouched")
			w.root:SetAttribute("Evolved", true)
			local built = w.Evolved.build(w.root)
			check(built and built.Name == "Evolved", "built when evolved")
			local parts, lights = countParts(built)
			local writes = #w.writes
			check(writes >= 4 + 7 and writes <= 11, "4 ring chunks and one write per island: " .. writes)
			eq(w.Evolved.build(w.root), built, "a second build returns the first")
			local again, againLights = countParts(built)
			eq(again, parts, "no duplicate parts")
			eq(againLights, lights, "no duplicate lights")
			eq(#w.writes, writes, "terrain written once")
			eq(#w.root:GetChildren(), 3, "one Evolved folder")
			check(built:GetAttribute("Done") == true, "instant build finishes")
		end)

		test("OT-045 HubEvolved: real part and light counts, crowns 6 or 10 on the socket", function()
			local w = evolvedWorld({ evolved = true, stages = { western = 5, cyberpunk = 5 } })
			local built = w.Evolved.build(w.root)
			local parts, lights = countParts(built)
			local client = #EvolvedSpec.groups.aurora
			check(parts + client <= 320, "built parts plus the aurora within 320: " .. parts)
			check(lights <= 8, "at most 8 lights: " .. lights)
			eq(lights, 8, "the Tree's light and seven crown glows")
			eq(#built.Garden:GetChildren(), #EvolvedSpec.groups.crystal + 12 + 8, "crystals, flowers and veins")
			local crowns = built.Crowns
			for _, island in HubLayout.Factions do
				local crown = crowns:FindFirstChild("Crown_" .. island.id)
				check(crown, island.id .. " has a crown")
				local n = #crown:GetChildren()
				local socket = w.root.Islands[island.id].Content.hq.CrownSocket
				local halo = crown:FindFirstChild("CrownHalo1") ~= nil
				if island.id == "western" or island.id == "cyberpunk" then
					eq(n, 10, island.id .. " stage 5: crown with its halo")
					check(halo, "halo at stage 5")
					check(
						math.abs(crown.CrownGem.Glow.Brightness - EvolvedSpec.Crown.full.brightness) < 1e-4,
						"full glow"
					)
				else
					eq(n, 6, island.id .. " below stage 5: crown without a halo")
					check(not halo, "no halo below stage 5")
					check(
						math.abs(crown.CrownGem.Glow.Brightness - EvolvedSpec.Crown.faint.brightness) < 1e-4,
						"faint glow"
					)
				end
				local base = crown.CrownBase.CFrame.Position
				local top = socket.CFrame.Position + roblox.Vector3.new(0, socket.Size.Y / 2, 0)
				check((base - (top + roblox.Vector3.new(0, 0.15, 0))).Magnitude < 0.01, island.id .. ": on the socket")
				for _, p in crown:GetChildren() do
					check(not p.CanCollide and p.Anchored, "crowns are anchored decoration")
				end
			end
			for _, light in built:GetDescendants() do
				if light:IsA("Light") then
					check(not light.Shadows, "shadowless lights")
				end
			end
		end)

		test("OT-045 HubEvolved: islands move in world space, bridges re-anchor as light bridges", function()
			local w = evolvedWorld({ evolved = true })
			local before = {}
			for _, island in HubLayout.Factions do
				local hq = w.root.Islands[island.id].Content.hq
				before[island.id] = { hut = hq.Hut.CFrame.Position, socket = hq.CrownSocket.CFrame.Position }
			end
			local collide = {}
			for _, p in w.root.Bridges.Bridge_western:GetChildren() do
				collide[p.Name] = p.CanCollide
			end
			w.Evolved.build(w.root)
			for _, island in HubLayout.Factions do
				local o = w.Evolved.islandOffset(island)
				local offset = roblox.Vector3.new(o.x, o.y, o.z)
				local model = w.root.Islands[island.id]
				local hq = model.Content.hq
				check(
					(hq.Hut.CFrame.Position - (before[island.id].hut + offset)).Magnitude < 1e-3,
					island.id .. ": hut moved"
				)
				check(
					(
						(hq.Hut.CFrame.Position - hq.CrownSocket.CFrame.Position)
						- (before[island.id].hut - before[island.id].socket)
					).Magnitude < 1e-3,
					island.id .. ": nothing moved relative to its island"
				)
				check(
					(model:GetAttribute("EvolvedOffset") - offset).Magnitude < 1e-3,
					island.id .. ": HubIslands offset for later stages"
				)
			end
			local Vec3 = roblox.Vector3
			local function endpoint(part, direction)
				return part.CFrame.Position
					+ part.CFrame.UpVector * (part.Size.Y / 2)
					+ part.CFrame.LookVector * (direction * part.Size.Z / 2)
			end
			for _, link in HubLayout.Bridges do
				local bridge = w.root.Bridges["Bridge_" .. link.faction]
				eq(bridge:GetAttribute("Evolved"), true, "bridge marked evolved")
				eq(#bridge:GetChildren(), 40, "no parts added to a bridge")
				local a, b = w.Evolved.bridgeEnds(link)
				local previous = a
				for i = 1, 10 do
					local deck = bridge["Deck_" .. i]
					eq(deck.Material, roblox.Enum.Material.Glass, "glass deck")
					check(deck.Transparency > 0 and deck.Transparency < 1, "translucent deck")
					check(deck.CanCollide, "deck still solid")
					local pitch = math.deg(math.asin(math.abs(deck.CFrame.LookVector.Y)))
					check(pitch < 9, link.faction .. ": slope")
					check((endpoint(deck, -1) - previous).Magnitude < 1, link.faction .. ": no gap at seam " .. i)
					previous = endpoint(deck, 1)
				end
				check((previous - b).Magnitude < 0.1, link.faction .. ": deck meets the moved landing")
				check((a - Vec3.new(link.from.x, link.from.y, link.from.z)).Magnitude < 1e-6, "main end unchanged")
				for _, side in { "L", "R" } do
					for i = 1, 5 do
						eq(bridge["Rail_" .. side .. i].Material, roblox.Enum.Material.Neon, "neon rail")
						eq(bridge["Post_" .. side .. i].Material, roblox.Enum.Material.Neon, "neon post")
						eq(bridge["Glow_" .. side .. i].Material, roblox.Enum.Material.Neon, "neon edge strip")
					end
				end
			end
			for name, solid in collide do
				eq(w.root.Bridges.Bridge_western[name].CanCollide, solid, name .. ": same collision")
			end
		end)

		test("OT-045 HubEvolved terrain: the ring is solid grass, islands leave their old place", function()
			local w = evolvedWorld({ evolved = true })
			w.Evolved.build(w.root)
			local main = HubLayout.Main
			local g = w.Evolved.grownIsland()
			local function cellAt(x: number, y: number, z: number): { any }
				return w.cell(math.floor(x / 4) * 4, math.floor(y / 4) * 4, math.floor(z / 4) * 4)
			end
			local checked = 0
			for k = 0, 35 do
				local theta = k * math.pi / 18 + 0.05
				local d = HubShape.edgeRadius(main, theta) + 10
				local x, z = main.x + d * math.cos(theta), main.z + d * math.sin(theta)
				local top = HubShape.topY(g, x, z)
				if top and EvolvedSpec.bridgeDistance(x, z) > 30 then
					local c = cellAt(x, top - 0.5, z)
					eq(c[1], "Grass", "grass top on the new ring at " .. k)
					check(c[2] > 0, "ground up to the top at " .. k)
					check(cellAt(x, top - 4.5, z)[2] > 0.99, "solid under the ring top at " .. k)
					checked += 1
				end
			end
			check(checked >= 20, "ring sampled all round")
			for _, island in HubLayout.Factions do
				local moved = w.Evolved.movedIsland(island)
				local ux, uz = (island.x - main.x), (island.z - main.z)
				local len = math.sqrt(ux * ux + uz * uz)
				-- the far rim of the old island is now void; the moved centre is solid
				local fx, fz = island.x + ux / len * 46, island.z + uz / len * 46
				eq(cellAt(fx, island.y - 2, fz)[1], "Air", island.id .. ": old far rim cleared")
				check(cellAt(moved.x, moved.y - 2, moved.z)[2] > 0.4, island.id .. ": solid at the new centre")
			end
		end)

		test("OT-045 hub boot starts HubEvolved after the Convergence, and survives it failing", function()
			local calls, warnings = bootHub({})
			eq(#warnings, 0, "clean boot")
			check(indexOf(calls, "HubEvolved.start") < math.huge, "HubEvolved started")
			check(indexOf(calls, "HubEvolved.start") > indexOf(calls, "HubEvolution.start"), "after the Convergence")
			check(indexOf(calls, "HubEvolved.start") < indexOf(calls, "ready:EX_HubReady"), "before ready")
			local failedCalls, failedWarnings, attrs = bootHub({ HubEvolved = true })
			eq(#failedWarnings, 1, "one warning")
			eq(attrs.EX_HubReady, true, "still ready")
			check(indexOf(failedCalls, "HubEvolution.start") < math.huge, "Convergence unaffected")
			local server = fs.readFile(HUB_SERVER .. "Main.server.luau")
			check(
				string.find(server, 'require(script.Parent:WaitForChild("HubEvolved")).start()', 1, true),
				"typed require of the place module"
			)
			check(not fs.isFile(HUB_SERVER .. "HubEvolution.luau"), "no second HubEvolution module in the hub place")
			local islands = fs.readFile(HUB_SERVER .. "HubIslands.luau")
			check(
				string.find(islands, 'GetAttribute("EvolvedOffset")', 1, true),
				"later stages follow the moved island"
			)
		end)

		test("OT-045 HubEvolvedFx: quality gate counts Automatic as capable", function()
			local function fx(quality: any): any
				local env = table.clone(buildEnv)
				local settings = { SavedQualityLevel = quality }
				env.UserSettings = function()
					return {
						GetService = function()
							return settings
						end,
					}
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
				env.require = function()
					return EvolvedSpec
				end
				return loadModule(GAME .. "/places/hub/src/client/HubEvolvedFx.luau", env)
			end
			local Q = roblox.Enum.SavedQualitySetting
			local auto = fx(Q.Automatic)
			check(auto.allowsGrade() and auto.allowsMotion(), "Automatic (value 0) gets the effects")
			local low = fx(Q.QualityLevel2)
			check(not low.allowsGrade() and not low.allowsMotion(), "level 2 gets none")
			local mid = fx(Q.QualityLevel3)
			check(mid.allowsGrade() and not mid.allowsMotion(), "level 3: grading, no moving particles")
			local high = fx(Q.QualityLevel4)
			check(high.allowsGrade() and high.allowsMotion(), "level 4: everything")
			local src = fs.readFile(GAME .. "/places/hub/src/client/HubEvolvedFx.luau")
			check(string.find(src, "bloom.Intensity + BLOOM_BOOST", 1, true), "bloom is relative (+0.15)")
			check(string.find(src, "BLOOM_BOOST = 0.15", 1, true), "bloom boost 0.15")
			check(
				not string.find(src, "Rate = 1[6-9]") and not string.find(src, "Rate = [2-9]%d"),
				"emitter rates <= 15"
			)
		end)
	end
end
