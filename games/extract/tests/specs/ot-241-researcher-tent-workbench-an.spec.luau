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
	local builder = ctx.loadModule(server .. "HubResearcher.luau", env)
	local root = env.Instance.new("Folder")
	ctx.test("ot-241: no tent or prompt in the live layout", function()
		ctx.eq(builder.build(root), nil)
		ctx.eq(#root:GetChildren(), 0)
	end)
	ctx.test("ot-241: tent and bench sit on the Rustline and Lumenwild pad", function()
		config.Hub.LayoutV2 = true
		local tent = builder.build(root)
		local pad: any = nil
		for _, seam in seams.build(root):GetChildren() do
			if seam:GetAttribute("Pad") == "researcher" then
				ctx.check(string.find(seam.Name, "western") and string.find(seam.Name, "fantasy"), "wrong seam")
				pad = seam.Pad
			end
		end
		local function flat(p)
			return env.Vector3.new(p.X, 0, p.Z)
		end
		local center = flat(tent.Ridge.CFrame.Position)
		ctx.check((center - flat(pad.CFrame.Position)).Magnitude < 0.01, "off pad")
		ctx.check(
			math.abs((center - env.Vector3.new(layout.Plaza.x, 0, layout.Plaza.z)).Magnitude - 75) < 1,
			"wrong radius"
		)
		local bench = tent.TemporaryWorkbench.CFrame.Position
		ctx.check(math.abs((flat(bench) - center).Magnitude - 4) < 0.01, "bench distance")
		ctx.check(math.abs(bench.Y - 2.75 - pad.CFrame.Position.Y - pad.Size.X / 2) < 0.01, "bench height")
		local parts, neon = 0, 0
		for _, item in tent:GetDescendants() do
			ctx.check(not item:IsA("Light") and not item:IsA("ParticleEmitter"), item.Name)
			if item:IsA("BasePart") then
				parts += 1
				ctx.check(item.Anchored and item.ClassName == "Part" and item.Transparency == 0, item.Name)
				if item.Material == env.Enum.Material.Neon then
					neon += 1
				end
			end
		end
		ctx.check(parts > 0 and parts <= 60 and neon <= 4, "H11 budget")
		ctx.eq(tent.Hood.ResearcherTalk.ActionText, "Talk")
	end)
	ctx.test("ot-241: Researcher only greets the player and guide stays off", function()
		local hud = ctx.fs.readFile(ctx.GAME .. "/shared/src/client/HubHud.luau")
		ctx.check(
			hud:find("if Config.Hub.LayoutV2 then", 1, true)
				and hud:find('prompt.Name == "ResearcherTalk"', 1, true)
				and hud:find('showMessage("Researcher: Come back soon.")', 1, true),
			"missing V2 greeting"
		)
		ctx.check(hud:find("HubHud.ResearcherGuideEnabled = false", 1, true), "guide must stay off")
	end)
end
