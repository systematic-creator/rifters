--!strict
return function(ctx: any)
	local Faction = ctx.loadModule(ctx.SHARED .. "Faction.luau")
	local western = ctx.loadModule(ctx.SHARED .. "Factions/western.luau")
	local postapoc = ctx.loadModule(ctx.SHARED .. "Factions/postapoc.luau")
	local horror = ctx.loadModule(ctx.SHARED .. "Factions/horror.luau")
	local eq, check = ctx.eq, ctx.check

	local function profile(): any
		local p = ctx.Stash.defaultProfile(ctx.Config)
		p.factions.western = { cp = 8, cpTotal = 60, quests = { trail = { progress = 2, claimed = false } } }
		p.factions.postapoc = { cp = 12, cpTotal = 40, quests = { road = { progress = 3, claimed = true } } }
		return p
	end

	local function view(p: any, f: any): any
		return Faction.view(p, f, 0, ctx.ItemDb, ctx.MapList)
	end

	ctx.test("both Rust Lands views read one rank and two shops without changing saved progress", function()
		local p = profile()
		for _, f in { western, postapoc, western, postapoc } do
			local v = view(p, f)
			eq(v.cp, 20, "spendable")
			eq(v.cpTotal, 100, "lifetime")
			eq(v.tier, 2, "combined rank")
			eq(v.tierName, f.tiers[2].name, "rank name")
			eq(v.nextTierCp, 300, "next rank")
			eq(v.offers[1].id, f.shop[1].id, "local offers")
			eq(v.offers[1].locked, false, "combined unlock")
			eq(#v.shopLists, 2, "both shops")
			eq(v.shopLists[1].label, "Dust Creek Outfit", "western label")
			eq(v.shopLists[2].label, "Rust Caravan", "postapoc label")
			for i, shop in { western, postapoc } do
				eq(#v.shopLists[i].shop, #shop.shop, "complete list")
				for j, o in shop.shop do
					eq(v.shopLists[i].shop[j].id, o.id, "original order")
				end
			end
		end
		eq(p.factions.western.cp, 8, "western unchanged")
		eq(p.factions.postapoc.cp, 12, "postapoc unchanged")
		eq(p.factions.western.cpTotal, 60, "western lifetime")
		eq(p.factions.postapoc.cpTotal, 40, "postapoc lifetime")
		eq(p.factions.western.quests.trail.progress, 2, "trail progress")
		eq(p.factions.postapoc.quests.road.progress, 3, "road progress")
		check(p.factions.postapoc.quests.road.claimed, "claim retained")
	end)

	ctx.test("a missing Rust Lands standing stays absent when the other pays in full", function()
		local p = profile()
		p.factions.western = nil
		Faction.addCp(p.factions.postapoc, 60)
		eq(view(p, western).cp, 72, "other balance")
		eq(p.factions.western, nil, "read only")
		check(Faction.buy(p, western, western.shop[1].id, 1, ctx.ItemDb, 99), "other pays")
		eq(p.factions.postapoc.cp, 57, "charged once")
		eq(p.factions.western, nil, "no empty ledger")
	end)

	ctx.test("either vendor spends local CP first and reports the shared balance", function()
		for _, f in { western, postapoc } do
			local p = profile()
			local ok, _, receipt = Faction.buy(p, f, f.shop[1].id, 1, ctx.ItemDb, 99)
			check(ok, "combined tier and funds")
			eq(receipt.spent, 15, "price")
			eq(receipt.balance, 5, "shared balance")
			eq(p.factions[f.id].cp, 0, "local first")
			eq(p.factions.western.cp + p.factions.postapoc.cp, 5, "only remainder taken")
			eq(view(p, f).cpTotal, 100, "rank retained")
		end
	end)

	ctx.test("insufficient merged CP leaves both balances and stash untouched", function()
		local p = profile()
		local o = western.shop[1]
		local before = p.stash[o.itemId]
		local ok, reason = Faction.buy(p, western, o.id, 2, ctx.ItemDb, 99)
		eq(ok, false, "refused")
		eq(reason, "Not enough contribution points.", "funds gate")
		eq(p.stash[o.itemId], before, "no delivery")
		eq(p.factions.western.cp, 8, "western intact")
		eq(p.factions.postapoc.cp, 12, "postapoc intact")
	end)

	ctx.test("a western sale credits only western and leaves unrelated ranks separate", function()
		local p = profile()
		p.stash.old_coin = 1
		local _, reward = Faction.sell(p, western, "old_coin", 1, ctx.ItemDb)
		check(reward > 0, "sale earned CP")
		eq(p.factions.western.cp, 8 + reward, "earning id")
		eq(p.factions.postapoc.cp, 12, "other unchanged")
		eq(view(p, postapoc).cpTotal, 100 + reward, "reward counted once")
		Faction.addCp(Faction.standing(p, "horror"), 7)
		local v = view(p, horror)
		eq(v.cp, 7, "independent balance")
		eq(v.tier, 1, "independent tier")
		eq(v.shopLists, nil, "single shop")
	end)

	ctx.test("a legacy Credit offer takes its CP surcharge from the same pool", function()
		local p = profile()
		local vendor = table.clone(postapoc)
		local offer = table.clone(postapoc.shop[1])
		offer.price = 5
		vendor.shop = { offer }
		local before = p.coins
		check(Faction.buy(p, vendor, offer.id, 1, ctx.ItemDb, 99), "surcharge covered")
		eq(p.coins, before - 5, "Credits charged")
		eq(p.factions.postapoc.cp, 0, "vendor first")
		eq(p.factions.western.cp, 5, "remaining surcharge")
	end)
end
