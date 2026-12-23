-- Tests: OT-233 (H3), the district terrain patches and the seams of the new hub layout
-- (hub_redesign.md 11.2 and 11.3): HubTerrainShape.districtTop, HubTerrain.voxels with districts,
-- and HubSeams (fissures, staples, plank bridges, the Researcher pad and two reserved pads).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local loadModule = _ExtractTestCtx.loadModule
	local MapList = _ExtractTestCtx.MapList
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	print("ot-233 district patches and seams")

	local HubLayout = loadModule(SHARED .. "HubLayout.luau")
	local Shape = loadModule(SHARED .. "HubTerrainShape.luau")
	local HubDistricts = loadModule(SHARED .. "HubDistricts.luau", {
		script = { Parent = { MapList = "MapList" } },
		require = function(_: any)
			return MapList
		end,
		math = math,
		table = table,
		string = string,
	})

	local shared = { HubLayout = HubLayout, HubTerrainShape = Shape, HubDistricts = HubDistricts }
	local function serverEnv(): any
		local env = table.clone(buildEnv)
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
	local HubSeams = loadModule(GAME .. "/places/hub/src/server/HubSeams.luau", serverEnv())
	local HubTerrain = loadModule(GAME .. "/places/hub/src/server/HubTerrain.luau", serverEnv())

	local centre = HubLayout.Plaza
	local function polar(angle: number, r: number): (number, number)
		local a = math.rad(angle)
		return centre.x + math.sin(a) * r, centre.z - math.cos(a) * r
	end

	test("ot-233: every wedge, locked ones too, has its own terrain ground", function()
		local seen: { [string]: string } = {}
		for _, w in HubDistricts.wedges do
			local name = Shape.DistrictTop[w.id]
			check(name ~= nil, w.id .. " has a top material")
			check(roblox.Enum.Material[name] ~= nil, `{w.id}: {name} is a Material`)
			check(seen[name] == nil, `{w.id}: {name} is not shared with {seen[name] or ""}`)
			seen[name] = w.id
			local x, z = polar(w.axis, 110)
			eq(Shape.districtTop(HubDistricts, centre, x, z), name, w.id .. " is painted on its axis")
		end
		local x, z = polar(0, HubDistricts.innerRadius - 5)
		eq(Shape.districtTop(HubDistricts, centre, x, z), nil, "the neutral core keeps its ground")
		x, z = polar(0, HubDistricts.outerRadius + 5)
		eq(Shape.districtTop(HubDistricts, centre, x, z), nil, "nothing beyond the district ring")
		local m = HubLayout.Main
		eq(Shape.materialIn(m, 0, -1, 0, 0, -20), "Grass", "no top material: the island's grass")
		eq(Shape.materialIn(m, 0, -1, 0, 0, -20, "Mud"), "Mud", "the top layer takes the district's")
		eq(Shape.materialIn(m, 0, -5, 0, 0, -40, "Mud"), "Ground", "below the top layer: unchanged")
	end)

	test("ot-233: two grounds meet in teeth, never on a straight line", function()
		for _, seam in HubDistricts.seams do
			local names: { [string]: boolean } = {}
			local count = 0
			for r = HubDistricts.innerRadius + 2, HubDistricts.outerRadius - 2, 2 do
				-- one stud after the boundary, clockwise
				local x, z = polar(seam.angle + math.deg(1 / r), r)
				local name = Shape.districtTop(HubDistricts, centre, x, z)
				if name and not names[name] then
					names[name] = true
					count += 1
				end
			end
			eq(count, 2, `{seam.before}/{seam.after}: both grounds reach across the line`)
		end
	end)

	test("ot-233: the main island's top is painted per wedge only with the districts", function()
		local function tops(districts: any?): { [string]: boolean }
			local out: { [string]: boolean } = {}
			for _, chunk in HubTerrain.chunks() do
				if chunk.main then
					local v = HubTerrain.voxels(chunk, districts)
					if v then
						for _, plane in v.materials do
							for _, line in plane do
								for _, name in line do
									out[name] = true
								end
							end
						end
					end
				end
			end
			return out
		end
		local painted = tops(HubDistricts)
		for _, w in HubDistricts.wedges do
			local name = Shape.DistrictTop[w.id]
			check(painted[name], `{w.id}: {name} voxels on the main island`)
		end
		local plain = tops(nil)
		for id, name in Shape.DistrictTop do
			if name ~= "Grass" then
				check(not plain[name], `today's island has no {name} ({id})`)
			end
		end
	end)

	local plans = HubSeams.plan()

	local function corners(p: any): { { number } }
		local out = {}
		local hx, hz = p.size[1] / 2, p.size[3] / 2
		if p.shape == "Cylinder" then
			hx, hz = p.size[2] / 2, p.size[2] / 2
		end
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				local q = table.clone(p)
				q.side = p.side + sx * hx
				q.r = p.r + sz * hz
				local x, z = HubSeams.position(q)
				table.insert(out, { x, z })
			end
		end
		return out
	end

	test("ot-233: one seam on every wedge boundary, with fissure, staples and a bridge", function()
		eq(#plans, #HubDistricts.seams, "a seam per boundary")
		for i, plan in plans do
			eq(plan.seam, HubDistricts.seams[i], "in HubDistricts order")
			local kinds: { [string]: number } = {}
			for _, p in plan.pieces do
				local kind = string.match(p.name, "^%a+") :: string
				kinds[kind] = (kinds[kind] or 0) + 1
				eq(p.angle, plan.seam.angle, p.name .. " follows its seam")
			end
			local tag = `{plan.seam.before}/{plan.seam.after}`
			check((kinds.Fissure or 0) >= 1, tag .. ": a fissure")
			eq(kinds.Glow, 2 * kinds.Fissure, tag .. ": two Neon edges per fissure piece")
			check((kinds.Staple or 0) >= 2, tag .. ": iron staples")
			eq(kinds.BridgeDeck, 1, tag .. ": a plank bridge")
			eq(kinds.BridgeRail, 2, tag .. ": two rails")
		end
	end)

	test("ot-233: the seams fit their budget and stay walkable", function()
		local parts, neon = 0, 0
		for _, plan in plans do
			for _, p in plan.pieces do
				parts += 1
				if p.material == "Neon" then
					neon += 1
					eq(p.collide, false, p.name .. ": Neon never collides")
				end
				if p.collide then
					check(
						p.y + (if p.shape == "Cylinder" then p.size[1] else p.size[2]) / 2 <= 1,
						p.name .. ": a collidable piece is at most 1 stud high"
					)
					check(
						p.name == "Pad" or string.match(p.name, "^Fissure") or p.name == "BridgeDeck",
						p.name .. ": only the fissure, deck and pads collide"
					)
				end
				for _, c in corners(p) do
					local dx, dz = c[1] - centre.x, c[2] - centre.z
					check(dx * dx + dz * dz <= centre.radius * centre.radius, p.name .. " stays on the plaza disc")
					for _, k in HubSeams.KeepOut do
						check(
							not (math.abs(c[1] - k.x) < k.hx and math.abs(c[2] - k.z) < k.hz),
							`{p.name} clear of {k.name}`
						)
					end
				end
			end
		end
		check(parts <= 130, `{parts} seam parts (cap 130)`)
		check(neon <= 40, `{neon} seam Neon (cap 40)`)
	end)

	test("ot-233: the Researcher's pad and two reserved pads", function()
		local researcher, reserved = 0, 0
		for _, plan in plans do
			local s = plan.seam
			if plan.pad == "researcher" then
				researcher += 1
				local pair = s.before .. "/" .. s.after
				check(
					pair == "western/fantasy" or pair == "fantasy/western",
					"the Researcher by Rustline and Lumenwild"
				)
			elseif plan.pad == "reserved" then
				reserved += 1
				local pair = s.before .. "/" .. s.after
				check(pair ~= "horror/western" and pair ~= "western/horror", "never on the Homestead road seam")
			end
			local pads = 0
			for _, p in plan.pieces do
				if p.name == "Pad" then
					pads += 1
				end
			end
			eq(pads, if plan.pad then 1 else 0, "a pad part where a pad is planned")
		end
		eq(researcher, 1, "one Researcher pad")
		eq(reserved, 2, "two reserved pads")
	end)

	test("ot-233: HubSeams.build makes the planned parts, anchored, no lights", function()
		local parent = roblox.Instance.new("Folder")
		local root = HubSeams.build(parent)
		eq(root.Parent, parent, "built under the given parent")
		local planned = 0
		for _, plan in plans do
			planned += #plan.pieces
		end
		local parts, pads = 0, {}
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
				check(d.Anchored, d.Name .. " anchored")
				eq(d.CanQuery, d.CanCollide, d.Name .. ": only collidable parts are queried")
			end
			check(not d:IsA("Light") and not d:IsA("ParticleEmitter"), "no lights or emitters")
			if d:IsA("Model") and d:GetAttribute("Pad") then
				table.insert(pads, d:GetAttribute("Pad"))
			end
		end
		eq(parts, planned, "one part per planned piece")
		table.sort(pads)
		eq(table.concat(pads, ","), "researcher,reserved,reserved", "pad models are marked")
	end)
end
