-- Tests: OT-207 raid HUD rift chip and rift visuals
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local InputMode = _ExtractTestCtx.InputMode
	local ManifestSchema = _ExtractTestCtx.ManifestSchema
	local Strings = _ExtractTestCtx.Strings
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	local function ot207Tests()
		local env = table.clone(buildEnv)
		local shared = {
			WaitForChild = function(_, name)
				return name
			end,
		}
		env.game = {
			GetService = function(_, _name)
				return {
					WaitForChild = function()
						return shared
					end,
				}
			end,
		}
		env.script = { Parent = {} }
		env.require = function(name)
			return if name == "Strings" then Strings else error("unexpected require " .. tostring(name))
		end
		local RiftFx = loadModule(GAME .. "/shared/src/client/RiftFx.luau", env)

		test("OT-207 rift words: sealed with a clock, open, closing; shape differs, not only colour", function()
			eq(RiftFx.stateText("sealed", 42), "Sealed 0:42", "sealed with the time left")
			eq(RiftFx.stateText("sealed", 125), "Sealed 2:05", "minutes")
			eq(RiftFx.stateText("sealed", nil), "Sealed", "sealed without a streamed time")
			eq(RiftFx.stateText("open", nil), "Open", "open")
			eq(RiftFx.stateText("closing", nil), "Closing", "closing")
			eq(RiftFx.stateText(nil, nil), "Open", "no state reads open (the server default)")
			local sealed, open, closing = RiftFx.look("sealed"), RiftFx.look("open"), RiftFx.look("closing")
			check(
				sealed.ringClosed and not open.ringClosed and not closing.ringClosed,
				"sealed: closed ring; open: broken"
			)
			check(closing.flicker and not open.flicker and not sealed.flicker, "closing flickers")
			check(sealed.columnTransparency > open.columnTransparency, "sealed is dimmer")
			check(sealed.lightBrightness < open.lightBrightness, "sealed light is dimmer")
			local full, broken = 0, 0
			for _, seg in RiftFx.ringSegments(true) do
				full += seg.length
			end
			for _, seg in RiftFx.ringSegments(false) do
				broken += seg.length
			end
			check(full >= 2 * math.pi * RiftFx.RingRadius, "the closed ring covers the circle")
			check(broken < 0.6 * full, "the open ring has gaps")
			check(RiftFx.LightsPerRift <= 2, "at most 2 lights per rift")
			check(RiftFx.LabelMaxDistance >= 100 and RiftFx.ColumnHeight >= 20, "readable from 100 studs")
		end)

		test("OT-207 chip: the nearest exit, rift or field, with distance and state on one line", function()
			local exits = {
				{ name = "South Track", kind = "rift", x = 0, y = 0, z = 40, state = "sealed", sealedLeft = 42 },
				{ name = "Rail Siding", kind = "rift", x = 100, y = 0, z = 0, state = "open" },
				{ name = "Old Mill", kind = "field", x = -30, y = 0, z = 0 },
			}
			local n = RiftFx.nearest(exits, 0, 0, 0)
			eq(n and n.name, "Old Mill", "the field exit is nearest")
			eq(RiftFx.chipText(n), "Exit · Old Mill · 30 studs", "field exit text")
			n = RiftFx.nearest(exits, 0, 0, 35)
			eq(n and n.name, "South Track", "the nearest rift")
			eq(RiftFx.chipText(n), "South Track · 5 studs · Sealed 0:42", "rift text with its state")
			n = RiftFx.nearest(exits, 95, 0, 0)
			eq(RiftFx.chipText(n), "Rail Siding · 5 studs · Open", "open rift")
			eq(RiftFx.nearest({}, 0, 0, 0), nil, "no exits: no chip")
			eq(RiftFx.chipText(nil), "", "empty chip")
			local long = RiftFx.chipText({ name = string.rep("A", 40), kind = "rift", distance = 999, state = "open" })
			check(utf8.len(long) :: number <= 48, "long names are cut so the chip stays one line")
			check(not string.find(long, "\n", 1, true), "one line")
		end)

		test("OT-207 chip layout: under the status line, inside the safe area, clear of the touch buttons", function()
			local names = { "EX_Swing", "EX_Sprint", "EX_Flashlight", "EX_Interact", "EX_Drop", "EX_Bag" }
			for _, sc in
				{
					{ 1024, 473, "touch", 1 },
					{ 1280, 720, "touch", 1 },
					{ 1920, 1080, "gamepad", 1.15 },
					{ 3840, 2160, "gamepad", 2 },
				}
			do
				local w, h, mode, scale = sc[1], sc[2], sc[3], sc[4]
				local rects = InputMode.raidHudRects(names, w, h, mode, 1, false, scale, 0.05)
				local chip = RiftFx.chipRect(rects.status, scale, InputMode.Gap)
				local label = `{w}x{h} {mode}`
				check(
					chip.x >= w * 0.05 - 0.5 and chip.x + chip.w <= w * 0.95 + 0.5,
					label .. ": inside the safe area across"
				)
				check(chip.y >= rects.status.y + rects.status.h, label .. ": below the status line")
				check(not InputMode.overlaps(chip, rects.timer), label .. ": clear of the timer")
				check(not InputMode.overlaps(chip, rects.extract), label .. ": clear of the extract countdown")
				if mode == "touch" then
					for bname, b in InputMode.layout(names, w, h, 0, 1, false) do
						check(not InputMode.overlaps(chip, InputMode.rectOf(b)), label .. ": clear of " .. bname)
					end
					check(not InputMode.overlaps(chip, InputMode.jumpRect(w, h)), label .. ": clear of jump")
					check(not InputMode.overlaps(chip, InputMode.thumbZone(w, h)), label .. ": clear of the stick")
				end
				check(chip.h >= 12, label .. ": tall enough for 12 px text")
			end
		end)

		test("OT-207 strings and wiring: no alcohol or gore, RaidHud shows the chip, beacons from RiftInfo", function()
			local banned = { "blood", "gore", "corpse", "dead", "beer", "whiskey", "saloon" }
			for _, word in ManifestSchema.AlcoholWords do
				table.insert(banned, word)
			end
			for key, text in Strings.en do
				if string.sub(key, 1, 5) == "rift." then
					-- whole words ("Sealed" holds "ale" but is not about drink)
					for word in string.gmatch(string.lower(text), "%a+") do
						check(table.find(banned, word) == nil, `{key} has no "{word}"`)
					end
				end
			end
			local src = fs.readFile(GAME .. "/shared/src/client/RiftFx.luau")
			for _, needle in
				{ 'Net.get("RiftInfo").OnClientEvent', "Enum.Material.ForceField", "AlwaysOnTop", "Ui.reducedMotion()" }
			do
				check(string.find(src, needle, 1, true) ~= nil, "RiftFx has " .. needle)
			end
			check(string.find(src, "Enum.Material.Neon", 1, true) == nil, "no new Neon")
			local _, lights = string.gsub(src, 'Instance.new%("PointLight"%)', "")
			check(lights <= RiftFx.LightsPerRift, "one light created per rift")
			check(
				string.find(src, "localSound(", 1, true) == nil and string.find(src, "Sound", 1, true) == nil,
				"no new sounds"
			)
			local hud = fs.readFile(GAME .. "/shared/src/client/RaidHud.luau")
			check(string.find(hud, "RiftFx.start()", 1, true) ~= nil, "RaidHud starts the rift visuals")
			check(
				string.find(hud, "RiftFx.chipRect(rect.status", 1, true) ~= nil,
				"the chip sits under the status line"
			)
		end)
	end
	ot207Tests()
end
