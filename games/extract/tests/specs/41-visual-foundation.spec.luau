-- Tests: visual foundation
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local HubLayout = _ExtractTestCtx.HubLayout
	local HubShape = _ExtractTestCtx.HubShape
	local LightingPresets = _ExtractTestCtx.LightingPresets
	local SHARED = _ExtractTestCtx.SHARED
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local factions = _ExtractTestCtx.factions
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local luau = _ExtractTestCtx.luau
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	-- Visual foundation (docs/visual-direction.md) ------------------------------------------
	local VisualPresets = loadModule(SHARED .. "VisualPresets.luau")
	local VisualQuality =
		loadModule(SHARED .. "VisualQuality.luau", { math = math, table = table, type = type, tostring = tostring })

	test("visual presets: one per lighting preset, every value in range, sky ids recorded", function()
		local problems = VisualQuality.validateAll(VisualPresets, LightingPresets)
		check(#problems == 0, table.concat(problems, "; "))
		-- the hub keeps its atmosphere in HubSky; maps get an atmosphere
		eq(VisualPresets.hub_void.atmosphere, nil, "hub atmosphere stays in HubSky")
		local mapSky = { slasher_town = "night_fog", forest_cabin = "night_fog", dust_creek = "dusk" }
		for mapId, presetName in mapSky do
			local manifest = loadModule(GAME .. "/places/maps/" .. mapId .. "/src/map/Manifest.luau")
			eq(manifest.lighting, presetName, mapId .. " uses " .. presetName)
			local v = VisualPresets[presetName]
			check(
				v and v.atmosphere and v.post and v.post.colorCorrection and v.sky,
				mapId .. ": atmosphere, grade and sky"
			)
		end
		eq(VisualPresets.hub_void.sky.StarCount, 5000, "hub keeps Roblox stars")
		eq(VisualPresets.dusk.sky.SkyboxOrientation[2], 180, "dusk yaw lines the painted sun up with Lighting")
		-- night stays below the flashlight's ambient lift so the light still matters
		local lift = loadModule(SHARED .. "FlashlightRules.luau", { math = math, type = type }).AmbientLift
		for _, field in { "Ambient", "OutdoorAmbient" } do
			for i = 1, 3 do
				check(
					LightingPresets.night_fog[field][i] < lift[i],
					"night_fog " .. field .. " below the flashlight lift"
				)
			end
		end
	end)

	test("visual presets: the checker catches each kind of mistake", function()
		local function bad(p: any): boolean
			return #VisualQuality.problems("x", p) > 0
		end
		check(not bad(VisualPresets.night_fog), "night_fog is valid")
		check(bad({ lighting = { EnvironmentDiffuseScale = 2 } }), "diffuse scale")
		check(bad({ lighting = { Brightness = 1 } }), "base fields belong to LightingPresets")
		check(bad({ atmosphere = { Density = 0.3 } }), "incomplete atmosphere")
		check(bad({ post = { bloom = { Intensity = 3, Size = 24, Threshold = 1 } } }), "bloom too strong")
		check(bad({ post = { blur = { Size = 4 } } }), "unknown effect")
		check(
			bad({ post = { colorCorrection = { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = { 1, 2 } } } }),
			"tint"
		)
		check(bad({ sky = {} }), "an empty sky is incomplete")
		check(bad({ sky = { SkyboxBk = "nope" } }), "sky faces need rbxassetid")
		check(not bad({ sky = VisualPresets.night_fog.sky }), "night_fog sky is valid")
		local missing = VisualQuality.validateAll({ night_fog = VisualPresets.night_fog }, LightingPresets)
		check(#missing > 0, "a lighting preset without a visual preset")
	end)

	test("visual quality: phones never get depth of field and low tiers drop effects", function()
		eq(VisualQuality.tier(0, true), "medium", "phone on Automatic")
		eq(VisualQuality.tier(0, false), "high", "desktop on Automatic")
		eq(VisualQuality.tier(1, false), "minimal", "level 1")
		eq(VisualQuality.tier(3, true), "low", "level 3")
		eq(VisualQuality.tier(6, false), "medium", "level 6")
		eq(VisualQuality.tier(10, true), "medium", "phone at 10 still medium")
		eq(VisualQuality.tier(10, false), "high", "desktop at 10")
		for _, kind in VisualQuality.postKinds do
			check(not VisualQuality.enabled(kind, "minimal"), kind .. " off on minimal")
		end
		check(VisualQuality.enabled("colorCorrection", "low"), "grade on low")
		check(not VisualQuality.enabled("bloom", "low"), "bloom off on low")
		check(VisualQuality.enabled("bloom", "medium") and VisualQuality.enabled("sunRays", "medium"), "medium")
		check(not VisualQuality.enabled("depthOfField", "medium"), "no DOF on medium")
		check(VisualQuality.enabled("depthOfField", "high"), "DOF on high")
		check(not VisualQuality.enabled("blur", "high"), "unknown kinds are off")
	end)

	test("visual foundation: every place opts into realistic lighting in its project file", function()
		local serde = require("@lune/serde")
		for _, place in { "hub", "maps/slasher_town", "maps/forest_cabin", "maps/dust_creek" } do
			local project = serde.decode("json", fs.readFile(GAME .. "/places/" .. place .. "/default.project.json"))
			local lighting = project.tree.Lighting
			check(lighting and lighting["$className"] == "Lighting", place .. ": Lighting node")
			local props = lighting["$properties"]
			eq(props.LightingStyle, "Realistic", place .. ": LightingStyle")
			eq(props.Technology, "Future", place .. ": Technology")
			eq(
				props.PrioritizeLightingQuality,
				place ~= "hub",
				place .. ": lighting priority (hub keeps draw distance)"
			)
		end
	end)

	test("visual foundation: Atmosphere applies the visual layer once and tags the preset", function()
		local lighting = roblox.Instance.new("Folder")
		local terrain = roblox.Instance.new("Folder")
		local modules = {
			LightingPresets = LightingPresets,
			VisualPresets = VisualPresets,
			VisualQuality = VisualQuality,
		}
		local shared = {
			WaitForChild = function(_, name: string)
				return modules[name]
			end,
		}
		local env = table.clone(buildEnv)
		env.pcall = pcall
		env.game = {
			GetService = function(_, name: string)
				if name == "ReplicatedStorage" then
					return {
						WaitForChild = function()
							return shared
						end,
					}
				end
				return lighting
			end,
		}
		env.require = function(m: any)
			return m
		end
		local warned = {}
		env.warn = function(msg: string)
			table.insert(warned, msg)
		end
		env.script = { Parent = { SoundFx = { ambience = function() end } } }
		env.workspace = {
			FindFirstChildOfClass = function()
				return terrain
			end,
		}
		local Atmos = loadModule(GAME .. "/shared/src/server/Atmosphere.luau", env)
		-- Folders cannot take Lighting properties; the lighting section is skipped with a warning
		-- and the rest still applies.
		check(Atmos.applyVisual("night_fog", lighting, terrain), "night_fog applies")
		check(#warned > 0, "refused Lighting properties warn instead of failing")
		local air = lighting:FindFirstChildOfClass("Atmosphere")
		check(air ~= nil, "atmosphere created")
		check(math.abs(air.Density - VisualPresets.night_fog.atmosphere.Density) < 1e-4, "density from data")
		eq(lighting:GetAttribute("EX_VisualPreset"), "night_fog", "preset tagged for WorldFx")
		local sky = lighting:FindFirstChildOfClass("Sky")
		check(sky ~= nil, "sky created with the atmosphere")
		check(Atmos.applyVisual("dusk", lighting, terrain), "dusk applies")
		eq(#lighting:GetChildren(), 2, "atmosphere and sky reused, not duplicated")
		eq(lighting:FindFirstChildOfClass("Atmosphere"), air, "atmosphere reused")
		eq(lighting:FindFirstChildOfClass("Sky"), sky, "sky reused")
		check(terrain:FindFirstChildOfClass("Clouds") ~= nil, "dusk adds procedural clouds")
		eq(lighting:GetAttribute("EX_VisualPreset"), "dusk", "retagged")
		check(not Atmos.applyVisual("nope", lighting, terrain), "unknown preset refused")
		-- the hub preset adds no atmosphere of its own
		local hubLighting = roblox.Instance.new("Folder")
		check(Atmos.applyVisual("hub_void", hubLighting, terrain), "hub applies")
		eq(hubLighting:FindFirstChildOfClass("Atmosphere"), nil, "HubSky owns the hub atmosphere")
		lighting:Destroy()
		terrain:Destroy()
		hubLighting:Destroy()
	end)

	test("visual foundation: Atmosphere applies recorded sky faces and reuses the Sky", function()
		local lighting = roblox.Instance.new("Folder")
		local terrain = roblox.Instance.new("Folder")
		local modules = {
			LightingPresets = LightingPresets,
			VisualPresets = VisualPresets,
			VisualQuality = VisualQuality,
		}
		local shared = {
			WaitForChild = function(_, name: string)
				return modules[name]
			end,
		}
		local env = table.clone(buildEnv)
		env.pcall = pcall
		env.game = {
			GetService = function(_, name: string)
				if name == "ReplicatedStorage" then
					return {
						WaitForChild = function()
							return shared
						end,
					}
				end
				return lighting
			end,
		}
		env.require = function(m: any)
			return m
		end
		env.warn = function() end
		env.script = { Parent = { SoundFx = { ambience = function() end } } }
		env.workspace = {
			FindFirstChildOfClass = function()
				return terrain
			end,
		}
		local Atmos = loadModule(GAME .. "/shared/src/server/Atmosphere.luau", env)
		check(Atmos.applyVisual("night_fog", lighting, terrain), "night_fog applies")
		local sky = lighting:FindFirstChildOfClass("Sky")
		check(sky ~= nil, "sky created")
		eq(sky.SkyboxFt, VisualPresets.night_fog.sky.SkyboxFt, "night_fog front face")
		eq(sky.StarCount, 0, "raid skies hide extra Roblox stars")
		check(Atmos.applyVisual("dusk", lighting, terrain), "dusk applies")
		eq(lighting:FindFirstChildOfClass("Sky"), sky, "sky reused")
		eq(sky.SkyboxRt, VisualPresets.dusk.sky.SkyboxRt, "dusk right face")
		eq(sky.SkyboxOrientation, roblox.Vector3.new(0, 180, 0), "dusk sun yaw")
		local hubLighting = roblox.Instance.new("Folder")
		check(Atmos.applyVisual("hub_void", hubLighting, terrain), "hub applies")
		local hubSky = hubLighting:FindFirstChildOfClass("Sky")
		check(hubSky ~= nil, "hub sky created")
		eq(hubSky.SkyboxUp, VisualPresets.hub_void.sky.SkyboxUp, "hub up face")
		eq(hubSky.StarCount, 5000, "hub keeps Roblox stars")
		eq(hubSky.SunAngularSize, 0, "hub hides the sun disc")
		eq(hubSky.SkyboxOrientation, roblox.Vector3.new(0, 0, 0), "hub orientation reset")
		lighting:Destroy()
		terrain:Destroy()
		hubLighting:Destroy()
	end)

	test("visual foundation: post effects are client-only, guarded and started in every place", function()
		local fx = fs.readFile(GAME .. "/shared/src/client/WorldFx.luau")
		check(string.find(fx, "VisualQuality.enabled", 1, true) ~= nil, "tier gating")
		check(string.find(fx, "SavedQualityLevel", 1, true) ~= nil, "follows the graphics slider")
		for _, forbidden in { "rbxassetid", "http", "Heartbeat", "RenderStepped", "BindToRenderStep" } do
			check(not string.find(fx, forbidden, 1, true), "WorldFx: no " .. forbidden)
		end
		local hubMain = fs.readFile(GAME .. "/places/hub/src/client/Main.client.luau")
		check(string.find(hubMain, 'extra("WorldFx"', 1, true) ~= nil, "hub starts WorldFx as a guarded extra")
		for _, mapId in { "slasher_town", "forest_cabin", "dust_creek" } do
			local src = fs.readFile(GAME .. "/places/maps/" .. mapId .. "/src/client/Main.client.luau")
			local at = string.find(src, 'WaitForChild("WorldFx")', 1, true)
			local hud = string.find(src, "RaidHud.start()", 1, true)
			check(
				at and hud and hud < at and string.find(src, "pcall", 1, true),
				mapId .. ": WorldFx after the HUD, guarded"
			)
		end
		local sky = fs.readFile(GAME .. "/places/hub/src/client/HubSkyFx.luau")
		check(not string.find(sky, "ColorCorrectionEffect", 1, true), "one owner for the hub grade")
		local atmos = fs.readFile(GAME .. "/shared/src/server/Atmosphere.luau")
		check(not string.find(atmos, "BloomEffect", 1, true), "no post effect from the server")
	end)

	test("visual foundation: Dust Creek uses textured materials without changing its budget", function()
		local root = roblox.Instance.new("Folder")
		local build = loadModule(GAME .. "/places/maps/dust_creek/src/map/Build.luau", buildEnv)
		local manifest = loadModule(GAME .. "/places/maps/dust_creek/src/map/Manifest.luau")
		build(root, manifest)
		local counts: { [string]: number } = {}
		local parts = 0
		-- OT-144: count Dust Creek only; Rust Junction (Regions/rust_junction) has its own budget.
		local rustJunction = root:FindFirstChild("Regions")
		rustJunction = rustJunction and rustJunction:FindFirstChild("rust_junction")
		for _, part in root:GetDescendants() do
			if part:IsA("BasePart") and not (rustJunction and part:IsDescendantOf(rustJunction)) then
				parts += 1
				local name = part.Material.Name
				counts[name] = (counts[name] or 0) + 1
			end
		end
		check((counts.SmoothPlastic or 0) < parts * 0.2, "SmoothPlastic is no longer the default look")
		check((counts.Sand or 0) > 100 and (counts.WoodPlanks or 0) > 50, "sand ground and clapboard walls")
		check((counts.Rock or 0) + (counts.Sandstone or 0) > 10, "rock faces")
		eq(counts.Neon or 0, 10, "Neon unchanged (map budget)")
		root:Destroy()
	end)

	test("hub beacon streaming keeps exactly one persistent pillar per faction", function()
		local hubBudget = luau.load(fs.readFile(GAME .. "/tools/hub_budget.luau"))("module")
		local mockWorld = roblox.Instance.new("Folder")
		local root = roblox.Instance.new("Folder")
		root.Name = "HubWorld"
		root.Parent = mockWorld
		local islands, setAttribute = hubBudget.islandGeometry(mockWorld, factions)
		local beacons = assert(islands:FindFirstChild("Beacons"), "folder for separate beacon models")
		check(beacons:IsA("Folder"), "persistent models are not nested under an island model")
		eq(#beacons:GetChildren(), 7, "one holder per faction")
		eq(hubBudget.persistentParts(mockWorld), 7, "only pillars are persistent")
		for _, f in factions do
			local island = assert(islands:FindFirstChild(f.id), f.id)
			eq(island.ModelStreamingMode, roblox.Enum.ModelStreamingMode.Default, f.id .. " body streams normally")
			local holder = assert(beacons:FindFirstChild(f.id), f.id)
			eq(holder.ModelStreamingMode, roblox.Enum.ModelStreamingMode.Persistent, f.id .. " beacon stays loaded")
			eq(#holder:GetChildren(), 1, f.id .. " no unrelated geometry")
			local original = assert(holder:FindFirstChild("BeaconPillar"), f.id)
			eq(original.Size.Y, 20 + 12, f.id .. " stage 1 height")
			check(original:GetAttribute("GrowthReady"), f.id .. " retains growth marker")
			check(island:FindFirstChild("BeaconPillar", true) == nil, f.id .. " clear of island descendants")
			local offset = roblox.Vector3.new(20, 35, -10)
			local start = original.CFrame.Position
			local color = original.Color
			setAttribute(island, "EvolvedOffset", offset)
			eq(original.CFrame.Position, start + offset, f.id .. " beacon follows island evolution")
			setAttribute(island, "Stage", 3)
			local updated = assert(holder:FindFirstChild("BeaconPillar"), f.id)
			check(updated ~= original, f.id .. " pillar replaced")
			eq(#holder:GetChildren(), 1, f.id .. " pillar not duplicated")
			eq(updated.Size.Y, 20 + 12 * 3, f.id .. " stage 3 height")
			eq(updated.Color, color, f.id .. " stage rebuild keeps the faction color")
			eq(
				updated.CFrame.Position,
				start + offset + roblox.Vector3.new(0, 12, 0),
				f.id .. " stage rebuild keeps the evolution offset"
			)
		end
		eq(hubBudget.persistentParts(mockWorld), 7, "stage rebuild does not add persistent parts")
		mockWorld:Destroy()
	end)

	test("OT-094 evolved crown uses the separate beacon without a live socket", function()
		local crownEnv = table.clone(buildEnv)
		local sharedMock = {
			WaitForChild = function(_, key)
				return key
			end,
		}
		crownEnv.game = {
			GetService = function()
				return {
					WaitForChild = function()
						return sharedMock
					end,
				}
			end,
		}
		local crownDeps = { HubLayout = HubLayout, HubTerrainShape = HubShape }
		crownEnv.require = function(key)
			return crownDeps[key]
		end
		local evolved = loadModule(GAME .. "/places/hub/src/server/HubEvolved.luau", crownEnv)

		local mockWorld = roblox.Instance.new("Folder")
		local root = roblox.Instance.new("Folder")
		root.Name = "HubWorld"
		root.Parent = mockWorld
		local hubBudget = luau.load(fs.readFile(GAME .. "/tools/hub_budget.luau"))("module")
		local islands, setAttribute = hubBudget.islandGeometry(mockWorld, factions)
		local island = islands.western
		local pillar = islands.Beacons.western.BeaconPillar
		local up = roblox.Vector3.yAxis
		local initialTop = pillar.CFrame.Position + up * (pillar.Size.Y / 2 + 0.5)
		eq(evolved.crownTarget(island).Position, initialTop, "stage 1 crown sits on its beacon")

		local hq = roblox.Instance.new("Model")
		hq.Parent = island
		local socket = roblox.Instance.new("Part")
		socket.Name = "CrownSocket"
		socket.Size = roblox.Vector3.new(2, 4, 2)
		socket.CFrame = roblox.CFrame.new(4, 80, 8)
		socket.Parent = hq
		eq(evolved.crownTarget(island).Position, socket.CFrame.Position + up * 2, "live HQ socket wins")

		hq:SetAttribute("Dismantle", true)
		local offset = roblox.Vector3.new(5, -4, 9)
		-- Use the real Instance setter without dispatching the offline mock's signal.
		island:SetAttribute("EvolvedOffset", offset)
		eq(pillar.CFrame.Position + up * (pillar.Size.Y / 2 + 0.5), initialTop, "pillar has not moved yet")
		eq(evolved.crownTarget(island).Position, initialTop + offset, "crown anticipates the deferred pillar move")
		setAttribute(island, "Stage", 3)
		local rebuilt = islands.Beacons.western.BeaconPillar
		eq(
			evolved.crownTarget(island).Position,
			rebuilt.CFrame.Position + up * (rebuilt.Size.Y / 2 + 0.5),
			"crown follows a taller rebuilt pillar"
		)
		mockWorld:Destroy()
	end)

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.VisualPresets = VisualPresets
end
