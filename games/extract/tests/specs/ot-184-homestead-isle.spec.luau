-- Tests: OT-184, Homestead Isle (docs/base_plots.md section 2): the isle in HubLayout, 14 plot
-- slots that fit on it without overlapping, clear of the cartoon and cyberpunk islands, a
-- walkable bridge from the main island, the terrain chunks, and HubHomestead's parts and budget.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	print("ot-184 homestead isle")

	local HubLayout = loadModule(SHARED .. "HubLayout.luau")
	local Shape = loadModule(SHARED .. "HubTerrainShape.luau")
	local SERVER = GAME .. "/places/hub/src/server/"
	local shared = { HubLayout = HubLayout, HubTerrainShape = Shape }
	local function serverEnv(): any
		local env = table.clone(buildEnv)
		env.workspace = roblox.Instance.new("Folder") -- no Terrain: the parts only
		env.game = {
			GetService = function(_, _name: string)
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
		return env
	end
	local HubHomestead = loadModule(SERVER .. "HubHomestead.luau", serverEnv())
	local HubTerrain = loadModule(SERVER .. "HubTerrain.luau", serverEnv())

	local H = HubLayout.Homestead
	local isle = H.isle

	-- the four corners of a slot's square, in x-z
	local function corners(slot: any): { { number } }
		local half = H.slotSize / 2
		local yaw = math.rad(slot.yaw)
		-- CFrame.Angles(0, yaw, 0): local x -> (cos, -sin), local z -> (sin, cos) in (x, z)
		local ux, uz = math.cos(yaw), -math.sin(yaw)
		local vx, vz = math.sin(yaw), math.cos(yaw)
		local out = {}
		for _, s in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
			table.insert(out, {
				slot.x + s[1] * half * ux + s[2] * half * vx,
				slot.z + s[1] * half * uz + s[2] * half * vz,
			})
		end
		return out
	end

	-- Separating-axis test for two convex polygons; returns the smallest gap (negative: overlap).
	local function gap(a: { { number } }, b: { { number } }): number
		local best = -math.huge
		for _, poly in { a, b } do
			for i = 1, #poly do
				local p, q = poly[i], poly[i % #poly + 1]
				local nx, nz = q[2] - p[2], -(q[1] - p[1])
				local len = math.sqrt(nx * nx + nz * nz)
				nx, nz = nx / len, nz / len
				local amin, amax, bmin, bmax = math.huge, -math.huge, math.huge, -math.huge
				for _, c in a do
					local d = c[1] * nx + c[2] * nz
					amin, amax = math.min(amin, d), math.max(amax, d)
				end
				for _, c in b do
					local d = c[1] * nx + c[2] * nz
					bmin, bmax = math.min(bmin, d), math.max(bmax, d)
				end
				best = math.max(best, math.max(bmin - amax, amin - bmax))
			end
		end
		return best
	end

	test("ot-184: 14 slots of 36 x 36, on the isle's flat top, none overlapping", function()
		eq(#H.slots, 14, "14 slots")
		eq(H.slotSize, 36, "36 x 36 build areas")
		eq(H.slotHeight, 40, "40 studs high")
		for i, slot in H.slots do
			eq(slot.index, i, "indexed 1 to 14")
			for _, c in corners(slot) do
				local d = math.sqrt((c[1] - isle.x) ^ 2 + (c[2] - isle.z) ^ 2)
				check(d <= isle.flatRadius, `slot {i}: corner on the flat (at {math.floor(d)})`)
				eq(Shape.topY(isle, c[1], c[2]), isle.y, `slot {i}: corner at the isle's height`)
			end
			-- the front faces the commons: local -z points at the isle centre
			local yaw = math.rad(slot.yaw)
			local fx, fz = -math.sin(yaw), -math.cos(yaw)
			local tx, tz = isle.x - slot.x, isle.z - slot.z
			local len = math.sqrt(tx * tx + tz * tz)
			check((fx * tx + fz * tz) / len > 0.999, `slot {i}: faces the commons`)
		end
		local closest = math.huge
		for i = 1, #H.slots do
			for j = i + 1, #H.slots do
				local g = gap(corners(H.slots[i]), corners(H.slots[j]))
				closest = math.min(closest, g)
				check(g > 0, `slots {i} and {j} do not overlap ({g})`)
			end
		end
		check(closest >= 1, `neighbouring slots keep a stud between them ({closest})`)
		-- the commons stays clear of every slot
		local c = H.commons
		for i, slot in H.slots do
			for _, k in corners(slot) do
				check(math.sqrt((k[1] - c.x) ^ 2 + (k[2] - c.z) ^ 2) > c.radius + 10, `slot {i}: clear of the commons`)
			end
		end
	end)

	test("ot-184: the isle is clear of the cartoon and cyberpunk islands and the main island", function()
		for _, id in { "cartoon", "cyberpunk" } do
			local f = HubLayout.ByFaction[id]
			local d = math.sqrt((f.x - isle.x) ^ 2 + (f.z - isle.z) ^ 2)
			check(
				d - isle.radius - f.radius >= H.clearance,
				`{id}: {math.floor(d - isle.radius - f.radius)} studs clear`
			)
		end
		for _, other in HubLayout.Islands do
			local d = math.sqrt((other.x - isle.x) ^ 2 + (other.z - isle.z) ^ 2)
			check(d - isle.radius - other.radius >= H.clearance, other.id .. ": clear")
			-- no other island's land under any slot or the commons
			for _, slot in H.slots do
				eq(Shape.topY(other, slot.x, slot.z), nil, other.id .. ": no land in a slot")
			end
		end
		-- the faction bridges never cross the isle
		for _, br in HubLayout.Bridges do
			for _, p in { br.from, br.to } do
				check(math.sqrt((p.x - isle.x) ^ 2 + (p.z - isle.z) ^ 2) > isle.radius + H.clearance, br.faction)
			end
		end
		-- the floating debris never touches the isle or the Homestead bridge
		for _, chunk in Shape.debris(HubLayout) do
			local reach = chunk.core + 6
			local over = Shape.topY(isle, chunk.x, chunk.z)
			if over then
				local bottom = Shape.bottomY(isle, chunk.x, chunk.z) :: number
				check(chunk.y + reach < bottom - 10, "debris under the isle stays well below it")
			end
			local d = Shape.segmentDistance(chunk.x, chunk.z, H.bridge.from, H.bridge.to)
			check(d > reach or chunk.y + reach < -20 or chunk.y - reach > 20, "debris clear of the bridge")
		end
	end)

	test("ot-184: the bridge is walkable, about 100 studs, from behind the vault to the isle", function()
		local fromY, toY = HubHomestead.bridgeEnds()
		local b = H.bridge
		local run = math.sqrt((b.to.x - b.from.x) ^ 2 + (b.to.z - b.from.z) ^ 2)
		-- hub D3 moved the isle 55 studs closer (z 370 -> 315): the bridge is about 41 studs now
		check(run >= 35 and run <= 50, `about 41 studs ({math.floor(run)})`)
		local slope = math.deg(math.atan(math.abs(fromY - toY) / run))
		check(slope < 9, `slope under 9 degrees ({slope})`)
		check(Shape.topY(HubLayout.Main, b.from.x, b.from.z) ~= nil, "starts on the main island")
		eq(Shape.topY(isle, b.to.x, b.to.z), isle.y, "ends on the isle's flat top")
		check(b.from.z > 48.5 + 40, "behind the vault, past the courtyard")
		-- each plank a small step: the walkable step between two planks
		local planks = 14
		check(math.abs(fromY - toY) / (planks - 1) < 1, "steps under a stud")
		-- the way in from the bridge passes between plots 1 and 14
		local first, last = H.slots[1], H.slots[#H.slots]
		local a = gap(corners(first), {
			{ b.to.x - 2.5, b.to.z },
			{ b.to.x + 2.5, b.to.z },
			{ b.to.x + 2.5, H.commons.z - 14 },
			{ b.to.x - 2.5, H.commons.z - 14 },
		})
		local z = gap(corners(last), {
			{ b.to.x - 2.5, b.to.z },
			{ b.to.x + 2.5, b.to.z },
			{ b.to.x + 2.5, H.commons.z - 14 },
			{ b.to.x - 2.5, H.commons.z - 14 },
		})
		check(a > 2 and z > 2, `the path clears plots 1 and 14 ({a}, {z})`)
	end)

	test("ot-184: the isle's terrain chunks keep every neighbour", function()
		local chunks = HubHomestead.chunks(HubTerrain.ChunkSize, HubTerrain.GridOrigin)
		check(#chunks > 0, "chunks to write")
		local main = Shape.bounds(HubLayout.Main)
		for _, c in chunks do
			eq(c.islands[1], isle, "the isle first")
			-- the main island (district ground) never shares a chunk with the isle
			local touchesMain = main[1] < c.x0 + HubTerrain.ChunkSize
				and main[2] > c.x0
				and main[3] < c.z0 + HubTerrain.ChunkSize
				and main[4] > c.z0
			check(not touchesMain, "no chunk rewrites the main island")
			for _, other in HubLayout.Islands do
				local b = Shape.bounds(other)
				local overlaps = b[1] < c.x0 + HubTerrain.ChunkSize
					and b[2] > c.x0
					and b[3] < c.z0 + HubTerrain.ChunkSize
					and b[4] > c.z0
				if overlaps then
					check(table.find(c.islands, other) ~= nil, other.id .. ": rewritten with its own shape")
				end
			end
		end
		-- the isle's land is in the chunks
		local found = false
		for _, c in chunks do
			if
				c.x0 <= isle.x
				and isle.x < c.x0 + HubTerrain.ChunkSize
				and c.z0 <= isle.z
				and isle.z < c.z0 + HubTerrain.ChunkSize
			then
				found = HubTerrain.voxels(c) ~= nil
			end
		end
		check(found, "the isle centre has voxels")
	end)

	test("ot-184: HubHomestead builds 14 slots, the bridge and the commons inside the budget", function()
		local parent = roblox.Instance.new("Folder")
		local root = HubHomestead.build(parent)
		eq(root.Parent, parent, "built under the given parent")
		local function count(inst: any): number
			local n = 0
			for _, d in inst:GetDescendants() do
				if d:IsA("BasePart") then
					n += 1
				end
			end
			return n
		end
		local total, slots, prompts = count(root), 0, 0
		check(total <= HubHomestead.Caps.parts, `{total} parts (cap {HubHomestead.Caps.parts})`)
		check(count(root.Bridge) <= HubHomestead.Caps.bridgeParts, "bridge 40 parts or fewer")
		check(count(root.Commons) <= HubHomestead.Caps.commonsParts, "commons 60 parts or fewer")
		local seen = {}
		for _, m in root.Slots:GetChildren() do
			slots += 1
			check(count(m) <= HubHomestead.Caps.slotParts, m.Name .. ": 6 parts or fewer")
			local index = m:GetAttribute("ex_plot_slot")
			check(type(index) == "number" and not seen[index], m.Name .. ": a unique ex_plot_slot")
			seen[index] = true
			eq(m.Base:GetAttribute("ex_plot_slot"), index, m.Name .. ": the base part carries it too")
			local prompt = m.Sign:FindFirstChildOfClass("ProximityPrompt")
			check(prompt ~= nil, m.Name .. ": a prompt on the sign")
			if prompt then
				prompts += 1
				eq(prompt.GamepadKeyCode, roblox.Enum.KeyCode.ButtonX, "the controller prompt key")
				eq(prompt.Enabled, false, "off until OT-185 hands slots out")
			end
		end
		eq(slots, 14, "14 slot models")
		eq(prompts, 14, "14 prompts")
		for _, d in root:GetDescendants() do
			check(not d:IsA("Light") and not d:IsA("ParticleEmitter"), "no lights or emitters")
			if d:IsA("BasePart") then
				check(d.Anchored, d.Name .. ": anchored")
				eq(d.Transparency, 0, d.Name .. ": nothing transparent")
			end
		end
	end)

	test("ot-184: HubWorld builds the isle, guarded; the tools count it", function()
		local world = fs.readFile(SERVER .. "HubWorld.luau")
		check(
			world:find('pcall(require(script.Parent:WaitForChild("HubHomestead")).build, root)', 1, true) ~= nil,
			"one guarded line in HubWorld.build"
		)
		local budget = fs.readFile(GAME .. "/tools/hub_budget.luau")
		check(budget:find("homesteadC", 1, true) ~= nil, "hub_budget counts the isle in the steady total")
		local clipping = fs.readFile(GAME .. "/tools/hub_clipping.luau")
		check(clipping:find("homestead isle main island", 1, true) ~= nil, "hub_clipping has the Homestead scene")
	end)
end
