-- Tests: OT-187, the client Rift Anchor and recessed diorama renderer (D179, base_plots.md
-- section 13.1): PlotState round-trips every field under 1 KB and survives hostile input, the
-- theme ids map to the five Realms, every owned pad draws a 20 to 30 primitive diorama behind its
-- frame, free pads draw a dormant frame, the 14-pad worst case fits the client view caps, and no
-- ViewportFrame or asset id is used.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-187 rift anchor renderer")

	local SH = GAME .. "/shared/src/shared/"
	local CL = GAME .. "/shared/src/client/"
	local PS = loadModule(SH .. "PlotState.luau")
	local PR = loadModule(CL .. "PlotRenderer.luau")

	local function sameState(a: any, b: any, label: string)
		eq(a.theme, b.theme, label .. " theme")
		eq(a.anchorTier, b.anchorTier, label .. " anchor tier")
		eq(a.color, b.color, label .. " color")
		eq(a.pocketTier, b.pocketTier, label .. " pocket tier")
		eq(a.stations.stash == true, b.stations.stash == true, label .. " stash")
		eq(a.stations.craft == true, b.stations.craft == true, label .. " craft")
		eq(a.pedestals, b.pedestals, label .. " pedestals")
		eq(#a.featured, #b.featured, label .. " featured count")
		for i, id in a.featured do
			eq(id, b.featured[i], label .. ` featured {i}`)
		end
	end

	test("ot-187: PlotState round-trips every field and stays under 1 KB", function()
		local cases = {
			PS.default(),
			PS.maximal(),
			{
				theme = "horror",
				anchorTier = 3,
				color = "a1b2c3",
				pocketTier = 2,
				stations = { craft = true },
				pedestals = 4,
				featured = { "masked_slasher_skull" },
			},
			{
				theme = "postapoc",
				anchorTier = 5,
				color = "000000",
				pocketTier = 3,
				stations = {},
				pedestals = 0,
				featured = { "a", "b" },
			},
		}
		for i, s in cases do
			local text = PS.encode(s)
			check(#text <= PS.MaxBytes, `case {i}: {#text} bytes`)
			sameState(PS.decode(text), PS.clean(s), `case {i}`)
			eq(PS.encode(PS.decode(text)), text, `case {i}: encode is canonical`)
		end
		eq(PS.decode(PS.encode(cases[3])).color, "A1B2C3", "colors are upper-cased")
		check(#PS.encode(PS.maximal()) < 128, "the largest state is tiny")
		eq(PS.Attribute, "ex_plot_state", "the attribute name never changes")
	end)

	test("ot-187: PlotState decodes hostile or malformed input to the default", function()
		local default = PS.default()
		local bad: { any } = {
			nil,
			42,
			true,
			{},
			"",
			"garbage",
			"2|western|1|E0A045|1|1|0|",
			"1|nope|1|E0A045|1|1|0|",
			"1|western|1|E0A045|1|1|0",
			"1|western|1|E0A045|1|1|0||extra",
			string.rep("x", PS.MaxBytes + 1),
			"1|western|" .. string.rep("9", 2000) .. "|E0A045|1|1|0|",
		}
		for i, text in bad do
			local ok, s = pcall(PS.decode, text)
			check(ok, `input {i} does not error`)
			if ok then
				sameState(s, default, `input {i}`)
			end
		end
		-- fields out of range are clamped or dropped, never kept
		local s = PS.decode("1|scifi|99|ZZZZZZ|-4|7|1000|ok_id,bad id!,,ok_id," .. string.rep("q", 30) .. ",two")
		eq(s.anchorTier, PS.MaxAnchorTier, "anchor tier clamped")
		eq(s.color, PS.DefaultColor.scifi, "bad color falls back to the theme color")
		eq(s.pocketTier, 1, "pocket tier clamped")
		eq(s.stations.stash, true, "bits 1 and 2 kept")
		eq(s.stations.craft, true, "bits 1 and 2 kept")
		eq(s.pedestals, PS.MaxPedestals, "pedestals clamped")
		eq(#s.featured, 2, "at most 2 featured, unique and clean")
		eq(s.featured[1], "ok_id", "first clean id")
		eq(s.featured[2], "two", "bad, duplicate and long ids dropped")
		-- a caller's fallback is used for unreadable input
		local fixture = PS.fixture(3)
		sameState(PS.decode("junk", fixture), fixture, "fallback")
	end)

	test("ot-187: theme ids map to the five Realms, each with a palette", function()
		local want = {
			horror = "hollow_lane",
			western = "rustline",
			postapoc = "rustline",
			fantasy = "lumenwild",
			cartoon = "toonfield",
			scifi = "neon_spire",
			cyberpunk = "neon_spire",
		}
		for theme, realm in want do
			eq(PS.RealmOf[theme], realm, theme)
			check(PS.DefaultColor[theme] ~= nil, `{theme} has a default color`)
		end
		eq(#PS.Themes, 7, "seven internal ids")
		local names = {
			hollow_lane = "Hollow Lane",
			rustline = "Rustline",
			lumenwild = "Lumenwild",
			toonfield = "Toonfield",
			neon_spire = "Neon Spire",
		}
		local realms = 0
		for realm, name in names do
			realms += 1
			eq(PS.RealmName[realm], name, realm)
			check(PR.Palettes[realm] ~= nil, `{realm} has a palette`)
		end
		eq(realms, 5, "five Realms")
		-- the fixture gives five different Realms across the first five pads
		local seen = {}
		for slot = 1, 5 do
			seen[PS.RealmOf[PS.fixture(slot).theme]] = true
		end
		for realm in names do
			check(seen[realm], `fixture shows {realm}`)
		end
	end)

	local function count(parts: { any }, pred: (any) -> boolean): number
		local n = 0
		for _, part in parts do
			if pred(part) then
				n += 1
			end
		end
		return n
	end

	test("ot-187: every owned pad draws a 20 to 30 primitive diorama behind its frame", function()
		local shapes = { Block = true, Wedge = true, Ball = true, Cylinder = true }
		for _, theme in PS.Themes do
			for _, extreme in { "min", "max" } do
				local s = if extreme == "min"
					then { theme = theme, anchorTier = 1, pocketTier = 1, stations = {}, pedestals = 0, featured = {} }
					else {
						theme = theme,
						anchorTier = 5,
						pocketTier = 3,
						stations = { stash = true, craft = true },
						pedestals = 6,
						featured = { "boss_skull", "golden_horseshoe" },
					}
				local state = PS.clean(s)
				local d = PR.dioramaParts(PS, state)
				local label = `{theme} {extreme}`
				check(#d >= PR.DioramaMin and #d <= PR.DioramaMax, `{label}: {#d} diorama parts`)
				local all = PR.frameParts(PS, state)
				for _, part in d do
					table.insert(all, part)
				end
				local names = {}
				for _, part in all do
					check(shapes[part.shape], `{label} {part.name}: a primitive`)
					check(not names[part.name], `{label}: unique name {part.name}`)
					names[part.name] = true
				end
				-- the diorama is recessed: behind the frame plane, inside the pad
				for _, part in d do
					check(part.pos.z + part.size.z / 2 <= 7.3, `{label} {part.name}: behind the frame`)
					check(math.abs(part.pos.x) + part.size.x / 2 <= 6, `{label} {part.name}: inside the pocket`)
					check(part.pos.y - part.size.y / 2 >= -0.01, `{label} {part.name}: above the pad`)
				end
				local neon = count(all, function(part)
					return part.material == "Neon"
				end)
				check(neon <= PR.MaxNeonPerPad, `{label}: {neon} neon parts`)
				eq(
					count(all, function(part)
						return part.prompt == true
					end),
					1,
					`{label}: one prompt anchor`
				)
				if extreme == "max" then
					check(names.Trophy1 and names.Trophy2, `{label}: both featured trophies show`)
					check(names.StashChest and names.CraftBench, `{label}: both stations show`)
				end
			end
		end
		-- anchor tier and pocket tier change what is drawn
		local low = PS.clean({ theme = "fantasy", anchorTier = 1 })
		local high = PS.clean({ theme = "fantasy", anchorTier = 5, pocketTier = 3 })
		check(#PR.frameParts(PS, high) > #PR.frameParts(PS, low), "a higher anchor tier adds flourishes")
		check(#PR.dioramaParts(PS, high) > #PR.dioramaParts(PS, low), "a bigger pocket shows more")
		local red = PR.frameParts(PS, PS.clean({ theme = "fantasy", color = "FF0000" }))
		eq(red[5].color, "#FF0000", "the tear uses the owner's color")
	end)

	test("ot-187: free pads are dormant, owned pads fall back to the fixture, 14 pads fit the caps", function()
		local dormant, none = PR.padParts(PS, nil, nil, 4)
		eq(none, nil, "a free pad has no state")
		check(#dormant >= 3 and #dormant <= 8, "a small dormant frame")
		eq(
			count(dormant, function(part)
				return part.material == "Neon" or part.prompt == true
			end),
			0,
			"dormant: dim, no glow and no prompt"
		)
		local parts, state = PR.padParts(PS, 1234, nil, 4)
		sameState(state, PS.fixture(4), "no attribute: fixture")
		check(#parts > #dormant, "an owned pad draws its anchor and diorama")
		local _, junk = PR.padParts(PS, 1234, "1|bogus", 2)
		sameState(junk, PS.fixture(2), "unreadable: fixture")
		local live = PS.encode({ theme = "cartoon", anchorTier = 2, pocketTier = 2 })
		local _, s = PR.padParts(PS, 1234, live, 2)
		eq(s.theme, "cartoon", "a live state wins over the fixture")
		local worst = PR.worstCaseParts(PS)
		check(worst <= PR.ViewCaps.phone, `14 pads at their largest: {worst} parts (phone cap 900)`)
		check(worst <= PR.ViewCaps.xbox, `14 pads: {worst} parts (Xbox cap 1,200)`)
		print(`    worst case, 14 owned pads at the largest state: {worst} parts`)
	end)

	test("ot-187: no ViewportFrame, no asset ids, wired into the hub client", function()
		for _, path in { CL .. "PlotRenderer.luau", SH .. "PlotState.luau" } do
			-- the code, not its comments (which say what it avoids)
			local src = string.gsub(fs.readFile(path), "%-%-[^\n]*", "")
			check(not string.find(src, "ViewportFrame", 1, true), `{path}: no ViewportFrame`)
			check(not string.find(src, "rbxassetid", 1, true), `{path}: no asset ids`)
			check(not string.find(src, "CurrentCamera", 1, true), `{path}: no camera views`)
			check(not string.find(src, "MeshPart", 1, true), `{path}: primitives only`)
		end
		local src = fs.readFile(CL .. "PlotRenderer.luau")
		check(string.find(src, "GamepadKeyCode = Enum.KeyCode.ButtonX", 1, true) ~= nil, "the prompt has a gamepad key")
		check(
			string.find(src, '"Enter"', 1, true) ~= nil and string.find(src, '"Visit"', 1, true) ~= nil,
			"Enter / Visit"
		)
		local main = fs.readFile(GAME .. "/places/hub/src/client/Main.client.luau")
		check(string.find(main, 'extra("PlotRenderer"', 1, true) ~= nil, "Main starts the renderer")
		local lower = string.lower(src)
		for _, banned in { "whiskey", "whisky", "saloon", "beer", "bottle", "tavern", "blood", "gore" } do
			check(not string.find(lower, banned, 1, true), `no {banned}`)
		end
	end)
end
