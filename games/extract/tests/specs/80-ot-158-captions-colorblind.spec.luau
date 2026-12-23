-- Tests: OT-158 subtitles for key sounds and colour-blind-safe markers
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local InputMode = _ExtractTestCtx.InputMode
	local ItemDb = _ExtractTestCtx.ItemDb
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	local function ot158Tests()
		local Settings = loadModule(SHARED .. "Settings.luau")
		local Captions = loadModule(SHARED .. "Captions.luau")
		local LootFx = loadModule(GAME .. "/shared/src/client/LootFx.luau")
		local CUES = { "chase_stinger", "extract_beep", "extract_done", "trap_snap", "battery_low", "door_slam" }

		test("OT-158 settings: subtitles (default on) and colour-blind markers (default off), sanitized", function()
			local d = Settings.default()
			eq(d.subtitles, true, "subtitles default on")
			eq(d.colorblindMarkers, false, "colour-blind markers default off")
			local old = Settings.sanitize({ buttonScale = 1, hudScale = 1, haptics = false })
			eq(old.subtitles, true, "an older profile gets subtitles on")
			eq(old.colorblindMarkers, false, "and colour-blind markers off")
			eq(old.haptics, false, "its own values are kept")
			local set = Settings.sanitize({ subtitles = false, colorblindMarkers = true })
			eq(set.subtitles, false, "subtitles can be turned off")
			eq(set.colorblindMarkers, true, "colour-blind markers can be turned on")
			for _, bad in { "yes", 1, 0, {}, "true" } :: { any } do
				local s = Settings.sanitize({ subtitles = bad, colorblindMarkers = bad })
				eq(s.subtitles, true, "a bad subtitles value falls back to on")
				eq(s.colorblindMarkers, false, "a bad colour-blind value falls back to off")
			end
			eq(Settings.sanitize(nil).subtitles, true, "no table: defaults")
			-- the server's SaveSettings whitelist takes both, or every save would be refused
			local onboarding = fs.readFile(GAME .. "/shared/src/server/Onboarding.luau")
			check(string.find(onboarding, 'subtitles = "boolean"', 1, true) ~= nil, "SaveSettings accepts subtitles")
			check(
				string.find(onboarding, 'colorblindMarkers = "boolean"', 1, true) ~= nil,
				"SaveSettings accepts colorblindMarkers"
			)
			-- the two toggles sit in the settings panel with the others (Ui.toggle rows, 44 px)
			local panel = fs.readFile(GAME .. "/shared/src/client/SettingsPanel.luau")
			check(string.find(panel, '"subtitles")', 1, true) ~= nil, "a Subtitles toggle")
			check(string.find(panel, '"colorblindMarkers")', 1, true) ~= nil, "a Colour-blind markers toggle")
		end)

		test("OT-158 captions: a short, plain line for each critical cue and nothing for anything else", function()
			local want = {
				chase_stinger = "[Chase] Something is after you",
				extract_beep = "[Beeping] Extracting, stay in the zone",
				extract_done = "[Chime] Extracted",
				trap_snap = "[Snap] A trap closes nearby",
				battery_low = "[Click] Flashlight battery low",
				door_slam = "[Slam] A door is forced open",
			}
			for _, key in CUES do
				eq(Captions.line(key), want[key], key)
				local text = Captions.line(key) or ""
				check(#text <= Captions.MaxChars, key .. " fits on a short line")
				local lower = string.lower(text)
				for _, word in { "scream", "blood", "gore", "dead", "die", "kill", "pain", "gut" } do
					check(not string.find(lower, "%f[%a]" .. word), `{key} says "{word}"`)
				end
				local secs = Captions.seconds(key)
				check(secs >= 1.5 and secs <= 2.5, key .. " shows 1.5 to 2.5 seconds")
			end
			for _, other in { "", "pickup", "weapon_swing", "door_creak", "CHASE_STINGER" } do
				eq(Captions.line(other), nil, `no caption for "{other}"`)
				eq(Captions.seconds(other), 0, `no time for "{other}"`)
			end
			eq(Captions.line(nil), nil, "nil key")
			eq(Captions.line(7), nil, "a number")
			-- only sounds the player could hear
			check(Captions.audible(nil, nil), "a 2D sound is always heard")
			check(Captions.audible(80, 120), "a 3D sound inside its roll-off")
			check(not Captions.audible(130, 120), "but not beyond it")
		end)

		test("OT-158 captions: one line at a time; the same cue extends, another replaces, then it clears", function()
			local s = Captions.push(nil, "extract_beep", 10)
			eq(Captions.visible(s, 10.5), "[Beeping] Extracting, stay in the zone", "showing")
			s = Captions.push(s, "extract_beep", 11) -- beeps every second: the line just stays up
			check(s ~= nil and s.untilAt == 12.5, "the same cue extends its line")
			s = Captions.push(s, "chase_stinger", 11.2)
			eq(Captions.visible(s, 11.3), "[Chase] Something is after you", "a new cue replaces the line")
			eq(Captions.visible(s, 13.8), "", "and it clears after its time")
			local same = Captions.push(s, "weapon_swing", 12)
			check(same == s, "a sound without a caption changes nothing")
		end)

		test("OT-158 captions: inside the safe area, above the meters, clear of the timer, hints and jump", function()
			local function cases(): { { any } }
				return {
					{ "phone", 1024, 473, "touch", 1, 0 },
					{ "phone left-handed", 844, 390, "touch", 1, 0 },
					{ "tv", 1920, 1080, "gamepad", 1.5, 0.05 },
					{ "pc", 1366, 768, "keyboard", 1, 0 },
				}
			end
			local function inside(a: any, b: any): boolean
				return a.x >= b.x - 0.5
					and a.y >= b.y - 0.5
					and a.x + a.w <= b.x + b.w + 0.5
					and a.y + a.h <= b.y + b.h + 0.5
			end
			local names = { "EX_Swing", "EX_Sprint", "EX_Flashlight", "EX_Interact", "EX_Drop", "EX_Bag" }
			for _, c in cases() do
				local label, w, h, mode, scale, margin = c[1], c[2], c[3], c[4], c[5], c[6]
				local r = InputMode.raidHudRects(names, w, h, mode, 1, label == "phone left-handed", scale, margin)
				local safe = { x = w * margin, y = h * margin, w = w * (1 - 2 * margin), h = h * (1 - 2 * margin) }
				local cap = Captions.rect(r.meters, r.extract, safe, scale, InputMode.Gap)
				check(inside(cap, safe), label .. ": inside the safe area")
				check(cap.w > 0 and cap.h > 0, label .. ": has a size")
				for _, other in { "timer", "status", "meters", "extract" } do
					check(not InputMode.overlaps(cap, (r :: any)[other]), `{label}: clear of the {other}`)
				end
				check(cap.y + cap.h <= r.meters.y, label .. ": above the meters")
				if mode == "gamepad" then -- the hint column only shows on a controller
					check(cap.x + cap.w <= w - margin * w - 260 * scale, label .. ": clear of the hint column")
				end
				if mode == "touch" then
					check(not InputMode.overlaps(cap, InputMode.jumpRect(w, h)), label .. ": clear of jump")
				end
			end
		end)

		test("OT-158 colour-blind palette: an entry per rarity, all distinct, no green against red", function()
			local alt = ItemDb.RaritiesColorblind
			check(type(alt) == "table", "ItemDb.RaritiesColorblind exists")
			local seen: { [string]: string } = {}
			for rarity, def in ItemDb.Rarities do
				local e = alt[rarity]
				check(e ~= nil, rarity .. " has a colour-blind colour")
				if e then
					local key = table.concat(e.color, ",")
					check(seen[key] == nil, `{rarity} and {tostring(seen[key])} share a colour`)
					seen[key] = rarity
					local r, g, b = e.color[1], e.color[2], e.color[3]
					check(not (g > r + 40 and g > b + 40), rarity .. " is not a green")
				end
				check(def.color ~= nil, rarity .. " keeps its default colour")
			end
			-- the default palette is unchanged, and uncommon (its green) is not reused
			eq(table.concat(ItemDb.Rarities.uncommon.color, ","), "90,200,90", "default uncommon stays green")
			eq(table.concat(ItemDb.Rarities.legendary.color, ","), "255,170,40", "default legendary unchanged")
			check(
				table.concat(alt.uncommon.color, ",") ~= table.concat(ItemDb.Rarities.uncommon.color, ","),
				"uncommon changes colour in the colour-blind palette"
			)
			-- LootFx picks the palette from the setting
			eq(table.concat(LootFx.colorFor(ItemDb, "uncommon", false), ","), "90,200,90", "off: default colours")
			eq(
				table.concat(LootFx.colorFor(ItemDb, "uncommon", true), ","),
				table.concat(alt.uncommon.color, ","),
				"on: the colour-blind palette"
			)
			eq(
				table.concat(LootFx.colorFor(ItemDb, "mystery", false), ","),
				table.concat(ItemDb.Rarities.common.color, ","),
				"an unknown rarity is drawn as common"
			)
			-- and the glow and beam still differ in shape (colour is never the only cue)
			eq(LootFx.effectFor("rare", "high"), "glow", "rare glows")
			eq(LootFx.effectFor("legendary", "high"), "beam", "legendary beams")
		end)

		test("OT-158 wiring: the captions HUD is mounted, uses the safe area and the setting; no new remote", function()
			local raid = fs.readFile(GAME .. "/shared/src/client/RaidHud.luau")
			check(string.find(raid, "CaptionsHud).mount(gui, hudRects)", 1, true) ~= nil, "RaidHud mounts captions")
			local hud = fs.readFile(GAME .. "/shared/src/client/CaptionsHud.luau")
			check(string.find(hud, "Device.safeArea()", 1, true) ~= nil, "uses Device.safeArea()")
			check(string.find(hud, "Captions.rect(", 1, true) ~= nil, "placed by Captions.rect")
			check(string.find(hud, "Device.settings.subtitles", 1, true) ~= nil, "honours the Subtitles setting")
			check(string.find(hud, "Net.get", 1, true) == nil, "listens to no remote")
			local fx = fs.readFile(GAME .. "/shared/src/client/LootFx.luau")
			check(string.find(fx, "colorblindMarkers", 1, true) ~= nil, "LootFx reads the setting")
			local net = fs.readFile(SHARED .. "Net.luau")
			check(string.find(net, "Caption", 1, true) == nil, "no captions remote")
		end)
	end
	ot158Tests()
end
