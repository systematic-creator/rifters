-- Tests: OT-235 (H5), bus, wagon and vault (docs/hub.md section 7, hub_redesign.md
-- sections 1, 2 and 3.2, hub_listings_draft.md H5; coordinates from withdrawn OT-134).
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
	local realConfig = _ExtractTestCtx.Config

	print("ot-235 bus, wagon and vault")

	local function fakeConfig(layoutV2: boolean): any
		local hub = table.clone(realConfig.Hub)
		hub.LayoutV2 = layoutV2
		local config = table.clone(realConfig)
		config.Hub = hub
		return config
	end

	-- GeneralStore with a fake Shared/Config, so the LayoutV2 flag can be flipped.
	local function loadStore(layoutV2: boolean): any
		local FactionBooths = loadModule(GAME .. "/places/hub/src/server/FactionBooths.luau", buildEnv)
		local config = fakeConfig(layoutV2)
		local env = table.clone(buildEnv)
		env.script = {
			Parent = {
				WaitForChild = function(_: any, _name: string): any
					return FactionBooths
				end,
			},
		}
		env.require = function(module: any): any
			if module == "Config" then
				return config
			end
			return FactionBooths
		end
		env.game = {
			GetService = function(_: any, _name: string): any
				return {
					WaitForChild = function(_: any, _child: string): any
						return {
							WaitForChild = function(_: any, key: string): string
								return key
							end,
						}
					end,
				}
			end,
		}
		return loadModule(GAME .. "/places/hub/src/server/GeneralStore.luau", env)
	end

	-- HubDressing with faked registry/layout/shape/config, after the OT-103 pattern.
	local function loadDressing(layoutV2: boolean): (any, any)
		local layout = loadModule(SHARED .. "HubLayout.luau")
		local shape = loadModule(SHARED .. "HubTerrainShape.luau")
		local factionList, byId = {}, {}
		for _, entry in layout.Bridges do
			local f = loadModule(SHARED .. "Factions/" .. entry.faction .. ".luau")
			byId[f.id] = f
			table.insert(factionList, f)
		end
		local deps: { [string]: any } = {
			FactionRegistry = {
				all = function(): any
					return factionList
				end,
				get = function(id: string): any
					return byId[id]
				end,
			},
			HubLayout = layout,
			HubTerrainShape = shape,
			Config = fakeConfig(layoutV2),
		}
		local world = roblox.Instance.new("Folder")
		local root = roblox.Instance.new("Folder")
		root.Name, root.Parent = "HubWorld", world
		local env = table.clone(buildEnv)
		env.workspace = world
		env.game = {
			GetService = function(): any
				return {
					WaitForChild = function(): any
						return {
							WaitForChild = function(_: any, key: string): string
								return key
							end,
						}
					end,
				}
			end,
		}
		env.require = function(key: any): any
			return deps[key]
		end
		local Dressing = loadModule(GAME .. "/places/hub/src/server/HubDressing.luau", env)
		return Dressing, root
	end

	local function countNamed(root: any, name: string): number
		local n = 0
		for _, node in root:GetDescendants() do
			if node.Name == name then
				n += 1
			end
		end
		return n
	end

	local function measure(root: any): { [string]: number }
		local counts = { parts = 0, neon = 0, transparent = 0, lights = 0 }
		for _, node in root:GetDescendants() do
			if node:IsA("BasePart") then
				counts.parts += 1
				counts.neon += if node.Material == roblox.Enum.Material.Neon then 1 else 0
				counts.transparent += if node.Transparency > 0 or node.Material == roblox.Enum.Material.Glass
					then 1
					else 0
			elseif node:IsA("Light") then
				counts.lights += 1
			end
		end
		return counts
	end

	local function inside(part: any, footprint: { [string]: number }, label: string)
		local p = part.CFrame.Position
		check(
			p.X >= footprint.minX and p.X <= footprint.maxX and p.Z >= footprint.minZ and p.Z <= footprint.maxZ,
			`{label} at ({p.X}, {p.Z}) sits inside its footprint`
		)
	end

	local function signText(root: any, partName: string): string?
		local board = root:FindFirstChild(partName, true)
		if board == nil then
			return nil
		end
		local label = board:FindFirstChildWhichIsA("TextLabel", true)
		return if label then label.Text else nil
	end

	local BANNED = {
		"bottle",
		"keg",
		"barrel",
		"mug",
		"beer",
		"wine",
		"tavern",
		"saloon",
		"whiskey",
		"whisky",
		"brew",
		"drink",
	}

	test("ot-235: hubLayoutV2 is off by default and legacy behaviour is intact", function()
		eq(realConfig.Hub.LayoutV2, false, "Config.Hub.LayoutV2 defaults to false")
		local Store = loadStore(false)
		eq(Store.isLayoutV2(), false, "store reads the flag as off")
		local root = roblox.Instance.new("Folder")
		local counter = Store.build(root)
		eq(counter.Name, "Counter", "legacy prompt counter")
		check(root:FindFirstChild("GeneralStore") ~= nil, "legacy storefront folder")
		eq(root:FindFirstChild("GeneralStoreBus"), nil, "no bus while the flag is off")
		eq(counter.CFrame.Position.X, 0, "legacy counter x")
		eq(counter.CFrame.Position.Z, -18.75, "legacy counter z")
		eq(signText(root, "GeneralStoreSign"), "GENERAL STORE", "legacy sign")
		check(root:FindFirstChild("NPC_Hollis (Store Clerk)", true) ~= nil, "legacy Hollis clerk")
		root:Destroy()

		local Dressing, hubRoot = loadDressing(false)
		eq(Dressing.isLayoutV2(), false, "dressing reads the flag as off")
		local folder = Dressing.build()
		eq(folder.Parent, hubRoot, "dressing under HubWorld")
		eq(folder:FindFirstChild("TraderWagon"), nil, "no wagon while the flag is off")
		eq(folder:FindFirstChild("StashVault"), nil, "no vault while the flag is off")
		local counts = measure(folder)
		check(counts.parts <= 220 and counts.neon <= 10 and counts.lights == 0, "legacy dressing budget intact")
	end)

	test("ot-235: the bus builds at (-60, -6) behind the flag and via buildBus", function()
		for _, viaFlag in { true, false } do
			local Store = loadStore(viaFlag)
			local root = roblox.Instance.new("Folder")
			local counter = if viaFlag then Store.build(root) else Store.buildBus(root)
			eq(Store.isLayoutV2(), viaFlag, "flag read")
			check(counter:IsA("BasePart"), "shop prompt is a BasePart")
			eq(counter.Name, "Counter", "shop prompt part name")
			eq(counter:GetAttribute("PromptId"), "world.shop", "shop prompt id")
			check(counter.Anchored, "shop counter anchored")
			eq(Store.BusCentre.x, -60, "bus centre x")
			eq(Store.BusCentre.z, -6, "bus centre z")
			inside(counter, Store.BusFootprint, "bus counter")
			check(
				math.abs(counter.CFrame.Position.X - -56.5) < 0.01 and math.abs(counter.CFrame.Position.Z - -6) < 0.01,
				"counter on the serving (+x) side"
			)
			-- a clear standing spot east of the counter, within prompt reach
			local spot = roblox.Vector3.new(-52, 1, -6)
			check((spot - counter.CFrame.Position).Magnitude <= 12, "standing spot within 12 studs of the shop prompt")
			eq(signText(root, "GeneralStoreSign"), "GENERAL STORE", "bus sign")
			check(root:FindFirstChild("NPC_Hollis (Store Clerk)", true) ~= nil, "Hollis behind the bus counter")
			local windows = 0
			for _, node in root:GetDescendants() do
				if node.Name == "BusWindow" then
					windows += 1
					check(node.Transparency > 0, "bus window translucent")
				end
			end
			check(windows >= 2 and windows <= 4, `2 to 4 translucent bus windows ({windows})`)
			check(countNamed(root, "WindowBand") >= 2, "black window band")
			check(countNamed(root, "RustPatch") >= 3, "rust patches")
			check(countNamed(root, "FlatTyre") >= 4, "flat tyres")
			check(countNamed(root, "TyreBlock") >= 4, "tyres rest on blocks")
			check(countNamed(root, "AwningStripe") >= 3, "striped awning on the serving side")
			check(countNamed(root, "BusBody") >= 1, "bus body")
			for _, node in root:GetDescendants() do
				if node.Name == "BusBody" then
					check(node.Size.Z > node.Size.X, "bus long axis runs along z")
				end
			end
			local before = #root:GetDescendants()
			eq(Store.buildBus(root), counter, "buildBus is idempotent")
			eq(#root:GetDescendants(), before, "a second bus build adds nothing")
			root:Destroy()
		end
	end)

	test("ot-235: the wagon builds at (60, -6) with its counter facing -x", function()
		local Dressing = loadDressing(true)
		local root = roblox.Instance.new("Folder")
		local counter = Dressing.buildWagon(root)
		check(counter:IsA("BasePart"), "trader prompt is a BasePart")
		eq(counter.Name, "Counter", "trader prompt part name")
		eq(counter:GetAttribute("PromptId"), "world.trader", "trader prompt id")
		check(counter.Anchored, "trader counter anchored")
		eq(Dressing.WagonCentre.x, 60, "wagon centre x")
		eq(Dressing.WagonCentre.z, -6, "wagon centre z")
		inside(counter, Dressing.WagonFootprint, "wagon counter")
		check(counter.CFrame.Position.X < Dressing.WagonCentre.x, "wagon counter faces -x, toward the rift")
		local spot = roblox.Vector3.new(53, 1, -6)
		check((spot - counter.CFrame.Position).Magnitude <= 12, "standing spot within 12 studs of the trader prompt")
		check(countNamed(root, "CanvasHoop") >= 3, "canvas hood on 3 or 4 hoops")
		check(countNamed(root, "CanvasHood") >= 1, "canvas hood")
		eq(countNamed(root, "WagonWheel"), 4, "four wagon wheels")
		check(countNamed(root, "WheelSpoke") >= 8, "spoked wheels")
		check(countNamed(root, "GoodsCrate") >= 3, "crates of goods")
		eq(countNamed(root, "LanternBulb"), 1, "one hanging lantern bulb")
		for _, node in root:GetDescendants() do
			if node.Name == "LanternBulb" then
				eq(node.Material, roblox.Enum.Material.Neon, "lantern bulb is Neon, not a Light")
			end
			check(not node:IsA("Light"), "wagon adds no Light object")
		end
		local before = #root:GetDescendants()
		eq(Dressing.buildWagon(root), counter, "buildWagon is idempotent")
		eq(#root:GetDescendants(), before, "a second wagon build adds nothing")
		root:Destroy()
	end)

	test("ot-235: the vault container builds at (0, 44.5) with its door toward the spawn", function()
		local Dressing = loadDressing(true)
		local root = roblox.Instance.new("Folder")
		local door = Dressing.buildVault(root)
		check(door:IsA("BasePart"), "stash prompt is a BasePart")
		eq(door.Name, "VaultDoor", "stash prompt part name")
		eq(door:GetAttribute("PromptId"), "world.stash", "stash prompt id")
		check(door.Anchored, "vault door anchored")
		eq((door :: any).Shape, roblox.Enum.PartType.Cylinder, "vault door is a heavy round cylinder")
		eq(Dressing.VaultCentre.x, 0, "vault centre x")
		eq(Dressing.VaultCentre.z, 44.5, "vault centre z")
		inside(door, Dressing.VaultFootprint, "vault door")
		check(door.CFrame.Position.Z < Dressing.VaultCentre.z, "vault door on the -z face, toward the spawn")
		local spot = roblox.Vector3.new(0, 1, 36)
		check((spot - door.CFrame.Position).Magnitude <= 12, "standing spot within 12 studs of the stash prompt")
		eq(signText(root, "StashSign"), "STASH", "vault sign reads STASH")
		check(countNamed(root, "CorrugationRib") >= 6, "corrugated container sides")
		check(countNamed(root, "HandWheelSpoke") >= 3, "spoked hand wheel on the door")
		check(countNamed(root, "VaultHinge") >= 2, "vault door hinges")
		for _, node in root:GetDescendants() do
			if node.Name == "ContainerBody" then
				check(node.Size.X > node.Size.Z, "container long axis runs along x")
			end
		end
		local before = #root:GetDescendants()
		eq(Dressing.buildVault(root), door, "buildVault is idempotent")
		eq(#root:GetDescendants(), before, "a second vault build adds nothing")
		root:Destroy()
	end)

	test("ot-235: HubDressing.build wires the camp behind the flag and stays idempotent", function()
		local Dressing, hubRoot = loadDressing(true)
		eq(Dressing.isLayoutV2(), true, "dressing reads the flag as on")
		local folder = Dressing.build()
		local trader = folder:FindFirstChild("Counter", true)
		local door = folder:FindFirstChild("VaultDoor", true)
		check(trader ~= nil and trader:GetAttribute("PromptId") == "world.trader", "wagon prompt in the dressing")
		check(door ~= nil and door:GetAttribute("PromptId") == "world.stash", "vault prompt in the dressing")
		local before = #folder:GetDescendants()
		eq(Dressing.build(), folder, "a second dressing build returns the same folder")
		eq(#folder:GetDescendants(), before, "a second dressing build adds nothing")
		-- the explicit camp builder returns both prompt parts
		local campRoot = roblox.Instance.new("Folder")
		local traderPart, stashPart = Dressing.buildCampStructures(campRoot)
		eq(traderPart:GetAttribute("PromptId"), "world.trader", "camp builder trader part")
		eq(stashPart:GetAttribute("PromptId"), "world.stash", "camp builder stash part")
		eq(Dressing.buildCampStructures(campRoot), traderPart, "camp builder is idempotent")
		hubRoot:Destroy()
		campRoot:Destroy()
	end)

	test("ot-235: combined budget, primitives and decorative-part rules", function()
		local Store = loadStore(true)
		local Dressing = loadDressing(true)
		local root = roblox.Instance.new("Folder")
		Store.buildBus(root)
		Dressing.buildCampStructures(root)
		local counts = measure(root)
		check(counts.parts <= 180, `all three V2 buildings use <= 180 parts ({counts.parts})`)
		eq(counts.lights, 0, "no new Light objects")
		check(counts.transparent <= 4, `at most 4 transparent parts ({counts.transparent})`)
		check(counts.neon <= 6, `at most 6 Neon parts ({counts.neon})`)
		for _, node in root:GetDescendants() do
			if node:IsA("BasePart") then
				check(node.Anchored, node.Name .. " anchored")
				check(not node.CanCollide, node.Name .. " decorative: CanCollide false")
				check(not node.CanQuery, node.Name .. " decorative: CanQuery false")
				check(not node.CanTouch, node.Name .. " decorative: CanTouch false")
				check(not node.CastShadow, node.Name .. " decorative: CastShadow false")
				check(
					not (node:IsA("MeshPart") or node:IsA("UnionOperation")),
					node.Name .. " is a primitive, not a mesh or union"
				)
			end
		end
		for _, file in
			{
				GAME .. "/places/hub/src/server/GeneralStore.luau",
				GAME .. "/places/hub/src/server/HubDressing.luau",
			}
		do
			local src = fs.readFile(file)
			check(string.sub(src, 1, 9) == "--!strict", file .. " is strict")
			for _, banned in
				{ "rbxassetid", "rbxasset", "http://", "https://", "PointLight", "SpotLight", "SurfaceLight" }
			do
				check(not string.find(string.lower(src), banned, 1, true), file .. " has no " .. banned)
			end
		end
		root:Destroy()
	end)

	test("ot-235: nothing overlaps the spawn pad or the crystal ring", function()
		local Store = loadStore(true)
		local Dressing, _ = loadDressing(true)
		local layout = loadModule(SHARED .. "HubLayout.luau")
		local root = roblox.Instance.new("Folder")
		Store.buildBus(root)
		Dressing.buildCampStructures(root)
		local spawn = layout.Spawn
		local crystals = {}
		for _, angle in Dressing.CrystalRing.angles do
			local a = math.rad(angle)
			table.insert(crystals, { x = spawn.x + math.cos(a) * 12, z = spawn.z + math.sin(a) * 12 })
		end
		local function bounds(part: any): (number, number, number, number)
			local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local corner = part.CFrame:PointToWorldSpace(
							roblox.Vector3.new(sx * part.Size.X / 2, sy * part.Size.Y / 2, sz * part.Size.Z / 2)
						)
						x0, x1 = math.min(x0, corner.X), math.max(x1, corner.X)
						z0, z1 = math.min(z0, corner.Z), math.max(z1, corner.Z)
					end
				end
			end
			return x0, x1, z0, z1
		end
		for _, node in root:GetDescendants() do
			if node:IsA("BasePart") then
				local x0, x1, z0, z1 = bounds(node)
				local overlapsSpawn = x1 > spawn.x - 6 and x0 < spawn.x + 6 and z1 > spawn.z - 6 and z0 < spawn.z + 6
				check(not overlapsSpawn, node.Name .. " keeps clear of the spawn pad")
				for _, crystal in crystals do
					local dx = math.max(x0 - crystal.x, 0, crystal.x - x1)
					local dz = math.max(z0 - crystal.z, 0, crystal.z - z1)
					check(math.sqrt(dx * dx + dz * dz) > 0.5, node.Name .. " keeps clear of the crystal ring")
				end
			end
		end
		root:Destroy()
	end)

	test("ot-235: the camp is alcohol-free and the existing prompts and panels keep working", function()
		local Store = loadStore(true)
		local Dressing = loadDressing(true)
		local root = roblox.Instance.new("Folder")
		Store.buildBus(root)
		Dressing.buildCampStructures(root)
		for _, node in root:GetDescendants() do
			local lower = string.lower(node.Name)
			for _, word in BANNED do
				check(not string.find(lower, word, 1, true), node.Name .. " is alcohol-free (no " .. word .. ")")
			end
		end
		for _, file in
			{
				GAME .. "/places/hub/src/server/GeneralStore.luau",
				GAME .. "/places/hub/src/server/HubDressing.luau",
			}
		do
			local lower = string.lower(fs.readFile(file))
			for _, word in BANNED do
				check(not string.find(lower, word, 1, true), file .. " names no " .. word)
			end
		end
		-- HubWorld still hands HubServer the same three prompt parts, and the
		-- Onboarding stash beam still targets world.stash (files unchanged by H5).
		local hubWorld = fs.readFile(GAME .. "/places/hub/src/server/HubWorld.luau")
		check(string.find(hubWorld, "GeneralStore.build(root)", 1, true) ~= nil, "HubWorld builds the store")
		local hubServer = fs.readFile(GAME .. "/shared/src/server/HubServer.luau")
		for _, needle in { "world.trader", "world.shop", "world.stash", 'step == "stash"' } do
			check(string.find(hubServer, needle, 1, true) ~= nil, "HubServer keeps " .. needle)
		end
		root:Destroy()
	end)
end
