--!strict
return function(ctx)
	local test, eq = ctx.test, ctx.eq
	local grants = ctx.loadModule(ctx.SHARED .. "FreePremiumGrants.luau")
	local deps = {
		PremiumCatalog = ctx.loadModule(ctx.SHARED .. "PremiumCatalog.luau"),
		PremiumCosmetics = ctx.loadModule(ctx.SHARED .. "PremiumCosmetics.luau"),
		FreePremiumGrants = grants,
	}
	local shop = ctx.loadModule(ctx.SHARED .. "PremiumShopModel.luau", {
		script = { Parent = deps },
		require = function(module)
			return module
		end,
	})
	local hub = {
		requested = true,
		inHub = true,
		completedSessions = 1,
		inRaid = false,
		deathScreen = false,
		failureScreen = false,
	}
	local now = 1798416000
	local rewards = grants.view(grants.default(), now, {})
	local beam = "cosmetic_glasswing_beam"
	local cloth = "resource_booster_1"

	test("Shop only opens on request after a completed session in the hub", function()
		local calls = 0
		for field, value in
			{
				requested = false,
				inHub = false,
				completedSessions = 0,
				inRaid = true,
				deathScreen = true,
				failureScreen = true,
			}
		do
			local blocked = table.clone(hub)
			blocked[field] = value
			eq(
				shop.open(blocked, rewards, {
					enabledByKey = { [beam] = true },
					priceFor = function()
						calls += 1
						return 71
					end,
				}),
				nil,
				field
			)
		end
		eq(calls, 0, "blocked opens never request prices")
	end)

	test("Free Rewards and Restore Purchases stay reachable with paid flags off", function()
		local calls = 0
		local view = shop.open(hub, rewards, {
			enabledByKey = { [beam] = false, [cloth] = false },
			priceFor = function()
				calls += 1
				return 71
			end,
		})
		eq(calls, 0, "disabled prices")
		eq(#view.tabs, 1, "no paid tabs")
		local free = view.tabs[1]
		eq(#free.offers, 0, "no paid offers")
		eq(free.label, "Free Rewards", "tab")
		eq(free.rewards[1].key, "xp_booster_1", "weekly XP")
		eq(free.rewards[2].key, cloth, "weekly Cloth")
		eq(free.rewards[3].kind, "cosmetic", "monthly")
		eq(view.initialFocus, "claim_xp_booster", "first available claim")
		eq(free.focusOrder[2], "claim_resource_booster", "second claim")
		eq(view.restore.label, "Restore Purchases", "restore")
		eq(view.navigation.phone.minTarget, 44, "phone")
		eq(view.navigation.xbox.nextTab, "RB", "Xbox")
	end)

	test("Claimed and all-owned rewards drop out of focus", function()
		local week = grants.weekOf(now)
		local state = { xpWeek = week, resourceWeek = week, cosmeticMonth = -1 }
		local view = shop.open(hub, grants.view(state, now, { "free_a" }, { "free_a" }))
		local free = view.tabs[1]
		eq(view.statusLabels[free.rewards[3].status], "All rotation cosmetics owned", "rotation")
		eq(view.initialFocus, view.restore.id, "restore fallback")
		eq(#view.tabs, 1, "default off")
	end)

	test("Only enabled offers with live prices and complete previews can be inspected", function()
		local calls = {}
		local paid = {
			enabledByKey = { [beam] = true, [cloth] = true, resource_booster_2 = true },
			priceFor = function(key)
				table.insert(calls, key)
				return if key == beam then 73 else 61
			end,
			boundCloth = 4,
			clothRecipes = { "Test recipe A", "Test recipe B" },
		}
		local view = shop.open(hub, rewards, paid)
		eq(#calls, 2, "only eligible products")
		eq(calls[1], beam, "catalog key")
		local cosmetic = view.tabs[2].offers[1]
		eq(cosmetic.priceRobux, 73, "live pass price")
		eq(cosmetic.action, "inspect", "no direct prompt")
		ctx.check(string.find(cosmetic.contents, "flashlight") ~= nil, "fixed appearance")
		local resource = view.tabs[3].offers[1]
		eq(resource.priceRobux, 61, "live booster price")
		ctx.check(string.find(resource.contents, "4 bound Cloth") ~= nil, "fixed Cloth amount")
		eq(resource.recipes[2], "Test recipe B", "full recipe list")
		paid.clothRecipes = {}
		eq(#shop.open(hub, rewards, paid).tabs, 2, "missing recipes hide boosters")
		paid.priceFor = function()
			error("offline")
		end
		eq(#shop.open(hub, rewards, paid).tabs, 1, "no fallback price")
	end)
end
