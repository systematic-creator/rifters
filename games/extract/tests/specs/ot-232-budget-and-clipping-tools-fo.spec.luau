-- Tests: OT-232 (H2), the budget and clipping tools for the new hub layout and the hubLayoutV2
-- flag (docs/hub.md section 7, hub_listings_draft.md H2).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local luau = _ExtractTestCtx.luau
	local process = _ExtractTestCtx.process
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	print("ot-232 hub layout v2 tools")

	local budget = luau.load(fs.readFile(GAME .. "/tools/hub_budget.luau"))("module")

	local function part(parent: any, name: string, x: number, z: number, material: any?): any
		local p = roblox.Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Size = roblox.Vector3.new(2, 1, 2)
		p.CFrame = roblox.CFrame.new(x, 1, z)
		if material then
			p.Material = material
		end
		p.Parent = parent
		return p
	end

	test("ot-232: the hubLayoutV2 flag exists and is off by default", function()
		local Config = loadModule(SHARED .. "/Config.luau")
		eq(Config.Hub.LayoutV2, false, "Config.Hub.LayoutV2 is false")
	end)

	test("ot-232: the five new-layout groups, their builders and caps", function()
		local ids = {}
		local seen: { [string]: string } = {}
		for _, g in budget.V2_GROUPS do
			table.insert(ids, g.id)
			check(#g.modules >= 1, g.id .. " names its builder modules")
			for _, m in g.modules do
				check(seen[m] == nil, `{m} belongs to one group only`)
				seen[m] = g.id
			end
			eq(g.caps.lights, 0, g.id .. ": no new lights (hub.md section 6)")
			check(type(g.caps.parts) == "number" and g.caps.parts > 0, g.id .. " has a part cap")
			check(string.match(g.listing, "^OT%-%d+") ~= nil, g.id .. " names its listing")
		end
		eq(table.concat(ids, ","), "gate_ring,seams,districts,researcher,homestead", "the H2 groups")
		eq(seen.HubGateways, "gate_ring", "H7 builds the gate ring in HubGateways")
		eq(seen.HubSeams, "seams", "H3 builds the seams in HubSeams")
		eq(seen.HubResearcher, "researcher", "H11 builds the Researcher in HubResearcher")
		eq(seen.HubHomestead, "homestead", "OT-184 builds Homestead Isle in HubHomestead")
		local byId = {}
		for _, g in budget.V2_GROUPS do
			byId[g.id] = g
		end
		eq(byId.seams.caps.parts, 130, "H3: seams 130 parts")
		eq(byId.seams.caps.neon, 40, "H3: seams 40 Neon")
		eq(byId.homestead.caps.parts, 200, "OT-184: Homestead 200 parts")
	end)

	test("ot-232: a group is measured from its builders once they exist, against its caps", function()
		local temp = process.env.TMPDIR or process.env.TEMP or "."
		local dir = temp .. "/extract-hubv2-" .. os.time() .. "-" .. math.floor(os.clock() * 1e6) .. "/"
		fs.writeDir(dir)
		local ok, err = pcall(function()
			local group = {
				id = "fixture",
				label = "Fixture",
				listing = "OT-000",
				modules = { "FixtureA", "FixtureB" },
				caps = { parts = 3, lights = 0, emitters = 0, neon = 1 },
			}
			local parent = roblox.Instance.new("Folder")
			local loads = 0
			local function load(name: string): any
				loads += 1
				return {
					build = function(folder: any): any?
						if name == "FixtureA" then
							part(folder, "A1", 0, 0)
							part(folder, "A2", 4, 0, roblox.Enum.Material.Neon)
							return nil
						end
						-- a builder that returns its own root instead of using the folder
						local model = roblox.Instance.new("Model")
						part(model, "B1", 8, 0, roblox.Enum.Material.Neon)
						part(model, "B2", 12, 0)
						return model
					end,
				}
			end
			eq(#budget.v2Present(group, dir), 0, "nothing built yet")
			eq(budget.v2Build(group, dir, load, parent), nil, "no builder: not built")
			eq(loads, 0, "no builder is loaded")
			fs.writeFile(dir .. "FixtureA.luau", "return {}")
			local folder = budget.v2Build(group, dir, load, parent)
			check(folder ~= nil and folder.Parent == parent, "one builder: measured")
			eq(budget.measureRoot(folder).parts, 2, "its parts")
			eq(#budget.v2Check(group, budget.measureRoot(folder)), 0, "within the caps")
			fs.writeFile(dir .. "FixtureB.luau", "return {}")
			folder = budget.v2Build(group, dir, load, parent)
			local c = budget.measureRoot(folder)
			eq(c.parts, 4, "a returned root is moved into the group")
			local problems = table.concat(budget.v2Check(group, c), "; ")
			check(string.find(problems, "exceeds 3 parts: 4", 1, true) ~= nil, problems)
			check(string.find(problems, "exceeds 1 neon: 2", 1, true) ~= nil, problems)
			local light = roblox.Instance.new("PointLight")
			light.Parent = folder:FindFirstChildWhichIsA("Model") or folder
			check(
				string.find(table.concat(budget.v2Check(group, budget.measureRoot(folder)), "; "), "lights", 1, true)
					~= nil,
				"a light fails the group"
			)
		end)
		fs.removeDir(dir)
		check(ok, tostring(err))
	end)

	test("ot-232: clipping scenes come from the wedges, with the seams in both", function()
		local districts = budget.loadDistricts()
		local centre = roblox.Vector3.new(0, 0, 0)
		local function at(angle: number, r: number): any
			local a = math.rad(angle)
			return roblox.Vector3.new(math.sin(a) * r, 0, -math.cos(a) * r)
		end
		local first, second = districts.wedges[1], districts.wedges[2]
		local seam = districts.seams[1]
		eq(seam.before, first.id, "the first seam follows the first wedge")
		local points = {
			at(0, 0), -- 1: the rift
			at(first.axis, 100), -- 2: deep in the first wedge
			at(seam.angle, 100), -- 3: on the first seam
			at(second.axis, 65), -- 4: just outside the core, in the second wedge
			at(first.axis, 300), -- 5: past the district ring (Homestead Isle has its own scenes)
		}
		local regions = budget.v2Regions(points, districts, centre, 12)
		local function members(label: string): string
			local out = {}
			for _, i in regions[label] or {} do
				table.insert(out, tostring(i))
			end
			return table.concat(out, ",")
		end
		eq(members("core"), "1,4", "the core: the rift and a part 5 studs past its edge")
		eq(members(first.id), "2,3", "the first wedge: its own part and the seam")
		eq(members(second.id), "3,4", "the second wedge: the seam and its own part")
		for _, w in districts.wedges do
			if w ~= first and w ~= second then
				eq(members(w.id), "", w.id .. ": nothing")
			end
		end
		-- every point inside the ring is in the scene of the wedge that owns it
		for angle = 0, 359, 7 do
			for _, r in { 61, 90, 139 } do
				local p = at(angle, r)
				local owner = districts.forPoint(p, centre)
				local list = budget.v2Regions({ p }, districts, centre, 0)[owner.id]
				check(list ~= nil and list[1] == 1, `{angle} deg at {r}: in {owner.id}'s scene`)
			end
		end
	end)
end
