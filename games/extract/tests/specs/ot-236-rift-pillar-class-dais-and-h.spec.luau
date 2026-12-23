--!strict
return function(ctx: any)
	local function build(enabled: boolean)
		local load = ctx.loadModule
		local layout = load(ctx.SHARED .. "HubLayout.luau")
		local factions = {}
		for _, bridge in layout.Bridges do
			table.insert(factions, load(ctx.SHARED .. "Factions/" .. bridge.faction .. ".luau"))
		end
		local deps: any = {
			Config = { Hub = { LayoutV2 = enabled } },
			HubLayout = layout,
			HubTerrainShape = load(ctx.SHARED .. "HubTerrainShape.luau"),
			FactionRegistry = {
				all = function()
					return factions
				end,
				get = function(id)
					for _, f in factions do
						if f.id == id then
							return f
						end
					end
					return nil
				end,
			},
		}
		local env = table.clone(ctx.buildEnv)
		env.workspace = ctx.roblox.Instance.new("Folder")
		local root = ctx.roblox.Instance.new("Folder")
		root.Name, root.Parent = "HubWorld", env.workspace
		local social = ctx.roblox.Instance.new("Folder")
		social.Name, social.Parent = "SocialArea", root
		local shared = {
			WaitForChild = function(_, key)
				return key
			end,
		}
		env.game = {
			GetService = function()
				return {
					WaitForChild = function()
						return shared
					end,
				}
			end,
		}
		env.require = function(key)
			return deps[key]
		end
		local dir = ctx.GAME .. "/places/hub/src/server/"
		local beacon = load(dir .. "HubBeacon.luau", env)
		local dressing = load(dir .. "HubDressing.luau", env)
		local model = beacon.build()
		ctx.eq(beacon.build(), model, "one beacon")
		local folder = dressing.build(root)
		ctx.eq(dressing.build(root), folder, "one courtyard")
		return root, model, folder, factions
	end
	ctx.test("H6 keeps the north Beacon and social area with V2 off", function()
		local root, b, d = build(false)
		ctx.eq(b.RitualRing.CFrame.Position.Z, -105, "north")
		ctx.check(root:FindFirstChild("SocialArea") ~= nil, "legacy courtyard")
		ctx.check(not d:FindFirstChild("ClassDais") and not d:FindFirstChild("Hearth"), "no V2 props")
	end)
	ctx.test("H6 anchors Convergence, class stones and outer hearth in V2", function()
		local root, b, d, factions = build(true)
		ctx.check(not root:FindFirstChild("SocialArea"), "old courtyard retired")
		ctx.eq(b.PrimaryPart, b.RiftPillar, "prompt anchor")
		ctx.eq(b.RitualRing.CFrame.Position.Z, 0, "central ritual")
		ctx.eq(b.RitualRing.Size.Y, 24, "ritual diameter")
		ctx.check(b.CrystalTip.CFrame.Position.Y + 1.3 <= 26, "height")
		for _, f in factions do
			local mark = b:FindFirstChild("Pillar_" .. f.id)
			ctx.eq(mark:GetAttribute("FactionId"), f.id, "state key")
			ctx.eq(mark:GetAttribute("Lit"), false, "starts dark")
		end
		ctx.eq(d.ClassDais.PrimaryPart, d.ClassDais.DaisStone2, "south prompt stone")
		for i = 1, 3 do
			local p = d.ClassDais:FindFirstChild("DaisStone" .. i).CFrame.Position
			local r = math.sqrt(p.X ^ 2 + p.Z ^ 2)
			ctx.check(r >= 6 and r <= 13, "stone radius")
		end
		local p = d.Hearth.Coals.CFrame.Position
		ctx.check(p.Magnitude >= 38 and p.Magnitude <= 60, "outer camp")
	end)
end
