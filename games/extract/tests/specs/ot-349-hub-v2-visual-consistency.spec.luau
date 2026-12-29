--!strict
return function(ctx: any)
	local env = table.clone(ctx.buildEnv)
	local server = ctx.GAME .. "/places/hub/src/server/"
	local districts = ctx.loadModule(ctx.SHARED .. "HubDistricts.luau", {
		script = { Parent = { MapList = "MapList" } },
		require = function()
			return ctx.MapList
		end,
		math = math,
		table = table,
		string = string,
	})
	local layout = ctx.loadModule(ctx.SHARED .. "HubLayout.luau")
	local config = { Hub = { LayoutV2 = false } }
	local modules: any = { Config = config, HubLayout = layout, HubDistricts = districts }
	local shared = {
		WaitForChild = function(_, name)
			return name
		end,
	}
	env.script = { Parent = shared }
	env.game = {
		GetService = function()
			return {
				WaitForChild = function()
					return shared
				end,
			}
		end,
	}
	env.typeof = function(value)
		return if value == shared then "Instance" else typeof(value)
	end
	env.require = function(name)
		return assert(modules[name], "missing " .. name)
	end
	local seams = ctx.loadModule(server .. "HubSeams.luau", env)
	modules.HubSeams = seams
	modules.HubTerrainShape = ctx.loadModule(ctx.SHARED .. "HubTerrainShape.luau")
	modules.FactionRegistry = {
		all = function()
			return ctx.factions
		end,
		get = function(id)
			for _, faction in ctx.factions do
				if faction.id == id then
					return faction
				end
			end
			return nil
		end,
	}
	local function load(name: string)
		return ctx.loadModule(server .. name .. ".luau", env)
	end
	local function finish(root: any, name: string, color: any, material: string)
		local part = assert(root:FindFirstChild(name, true), name)
		ctx.eq(part.Color, color, name .. " colour")
		ctx.eq(part.Material, env.Enum.Material[material], name .. " material")
	end
	local function effects(root: any, lights: number, transparent: number)
		local lit, faded = 0, 0
		for _, p in root:GetDescendants() do
			if p:IsA("Light") then
				lit += 1
			end
			if p:IsA("BasePart") and p.Transparency > 0 then
				faded += 1
			end
			ctx.check(not p:IsA("ParticleEmitter"), p.Name)
		end
		ctx.eq(lit, lights, root.Name .. " lights")
		ctx.eq(faded, transparent, root.Name .. " transparent")
	end
	local rgb = env.Color3.fromRGB
	ctx.test("OT-349: live island finishes and V2 camp palette", function()
		ctx.eq(ctx.Config.Hub.LayoutV2, false)
		for _, enabled in { false, true } do
			config.Hub.LayoutV2 = enabled
			env.workspace = env.Instance.new("Folder")
			local root = env.Instance.new("Folder")
			root.Name = "HubWorld"
			root.Parent = env.workspace
			local beacon = load("HubBeacon").build()
			local dressing = load("HubDressing").build(root)
			local booths = env.Instance.new("Folder")
			booths.Name = "Booths"
			load("FactionBooths").build(booths, ctx.factions)
			finish(booths, "Sign", rgb(20, 20, 24), "SmoothPlastic")
			local warm = rgb(255, 200, 140)
			finish(dressing, "Lamp", warm, "Neon")
			if not enabled then
				finish(beacon, "BottomStep", rgb(68, 68, 78), "Slate")
				finish(beacon, "UpperStep", rgb(95, 94, 111), "Slate")
				continue
			end
			finish(beacon, "RiftCrystal", rgb(164, 98, 255), "Neon")
			finish(dressing, "Coals", warm, "Neon")
			local wood, teal = rgb(118, 86, 60), rgb(64, 224, 204)
			local paths = seams.build(root)
			finish(paths, "BridgeDeck", wood, "WoodPlanks")
			finish(paths, "Glow1_1", teal, "Neon")
			finish(paths, "Staple1", rgb(72, 74, 80), "Metal")
			local tent = load("HubResearcher").build(root)
			finish(tent, "TemporaryWorkbench", wood, "WoodPlanks")
			finish(tent, "Fly", rgb(222, 196, 150), "Fabric")
			finish(tent, "Sample", teal, "Neon")
			local fog = rgb(83, 93, 114)
			local locked = load("HubLockedWedges").build(root)
			finish(locked, "FogBank", fog, "SmoothPlastic")
			local seeds = ctx.loadModule(ctx.SHARED .. "HubTornSpecs/landmarks.luau").seeds
			local markers = load("HubLandmarks").build(root, districts, seeds)
			finish(markers, "BeaconTip", fog, "SmoothPlastic")
			finish(markers, "Lamp", warm, "Neon")
			effects(paths, 0, 0)
			effects(tent, 0, 0)
			effects(markers, 0, 0)
			effects(beacon, 0, 1)
			effects(dressing, 0, 0)
			effects(booths, 9, 0)
			effects(locked, 0, 48) -- invisible blockers
		end
	end)
end
