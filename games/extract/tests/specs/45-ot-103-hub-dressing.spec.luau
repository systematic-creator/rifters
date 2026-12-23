-- Tests: OT-103 hub dressing
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local UiTheme = _ExtractTestCtx.UiTheme
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local process = _ExtractTestCtx.process
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	-- OT-103: builds HubDressing offline with real Instances under a fresh HubWorld folder.
	local function ot103Dressing(): (any, any, any)
		local layout = loadModule(SHARED .. "HubLayout.luau")
		local shape = loadModule(SHARED .. "HubTerrainShape.luau")
		local factionList, byId = {}, {}
		for _, entry in layout.Bridges do
			local f = loadModule(SHARED .. "Factions/" .. entry.faction .. ".luau")
			byId[f.id] = f
			table.insert(factionList, f)
		end
		local deps = {
			FactionRegistry = {
				all = function()
					return factionList
				end,
				get = function(id)
					return byId[id]
				end,
			},
			HubLayout = layout,
			HubTerrainShape = shape,
		}
		local world = roblox.Instance.new("Folder")
		local root = roblox.Instance.new("Folder")
		root.Name, root.Parent = "HubWorld", world
		local env = table.clone(buildEnv)
		env.workspace = world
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
		env.require = function(key)
			return deps[key]
		end
		local Dressing = loadModule(GAME .. "/places/hub/src/server/HubDressing.luau", env)
		return Dressing, root, layout
	end

	test("OT-103 HubDressing builds once and stays inside its own budget", function()
		local Dressing, root = ot103Dressing()
		local folder = Dressing.build()
		eq(folder.Name, "Dressing", "folder name")
		eq(folder.Parent, root, "parented under HubWorld")
		local before = #folder:GetDescendants()
		eq(Dressing.build(), folder, "a second build returns the same folder")
		eq(#folder:GetDescendants(), before, "a second build adds nothing")
		eq(#root:GetChildren(), 1, "only one Dressing folder")
		local parts, neon, transparent, lights, solid = 0, 0, 0, 0, 0
		for _, node in folder:GetDescendants() do
			if node:IsA("BasePart") then
				parts += 1
				neon += if node.Material == roblox.Enum.Material.Neon then 1 else 0
				transparent += if node.Transparency > 0 or node.Material == roblox.Enum.Material.Glass then 1 else 0
				check(node.Anchored, node:GetFullName() .. " anchored")
				check(not node.CanQuery, node:GetFullName() .. " CanQuery false")
				check(not node.CastShadow, node:GetFullName() .. " casts no shadow")
				check(not node.CanTouch, node:GetFullName() .. " CanTouch false")
				check(not (node:IsA("UnionOperation") or node:IsA("MeshPart")), node.Name .. " is a primitive")
				if node.CanCollide then
					solid += 1
					check(
						string.sub(node.Parent.Name, 1, 5) == "Bench" and (node.Name == "Seat" or node.Name == "Back"),
						node:GetFullName() .. ": only bench seats and backs collide"
					)
				end
			elseif node:IsA("Light") or node:IsA("ParticleEmitter") or node:IsA("Sound") then
				lights += 1
			end
		end
		check(parts > 150 and parts <= 220, `dressing is 150-220 parts ({parts})`)
		check(neon <= 10, `at most 10 Neon parts ({neon})`)
		eq(transparent, 0, "no transparent parts")
		eq(lights, 0, "no lights, emitters or sounds")
		eq(solid, 2 * #Dressing.Benches, "every bench seat and back collides")
		local src = fs.readFile(GAME .. "/places/hub/src/server/HubDressing.luau")
		check(string.sub(src, 1, 9) == "--!strict", "strict mode")
		for _, banned in { "rbxassetid", "http", "PointLight", "SpotLight", "SurfaceLight" } do
			check(not string.find(src, banned, 1, true), "HubDressing has no " .. banned)
		end
	end)

	test("OT-103 HubDressing props sit clear of the hub's structures, the Beacon and red", function()
		local Dressing, _, layout = ot103Dressing()
		local folder = Dressing.build()
		local plaza = layout.Plaza
		for _, m in folder:GetChildren() do
			-- Lune has no GetBoundingBox: a square around the parts' centres, padded by their size
			local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") then
					local r = math.max(p.Size.X, p.Size.Z) / 2
					x0, x1 = math.min(x0, p.CFrame.Position.X - r), math.max(x1, p.CFrame.Position.X + r)
					z0, z1 = math.min(z0, p.CFrame.Position.Z - r), math.max(z1, p.CFrame.Position.Z + r)
				end
			end
			local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
			local half = math.max(x1 - x0, z1 - z0) / 2
			local isPlaza = not (string.sub(m.Name, 1, 5) == "Path_" or string.sub(m.Name, 1, 8) == "Banners_")
			if isPlaza then
				check(
					math.sqrt((cx - plaza.x) ^ 2 + (cz - plaza.z) ^ 2) + half <= plaza.radius,
					m.Name .. " stands on the paved plaza"
				)
				for _, s in layout.Structures do
					local clear = math.abs(cx - s.x) >= s.hx + half + 1 or math.abs(cz - s.z) >= s.hz + half + 1
					check(clear, `{m.Name} clears {s.name}`)
				end
			end
			local beacon = layout.Beacon
			check(
				math.sqrt((cx - beacon.x) ^ 2 + (cz - beacon.z) ^ 2) - half >= beacon.clearance,
				m.Name .. " keeps the Beacon's 20-stud clearance"
			)
			local lowest = math.huge
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") then
					local c = p.Color
					local red = c.R > 0.75 and c.G < 0.45 and c.B < 0.45
					check(not red or m:GetAttribute("FactionId") == "horror", p:GetFullName() .. " is not red")
					local ground = Dressing.groundAt(p.CFrame.Position.X, p.CFrame.Position.Z)
					lowest = math.min(lowest, p.CFrame.Position.Y - p.Size.Y / 2 - ground)
				end
			end
			check(lowest <= 0.6 and lowest >= -1, `{m.Name} rests on the ground ({lowest})`)
		end
		local bannerSets, paths = 0, 0
		for _, m in folder:GetChildren() do
			bannerSets += if string.sub(m.Name, 1, 8) == "Banners_" then 1 else 0
			paths += if string.sub(m.Name, 1, 5) == "Path_" then 1 else 0
		end
		eq(bannerSets, #layout.Bridges, "a banner pair at every bridge")
		eq(paths, #layout.Bridges, "a stepping-stone path to every bridge")
		local cartoon = folder:FindFirstChild("Banners_cartoon")
		eq(cartoon.ClothL.Color, roblox.Color3.fromRGB(255, 240, 60), "banner cloth uses the faction accent")
	end)

	test("OT-103 hub boot starts HubDressing guarded, and the hub budget counts it", function()
		local main = fs.readFile(GAME .. "/places/hub/src/server/Main.server.luau")
		local at = string.find(main, 'step("HubDressing"', 1, true)
		check(at ~= nil, "HubDressing runs in its own step")
		check(at > string.find(main, 'step("HubBeacon"', 1, true), "after the Beacon")
		check(at < string.find(main, 'workspace:SetAttribute("EX_HubReady"', 1, true), "before ready")
		-- the same check as the boot tests: one failing HubDressing leaves every extra running
		local calls, warnings = {}, {}
		local function fake(name: string, method: string): any
			return {
				[method] = function()
					table.insert(calls, name)
					if name == "HubDressing" then
						error("HubDressing exploded")
					end
					return nil
				end,
			}
		end
		local place = {}
		for name, method in
			{
				HubTerrain = "build",
				HubWorld = "build",
				HubSky = "apply",
				HubSafety = "start",
				HubBridges = "build",
				HubBeacon = "build",
				HubDressing = "build",
				HubIslands = "build",
				HubStageService = "start",
				HubEvolved = "start",
			}
		do
			place[name] = fake(name, method)
		end
		local framework = {
			Remotes = fake("Remotes", "init"),
			HubServer = fake("HubServer", "start"),
			HubEvolution = fake("HubEvolution", "start"),
		}
		local function container(children: { [string]: any }): any
			local c = table.clone(children)
			c.WaitForChild = function(_, name: string)
				return assert(children[name], "infinite yield on " .. name)
			end
			return c
		end
		local ready = false
		loadModule(GAME .. "/places/hub/src/server/Main.server.luau", {
			pcall = pcall,
			warn = function(...: any)
				table.insert(warnings, table.concat({ ... }, " "))
			end,
			tostring = tostring,
			require = function(m: any)
				return m
			end,
			game = {
				GetService = function()
					return container({ Framework = container(framework) })
				end,
			},
			script = { Parent = container(place) },
			workspace = {
				SetAttribute = function(_, k: string, v: any)
					ready = k == "EX_HubReady" and v == true
				end,
			},
		})
		eq(#warnings, 1, "one warning")
		check(string.find(warnings[1], "HubDressing exploded", 1, true) ~= nil, "the warning names HubDressing")
		check(ready, "the hub still reports ready")
		for _, name in { "HubIslands", "HubStageService", "HubEvolution", "HubEvolved", "HubServer", "HubBridges" } do
			check(table.find(calls, name) ~= nil, name .. " still ran")
		end
		local budget = fs.readFile(GAME .. "/tools/hub_budget.luau")
		check(string.find(budget, 'SERVER .. "HubDressing.luau"', 1, true) ~= nil, "hub_budget builds the dressing")
		check(string.find(budget, "dressingC.parts <= 220", 1, true) ~= nil, "220-part cap")
		check(string.find(budget, "dressingC, steadyMax", 1, true) ~= nil, "counted in the hub total")
		local budgetRun = process.exec("lune", { "run", GAME .. "/tools/hub_budget.luau" })
		check(
			budgetRun.ok and string.find(budgetRun.stdout, "hub budget OK", 1, true) ~= nil,
			"hub budget passes:\n" .. budgetRun.stdout
		)
		check(string.find(budgetRun.stdout, "Plaza dressing", 1, true) ~= nil, "the budget prints the dressing row")
	end)

	test("OT-108 motion tokens exist and stay between 0.05 and 0.4 seconds", function()
		local m = UiTheme.Motion
		for _, name in { "PressIn", "Press", "Hover", "PanelIn", "PanelOut" } do
			check(type(m[name]) == "number", `Motion.{name} exists`)
		end
		for name, seconds in m do
			check(seconds >= 0.05 and seconds <= 0.4, `Motion.{name} ({seconds}) is within 0.05-0.4 s`)
		end
		eq(m.Press, 0.12, "press spring-back is 0.12 s")
		eq(m.PanelIn, 0.15, "panels slide in over 0.15 s")
		eq(m.PanelOut, 0.1, "panels slide out over 0.1 s")
		local style = UiTheme.MotionStyle
		eq(style.PressScale, 0.94, "buttons squash to 0.94")
		eq(style.PanelSlide, 12, "panels travel 12 px")
		eq(style.PressEasing, "Back", "press springs back with Back easing")
		for _, key in { "PressEasing", "PanelEasing", "Direction" } do
			check(type(style[key]) == "string" and #style[key] > 0, `MotionStyle.{key} names an Enum item`)
		end
	end)

	test("OT-108 Ui motion helpers: tweens only, reduced motion, no asset ids, callers untouched", function()
		local ui = fs.readFile(GAME .. "/shared/src/client/Ui.luau")
		check(not string.find(ui, "rbxassetid", 1, true), "Ui.luau has no rbxassetid")
		for _, needle in
			{
				"function Ui.pressFeel",
				"function Ui.showPanel",
				"function Ui.rarityGlow",
				"function Ui.reducedMotion",
				"TweenService:Create",
				"VisualQuality.tier",
				'== "minimal"',
				"UiTheme.Motion",
				"SelectionGained",
				"MouseEnter",
				"Interactable",
			}
		do
			check(string.find(ui, needle, 1, true) ~= nil, `Ui.luau has {needle}`)
		end
		for _, banned in { "RenderStepped", "task.wait", "Heartbeat" } do
			check(not string.find(ui, banned, 1, true), `Ui.luau motion does not use {banned}`)
		end
		local pressed = select(2, string.gsub(ui, "Ui.pressFeel%(", ""))
		check(pressed >= 4, "button, tab and toggle get the press feel")
		for _, file in { "InventoryGrid", "RaidHud", "HubHud", "Device", "LoadingScreen" } do
			local src = fs.readFile(`{GAME}/shared/src/client/{file}.luau`)
			check(not string.find(src, "Ui.showPanel", 1, true), `{file} is not rewired by OT-108`)
			check(not string.find(src, "Ui.rarityGlow", 1, true), `{file} does not call rarityGlow yet`)
		end
	end)
end
