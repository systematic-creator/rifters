--!strict
return function(ctx: any)
	local src = ctx.GAME .. "/shared/src/"
	local ps = ctx.loadModule(src .. "shared/PlotState.luau")
	local renderer = ctx.loadModule(src .. "client/PlotRenderer.luau")
	local templates = ctx.loadModule(src .. "shared/PersonalRealmTemplates.luau")
	local function layout(text: string?)
		return templates.layout(ps, renderer.Palettes, text)
	end
	ctx.test("ot-188: missing state builds the starter cabin with only Stash", function()
		local plan = layout(nil)
		ctx.eq(plan.tier, 1, "tier")
		ctx.eq(plan.realm, ps.RealmOf[ps.DefaultTheme], "theme")
		local names: { [string]: boolean } = {}
		for _, b in plan.parts do
			names[b.name] = true
		end
		ctx.check(names.Stash and names.Roof and not names.Craft and not names.Pedestal, "starter modules")
	end)
	ctx.test("ot-188: all genre ids use their preview biome", function()
		for id, name in
			{
				horror = "Hollow Lane",
				western = "Rustline",
				postapoc = "Rustline",
				fantasy = "Lumenwild",
				cartoon = "Toonfield",
				scifi = "Neon Spire",
				cyberpunk = "Neon Spire",
			}
		do
			local plan = layout(ps.encode(ps.default(id)))
			ctx.eq(ps.RealmName[plan.realm], name, id)
			ctx.eq(plan.palette, renderer.Palettes[ps.RealmOf[id]], id)
			ctx.eq(plan.parts[1].color, plan.palette.ground, id)
		end
	end)
	ctx.test("ot-188: expanding clearings fit all modules and stay under 64 primitives", function()
		local previous = 0
		for tier = 1, 3 do
			local state = ps.maximal()
			state.pocketTier = tier
			local plan = layout(ps.encode(state))
			ctx.eq(plan.tier, tier, "tier")
			ctx.check(plan.size > previous, "growth")
			previous = plan.size
			ctx.eq(#plan.pedestals, 6, "anchors")
			local function inside(a: any)
				ctx.check(math.abs(a.x) + 3 <= plan.size / 2 and math.abs(a.z) + 3 <= plan.size / 2, "inside")
			end
			inside(plan.stations.stash)
			inside(plan.stations.craft)
			for _, a in plan.pedestals do
				inside(a)
			end
			local counts: { [string]: number } = {}
			for _, b in plan.parts do
				counts[b.name] = (counts[b.name] or 0) + 1
			end
			for _, name in
				{ "Stash", "Craft", "ReturnRift", "Trophy_" .. state.featured[1], "Trophy_" .. state.featured[2] }
			do
				ctx.eq(counts[name], 1, name)
			end
			ctx.eq(counts.Pedestal, 6, "pedestals")
			ctx.check(#plan.parts < 64, "phone and Xbox")
		end
	end)
	ctx.test("ot-188: local owner enters a distinct pocket and returns in front of the same anchor", function()
		local path = src .. "client/PersonalRealmClient.luau"
		local cf = ctx.roblox.CFrame
		local client = ctx.loadModule(path, { CFrame = cf })
		local anchor = cf.new(10, 4, 300) * cf.Angles(0, math.pi / 2, 0)
		ctx.eq(client.route(1, 42, 7, anchor), nil, "visitor")
		local route = client.route(1, 42, 42, anchor)
		ctx.check(
			route.origin.Y > 1000
				and (route.origin.Position - client.route(2, 42, 42, anchor).origin.Position).Magnitude > 500,
			"isolated"
		)
		ctx.check((route.home.Position - (anchor.Position - anchor.LookVector * 5)).Magnitude < 0.001, "landing")
		local code = ctx.fs.readFile(path)
		for _, word in { "LoadingScreen", "TeleportService", "FireServer", "InvokeServer" } do
			ctx.check(not string.find(code, word, 1, true), word)
		end
	end)
end
