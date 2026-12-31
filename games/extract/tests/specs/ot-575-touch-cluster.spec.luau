--!strict
-- Spec 10, issue 2 (D222): the phone raid cluster fits eight action buttons,
-- Character and View sit at the top right, and no registered touch action is
-- left unplaced. MobileControls is a client module, so it is loaded with stub
-- services; the partition and top-right geometry it exposes are pure.
return function(ctx: any)
	local test, check, eq = ctx.test, ctx.check, ctx.eq
	local CLIENT = ctx.GAME .. "/shared/src/client/"
	local InputMode = ctx.loadModule(ctx.SHARED .. "InputMode.luau")

	local function loadMobile(): any
		local env = table.clone(ctx.buildEnv)
		local shared = {
			WaitForChild = function(_: any, name: string): string
				return name
			end,
		}
		env.game = {
			GetService = function(_: any, service: string): any
				if service == "ReplicatedStorage" then
					return {
						WaitForChild = function(): any
							return shared
						end,
					}
				end
				return {}
			end,
		}
		env.script = { Parent = { Device = "Device", Ui = "Ui" } }
		env.task = { delay = function() end }
		local device = {
			settings = { buttonScale = 1, leftHanded = false },
			screen = function(): (number, number, number)
				return 1024, 473, 0
			end,
			isTouch = function(): boolean
				return true
			end,
			onChange = function() end,
		}
		env.require = function(name: string): any
			if name == "InputMode" then
				return InputMode
			elseif name == "TouchIcons" then
				return ctx.loadModule(ctx.SHARED .. "TouchIcons.luau")
			elseif name == "UiTheme" then
				return ctx.loadModule(ctx.SHARED .. "UiTheme.luau")
			elseif name == "Device" then
				return device
			end
			return { Colors = {}, constrain = function() end }
		end
		return ctx.loadModule(CLIENT .. "MobileControls.luau", env)
	end

	-- The actions the raid callers register with MobileControls, in call order:
	-- RaidHud names its buttons literally; the kit and stealth clients pass
	-- constants, resolved from the assignments in the same file.
	local function registeredActions(): { string }
		local out: { string } = {}
		local raid = ctx.fs.readFile(CLIENT .. "RaidHud.luau")
		local raidCall = string.match(raid, "MobileControls%.manage%(%s*%{(.-)%}%s*%)") or ""
		for name in string.gmatch(raidCall, '"(EX_[^"]+)"') do
			table.insert(out, name)
		end
		for _, file in { "ClassKitClient.luau", "StealthClient.luau" } do
			local src = ctx.fs.readFile(CLIENT .. file)
			local constants: { [string]: string } = {}
			for field, value in string.gmatch(src, '(%w+Action)%s*=%s*"(EX_[^"]+)"') do
				constants[field] = value
				constants[field .. "Seen"] = value
			end
			local call = string.match(src, "MobileControls%.manage%(%s*%{(.-)%}%s*%)") or ""
			for field in string.gmatch(call, "%.(%w+Action)") do
				check(constants[field] ~= nil, file .. ": " .. field .. " has an action name")
				table.insert(out, constants[field])
			end
		end
		return out
	end

	test("ot-575: every registered raid touch action has a cell or folds into the Skills fan", function()
		local mobile = loadMobile()
		local registered = registeredActions()
		eq(#registered, 11, "eleven raid touch actions register today")
		local cluster, topRight, folded = {}, {}, {}
		for _, name in registered do
			local kind = mobile.classify(name)
			if kind == "cluster" then
				table.insert(cluster, name)
			elseif kind == "topRight" then
				table.insert(topRight, name)
			else
				eq(kind, "folded", name .. " is classified")
				table.insert(folded, name)
			end
		end
		eq(#cluster, mobile.MaxCluster, "the cluster fits its eight cells")
		eq(#cluster, 8, "eight action buttons (D222)")
		eq(#topRight, 2, "Character and View leave the cluster")
		eq(#folded, 1, "one action folds into the Skills fan")
		eq(folded[1], "EX_Vanish", "Vanish folds: it is cast as a skill slot in the fan (D243)")
		-- No action is dropped or placed twice.
		local placed: { [string]: boolean } = {}
		for _, group in { cluster, topRight, folded } do
			for _, name in group do
				check(not placed[name], name .. " is placed once")
				placed[name] = true
			end
		end
		for _, name in registered do
			check(placed[name], name .. " has a position")
		end
		-- The fan really is where the folded action is cast from.
		local kit = ctx.fs.readFile(CLIENT .. "ClassKitClient.luau")
		check(string.find(kit, "openFan", 1, true) ~= nil, "the Skills fan exists")
		check(string.find(kit, "cast(slot)", 1, true) ~= nil, "the fan casts skill slots, Vanish among them")
		check(
			string.find(
				kit,
				"MobileControls.manage({ ClassKitClient.DodgeAction, ClassKitClient.SkillsAction })",
				1,
				true
			) ~= nil,
			"the Skills button itself keeps a cluster cell"
		)
	end)

	test("ot-575: the eight cluster buttons fit every phone screen, mirrored for left hands", function()
		local mobile = loadMobile()
		local cluster: { string } = {}
		for _, name in registeredActions() do
			if mobile.classify(name) == "cluster" then
				table.insert(cluster, name)
			end
		end
		eq(#cluster, 8, "eight cluster names go to InputMode.layout")
		local screens = { { 568, 320 }, { 667, 375 }, { 844, 390 }, { 932, 430 }, { 1024, 473 }, { 1024, 768 } }
		for _, scr in screens do
			local w, h = scr[1], scr[2]
			for _, scale in { 0.75, 1, 1.25, 1.5 } do
				local mirrored = InputMode.layout(cluster, w, h, 0, scale, true)
				for _, left in { false, true } do
					local tag = `{w}x{h} scale {scale}{if left then " left" else ""}`
					local layout = InputMode.layout(cluster, w, h, 0, scale, left)
					local rects: { [string]: any } = {}
					for _, name in cluster do
						local spot = layout[name]
						check(spot ~= nil, tag .. " has " .. name)
						check(spot.size >= 44, tag .. " " .. name .. " is at least 44 px")
						check(spot.size >= InputMode.MinButton, tag .. " " .. name .. " keeps the touch floor")
						local rect = InputMode.rectOf(spot)
						check(
							rect.x >= 0 and rect.y >= 0 and rect.x + rect.w <= w and rect.y + rect.h <= h,
							tag .. " " .. name .. " is on screen"
						)
						check(not InputMode.overlaps(rect, InputMode.jumpRect(w, h)), tag .. " clear of jump: " .. name)
						if left then
							check(spot.x < w / 2, tag .. " " .. name .. " mirrors to the left half")
						else
							-- Mirrored: every right-handed spot sits right of its
							-- left-handed counterpart (the widest staircase cell can
							-- cross the midline on the smallest screens).
							check(spot.x > mirrored[name].x, tag .. " " .. name .. " mirrors its left-handed spot")
							check(
								not InputMode.overlaps(rect, InputMode.thumbZone(w, h)),
								tag .. " clear of the stick: " .. name
							)
						end
						for other, otherRect in rects do
							check(not InputMode.overlaps(rect, otherRect), tag .. " " .. name .. " overlaps " .. other)
						end
						rects[name] = rect
					end
					if left then
						local edge = 0
						for _, rect in rects do
							edge = math.max(edge, rect.x + rect.w)
						end
						check(
							InputMode.thumbZone(w, h).w - edge >= InputMode.StickStrip,
							tag .. " leaves the stick its strip"
						)
					end
				end
			end
		end
	end)

	test("ot-575: Character and View sit at the top right and clear the cluster", function()
		local mobile = loadMobile()
		eq(table.concat(mobile.TopRight, ","), "EX_Bag,EX_Camera", "Character then View, internal ids unchanged")
		local cluster: { string } = {}
		for _, name in registeredActions() do
			if mobile.classify(name) == "cluster" then
				table.insert(cluster, name)
			end
		end
		for _, scr in { { 667, 375 }, { 1024, 473 }, { 1024, 768 } } do
			local w, h = scr[1], scr[2]
			for _, scale in { 0.75, 1, 1.5 } do
				local tag = `{w}x{h} scale {scale}`
				local top = mobile.topRightLayout(w, h, scale)
				local character, view = top.EX_Bag, top.EX_Camera
				check(character ~= nil and view ~= nil, tag .. " places Character and View")
				check(view.x > character.x, tag .. " View is right of Character")
				for _, spot in { character, view } do
					check(spot.size >= 44, tag .. " top-right buttons are at least 44 px")
					local rect = InputMode.rectOf(spot)
					check(rect.y >= 0 and rect.y + rect.h < h / 2, tag .. " sits in the top band")
					check(rect.x + rect.w <= w - InputMode.Margin, tag .. " stays inside the right edge")
					check(not InputMode.overlaps(rect, InputMode.jumpRect(w, h)), tag .. " clear of jump")
				end
				check(
					not InputMode.overlaps(InputMode.rectOf(character), InputMode.rectOf(view)),
					tag .. " Character and View do not overlap"
				)
				-- Clear of all eight cluster buttons in both handed layouts: the
				-- pair is laid out against that layout's rects, as in MobileControls.
				for _, left in { false, true } do
					local layout = InputMode.layout(cluster, w, h, 0, scale, left)
					local avoid: { any } = {}
					for _, name in cluster do
						table.insert(avoid, InputMode.rectOf(layout[name]))
					end
					local placed = mobile.topRightLayout(w, h, scale, avoid)
					for _, name in cluster do
						local rect = InputMode.rectOf(layout[name])
						check(
							not InputMode.overlaps(rect, InputMode.rectOf(placed.EX_Bag)),
							tag .. " cluster clear of Character: " .. name
						)
						check(
							not InputMode.overlaps(rect, InputMode.rectOf(placed.EX_Camera)),
							tag .. " cluster clear of View: " .. name
						)
					end
					check(
						placed.EX_Bag.size >= 44 and placed.EX_Camera.size >= 44,
						tag .. " pair keeps the touch floor"
					)
				end
			end
		end
		-- The wiring: one cluster layout (mirrored by handedness), the top-right
		-- pair placed apart, and folded buttons hidden rather than left at the
		-- ContextActionService default spot.
		local src = ctx.fs.readFile(CLIENT .. "MobileControls.luau")
		check(string.find(src, "InputMode.layout(all,", 1, true) ~= nil, "one layout for the cluster buttons")
		check(
			string.find(src, "Device.settings.leftHanded", 1, true) ~= nil,
			"the cluster keeps the left-handed mirror"
		)
		check(string.find(src, "MobileControls.topRightLayout(w, h", 1, true) ~= nil, "the top-right pair is placed")
		check(string.find(src, "place(name, nil)", 1, true) ~= nil, "folded buttons are hidden")
	end)

	test("ot-575: Character and View clear the raid Settings gear, timer and status line", function()
		local mobile = loadMobile()
		local cluster: { string } = {}
		for _, name in registeredActions() do
			if mobile.classify(name) == "cluster" then
				table.insert(cluster, name)
			end
		end
		-- The gear this pair must clear: RaidHud mounts it in the raid, and
		-- SettingsPanel places it in the HUD-scaled safe frame.
		local raid = ctx.fs.readFile(CLIENT .. "RaidHud.luau")
		check(string.find(raid, "SettingsPanel.mount(gui, false)", 1, true) ~= nil, "the raid mounts the Settings gear")
		local settings = ctx.fs.readFile(CLIENT .. "SettingsPanel.luau")
		check(
			string.find(settings, 'Ui.button(gui, Strings.get("settings.open"), UDim2.fromOffset(44, 44)', 1, true)
				~= nil,
			"the Settings gear is 44x44 HUD units"
		)
		check(
			string.find(settings, "gear.Position = UDim2.new(1, -8, 0, 8)", 1, true) ~= nil,
			"the Settings gear sits 8 HUD units from the top right"
		)
		check(
			string.find(settings, "gear.AnchorPoint = Vector2.new(1, 0)", 1, true) ~= nil,
			"the Settings gear anchors at its top right"
		)
		-- Separation in pixels: at least `need` along one axis.
		local function clears(a: any, b: any, need: number): boolean
			local dx = math.max(b.x - (a.x + a.w), a.x - (b.x + b.w))
			local dy = math.max(b.y - (a.y + a.h), a.y - (b.y + b.h))
			return math.max(dx, dy) >= need - 1e-6
		end
		local screens = { { 568, 320 }, { 667, 375 }, { 844, 390 }, { 932, 430 }, { 1024, 473 }, { 1024, 768 } }
		for _, scr in screens do
			local w, h = scr[1], scr[2]
			for _, userHud in { 0.75, 1, 1.25 } do
				local hs = InputMode.hudScale(w, h, userHud, false)
				local gear = mobile.settingsGearRect(w, hs)
				eq(gear.x, w - 52 * hs, "gear left edge scales with the HUD")
				eq(gear.y, 8 * hs, "gear top scales with the HUD")
				eq(gear.w, 44 * hs, "gear width scales with the HUD")
				eq(gear.h, 44 * hs, "gear height scales with the HUD")
				for _, scale in { 0.75, 1, 1.25, 1.5 } do
					for _, left in { false, true } do
						local tag = `{w}x{h} button {scale} hud {userHud}{if left then " left" else ""}`
						local layout = InputMode.layout(cluster, w, h, 0, scale, left)
						local avoid: { any } = {}
						for _, name in cluster do
							table.insert(avoid, InputMode.rectOf(layout[name]))
						end
						local placed = mobile.topRightLayout(w, h, scale, avoid, hs)
						local character, view = placed.EX_Bag, placed.EX_Camera
						check(character ~= nil and view ~= nil, tag .. " places Character and View")
						check(view.x > character.x, tag .. " View is right of Character")
						local hud = InputMode.raidHudRects(cluster, w, h, "touch", scale, left, hs, 0)
						for _, spot in { character, view } do
							check(spot.size >= 44, tag .. " top-right buttons are at least 44 px")
							local rect = InputMode.rectOf(spot)
							check(
								rect.x >= 0 and rect.y >= 0 and rect.x + rect.w <= w and rect.y + rect.h < h / 2,
								tag .. " stays at the top right on screen"
							)
							check(clears(rect, gear, InputMode.Gap), tag .. " keeps 8 px from the Settings gear")
							check(not InputMode.overlaps(rect, hud.timer), tag .. " clear of the timer")
							-- On the 568-wide screen the centred status frame is
							-- wider than the space beside the gear, so the status
							-- line is checked on the wider phones.
							if w >= 667 then
								check(not InputMode.overlaps(rect, hud.status), tag .. " clear of the status line")
							end
							check(not InputMode.overlaps(rect, InputMode.jumpRect(w, h)), tag .. " clear of jump")
							for _, name in cluster do
								check(
									not InputMode.overlaps(rect, InputMode.rectOf(layout[name])),
									tag .. " clear of the cluster: " .. name
								)
							end
						end
						check(
							clears(InputMode.rectOf(character), InputMode.rectOf(view), InputMode.Gap),
							tag .. " Character and View keep 8 px between them"
						)
					end
				end
			end
		end
		-- Without a HUD scale the pair still clears the gear at HUD scale 1.
		local placed = mobile.topRightLayout(667, 375, 1)
		local gear = mobile.settingsGearRect(667, 1)
		check(clears(InputMode.rectOf(placed.EX_Camera), gear, InputMode.Gap), "default HUD scale clears the gear")
		check(clears(InputMode.rectOf(placed.EX_Bag), gear, InputMode.Gap), "Character clears the gear by default")
		-- The wiring passes the live HUD scale through.
		local src = ctx.fs.readFile(CLIENT .. "MobileControls.luau")
		check(string.find(src, "Device.hudScale", 1, true) ~= nil, "the pair is placed with the live HUD scale")
	end)
end
