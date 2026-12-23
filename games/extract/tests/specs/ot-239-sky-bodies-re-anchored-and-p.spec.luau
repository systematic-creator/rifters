--!strict
return function(ctx: any)
	local load, shared, eq, check = ctx.loadModule, ctx.SHARED, ctx.eq, ctx.check
	local client = ctx.GAME .. "/places/hub/src/client/"
	local spec = load(shared .. "HubCelestialSpec.luau")
	local districts = load(shared .. "HubDistricts.luau", {
		script = { Parent = { MapList = "MapList" } },
		require = function()
			return ctx.MapList
		end,
	})
	local deps = {
		HubDistricts = districts,
		LightingPresets = ctx.LightingPresets,
		VisualPresets = load(shared .. "VisualPresets.luau"),
	}
	local storage = {
		WaitForChild = function(_, name)
			return deps[name]
		end,
	}
	local zones = load(client .. "HubLightingZones.luau", {
		game = {
			GetService = function()
				return {
					WaitForChild = function()
						return storage
					end,
				}
			end,
		},
		require = function(value)
			return value
		end,
	})
	local function az(p)
		return spec.moonAzimuth({ p[1], p[2], p[3] - spec.Centre[3] })
	end
	ctx.test("OT-239: live Crown, district anchors and legacy orbits", function()
		local key = spec.keyDirection({ 1, 1, 0 })
		eq(spec.moonAzimuth(key), 90, "east")
		eq(spec.ringRotation(key, 350), 100, "signed wrap")
		local legacy = spec.place(key)
		eq(legacy.dust_moon, nil, "legacy pivot")
		eq(legacy.scrap_moon, nil, "legacy pivot")
		local spots = spec.place(key, districts.wedges)
		local moved = spec.place(spec.keyDirection(nil), districts.wedges)
		for i = 1, 3 do
			eq(spots.crown[1][i], legacy.crown[1][i], "moon direction")
		end
		for _, body in spec.bodies do
			if body.id == "crown" then
				continue
			end
			for i, p in spots[body.id] do
				local wedge = districts.forAngle(az(p))
				check(table.find(wedge.genreIds, body.world) ~= nil, body.id)
				eq(az(p), az(moved[body.id][i]), "fixed azimuth")
			end
		end
		check(az(spots.dust_moon[1]) ~= az(spots.scrap_moon[1]), "separate Rustline moons")
	end)
	ctx.test("OT-239: seven independent genre axes", function()
		local layout = {}
		for i, id in { "cartoon", "scifi", "cyberpunk", "horror", "postapoc", "western", "fantasy" } do
			layout[i] = { genreIds = { id }, axis = (i - 1) * 360 / 7 }
		end
		local spots = spec.place(spec.keyDirection(nil), layout)
		for id, index in { shattered = 4, scrap_moon = 5, dust_moon = 6 } do
			check(math.abs(az(spots[id][1]) - layout[index].axis) < 0.001, id)
		end
		eq(#spots.aurora, 3, "band")
	end)
	ctx.test("OT-239: shared camera ring and lifted hub_void fill", function()
		local v = ctx.roblox.Vector3.new
		local centre = v(0, 0, 15)
		eq(zones.forPoint, districts.forPoint, "ambience hook")
		for _, r in { 0, 59, 141 } do
			eq(zones.forPoint(v(0, 80, 15 - r), centre), nil, "neutral")
		end
		for _, r in { 60, 140 } do
			eq(zones.forPoint(v(0, 80, 15 - r), centre).id, "cartoon", "inclusive")
		end
		local neutral = zones.target(nil)
		local base = ctx.LightingPresets.hub_void
		eq(zones.BlendSeconds, 1.5, "transition")
		check(neutral.Brightness > base.Brightness, "lifted floor")
		for i = 1, 3 do
			eq(neutral.Ambient[i], base.Ambient[i], "camp")
		end
		for _, id in { "cartoon", "scifi", "cyberpunk", "horror", "postapoc", "western", "fantasy" } do
			local t = zones.target(id)
			check(t.Brightness >= zones.BrightnessFloor, id)
			for _, field in { "Ambient", "OutdoorAmbient", "ColorShift_Top", "ColorShift_Bottom", "FogColor", "Color" } do
				check(table.concat(t[field], ",") ~= table.concat(neutral[field], ","), field)
				for _, n in t[field] do
					check(n >= 0 and n <= 255, "RGB")
				end
			end
		end
	end)
	ctx.test("OT-239: rollout and client cost", function()
		eq(load(shared .. "Config.luau").Hub.LayoutV2, false, "default legacy")
		local fx = ctx.fs.readFile(client .. "HubCelestialFx.luau")
		for _, token in
			{
				"if Config.Hub.LayoutV2 then",
				'body.placement == "orbit" and not wedges',
				"if wedges then",
				'WaitForChild("HubLightingZones")',
			}
		do
			check(fx:find(token, 1, true) ~= nil, token)
		end
		for _, src in { fx, ctx.fs.readFile(client .. "HubLightingZones.luau") } do
			for _, token in { "PointLight", "SpotLight", "SurfaceLight", "RenderStepped", "Heartbeat", "rbxassetid://" } do
				check(not src:find(token, 1, true), token)
			end
		end
	end)
end
