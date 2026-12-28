-- Tests: store panel overscan
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local ContainerRules = _ExtractTestCtx.ContainerRules
	local ContainerTypes = _ExtractTestCtx.ContainerTypes
	local Controls = _ExtractTestCtx.Controls
	local GAME = _ExtractTestCtx.GAME
	local InputMode = _ExtractTestCtx.InputMode
	local KILLERS_DIR = _ExtractTestCtx.KILLERS_DIR
	local PropBuilder = _ExtractTestCtx.PropBuilder
	local SHARED = _ExtractTestCtx.SHARED
	local buildEnv = _ExtractTestCtx.buildEnv
	local buildMapWithManifest = _ExtractTestCtx.buildMapWithManifest
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local lootSpots = _ExtractTestCtx.lootSpots
	local luau = _ExtractTestCtx.luau
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	-- Owner playtest (Dec 6, Xbox on a TV with overscan): the store panel ran off the right edge,
	-- menus lost the selection and the flashlight did nothing. Layout math, input rules and
	-- source checks for the fixes.
	local function near(a: number, b: number, tol: number, msg: string)
		if math.abs(a - b) > tol then
			error(`{msg}: expected {b}, got {a}`, 2)
		end
	end
	local SafeArea = loadModule(SHARED .. "SafeArea.luau")
	local FlashlightInput = loadModule(SHARED .. "FlashlightInput.luau")

	test("safe area: 5% overscan rect at 1280x720 and 1920x1080", function()
		for _, size in { { 1280, 720 }, { 1920, 1080 } } do
			local a = SafeArea.area(size[1], size[2], 0.05)
			near(a.x, size[1] * 0.05, 1e-6, "left margin")
			near(a.y, size[2] * 0.05, 1e-6, "top margin")
			near(a.w, size[1] * 0.9, 1e-6, "width")
			near(a.h, size[2] * 0.9, 1e-6, "height")
		end
		local cw, ch = SafeArea.content(1920, 1080, 1.5, 0.05)
		near(cw, 1920 * 0.9 / 1.5, 1e-6, "content width in HUD units")
		near(ch, 1080 * 0.9 / 1.5, 1e-6, "content height in HUD units")
		local flat = SafeArea.area(1920, 1080, 0)
		eq(flat.w, 1920, "no margin off a console")
	end)

	test("safe area: clampRect moves and shrinks a rect inside the area", function()
		local a = SafeArea.area(1280, 720, 0.05)
		-- the store panel as the owner's photo showed it: pushed past the right edge
		local r = SafeArea.clampRect({ x = 1280 - 400 - 8 + 64, y = 100, w = 400, h = 440 }, a)
		check(SafeArea.inside(r, a), "inside after clamping")
		eq(r.w, 400, "size kept when it fits")
		local big = SafeArea.clampRect({ x = -50, y = -50, w = 5000, h = 5000 }, a)
		check(SafeArea.inside(big, a), "oversize rect shrinks to the area")
		eq(big.w, a.w, "shrunk to the width")
		check(not SafeArea.inside({ x = 1200, y = 100, w = 400, h = 100 }, a), "inside() sees overflow")
	end)

	test("safe area: docked panels fit at 720p and 1080p for every TV HUD scale", function()
		for _, size in { { 1280, 720 }, { 1920, 1080 }, { 1920, 1044 }, { 1280, 684 } } do
			local w, h = size[1], size[2]
			local area = SafeArea.area(w, h, 0.05)
			for _, s in { 1.25, 1.44, 1.5, 1.9 } do
				for _, hints in { true, false } do
					local rect = SafeArea.dockRight(
						area,
						400 * s,
						440 * s,
						420 * s,
						440 * s,
						SafeArea.TopReserve * s,
						if hints then SafeArea.HintReserve * s else 0
					)
					local tag = `{w}x{h} scale {s} hints {tostring(hints)}`
					check(SafeArea.inside(rect, area), "inside the safe area: " .. tag)
					check(rect.w <= 420 * s + 1e-6 and rect.h <= 440 * s + 1e-6, "max size kept: " .. tag)
					check(rect.w > 0 and rect.h > 0, "not collapsed: " .. tag)
					-- clear of the gear button above and the hints below
					check(rect.y >= area.y + SafeArea.TopReserve * s - 1e-6, "below the gear button: " .. tag)
					if hints then
						check(
							rect.y + rect.h <= area.y + area.h - SafeArea.HintReserve * s + 1e-6,
							"above the hints: " .. tag
						)
					end
					-- docked at the right, with the pad
					near(rect.x + rect.w, area.x + area.w - SafeArea.Pad, 1e-6, "right edge pad: " .. tag)
				end
			end
		end
	end)

	test("safe area: centred modals and tiny screens never leave the area", function()
		local a = SafeArea.area(1280, 720, 0.05)
		local c = SafeArea.centered(a, 340, 372, 340, 372)
		check(SafeArea.inside(c, a), "settings panel inside")
		near(c.x + c.w / 2, a.x + a.w / 2, 1e-6, "centred x")
		local tiny = SafeArea.area(320, 180, 0.05)
		local t = SafeArea.centered(tiny, 340, 372)
		check(SafeArea.inside(t, tiny), "shrinks on a tiny screen")
		local d = SafeArea.dockRight(tiny, 400, 440, 420, 440, 60, 112)
		check(SafeArea.inside(d, tiny), "dock inside on a tiny screen")
		local w, h = SafeArea.panelSize(300, 200, 400, 440, 420, 440)
		check(w <= 300 - 2 * SafeArea.Pad and h <= 200 - 2 * SafeArea.Pad, "panelSize respects the free space")
	end)

	test("safe margin: consoles and controller users get 5%, keyboard and touch none", function()
		eq(InputMode.safeMarginFor(true, "gamepad"), 0.05, "Xbox")
		eq(InputMode.safeMarginFor(true, "keyboard"), 0.05, "TV mode with a keyboard still has overscan")
		eq(InputMode.safeMarginFor(false, "gamepad"), 0.05, "a pad on a PC")
		eq(InputMode.safeMarginFor(false, "keyboard"), 0, "keyboard")
		eq(InputMode.safeMarginFor(false, "touch"), 0, "touch")
	end)

	test("flashlight button: one press toggles, release and menus never do", function()
		local st = FlashlightInput.new()
		local r = FlashlightInput.press(st, "Begin", false, 100, false, 10)
		eq(r.fire, true, "press turns it on")
		eq(FlashlightInput.press(st, "End", false, 100, false, 10.05).fire, nil, "release does nothing")
		eq(FlashlightInput.press(st, "Cancel", false, 100, false, 10.06).fire, nil, "cancel does nothing")
		-- a second event of the same press (two bindings, a bounce) is ignored
		eq(FlashlightInput.press(st, "Begin", false, 100, false, 10.1).reason, "debounce", "debounced")
		-- the server answered: now the next press turns it off
		FlashlightInput.confirmed(st)
		eq(FlashlightInput.press(st, "Begin", true, 100, false, 11).fire, false, "second press turns it off")
	end)

	test("flashlight button: quick presses follow the player's last request, not a stale attribute", function()
		local st = FlashlightInput.new()
		eq(FlashlightInput.press(st, "Begin", false, 100, false, 0).fire, true, "on")
		-- the attribute still says off (server has not answered): the next press means off
		eq(FlashlightInput.press(st, "Begin", false, 100, false, 0.3).fire, false, "off, not on twice")
		eq(FlashlightInput.press(st, "Begin", false, 100, false, 0.6).fire, true, "on again")
		-- after PendingSeconds the replicated value wins again
		eq(FlashlightInput.press(st, "Begin", true, 100, false, 5).fire, false, "attribute is trusted again")
	end)

	test("flashlight button: menu open passes the press, empty battery says so", function()
		local st = FlashlightInput.new()
		local m = FlashlightInput.press(st, "Begin", false, 100, true, 1)
		eq(m.reason, "menu", "a menu keeps the button")
		eq(m.fire, nil, "nothing sent")
		local e = FlashlightInput.press(st, "Begin", false, 0, false, 2)
		eq(e.reason, "empty", "no battery")
		eq(e.fire, nil, "nothing sent")
		eq(FlashlightInput.press(st, "Begin", false, nil, false, 3).reason, "empty", "unknown battery counts as empty")
		-- turning it OFF with an empty battery is always allowed
		eq(FlashlightInput.press(st, "Begin", true, 0, false, 4).fire, false, "off works at 0%")
	end)

	test("controller scheme: light is LB, tabs only where tabs exist, hints match", function()
		eq(Controls.padKeys("light")[1], "ButtonL1", "light is LB")
		eq(#Controls.padKeys("light"), 1, "exactly one controller button for the light")
		check(table.find(Controls.RaidHints, "light") ~= nil, "the light hint is on screen in raids")
		check(table.find(Controls.RaidHints, "tabs") == nil, "raids have no tabs hint")
		for _, id in Controls.RaidActions do
			for _, key in Controls.padKeys(id) do
				check(
					key ~= "ButtonA" and key ~= "ButtonB" or id == "use",
					`raid action {id} would clash with menu A/B ({key})`
				)
			end
		end
		-- the tab switch in the hub uses exactly the keys the hint shows
		eq(table.concat(Controls.bindKeys("tabs"), ","), "ButtonL1,ButtonR1", "LB / RB")
		-- D-pad Up and Down are no longer the only way to a core action
		check(table.find(Controls.padKeys("light"), "DPadUp") == nil, "light is off the D-pad")
		-- the hint sets a menu can show: A select and B back always, tabs only in the hub panel
		for _, id in Controls.ModalHints do
			check(id == "select" or id == "back", "modal hint " .. id)
		end
		eq(Controls.PanelHints[3], "tabs", "panel hints end with the tabs")
	end)

	test("xbox menus: every panel traps focus, hides the world and shares one scheme (source)", function()
		local function read(name: string): string
			return fs.readFile(GAME .. "/shared/src/client/" .. name .. ".luau")
		end
		local nav, hub, raid = read("Nav"), read("HubHud"), read("RaidHud")
		-- Nav: stale panels are pruned, the world is frozen while a controller user is in a menu,
		-- the selection is pulled back inside the open panel
		check(string.find(nav, "prune = function()", 1, true) ~= nil, "Nav drops panels that were hidden")
		check(string.find(nav, "controls:Disable()", 1, true) ~= nil, "movement is frozen in a menu")
		check(string.find(nav, "controls:Enable()", 1, true) ~= nil, "movement comes back")
		check(
			string.find(nav, "ProximityPromptService.Enabled = not on", 1, true) ~= nil,
			"world prompts off in a menu"
		)
		check(string.find(nav, "Thumbstick2", 1, true) ~= nil, "camera locked in a menu")
		check(string.find(nav, 'GetPropertyChangedSignal("SelectedObject")', 1, true) ~= nil, "focus watchdog")
		check(string.find(nav, "setGameplayFrozen(enable)", 1, true) ~= nil, "freeze follows the menu state")
		-- every Nav.open in the client traps focus
		for _, name in { "HubHud", "RaidHud", "SettingsPanel", "EvolutionPanel", "Guide" } do
			local src = read(name)
			local count, trapped = 0, 0
			for call in string.gmatch(src, "Nav%.open%(.-\n%s-%}%)") do
				count += 1
				if string.find(call, "trap = true", 1, true) then
					trapped += 1
				end
			end
			check(count > 0, name .. " opens panels through Nav")
			eq(trapped, count, name .. ": every Nav.open traps the selection")
		end
		-- the hub panel is placed in the title-safe area, not against the full screen width
		check(string.find(hub, "SafeArea.dockRight", 1, true) ~= nil, "hub panel docks inside the safe area")
		check(string.find(hub, "Device.safeArea()", 1, true) ~= nil, "hub panel uses the TV-safe rect")
		check(string.find(hub, 'Instance.new("UISizeConstraint")', 1, true) == nil, "constraints built through Ui.make")
		check(string.find(hub, "UISizeConstraint", 1, true) ~= nil, "hub panel has a size constraint")
		check(
			string.find(read("EvolutionPanel"), "SafeArea.dockRight", 1, true) ~= nil,
			"convergence panel docks safely"
		)
		-- one flashlight path, driven by the tested input rules
		check(string.find(raid, "FlashlightInput.press", 1, true) ~= nil, "flashlight uses FlashlightInput")
		check(string.find(raid, '"EX_Flashlight", function', 1, true) ~= nil, "flashlight handler is the tested one")
		check(
			string.find(raid, '"light",\n\t\tEnum.KeyCode.F', 1, true) ~= nil
				or string.find(raid, '"Light", "light", Enum.KeyCode.F', 1, true) ~= nil,
			"flashlight binds the Controls key"
		)
		-- no raw per-button Activated without the debounce for toggles and buttons
		check(string.find(read("Ui"), "Ui.once(onClick)", 1, true) ~= nil, "Ui.button activates once per press")
		check(string.find(read("Ui"), "Selectable = false", 1, true) ~= nil, "empty scroll lists are never selected")
	end)

	test("the Masked Slasher custom rig is detailed, bounded and animation-compatible", function()
		local Rig = loadModule(SHARED .. "KillerRigs/masked_slasher.luau", buildEnv)
		local k = loadModule(KILLERS_DIR .. "/masked_slasher.luau")
		local model = Rig.build(k, roblox.Vector3.new(0, 3, 0))
		eq(model.Name, k.name, "model name")
		eq(model:GetAttribute("Killer"), k.id, "killer attribute")
		check(model:HasTag("EX_Killer"), "killer tag")
		eq(model.PrimaryPart.Name, "HumanoidRootPart", "primary part")
		local humanoid = assert(model:FindFirstChildOfClass("Humanoid"), "humanoid")
		eq(humanoid.RigType, roblox.Enum.HumanoidRigType.R15, "R15 rig")
		eq(humanoid.HipHeight, 2, "hip height")
		check(not humanoid.RequiresNeck and humanoid.MaxHealth == math.huge, "humanoid contract")
		eq(humanoid.DisplayDistanceType, roblox.Enum.HumanoidDisplayDistanceType.None, "hidden name")
		check(model:FindFirstChild("Head") ~= nil and model:FindFirstChild("Mask") ~= nil, "head and mask")
		check(model:FindFirstChild("Weapon") ~= nil, "named weapon")
		local parts, visible = 0, 0
		for _, child in model:GetChildren() do
			if child:IsA("BasePart") then
				parts += 1
				if child.Name ~= "HumanoidRootPart" then
					visible += 1
				end
				eq(child.CanCollide, child.Name == "HumanoidRootPart", child.Name .. " collision")
				check(not child:IsA("MeshPart"), child.Name .. " is primitive")
			elseif child:IsA("PointLight") or child:IsA("SpotLight") or child:IsA("SurfaceLight") then
				error("rig has an unexpected light")
			elseif child:IsA("Decal") then
				error("rig has an unexpected decal")
			end
		end
		check(parts <= 28 and visible >= 10, `bounded detailed rig: {parts} parts, {visible} visible`)
		check(model:FindFirstChild("Eye") == nil and model:FindFirstChild("EyeL") == nil, "no glowing eye parts")
		model:Destroy()
	end)

	test("OT-129 Forest Cabin doorway volumes and interior approaches stay walkable", function()
		local root, manifest = buildMapWithManifest("forest_cabin")
		local Vec3, Frame = roblox.Vector3, roblox.CFrame
		local solids = {}
		local function add(label, cf, size)
			local h = size / 2
			local x, y, z = cf.XVector, cf.YVector, cf.ZVector
			local function extent(axis)
				return math.abs(x[axis]) * h.X + math.abs(y[axis]) * h.Y + math.abs(z[axis]) * h.Z
			end
			local e = Vec3.new(extent("X"), extent("Y"), extent("Z"))
			table.insert(solids, { label = label, lo = cf.Position - e, hi = cf.Position + e })
		end
		for _, part in root.World:GetDescendants() do
			if part:IsA("BasePart") and part.CanCollide then
				add(part:GetFullName(), part.CFrame, part.Size)
			end
		end
		-- Containers are spawned after the authored map. Include their actual part
		-- dimensions, including protruding faces, rather than only their marker centers.
		local indoor = 0
		for _, placement in manifest.containers do
			local x, z = placement.at[1], placement.at[2]
			local floor = nil
			for _, shell in { root.World.Cabin, root.World.Shed } do
				local candidate = shell.Floor
				local p = candidate.CFrame:PointToObjectSpace(Vec3.new(x, candidate.CFrame.Position.Y, z))
				if math.abs(p.X) < candidate.Size.X / 2 and math.abs(p.Z) < candidate.Size.Z / 2 then
					floor = candidate
					break
				end
			end
			if not floor then
				continue
			end
			indoor += 1
			local support = if placement.type == "toolbox"
				then root.World.Shed["Interior Details"].ShedWorkbenchTop
				else floor
			local baseY = support.CFrame.Position.Y + support.Size.Y / 2
			local cf = Frame.new(x, baseY, z) * Frame.Angles(0, math.rad(placement.yaw), 0)
			for _, modelPart in ContainerTypes.Types[placement.type].parts do
				local worldCF = cf * PropBuilder.localCFrame(modelPart)
				add(placement.type .. " " .. modelPart.name, worldCF, Vec3.new(table.unpack(modelPart.size)))
			end
		end
		eq(indoor, 5, "all five searches included; outside shelters excluded")

		local function corridor(label, lo, hi)
			for _, part in solids do
				check(
					not (
							part.lo.X < hi.X
							and part.hi.X > lo.X
							and part.lo.Y < hi.Y
							and part.hi.Y > lo.Y
							and part.lo.Z < hi.Z
							and part.hi.Z > lo.Z
						),
					label .. " obstructed by " .. part.label
				)
			end
		end
		for _, shell in { root.World.Cabin, root.World.Shed } do
			-- The shell's actual door jambs and lintel locate the gap. Clear a
			-- continuous 3.5-by-6 volume: two studs outside, four inside, at avatar height.
			local left, right, lintel = shell.WallS1, shell.WallS2, shell.Lintel
			local x0 = left.CFrame.Position.X + left.Size.X / 2
			local x1 = right.CFrame.Position.X - right.Size.X / 2
			check(x1 - x0 >= 3.5, shell.Name .. " gap width")
			local x, z = (x0 + x1) / 2, lintel.CFrame.Position.Z
			local floorY = shell.Floor.CFrame.Position.Y + shell.Floor.Size.Y / 2
			corridor(
				shell.Name .. " entry",
				Vec3.new(x - 1.75, floorY + 0.01, z - 2),
				Vec3.new(x + 1.75, floorY + 5.5, z + 4)
			)
		end
		corridor("Cabin center aisle", Vec3.new(-1.75, 0.61, 3), Vec3.new(1.75, 6.1, 18))
		corridor("Cabin bunk approach", Vec3.new(-7.75, 0.61, 13.1), Vec3.new(-4.25, 6.1, 19))
		corridor("Closed cellar hatch approach", Vec3.new(6.25, 0.61, 9.8), Vec3.new(9.75, 6.1, 13.98))
		corridor("Shed path between stock and tools", Vec3.new(-29.75, 0.61, -26), Vec3.new(-26.25, 6.1, -22))
		root:Destroy()
	end)

	test("OT-117 Slasher Town shelters cover the three original outdoor searches", function()
		local townRoot, townManifest = buildMapWithManifest("slasher_town")
		local _, spots = lootSpots(townRoot)
		local pack = assert(townRoot.World:FindFirstChild("Open Area Shelters"), "shelter group")
		local wanted = {
			["Cornfield Garden Shed"] = { x = -144, z = 42, loot = "weapons" },
			["West Bus Shelter"] = { x = -144, z = -60, loot = "horror_room" },
			["Carnival Game Stall"] = { x = 140, z = 64, loot = "carnival_prizes" },
		}
		eq(#pack:GetChildren(), 3, "three open-area shelters")
		for name, profile in wanted do
			local shelter = assert(pack:FindFirstChild(name), name .. " exists")
			local floor = assert(shelter:FindFirstChild("Shelter Floor"), name .. " floor")
			local roof, posts = 0, 0
			for _, piece in shelter:GetChildren() do
				check(piece:IsA("BasePart") and piece.Anchored, name .. " uses anchored primitives")
				if string.find(piece.Name, "Shelter Roof", 1, true) then
					roof += 1
				end
				if piece.Name == "Roof Post" then
					posts += 1
				end
			end
			check(roof == 1 and posts == 4, name .. " has one roof and four posts")
			local covered = 0
			for _, spot in spots do
				if math.abs(spot.x - profile.x) < 0.02 and math.abs(spot.z - profile.z) < 0.02 then
					eq(spot.lootTable, profile.loot, name .. " preserves its loot table")
					local localPoint = floor.CFrame:PointToObjectSpace(roblox.Vector3.new(spot.x, spot.y, spot.z))
					check(
						math.abs(localPoint.X) < floor.Size.X / 2 and math.abs(localPoint.Z) < floor.Size.Z / 2,
						name .. " covers its search"
					)
					covered += 1
				end
			end
			eq(covered, 1, name .. " moves one original search")
		end
		local _, issues = ContainerRules.match(townManifest.containers, spots)
		eq(#issues, 0, table.concat(issues, "; "))
		eq(
			#townManifest.containers,
			37,
			"three shelter containers added to existing placements, plus 10 from Forest Cabin (OT-334)"
		)
		local RaidMapBudget = luau.load(fs.readFile(GAME .. "/tools/map_budget.luau"))("module")
		local stats = RaidMapBudget.build("slasher_town")
		eq(#RaidMapBudget.violations(stats), 0, "map limits pass")
		check(stats.parts <= 4999, "shelter part budget within the 4,999 part cap (OT-334 join)")
		eq(stats.lights, 19, "no new lights beyond the Forest Cabin campfire (OT-334)")
		eq(stats.neon, 29, "no new Neon beyond Forest Cabin's 2 (OT-334)")
		-- Transparent count 122 -> 126: the 4 Butcher markers (OT-150: 1 spawn + 3 patrol points) are counted. Approved by the owner on Dec 8.
		-- OT-334: hidden point markers are built opaque (MapLoader hides them at load): 48 on the joined map.
		eq(stats.transparent, 48, "joined map transparent parts after the hidden markers are built opaque")
		townRoot:Destroy()
	end)

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.SafeArea = SafeArea
end
