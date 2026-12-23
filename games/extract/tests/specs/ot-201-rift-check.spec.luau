-- Tests: OT-201 rift_check tool
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local luau = _ExtractTestCtx.luau
	local process = _ExtractTestCtx.process
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	-- OT-201: tools/rift_check.luau (docs/rift_points.md sections 3.2 and 8)
	local function ot201Tests()
		local RiftCheck = luau.load(fs.readFile(GAME .. "/tools/rift_check.luau"))("module")
		local V3, CF = roblox.Vector3, roblox.CFrame

		local function riftPart(parent: any, id: string, name: string, x: number, z: number): any
			local p = roblox.Instance.new("Part")
			p.Name = "Rift_" .. id
			p.Size = V3.new(16, 10, 16)
			p.CFrame = CF.new(x, 5, z)
			p.Anchored = true
			p.CanCollide = false
			p:AddTag("EX_RiftPoint")
			p:SetAttribute("RiftId", id)
			p:SetAttribute("RiftName", name)
			p.Parent = parent
			return p
		end
		local function marker(parent: any, tag: string, x: number, z: number, size: any?): any
			local p = roblox.Instance.new("Part")
			p.Name = tag
			p.Size = size or V3.new(2, 2, 2)
			p.CFrame = CF.new(x, 1, z)
			p.Anchored = true
			p.CanCollide = false
			p:AddTag(tag)
			p.Parent = parent
			return p
		end
		local function solid(parent: any, name: string, size: any, at: any): any
			local p = roblox.Instance.new("Part")
			p.Name = name
			p.Size = size
			p.CFrame = CF.new(at)
			p.Anchored = true
			p.Parent = parent
			return p
		end
		-- a 400 x 400 one-region map with rifts a (-100, 0) and b (100, 0) on a flat ground slab
		local function riftWorld(): (any, any)
			local map = roblox.Instance.new("Folder")
			solid(map, "Ground", V3.new(400, 1, 400), V3.new(0, -0.5, 0))
			riftPart(map, "a", "Rift A", -100, 0)
			riftPart(map, "b", "Rift B", 100, 0)
			local manifest = {
				id = "fx",
				size = { x = 400, z = 400 },
				regions = {
					{
						id = "fx",
						origin = { 0, 0, 0 },
						size = { 400, 400 },
						rifts = { { id = "a", name = "Rift A" }, { id = "b", name = "Rift B" } },
					},
				},
			}
			return map, manifest
		end
		local function riftOf(map: any, id: string): any
			return map:FindFirstChild("Rift_" .. id)
		end

		test("rift check: a clean fixture passes and a map without rifts passes with a note", function()
			local map, manifest = riftWorld()
			local result = RiftCheck.checkMap(map, manifest)
			eq(#result.findings, 0, "clean fixture: " .. table.concat(result.findings, "; "))
			eq(#result.rows, 1, "one region row")
			eq(result.rows[1].markers, 2, "two markers counted")
			local bare = roblox.Instance.new("Folder")
			solid(bare, "Ground", V3.new(400, 1, 400), V3.new(0, -0.5, 0))
			local none = RiftCheck.checkMap(bare, { id = "bare", size = { x = 400, z = 400 } })
			eq(#none.findings, 0, "no rifts: no findings")
			eq(#none.notes, 1, "no rifts: one note")
			check(string.find(none.notes[1], "no rift points yet", 1, true) ~= nil, "the note says so")
			check(RiftCheck.limits.rift == Config.RiftMinSeparation, "rift spacing comes from Config")
		end)

		test("rift check: every finding trips on its own fixture", function()
			local cases: { { any } } = {
				{
					"no marker for a manifest rift",
					"has no EX_RiftPoint marker",
					function(map, _m)
						riftOf(map, "b"):Destroy()
					end,
				},
				{
					"marker without an entry",
					"has no manifest entry",
					function(map, _m)
						riftPart(map, "ghost", "Ghost", 0, 120)
					end,
				},
				{
					"marker without RiftId",
					"without a RiftId",
					function(map, _m)
						riftOf(map, "b"):SetAttribute("RiftId", nil)
					end,
				},
				{
					"RiftName mismatch",
					"does not match the manifest name",
					function(map, _m)
						riftOf(map, "b"):SetAttribute("RiftName", "Rift Bee")
					end,
				},
				{
					"two markers for one id",
					"more than one EX_RiftPoint",
					function(map, _m)
						riftPart(map, "a", "Rift A", 0, 120)
					end,
				},
				{
					"one rift in a region",
					"needs 2 or more",
					function(map, m)
						riftOf(map, "b"):Destroy()
						table.remove(m.regions[1].rifts)
					end,
				},
				{
					"a second region without rifts",
					"has 0 rift points",
					function(_map, m)
						table.insert(m.regions, { id = "fx_east", origin = { 150, 0, 150 }, size = { 64, 64 } })
					end,
				},
				{
					"narrow footprint",
					"footprint side 12",
					function(map, _m)
						riftOf(map, "a").Size = V3.new(12, 10, 16)
					end,
				},
				{
					"wide footprint",
					"footprint side 26",
					function(map, _m)
						riftOf(map, "a").Size = V3.new(16, 10, 26)
					end,
				},
				{
					"tall zone",
					"height 16",
					function(map, _m)
						local p = riftOf(map, "a")
						p.Size = V3.new(16, 16, 16)
						p.CFrame = CF.new(-100, 8, 0)
					end,
				},
				{
					"ExtractSeconds out of range",
					"ExtractSeconds 20",
					function(map, _m)
						riftOf(map, "a"):SetAttribute("ExtractSeconds", 20)
					end,
				},
				{
					"near the region edge",
					"from the region edge",
					function(map, _m)
						riftOf(map, "a").CFrame = CF.new(-185, 5, 0)
					end,
				},
				{
					"outside the region",
					"reaches outside the region",
					function(map, _m)
						riftOf(map, "a").CFrame = CF.new(-195, 5, 0)
					end,
				},
				{
					"rifts too close",
					"studs from rift b",
					function(map, _m)
						riftOf(map, "a").CFrame = CF.new(50, 5, 0)
					end,
				},
				{
					"killer spawn",
					"from KillerSpawn",
					function(map, _m)
						marker(map, "EX_KillerSpawn", -100, 50)
					end,
				},
				{
					"patrol point",
					"from PatrolPoint",
					function(map, _m)
						marker(map, "EX_PatrolPoint", -100, 30)
					end,
				},
				{
					"mob spawn",
					"from MobSpawn",
					function(map, _m)
						marker(map, "EX_MobSpawn", -70, 0)
					end,
				},
				{
					"quest zone",
					"from QuestZone",
					function(map, _m)
						marker(map, "EX_QuestZone", -100, 25)
					end,
				},
				{
					"quest item",
					"from QuestItem",
					function(map, _m)
						marker(map, "EX_QuestItem", -125, 0)
					end,
				},
				{
					"escort end",
					"from QuestEscortEnd",
					function(map, _m)
						marker(map, "EX_QuestEscortEnd", -100, -29)
					end,
				},
				{
					"loot spot",
					"from LootSpawn",
					function(map, _m)
						marker(map, "EX_LootSpawn", -100, 10)
					end,
				},
				{
					"hazard overlap",
					"overlaps EX_Hazard",
					function(map, _m)
						marker(map, "EX_Hazard", -90, 0, V3.new(8, 4, 8))
					end,
				},
				{
					"floating zone",
					"above the floor",
					function(map, _m)
						riftOf(map, "a").CFrame = CF.new(-100, 12, 0)
					end,
				},
				{
					"no floor",
					"no floor under it",
					function(map, _m)
						map:FindFirstChild("Ground"):Destroy()
						solid(map, "Ground", V3.new(180, 1, 400), V3.new(110, -0.5, 0))
					end,
				},
				{
					"solid on a slot",
					"would stand inside Crate",
					function(map, _m)
						solid(map, "Crate", V3.new(2, 4, 2), V3.new(-96, 2, 0))
					end,
				},
				{
					"uneven floor",
					"floor varies",
					function(map, _m)
						solid(map, "Step", V3.new(6, 2, 20), V3.new(-96, 1, 0))
					end,
				},
			}
			for _, case in cases do
				local map, manifest = riftWorld()
				case[3](map, manifest)
				local result = RiftCheck.checkMap(map, manifest)
				local joined = table.concat(result.findings, "\n")
				check(string.find(joined, case[2], 1, true) ~= nil, `{case[1]}: expected "{case[2]}", got: {joined}`)
			end
		end)

		test("rift check: every raid map passes (tools/rift_check.luau)", function()
			local text, ok = RiftCheck.report()
			check(ok, text)
			for _, name in RiftCheck.discover() do
				check(string.find(text, "| " .. name .. " |", 1, true) ~= nil, name .. " reported")
			end
			local r = process.exec("lune", { "run", GAME .. "/tools/rift_check.luau" })
			eq(r.code, 0, "the CLI exits 0: " .. r.stdout .. r.stderr)
		end)
	end
	ot201Tests()
end
