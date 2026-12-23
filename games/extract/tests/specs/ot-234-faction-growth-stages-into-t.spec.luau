--!strict
return function(ctx: any)
	local Instance = require("@lune/roblox").Instance
	local stages = ctx.loadModule(ctx.SHARED .. "HubStages.luau", {
		script = { Parent = { Faction = ctx.loadModule(ctx.SHARED .. "Faction.luau") } },
		require = function(module)
			return module
		end,
	})
	local horror = ctx.loadModule(ctx.SHARED .. "Factions/horror.luau")
	local factions = { horror, { id = "fusion", status = "open" }, { id = "secret", hidden = true, status = "open" } }

	ctx.test("Hidden standings cannot supply or block Convergence ranks", function()
		local rows = stages.compute(factions, {}, 0)
		ctx.eq(#rows, 1)
		rows[1].stage = 4
		table.insert(rows, { id = "fusion", open = true, stage = 5 })
		table.insert(rows, { id = "secret", hidden = true, open = true, stage = 1 })
		local config = { EvolutionStage = 4, MinOpenFactions = 2 }
		ctx.eq(stages.evolutionReady(rows, config), false)
		config.MinOpenFactions = 1
		local ready, missing = stages.evolutionReady(rows, config)
		ctx.eq(ready, true)
		ctx.eq(#missing, 0)
	end)

	for _, v2 in { false, true } do
		local destination = if v2 then "Districts" else "Islands"
		ctx.test("HubStageService writes highest present CP to " .. destination, function()
			local world = Instance.new("Folder")
			local root = Instance.new("Folder")
			root.Name = "HubWorld"
			root.Parent = world
			local config = table.clone(ctx.Config.Hub)
			config.LayoutV2 = v2
			config.MinOpenFactions = 1
			local modules = {
				Config = { Hub = config },
				HubStages = stages,
				FactionRegistry = {
					all = function()
						return factions
					end,
				},
				ProfileStore = {
					get = function(player)
						return { factions = { horror = { cpTotal = player.cp }, fusion = { cpTotal = 999999 } } }
					end,
				},
			}
			local services = {
				GetPlayers = function()
					return {
						{ UserId = 1, DisplayName = "Lead", cp = horror.tiers[5].cp },
						{ UserId = 2, DisplayName = "New", cp = 0 },
					}
				end,
				WaitForChild = function(self, name)
					return modules[name] or self
				end,
			}
			local service = ctx.loadModule(ctx.GAME .. "/places/hub/src/server/HubStageService.luau", {
				game = {
					GetService = function()
						return services
					end,
				},
				workspace = world,
				Instance = Instance,
				require = function(module)
					return module
				end,
				task = {
					defer = function(callback)
						callback()
					end,
				},
			})
			service.refresh()
			local container = root:FindFirstChild(destination)
			ctx.eq(#root:GetChildren(), 1)
			ctx.eq(#container:GetChildren(), 1)
			local folder = container:FindFirstChild("horror")
			ctx.eq(folder:GetAttribute("Stage"), 5)
			ctx.eq(folder:GetAttribute("TopName"), "Lead")
			ctx.eq(folder:GetAttribute("Open"), true)
			ctx.eq(root:GetAttribute("ConvergenceReady"), true)
			ctx.eq(root:GetAttribute("MissingFactions"), "")
			world:Destroy()
		end)
	end
end
