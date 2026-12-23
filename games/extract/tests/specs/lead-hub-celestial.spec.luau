-- Tests: the hub's celestial bodies and the lighting they set (Game Bible rev 12, owner t103u)
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local LightingPresets = _ExtractTestCtx.LightingPresets
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	local Spec = loadModule(SHARED .. "HubCelestialSpec.luau")
	local VisualPresets = loadModule(SHARED .. "VisualPresets.luau")
	local CLIENT = GAME .. "/places/hub/src/client/"

	local function dist(a: { number }, b: { number }): number
		local dx, dy, dz = a[1] - b[1], a[2] - b[2], a[3] - b[3]
		return math.sqrt(dx * dx + dy * dy + dz * dz)
	end
	local function elevation(p: { number }): number
		local c = Spec.Centre
		local h = math.sqrt((p[1] - c[1]) ^ 2 + (p[3] - c[3]) ^ 2)
		return math.deg(math.atan2(p[2] - c[2], h))
	end
	-- Key directions to sweep: every 30 degrees of azimuth, elevations from the minimum to 85.
	local function keys(): { { number } }
		local out = {}
		for az = 0, 330, 30 do
			for el = Spec.MinKeyElevation, 85, 10 do
				local a, e = math.rad(az), math.rad(el)
				table.insert(out, { math.cos(e) * math.cos(a), math.sin(e), math.cos(e) * math.sin(a) })
			end
		end
		return out
	end

	test("hub celestial: one body per world, one key light, rim and fill", function()
		local worlds, roles = {}, {}
		for _, body in Spec.bodies do
			check(worlds[body.world] == nil, body.id .. ": one body per world")
			worlds[body.world] = body.id
			roles[body.role] = (roles[body.role] or 0) + 1
			check(type(body.title) == "string" and #body.title > 0, body.id .. ": has a title")
		end
		for _, world in { "fantasy", "horror", "cartoon", "western", "postapoc" } do
			check(worlds[world] ~= nil, world .. " has a body in the void")
		end
		eq(roles.key, 1, "exactly one key body")
		eq(roles.rim, 1, "one rim body")
		eq(roles.fill, 1, "one fill body")
		eq(Spec.body("crown").placement, "key", "the Crown sits on the key direction")
		eq(Spec.body("crown").world, "fantasy", "the ringed planet is high fantasy")
	end)

	test("hub celestial: budget is small, opaque, lightless and asset-free", function()
		local parts, emitters, neon = 0, 0, 0
		local materials = {}
		for _, m in roblox.Enum.Material:GetEnumItems() do
			materials[m.Name] = true
		end
		for _, p in Spec.allParts() do
			parts += 1
			emitters += if p.emitter then 1 else 0
			neon += if p.material == "Neon" then 1 else 0
			check(materials[p.material] == true, p.name .. ": a real material")
			check(p.material ~= "Glass" and p.material ~= "ForceField", p.name .. ": not see-through")
			check(p.transparency == nil or p.transparency == 1, p.name .. ": opaque or an invisible anchor")
			check(p.material ~= "SmoothPlastic" or p.transparency == 1, p.name .. ": no visible SmoothPlastic")
			check(p.shape == "Block" or p.shape == "Ball" or p.shape == "Cylinder", p.name .. ": primitive shape")
			check((p :: any).glow == nil, p.name .. ": no lights")
			for i = 1, 3 do
				check(p.size[i] > 0 and p.size[i] <= 2048, p.name .. ": size within Roblox limits")
			end
		end
		check(parts <= Spec.MaxParts and Spec.MaxParts <= 50, "at most 50 parts (" .. parts .. ")")
		check(emitters <= Spec.MaxEmitters and Spec.MaxEmitters == 1, "one emitter at most")
		check(neon <= 32, "Neon only on the glowing bodies (" .. neon .. ")")
		check(Spec.DebrisDust.rate <= 15 and Spec.DebrisDust.lifetime <= 4, "ambient particle limits")
		for _, file in { SHARED .. "HubCelestialSpec.luau", CLIENT .. "HubCelestialFx.luau" } do
			local src = string.lower(fs.readFile(file))
			check(not string.find(src, "rbxassetid", 1, true), file .. ": no asset ids")
			check(not string.find(src, "http", 1, true), file .. ": no URLs")
			check(not string.find(src, "pointlight", 1, true), file .. ": no lights")
			check(not string.find(src, "spotlight", 1, true), file .. ": no lights")
		end
	end)

	test("hub celestial: the Crown's rings close and its belts show on the globe", function()
		local crown = Spec.body("crown")
		local byRing: { [string]: { any } } = {}
		local globe
		for _, p in crown.parts do
			local ring = string.match(p.name, "^(%a+Ring)%d+$")
			if ring then
				byRing[ring] = byRing[ring] or {}
				table.insert(byRing[ring], p)
			elseif p.name == "Globe" then
				globe = p
			end
		end
		check(globe ~= nil and crown.parts[1] == globe, "the globe is the root part")
		local R = globe.size[1] / 2
		local rings = 0
		for name, segments in byRing do
			rings += 1
			local n = #segments
			local r = math.sqrt(segments[1].pos[1] ^ 2 + segments[1].pos[3] ^ 2)
			local chord = 2 * r * math.tan(math.pi / n)
			for _, s in segments do
				check(s.size[1] >= chord, name .. ": segments overlap (no gaps)")
				check(r - s.size[3] / 2 > R, name .. ": clear of the globe")
				check(r + s.size[3] / 2 <= crown.radius, name .. ": inside the bounding radius")
			end
		end
		eq(rings, 2, "two rings")
		for _, p in crown.parts do
			if string.sub(p.name, 1, 4) == "Belt" then
				local y = p.pos[2]
				check(p.size[2] / 2 > math.sqrt(R * R - y * y), p.name .. ": proud of the surface")
				check(p.size[2] / 2 < R + 2, p.name .. ": hugs the globe")
			end
		end
	end)

	test("hub celestial: the Crown hides the moon (also the evolved 1.5x moon) and reads big", function()
		local crown = Spec.body("crown")
		local R = crown.parts[1].size[1] / 2
		local size = Spec.angularSize(R, crown.distance)
		check(size >= Spec.MoonAngularSize * Spec.EvolvedMoonScale + 1, "covers the evolved moon: " .. size)
		check(size <= 30, "not overwhelming: " .. size)
		check(Spec.angularSize(crown.radius, crown.distance) >= 30, "rings span a big slice of sky")
		-- the evolved hub really scales the moon by this factor
		local evolved = fs.readFile(CLIENT .. "HubEvolvedFx.luau")
		check(
			string.find(evolved, "MOON_SCALE = " .. tostring(Spec.EvolvedMoonScale), 1, true) ~= nil,
			"evolved moon scale matches"
		)
	end)

	test("hub celestial: placement follows the key light and stays clear of everything", function()
		local crown, shattered = Spec.body("crown"), Spec.body("shattered")
		for _, key in keys() do
			local spots = Spec.place(key)
			local c = Spec.Centre
			local at = spots.crown[1]
			-- the Crown is exactly on the key direction
			for i = 1, 3 do
				check(math.abs((at[i] - c[i]) / crown.distance - key[i]) < 1e-6, "Crown on the key direction")
			end
			local moon = spots.shattered[1]
			check(math.abs(elevation(moon) - shattered.elevation) < 1e-6, "Shattered Moon elevation")
			-- opposite azimuth: horizontal directions point away from each other
			local dot = (at[1] - c[1]) * (moon[1] - c[1]) + (at[3] - c[3]) * (moon[3] - c[3])
			check(dot <= 1e-6, "rim body opposite the key")
			check(dist(at, moon) > crown.radius + shattered.radius, "Crown and Shattered Moon never overlap")
			for _, p in spots.aurora do
				check(elevation(p) >= 15, "aurora above the horizon")
				check(dist(p, at) > crown.radius, "aurora clear of the Crown")
			end
			for _, body in Spec.bodies do
				if body.placement == "orbit" then
					for angle = 0, 355, 5 do
						local p = Spec.orbitPoint(body, angle)
						check(dist(p, at) > crown.radius + body.radius + 20, body.id .. " never hits the Crown")
						check(
							dist(p, moon) > shattered.radius + body.radius + 20,
							body.id .. " never hits the Shattered Moon"
						)
					end
				end
			end
		end
		-- low or missing moon: the fallback key, which is itself high enough
		local fb = Spec.keyDirection(nil)
		check(math.deg(math.asin(fb[2])) >= Spec.MinKeyElevation, "fallback key above the minimum")
		local low = Spec.keyDirection({ 1, 0.05, 0 })
		eq(low[2], fb[2], "a moon on the horizon falls back")
		local live = Spec.keyDirection({ 0, 2, 0 })
		eq(live[2], 1, "a live moon direction is normalised and used")
	end)

	test("hub celestial: orbiting moons stay in the sky, above the islands and slow", function()
		local orbits = 0
		for _, body in Spec.bodies do
			if body.spinSeconds then
				check(body.spinSeconds >= Spec.MinPeriodSeconds, body.id .. ": slow spin")
			end
			if body.placement == "orbit" then
				orbits += 1
				check(body.orbit.seconds >= Spec.MinPeriodSeconds, body.id .. ": slow orbit")
				for angle = 0, 355, 5 do
					local p = Spec.orbitPoint(body, angle)
					check(p[2] >= 150, body.id .. ": well above the islands (" .. p[2] .. ")")
					check(elevation(p) >= 15, body.id .. ": in the sky, not on the horizon")
					-- the Homestead Isle reaches about 490 studs from the centre
					check(dist(p, Spec.Centre) >= 380, body.id .. ": beyond the camp")
				end
				-- the orbit maths starts where the client puts the moon at angle 0
				local o = body.orbit
				local a, t = math.rad(o.phase), math.rad(o.tilt)
				local z = -o.radius * math.sin(a)
				local p0 = Spec.orbitPoint(body, 0)
				check(math.abs(p0[2] - Spec.Centre[2] - (o.height * math.cos(t) - z * math.sin(t))) < 1e-6, "tilt")
			end
		end
		eq(orbits, #Spec.pivots, "one pivot per orbiting moon")
		eq(orbits, 2, "two small moons")
	end)

	test("hub celestial: hub_void lighting takes its key and rim from the bodies", function()
		local v = VisualPresets.hub_void.lighting
		eq(table.concat(v.ColorShift_Top, ","), table.concat(Spec.KeyColor, ","), "key colour is the Crown's")
		eq(table.concat(v.ColorShift_Bottom, ","), table.concat(Spec.RimColor, ","), "rim colour is the rift teal")
		-- warm key: red channel strongest; cool rim: blue channel strongest
		check(Spec.KeyColor[1] > Spec.KeyColor[3], "the key is warm")
		check(Spec.RimColor[3] > Spec.RimColor[1], "the rim is cool")
		local p = LightingPresets.hub_void
		-- the moon is the light source, so the hub stays at night
		check(p.ClockTime < 6 or p.ClockTime > 18, "night: the moon is the key light")
		-- the fill is lifted from the old values (the hub must not get darker)
		local old = { { 70, 78, 120 }, { 95, 110, 160 } }
		for i, field in { "Ambient", "OutdoorAmbient" } do
			local sum, was = 0, 0
			for k = 1, 3 do
				sum += p[field][k]
				was += old[i][k]
				check(p[field][k] <= 200, field .. ": still a night fill")
			end
			check(sum > was, field .. " is brighter than before")
		end
		check(p.ExposureCompensation >= 0.25, "exposure not lowered")
	end)

	test("hub celestial: built on the client only, no per-frame work, quality gated", function()
		local src = fs.readFile(CLIENT .. "HubCelestialFx.luau")
		check(string.find(src, "Lighting:GetMoonDirection()", 1, true) ~= nil, "placed on the live moon direction")
		check(
			string.find(src, 'GetPropertyChangedSignal("ClockTime")', 1, true) ~= nil,
			"re-placed when the clock changes"
		)
		for _, banned in { "RenderStepped", "Heartbeat", "BindToRenderStep", "Stepped", "while true" } do
			check(not string.find(src, banned, 1, true), "no per-frame loop: " .. banned)
		end
		check(string.find(src, "TweenService:Create", 1, true) ~= nil, "motion is tweens")
		check(string.find(src, "SavedQualityLevel", 1, true) ~= nil, "quality gated")
		check(string.find(src, "Players.LocalPlayer", 1, true) ~= nil, "client module")
		local main = fs.readFile(CLIENT .. "Main.client.luau")
		check(string.find(main, 'extra("HubCelestialFx"', 1, true) ~= nil, "started as a cosmetic extra")
		-- nothing on the server builds or moves them
		for _, file in fs.readDir(GAME .. "/places/hub/src/server") do
			local s = fs.readFile(GAME .. "/places/hub/src/server/" .. file)
			check(not string.find(s, "HubCelestial", 1, true), file .. ": no server celestial work")
		end
		-- the hub budget counts them
		local budget = fs.readFile(GAME .. "/tools/hub_budget.luau")
		check(string.find(budget, "HubCelestialSpec.luau", 1, true) ~= nil, "hub_budget measures the bodies")
	end)
end
