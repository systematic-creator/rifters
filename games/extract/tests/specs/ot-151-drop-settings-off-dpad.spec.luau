-- Tests: OT-151 Drop and Settings off the D-pad
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local InputMode = _ExtractTestCtx.InputMode
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	local function ot151Tests()
		local Controls = loadModule(SHARED .. "Controls.luau")
		local DPAD = { DPadUp = true, DPadDown = true, DPadLeft = true, DPadRight = true }

		test("OT-151 Drop is on RS click (R3), keyboard G; hints read RS Drop / R3 Drop", function()
			eq(Controls.padKeys("drop")[1], "ButtonR3", "Drop's first pad key is RS click")
			eq(#Controls.padKeys("drop"), 1, "and only that one")
			eq(Controls.Actions.drop.key, "G", "keyboard stays G")
			local item = Controls.hintItems({ "drop" })[1]
			eq(Controls.hintText(item, "xbox"), "RS Drop", "Xbox hint")
			eq(Controls.hintText(item, "playstation"), "R3 Drop", "PlayStation hint")
			check(table.find(Controls.RaidHints, "drop") ~= nil, "the raid hint stack still shows Drop")
			-- RS is free: run is LS / LT, nothing else in a raid uses it
			for _, id in Controls.RaidActions do
				if id ~= "drop" then
					check(table.find(Controls.padKeys(id), "ButtonR3") == nil, id .. " does not use RS")
				end
			end
		end)

		test("OT-151 no world action is on the D-pad, none clash, none use A, B, Start or Select", function()
			for id, a in Controls.Actions do
				for _, k in a.pad do
					check(not DPAD[k], `{id} is bound to {k}`)
				end
			end
			for _, list in { Controls.RaidActions, Controls.HubActions } do
				local seen: { [string]: string } = {}
				for _, id in list do
					for _, k in Controls.padKeys(id) do
						check(seen[k] == nil, `{id} and {tostring(seen[k])} share {k}`)
						seen[k] = id
						check(k ~= "ButtonA" and k ~= "ButtonB", `{id} uses {k} (A and B are left to Roblox)`)
						check(not Controls.Reserved[k], `{id} uses reserved {k}`)
					end
				end
			end
			for _, list in { Controls.RaidActions, Controls.HubActions, Controls.RaidHints, Controls.HubHints } do
				check(table.find(list, "settings") == nil, "Settings is not a world action or world hint")
			end
			eq(#Controls.padKeys("settings"), 0, "Settings has no controller key")
			-- the D-pad still moves the selection inside a panel, and is free during gameplay
			check(not InputMode.guiNavigation("gamepad", false), "GUI navigation off during gameplay")
			check(InputMode.guiNavigation("gamepad", true), "GUI navigation on in a panel")
		end)

		test("OT-151 Settings opens from the raid bag and the hub menu, never from a D-pad bind", function()
			local raid = fs.readFile(GAME .. "/shared/src/client/RaidHud.luau")
			local hub = fs.readFile(GAME .. "/shared/src/client/HubHud.luau")
			for name, src in { RaidHud = raid, HubHud = hub } do
				check(string.find(src, '"EX_Settings"', 1, true) == nil, name .. " has no Settings world bind")
				check(string.find(src, 'keys("settings")', 1, true) == nil, name .. " binds no Settings keys")
				check(string.find(src, "SettingsPanel.mount", 1, true) ~= nil, name .. " keeps the panel")
				check(string.find(src, "settingsApi.toggle()", 1, true) ~= nil, name .. " opens it from a control")
				check(string.find(src, "Enum.KeyCode.DPad", 1, true) == nil, name .. " binds no D-pad key")
			end
			-- raid: a gear in the backpack header closes the bag and opens Settings (controller only)
			local bagAt = string.find(raid, '"BagSettings"', 1, true)
			check(bagAt ~= nil, "the bag has a Settings control")
			check(string.find(raid, "Ui.button(bagHeader", 1, true) ~= nil, "it sits in the backpack header")
			local block = string.sub(raid, (bagAt or 1) - 400, (bagAt or 1))
			check(string.find(block, "setBag(false)", 1, true) ~= nil, "the bag closes first, so B closes Settings")
			-- hub: a Settings tab on the Y menu row, outside the LB / RB tab cycle
			check(string.find(hub, 'Ui.tab(tabs, Strings.get("settings.title")', 1, true) ~= nil, "a Settings tab")
			check(string.find(hub, 'Nav.close("hub_menu")', 1, true) ~= nil, "it closes the menu first")
			check(
				string.find(hub, 'local tabNames = { "stash", "trader", "shop", "factions" }', 1, true) ~= nil,
				"LB / RB still cycle the four panel tabs only"
			)
			check(string.find(hub, "5 * UiTheme.Components.Tab", 1, true) ~= nil, "the tab row fits five buttons")
		end)
	end
	ot151Tests()
end
