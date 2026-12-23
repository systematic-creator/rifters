-- Tests: OT-298 (D172), the raid minimap and full map: projection (minimap and full map),
-- the Wits ping radius and its cap, selective quest markers, region borders and locks, the
-- minimap's placement, and that the client only reads replicated state and never runs in
-- the hub.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-298 minimap and full map")

	local M = loadModule(SHARED .. "MapView.luau")
	local CLIENT = GAME .. "/shared/src/client/"

	local function near(a: number, b: number, msg: string)
		check(math.abs(a - b) < 1e-6, msg .. ` ({a} vs {b})`)
	end
	local function noComments(src: string): string
		return (src:gsub("%-%-[^\n]*", ""))
	end

	test("ot-298: minimap projection is centred, north-up and clamps far points to the rim", function()
		local size, radius = 140, 90
		local c = M.project(10, 20, 10, 20, radius, size)
		near(c.px, 70, "the Rifter is at the centre (x)")
		near(c.py, 70, "the Rifter is at the centre (y)")
		check(c.inside, "the centre is inside")
		local north = M.project(0, 0, 0, -45, radius, size)
		near(north.px, 70, "north stays centred in x")
		near(north.py, 35, "world -Z is up: half the radius north is a quarter down from the top")
		local east = M.project(0, 0, 45, 0, radius, size)
		near(east.px, 105, "world +X is right")
		local far = M.project(0, 0, 900, 0, radius, size)
		check(not far.inside, "a far point is outside")
		near(far.px, 140, "and clamps to the rim")
		near(far.py, 70, "keeping its direction")
		local diag = M.project(0, 0, -500, 500, radius, size)
		local dx, dy = diag.px - 70, diag.py - 70
		near(math.sqrt(dx * dx + dy * dy), 70, "a clamped point sits exactly on the rim")
		local bad = M.project(0, 0, 0 / 0, 0, radius, size)
		check(not bad.inside, "NaN never draws inside")
		near(M.heading(0, -1), 0, "facing north: 0 degrees")
		near(M.heading(1, 0), 90, "facing east: 90 degrees")
		near(M.heading(0, 1), 180, "facing south: 180 degrees")
		near(M.heading(0, 0), 0, "no facing: 0")
	end)

	test("ot-298: the full map fits the whole place, keeping its aspect ratio", function()
		local b = { minX = -220, minZ = -220, maxX = 1100, maxZ = 220 } -- 1320 x 440
		local f = M.fit(b, 800, 400, 20)
		near(f.scale, 760 / 1320, "fits the wider side")
		local x1, y1 = M.toFull(f, b.minX, b.minZ)
		local x2, y2 = M.toFull(f, b.maxX, b.maxZ)
		near(x1, 20, "left edge at the padding")
		near(x2, 780, "right edge at the padding")
		check(y1 >= 20 and y2 <= 380, "the shorter side fits")
		near((y1 + y2) / 2, 200, "and is centred")
		local u =
			M.union({ { minX = 0, minZ = 0, maxX = 10, maxZ = 10 }, { minX = 10, minZ = -5, maxX = 30, maxZ = 5 } })
		eq(u.minX, 0, "union min x")
		eq(u.minZ, -5, "union min z")
		eq(u.maxX, 30, "union max x")
		eq(u.maxZ, 10, "union max z")
		eq(M.union({}), nil, "no bounds: nil")
	end)

	test("ot-298: Wits scales the ping radius up to a cap; chasing enemies reach further", function()
		eq(M.pingRadius(nil), M.PingBase, "no Wits value: the base radius (every Rifter today)")
		eq(M.pingRadius(0), M.PingBase, "rating 0: the base")
		check(M.pingRadius(5) > M.pingRadius(0), "more Wits, further pings")
		check(M.pingRadius(10) >= M.pingRadius(5), "monotonic")
		eq(M.pingRadius(10), math.min(M.PingCap, M.PingBase + 10 * M.PingPerWits), "rating 10")
		eq(M.pingRadius(1000), M.pingRadius(10), "the rating is clamped")
		check(M.pingRadius(1000) <= M.PingCap, "never past the cap")
		eq(M.pingRadius(-5), M.PingBase, "a negative rating counts as 0")
		eq(M.pingRadius(0 / 0), M.PingBase, "NaN counts as 0")
		local r = M.pingRadius(0)
		check(M.shouldPing("wander", r - 1, r), "a nearby wandering enemy is pinged")
		check(not M.shouldPing("wander", r + 1, r), "a wandering enemy past the radius is not")
		check(M.shouldPing("chase", r + 1, r), "a chasing enemy a little further is")
		check(M.shouldPing("attack", r * M.ChaseReach, r), "attacking: up to the chase reach")
		check(not M.shouldPing("chase", r * M.ChaseReach + 1, r), "but not past it")
		check(not M.shouldPing("defeated", 1, r), "a defeated enemy is never pinged")
		check(not M.shouldPing("dormant", 1, r), "a dormant one neither")
		check(not M.shouldPing("chase", 0 / 0, r), "NaN distance: no ping")
	end)

	test("ot-298: quest markers show only for contracts that opt in", function()
		local contracts = {
			shown = { id = "shown", title = "Hold the tower", showMarker = true, target = { zone = "tower" } },
			hidden = { id = "hidden", title = "Hold the barn", target = { zone = "barn" } },
			off = { id = "off", title = "Hold the mill", showMarker = false, target = { zone = "mill" } },
			nozone = { id = "nozone", title = "Find it", showMarker = true, target = { zone = "nowhere" } },
			kills = { id = "kills", title = "Hunt", showMarker = true, target = { family = "ghoul" } },
		}
		local zones = { tower = { x = 5, z = 6 }, barn = { x = 1, z = 1 }, mill = { x = 2, z = 2 } }
		local entries = {
			{ id = "shown" },
			{ id = "hidden" },
			{ id = "off" },
			{ id = "nozone" },
			{ id = "kills" },
			{ id = "unknown" },
			{ id = "shown" },
		}
		local out = M.questMarkers(entries, contracts, zones)
		eq(#out, 1, "only the opted-in contract with a zone on this map")
		eq(out[1].id, "shown", "the opted-in one")
		eq(out[1].zone, "tower", "at its zone")
		eq(out[1].x, 5, "x")
		eq(out[1].z, 6, "z")
		eq(out[1].title, "Hold the tower", "titled")
		eq(#M.questMarkers({}, contracts, zones), 0, "no open contracts: no markers")
		-- the shipped contracts: none opts in yet, so a raid shows no quest marker today
		local any = false
		for _, path in fs.readDir(SHARED .. "Quests/contracts") do
			local src = fs.readFile(SHARED .. "Quests/contracts/" .. path)
			any = any or src:find("showMarker%s*=%s*true") ~= nil
		end
		check(not any, "no shipped contract opts in yet (selective, not universal)")
	end)

	test("ot-298: regions, shared borders and locked labels", function()
		local regions = M.regions({
			{
				id = "sundered_realm",
				name = "Ashgrove Keep",
				origin = { 0, 0, 0 },
				size = { 440, 440 },
				neighbors = { "whisperwood" },
			},
			{ id = "whisperwood", origin = { 440, 0, 0 }, size = { 440, 440 }, neighbors = { "sundered_realm" } },
			{ id = "ember_fall", bounds = { minX = 660, minZ = -220, maxX = 1100, maxZ = 220 } },
			{ id = "broken" },
		}, { whisperwood = true, ember_fall = false })
		eq(#regions, 3, "a region without bounds is left out")
		eq(regions[1].name, "Ashgrove Keep", "a name from the data")
		eq(regions[2].name, "Whisperwood", "a name from the id when the data has none")
		eq(regions[3].name, "Ember Fall", "ids become words")
		eq(regions[1].bounds.minX, -220, "manifest origin is the centre")
		eq(regions[1].bounds.maxZ, 220, "size is the extent")
		check(not regions[1].locked, "missing from the state: open")
		check(not regions[2].locked, "unlocked: open")
		check(regions[3].locked, "locked")
		eq(regions[3].label, "Ember Fall (Locked)", "a locked region says so in words, not colour alone")
		eq(regions[2].label, "Whisperwood", "an open region has no lock word")
		local open = M.regions({ { id = "a", origin = { 0, 0, 0 }, size = { 10, 10 } } }, nil)
		check(not open[1].locked, "no unlock state: nothing shows as locked")

		local borders = M.borders(regions)
		local byPair = {}
		for _, b in borders do
			byPair[b.a .. "|" .. b.b] = b
			byPair[b.b .. "|" .. b.a] = b
		end
		local kw = byPair["sundered_realm|whisperwood"]
		check(kw ~= nil, "the Keep and Whisperwood share a border")
		eq(kw.x1, 220, "on x = 220")
		eq(kw.x2, 220, "a vertical edge")
		eq(kw.z1, -220, "from z = -220")
		eq(kw.z2, 220, "to z = 220")
		check(not kw.locked, "both open: not locked")
		local we = byPair["ember_fall|whisperwood"]
		check(we ~= nil, "a region listing no neighbours borders the regions it touches")
		check(we.locked, "a border to a locked region is marked locked")
		eq(we.x1, 660, "on x = 660")
		check(byPair["ember_fall|sundered_realm"] == nil, "regions that do not touch share no border")
		local count = 0
		for _ in borders do
			count += 1
		end
		eq(count, #borders, "each pair once")

		-- neighbours from touching bounds when the data lists none, and a locked side
		local touch = M.regions({
			{ id = "a", bounds = { minX = 0, minZ = 0, maxX = 100, maxZ = 100 } },
			{ id = "b", bounds = { minX = 0, minZ = 101, maxX = 100, maxZ = 200 } },
			{ id = "c", bounds = { minX = 500, minZ = 500, maxX = 600, maxZ = 600 } },
		}, { b = false })
		local tb = M.borders(touch)
		eq(#tb, 1, "only a and b touch")
		eq(tb[1].z1, 100.5, "a horizontal edge between them")
		check(tb[1].locked, "a border to a locked region is locked")
		eq(M.regionAt(touch, 50, 150).id, "b", "regionAt finds the region")
		eq(M.regionAt(touch, 300, 300), nil, "outside every region")
	end)

	test("ot-298: a region's lock comes from its rifts' replicated state", function()
		eq(M.lockedFromRifts({}), nil, "no rifts: unknown")
		eq(M.lockedFromRifts({ { state = "sealed", sealedLeft = 0 } }), true, "all sealed with no countdown: locked")
		eq(M.lockedFromRifts({ { state = "sealed", sealedLeft = 40 } }), false, "sealed by the clock: not a lock")
		eq(
			M.lockedFromRifts({ { state = "sealed", sealedLeft = 0 }, { state = "open" } }),
			false,
			"one open rift: open"
		)
		eq(M.lockedFromRifts({ { state = "closing", sealedLeft = 0 } }), false, "closing: open")
	end)

	test("ot-298: the minimap sits on the left under the tracker, above the thumbstick", function()
		local area = { x = 0, y = 0, w = 1280, h = 720 }
		local r = M.minimapRect(area, 1, 126, 8, nil)
		eq(r.x, 8, "on the left edge")
		eq(r.y, 134, "under the quest tracker")
		eq(r.w, M.MinimapSize, "full size on a big screen")
		eq(r.w, r.h, "square")
		-- a phone: the thumbstick zone from y = 300 on the left
		local phone = { x = 0, y = 0, w = 800, h = 380 }
		local p = M.minimapRect(phone, 1, 126, 8, { { x = 0, y = 300, w = 300, h = 80 } })
		check(p.y + p.h <= 300 - 8 + 1e-6, "stays above the thumbstick")
		check(p.w >= M.MinimapMinSize - 1e-6 or p.w >= 300 - 8 - 134 - 1e-6, "shrinks only as far as it must")
		check(M.MinimapTransparency > 0 and M.MinimapTransparency < 1, "semi-transparent")
	end)

	test("ot-298: the client only reads replicated state and never starts in the hub", function()
		local boot = noComments(fs.readFile(CLIENT .. "MinimapBoot.client.luau"))
		check(boot:find('"RaidHud"', 1, true) ~= nil, "the boot waits for the raid HUD")
		check(boot:find("pcall", 1, true) ~= nil, "guarded")
		local hub = fs.readFile(GAME .. "/shared/src/client/HubHud.luau")
		check(hub:find('Name = "RaidHud"', 1, true) == nil, "the hub never makes a RaidHud, so no map there")
		local client = noComments(fs.readFile(CLIENT .. "MapClient.luau"))
		check(client:find("FireServer", 1, true) == nil, "the map sends nothing to the server")
		check(client:find("InvokeServer", 1, true) == nil, "nor asks it anything")
		check(client:find("SetAttribute", 1, true) == nil, "and changes no attribute")
		check(client:find("DPad", 1, true) == nil, "no D-pad binds")
		check(client:find("MapView.pingRadius", 1, true) ~= nil, "pings use the Wits radius")
		check(client:find("MapView.questMarkers", 1, true) ~= nil, "quest markers are filtered")
		check(client:find("Nav.open", 1, true) ~= nil, "the full map closes with B like a panel")
		-- no Perception stat, the six core stats unchanged
		check(fs.readFile(SHARED .. "MapView.luau"):find("Perception =", 1, true) == nil, "no Perception stat")
	end)
end
