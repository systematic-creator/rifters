-- Tests: gamepad and console
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local InputMode = _ExtractTestCtx.InputMode
	local SHARED = _ExtractTestCtx.SHARED
	local Settings = _ExtractTestCtx.Settings
	local Tutorial = _ExtractTestCtx.Tutorial
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("gamepad and console")

	local Controls = loadModule(SHARED .. "Controls.luau")
	local TutorialHints = loadModule(SHARED .. "TutorialHints.luau")
	local Focus = loadModule(SHARED .. "Focus.luau")

	local function keysOf(ids: { string }): { [string]: string }
		local used: { [string]: string } = {}
		for _, id in ids do
			for _, key in Controls.padKeys(id) do
				check(used[key] == nil, `{key} is used by both {used[key]} and {id}`)
				used[key] = id
			end
		end
		return used
	end

	test("controller map: no clashes, no reserved or UI buttons in the world", function()
		for name, ids in { raid = Controls.RaidActions, hub = Controls.HubActions } do
			local used = keysOf(ids)
			for key, id in used do
				check(not Controls.Reserved[key], `{name}: {id} uses reserved {key}`)
				if id ~= "use" then
					check(key ~= "ButtonA" and key ~= "ButtonB", `{name}: {id} uses A/B (select, back, jump)`)
					-- the bumpers are the hub tabs; raids have no tabs, so the flashlight lives on LB
					check(
						name == "raid" or (key ~= "ButtonL1" and key ~= "ButtonR1"),
						`{name}: {id} uses a bumper (hub tabs)`
					)
				end
			end
		end
		-- the owner's map
		local want = {
			hit = "ButtonR2",
			run = "ButtonL3",
			light = "ButtonL1",
			use = "ButtonX",
			drop = "ButtonR3",
			bag = "ButtonY",
			-- settings: no controller key (OT-151; asserted in "D-pad stays with gameplay")
		}
		for id, key in want do
			eq(Controls.padKeys(id)[1], key, id)
		end
		check(table.find(Controls.padKeys("run"), "ButtonL2") ~= nil, "L2 also runs")
		eq(Controls.padKeys("back")[1], "ButtonB", "B is back")
		eq(Controls.PromptGamepadKey, "ButtonX", "prompts use X")
		check(
			not Controls.Reserved.ButtonA and Controls.Reserved.ButtonStart and Controls.Reserved.ButtonSelect,
			"Start/Select reserved"
		)
		for _, list in { Controls.RaidHints, Controls.HubHints, Controls.ModalHints, Controls.PanelHints } do
			for _, id in list do
				check(Controls.Actions[id] ~= nil, "hint action exists: " .. id)
			end
		end
	end)

	test("controller glyphs: Xbox and PlayStation names, safe fallbacks", function()
		eq(Controls.glyph("ButtonA", "xbox"), "A", "xbox A")
		eq(Controls.glyph("ButtonA", "playstation"), "Cross", "ps cross")
		eq(Controls.glyph("ButtonR2", "xbox"), "RT", "xbox RT")
		eq(Controls.glyph("ButtonR2", "playstation"), "R2", "ps R2")
		eq(Controls.glyph("ButtonZ9", "xbox"), "Z9", "unknown key falls back to its name")
		eq(Controls.styleFromButtonA("ButtonCross"), "playstation", "PlayStation pad")
		eq(Controls.styleFromButtonA("ButtonA"), "xbox", "xbox")
		eq(Controls.styleFromButtonA(nil), "xbox", "no pad / unknown")
		local items = Controls.hintItems(Controls.RaidHints)
		eq(#items, #Controls.RaidHints, "an item per hint")
		eq(Controls.hintText(items[2], "xbox"), "LS/LT Run", "run shows both buttons")
		eq(Controls.hintText(items[1], "playstation"), "R2 Hit", "hit")
	end)

	test("focus stack: restore on close, children close with parents", function()
		local st = Focus.new()
		local rowA, rowB = { name = "rowA" }, { name = "rowB" }
		Focus.push(st, { id = "menu", previous = nil })
		Focus.push(st, { id = "panel", previous = rowA })
		Focus.push(st, { id = "popup", previous = rowB })
		eq(Focus.depth(st), 3, "three open")
		eq(Focus.top(st).id, "popup", "popup on top")
		local e = Focus.remove(st, nil)
		eq(e.id, "popup", "pops the top")
		eq(
			Focus.restore(e, function(x)
				return x == rowB
			end),
			rowB,
			"restores the previous selection"
		)
		eq(
			Focus.restore(e, function()
				return false
			end),
			nil,
			"a destroyed row restores nothing"
		)
		Focus.push(st, { id = "popup", previous = rowB })
		local panel, children = Focus.remove(st, "panel")
		eq(panel.id, "panel", "closed the panel")
		eq(#children, 1, "popup closed with it")
		eq(Focus.depth(st), 1, "menu left")
		-- reopening keeps the first remembered selection
		Focus.push(st, { id = "menu", previous = rowA })
		eq(Focus.top(st).previous, nil, "re-push keeps the original previous")
		eq(Focus.depth(st), 1, "no duplicate")
		local none = Focus.remove(Focus.new(), nil)
		check(none == nil, "empty stack")
		eq(Focus.keepIndex(nil, 5), 1, "no cursor starts at the top")
		eq(Focus.keepIndex(9, 5), 5, "clamped to the last row")
		eq(Focus.keepIndex(3, 0), nil, "empty list")
		eq(Focus.keepIndex(2, 5), 2, "same row")
	end)

	test("input mode: startup mode, hints, console scale, TV-safe margin", function()
		eq(InputMode.initial(false, false, true, true), "gamepad", "console")
		eq(InputMode.initial(true, false, false, false), "touch", "phone")
		eq(InputMode.initial(true, true, false, false), "keyboard", "touch laptop")
		eq(InputMode.initial(false, false, true, false), "gamepad", "controller only")
		eq(InputMode.initial(false, true, true, false), "keyboard", "pc with a pad plugged in")
		check(InputMode.showHints("gamepad", true), "hints on gamepad")
		check(not InputMode.showHints("gamepad", false), "hints can be turned off")
		check(
			not InputMode.showHints("keyboard", true) and not InputMode.showHints("touch", true),
			"never for other inputs"
		)
		check(
			InputMode.compactBag("touch") and InputMode.compactBag("gamepad") and not InputMode.compactBag("keyboard"),
			"bag starts closed off keyboard"
		)
		eq(InputMode.safeMargin(true), 0.05, "TV margin")
		eq(InputMode.safeMargin(false), 0, "none elsewhere")
		check(InputMode.minText(true) >= 18 and InputMode.minText(false) == 0, "console text floor")
		for _, size in { { 1280, 720 }, { 1920, 1080 }, { 3840, 2160 } } do
			local tv = InputMode.hudScale(size[1], size[2], 1, true)
			check(tv >= 1.25 and tv <= 1.5, `TV HUD scale {tv} at {size[1]}x{size[2]}`)
			check(tv > InputMode.hudScale(size[1], size[2], 1, false), "TV scale is larger than desktop")
		end
		check(InputMode.hudScale(1920, 1080, 1.25, true) <= 1.9, "bounded")
	end)

	-- Live report (Dec 6, Xbox): "flashlight on Xbox doesn't work". The light was already
	-- bound to D-pad Up, but Roblox console GUI navigation steals the D-pad even with no
	-- panel open. Nav now turns that off during gameplay (InputMode.guiNavigation).
	test("gamepad: D-pad stays with gameplay until a panel opens", function()
		check(
			not InputMode.guiNavigation("gamepad", false),
			"off during gameplay (no world action is on the D-pad any more)"
		)
		check(InputMode.guiNavigation("gamepad", true), "on in a panel so A and the D-pad move the selection")
		check(not InputMode.guiNavigation("keyboard", true), "keyboard never uses GUI navigation")
		check(not InputMode.guiNavigation("touch", true), "touch never uses GUI navigation")
		eq(Controls.padKeys("light")[1], "ButtonL1", "flashlight is on LB (D-pad Up is taken by console UI navigation)")
		eq(Controls.padKeys("drop")[1], "ButtonR3", "drop is on RS (D-pad Down clashed with console UI navigation)")
		eq(#Controls.padKeys("settings"), 0, "settings has no controller key (it opens from the bag and the hub menu)")
		local nav = fs.readFile(GAME .. "/shared/src/client/Nav.luau")
		check(string.find(nav, "InputMode.guiNavigation", 1, true) ~= nil, "Nav applies the policy")
		check(string.find(nav, "GuiNavigationEnabled", 1, true) ~= nil, "toggles GuiNavigationEnabled")
		check(string.find(nav, "AutoSelectGuiEnabled", 1, true) ~= nil, "toggles AutoSelectGuiEnabled")
		local hud = fs.readFile(GAME .. "/shared/src/client/RaidHud.luau")
		check(
			string.find(hud, 'id, "light"', 1, true) ~= nil or string.find(hud, '"light"', 1, true) ~= nil,
			"raid HUD binds light"
		)
		check(
			string.find(hud, "Hints.mount(gui, Controls.RaidHints)", 1, true) ~= nil,
			"raid HUD shows controller hints"
		)
		local hub = fs.readFile(GAME .. "/shared/src/client/HubHud.luau")
		check(string.find(hub, "Hints.mount(gui, Controls.HubHints)", 1, true) ~= nil, "hub HUD shows controller hints")
	end)

	test("settings: show-button-hints toggle with a default and a migration", function()
		eq(Settings.default().showHints, true, "on by default")
		eq(Settings.sanitize({ buttonScale = 1.2 }).showHints, true, "t15u settings (no field) default on")
		eq(Settings.sanitize({ showHints = false }).showHints, false, "off is kept")
		eq(Settings.sanitize({ showHints = "no" }).showHints, true, "non-boolean ignored")
		-- SaveSettings sends one table: extra and nested fields never survive
		local s = Settings.sanitize({ showHints = false, evil = { deep = true }, haptics = 5 })
		check(s.evil == nil, "unknown fields dropped")
		eq(s.haptics, true, "bad haptics falls back")
	end)

	test("tutorial hints: a line per step and input, no loose tokens", function()
		local function glyph(k: string): string
			return Controls.glyph(k, "xbox")
		end
		for step, _ in Tutorial.Copy do
			for _, mode in { "touch", "keyboard", "gamepad" } do
				local line = TutorialHints.line(step, mode, glyph)
				check(line ~= nil, `{step} has a {mode} line`)
				check(
					line ~= nil and #line <= 60 and not string.find(line, "{", 1, true),
					`{step} {mode} line is short and filled`
				)
			end
		end
		for i = 1, #Tutorial.RaidTips do
			for _, mode in { "touch", "keyboard", "gamepad" } do
				local line = TutorialHints.tipLine(i, mode, glyph)
				check(line ~= nil and #line <= 60 and not string.find(line, "{", 1, true), `tip {i} {mode}`)
			end
		end
		eq(TutorialHints.line("vesper", "gamepad", glyph), "Press X when you are next to Vesper.", "Xbox X")
		eq(
			TutorialHints.line("welcome", "gamepad", function(k)
				return Controls.glyph(k, "playstation")
			end),
			"Press Cross to continue.",
			"PlayStation"
		)
		check(TutorialHints.line("done", "gamepad", glyph) == nil, "no line after the tour")
		eq(TutorialHints.compose("Base.", "Extra."), "Base.\nExtra.", "composed under the base copy")
		eq(TutorialHints.compose("Base.", nil), "Base.", "base alone")
		eq(TutorialHints.nextLabel("gamepad", glyph), "A  Next", "A = Next")
		eq(TutorialHints.skipLabel("gamepad", glyph), "B  Skip", "B = Skip")
		eq(TutorialHints.nextLabel("touch", glyph), "Next", "plain on touch")
		for token, key in TutorialHints.Tokens do
			check(Controls.Actions[token] ~= nil or key ~= "", "token maps to a key: " .. token)
		end
		eq(TutorialHints.Tokens.use, Controls.PromptGamepadKey, "tutorial 'use' is the prompt key")
		eq(TutorialHints.Tokens.menu, Controls.padKeys("menu")[1], "menu token")
		eq(TutorialHints.Tokens.run, Controls.padKeys("run")[1], "run token")
		eq(TutorialHints.Tokens.light, Controls.padKeys("light")[1], "light token")
	end)

	local function scan(dir: string, out: { string })
		for _, name in fs.readDir(dir) do
			local path = dir .. "/" .. name
			if fs.isDir(path) then
				scan(path, out)
			elseif string.sub(name, -5) == ".luau" then
				table.insert(out, path)
			end
		end
	end

	test("every ProximityPrompt sets the controller key (X) explicitly", function()
		local files: { string } = {}
		scan(GAME .. "/shared/src", files)
		scan(GAME .. "/places", files)
		local found = 0
		for _, path in files do
			local src = fs.readFile(path)
			local _, n = string.gsub(src, 'Instance%.new%("ProximityPrompt"%)', "")
			if n > 0 then
				found += n
				check(
					string.find(src, "GamepadKeyCode = Enum.KeyCode.ButtonX", 1, true) ~= nil,
					path .. " sets GamepadKeyCode = ButtonX"
				)
			end
		end
		check(found >= 3, "found the prompts (doors, loot, hub): " .. found)
	end)

	test("no source binds the buttons reserved for the Roblox menu", function()
		local files: { string } = {}
		scan(GAME .. "/shared/src", files)
		scan(GAME .. "/places", files)
		for _, path in files do
			local src = fs.readFile(path)
			check(string.find(src, "Enum.KeyCode.ButtonStart", 1, true) == nil, path .. " uses ButtonStart")
			check(string.find(src, "Enum.KeyCode.ButtonSelect", 1, true) == nil, path .. " uses ButtonSelect")
		end
	end)

	-- Killer balance bands (OT-022). Metrics come from games/extract/tools/killer_balance.luau;
	-- the bands and the known outliers are explained in games/extract/docs/killer-balance.md.
	-- Every archetype in Killers/ is checked, so a new killer must fit the bands too.

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.Controls = Controls
	_ExtractTestCtx.Focus = Focus
	_ExtractTestCtx.scan = scan
end
