--!strict
return function(ctx: any)
	local src = ctx.GAME .. "/shared/src/"
	local rules = ctx.loadModule(src .. "shared/CameraRules.luau")
	local controls = ctx.loadModule(src .. "shared/Controls.luau")
	local inputMode = ctx.loadModule(src .. "shared/InputMode.luau")
	local function contains(source: string, needle: string)
		ctx.check(string.find(source, needle, 1, true) ~= nil, needle)
	end

	ctx.test("OT-278 third person is the default and reset returns to it", function()
		ctx.eq(rules.DefaultMode, "third", "default mode")
		local state = rules.new()
		ctx.eq(state.mode, "third", "new state starts third person")
		ctx.check(not rules.isFirst(state.mode), "not first person at raid start")
		local minZoom, maxZoom = rules.zoomFor(state.mode)
		ctx.eq(minZoom, rules.ThirdMinZoom, "third-person minimum zoom")
		ctx.eq(maxZoom, rules.ThirdMaxZoom, "third-person maximum zoom")
		rules.toggle(state, false)
		rules.reset(state)
		ctx.eq(state.mode, "third", "reset (respawn or death) restores third person")
	end)

	ctx.test("OT-278 each toggle input flips the mode and back", function()
		-- The keyboard key, controller key and touch View button all call toggle.
		for _, input in { rules.KeyboardKey, rules.GamepadKey, rules.TouchAction } do
			ctx.check(type(input) == "string" and input ~= "", "toggle input named")
			local state = rules.new()
			ctx.eq(rules.toggle(state, false), "first", "toggle into first person")
			ctx.eq(rules.toggle(state, false), "third", "toggle back to third person")
		end
		-- Mouse wheel: fully in enters first person, out returns to third person.
		local wheel = rules.new()
		ctx.eq(rules.wheel(wheel, 1, rules.ThirdMinZoom + 20, false), "third", "scroll in above the limit only zooms")
		ctx.eq(rules.wheel(wheel, 1, rules.ThirdMinZoom, false), "first", "scroll fully in enters first person")
		ctx.eq(rules.wheel(wheel, 0, rules.FirstZoom, false), "first", "no wheel movement keeps the mode")
		ctx.eq(rules.wheel(wheel, -1, rules.FirstZoom, false), "third", "scroll out returns to third person")
		local firstMin, firstMax = rules.zoomFor(wheel.mode)
		ctx.check(firstMin <= firstMax, "zoom range stays ordered")
		local fpMin, fpMax = rules.zoomFor("first")
		ctx.eq(fpMin, rules.FirstZoom, "first person locks the minimum zoom")
		ctx.eq(fpMax, rules.FirstZoom, "first person locks the maximum zoom")
	end)

	ctx.test("OT-278 toggling is ignored while a modal panel is open", function()
		local state = rules.new()
		ctx.eq(rules.toggle(state, true), "third", "toggle ignored behind a modal")
		ctx.eq(rules.wheel(state, 1, rules.ThirdMinZoom, true), "third", "wheel ignored behind a modal")
		rules.toggle(state, false)
		-- OT-301: a panel blocks entering first person but never leaving it.
		ctx.eq(rules.toggle(state, true), "third", "can leave first person behind a modal")
		rules.toggle(state, false)
		ctx.eq(rules.wheel(state, -1, rules.FirstZoom, true), "third", "wheel out leaves first person behind a modal")
	end)

	ctx.test("OT-278 toggle inputs are spare and never clash with raid controls", function()
		ctx.eq(rules.KeyboardKey, "V", "keyboard camera key")
		ctx.eq(rules.GamepadKey, "DPadDown", "controller camera key")
		ctx.eq(rules.TouchAction, "EX_Camera", "touch camera action")
		ctx.eq(rules.TouchTitle, "View", "touch camera title")
		for id, action in controls.Actions do
			ctx.check(action.key ~= rules.KeyboardKey, id .. " does not use the camera key")
			ctx.check(table.find(action.pad, rules.GamepadKey) == nil, id .. " does not use the camera pad key")
		end
		for _, planned in { "Q", "R", "Z", "X" } do
			ctx.check(rules.KeyboardKey ~= planned, "camera key is not a planned skill key")
		end
		-- Never the flashlight (LB today, L3 planned), a face button, or a reserved menu key.
		ctx.check(rules.GamepadKey ~= "ButtonL1" and rules.GamepadKey ~= "ButtonL3", "not the flashlight key")
		ctx.check(not controls.Reserved[rules.GamepadKey], "not a reserved Roblox menu key")
		for _, id in controls.RaidActions do
			ctx.check(table.find(controls.padKeys(id), rules.GamepadKey) == nil, id .. " keeps its own button")
		end
		ctx.check(rules.MinTouchTarget >= 44, "touch target is at least 44 px")
		ctx.eq(rules.MinTouchTarget, inputMode.MinButton, "matches the shared touch minimum")
	end)

	ctx.test("OT-278 first person hides head, face and accessories but never the weapon", function()
		ctx.check(rules.shouldHide("Head", "MeshPart", false), "R15 head hides")
		ctx.check(rules.shouldHide("Head", "Part", false), "R6 head hides")
		ctx.check(rules.shouldHide("Face", "Decal", false), "face hides")
		ctx.check(rules.shouldHide("Handle", "MeshPart", true), "accessory handle hides")
		ctx.check(rules.shouldHide("Face", "Decal", true), "accessory decal hides")
		ctx.check(not rules.shouldHide("EX_Weapon", "Part", false), "held weapon stays visible")
		ctx.check(not rules.shouldHide("EX_Weapon", "MeshPart", true), "weapon never hides as an accessory part")
		ctx.check(not rules.shouldHide("Right Arm", "Part", false), "arms stay visible so the weapon reads")
		ctx.check(not rules.shouldHide("HumanoidRootPart", "Part", false), "root stays visible to the rules")
		-- Leaving first person is the restore path the client applies.
		local state = rules.new()
		rules.toggle(state, false)
		ctx.check(rules.isFirst(state.mode), "in first person")
		rules.toggle(state, false)
		ctx.check(not rules.isFirst(state.mode), "leaving first person restores visibility")
	end)

	ctx.test("OT-278 touch button sits clear of jump, the stick and the other raid buttons", function()
		local names = { "EX_Swing", "EX_Sprint", "EX_Flashlight", "EX_Interact", "EX_Drop", "EX_Bag", "EX_Camera" }
		for _, leftHanded in { false, true } do
			local layout = inputMode.layout(names, 1024, 473, 0, 1, leftHanded)
			local camera = layout.EX_Camera
			ctx.check(camera ~= nil, "camera button is placed")
			ctx.check(camera.size >= 44, "camera button is at least 44 px")
			local rect = inputMode.rectOf(camera)
			ctx.check(not inputMode.overlaps(rect, inputMode.jumpRect(1024, 473)), "clear of the jump button")
			if not leftHanded then
				ctx.check(not inputMode.overlaps(rect, inputMode.thumbZone(1024, 473)), "clear of the move stick")
			end
			for _, name in names do
				if name ~= "EX_Camera" then
					ctx.check(not inputMode.overlaps(rect, inputMode.rectOf(layout[name])), "clear of " .. name)
				end
			end
		end
	end)

	ctx.test("OT-278 RaidHud starts CameraMode and the hub client never requires it", function()
		local raid = ctx.fs.readFile(src .. "client/RaidHud.luau")
		contains(raid, "require(script.Parent.CameraMode).start()")
		contains(raid, '"EX_Camera"')
		contains(raid, "MobileControls.manage(")
		local hub = ctx.fs.readFile(src .. "client/HubHud.luau")
		ctx.check(not string.find(hub, "CameraMode", 1, true), "hub HUD never requires CameraMode")
		local hubMain = ctx.fs.readFile(ctx.GAME .. "/places/hub/src/client/Main.client.luau")
		ctx.check(not string.find(hubMain, "CameraMode", 1, true), "hub place never requires CameraMode")
		local camera = ctx.fs.readFile(src .. "client/CameraMode.luau")
		for _, needle in
			{
				"Enum.CameraMode.LockFirstPerson",
				"Enum.CameraMode.Classic",
				"LocalTransparencyModifier = value",
				"Transparency = value",
				"CharacterAdded",
				"Died",
				"Nav.active()",
				"CameraRules.wheel",
				"CameraRules.toggle",
				"EX_FlashMount",
			}
		do
			contains(camera, needle)
		end
		ctx.check(not string.find(camera, "FireServer", 1, true), "camera is client-only, no new remote")
	end)
end
