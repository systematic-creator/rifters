--!strict
-- OT-404 Camp Kit pure rules. Loaded by games/extract/tests/run.luau.
return function(ctx: any)
	local test, eq, check = ctx.test, ctx.eq, ctx.check
	local ItemDb, Weapons = ctx.ItemDb, ctx.Weapons
	local CampKit = ctx.loadModule(ctx.SHARED .. "CampKit.luau")
	print("ot-404 camp kit rules")

	test("ot-404: contents are exact, frozen and in ItemDb", function()
		eq(CampKit.Contents.crowbar, 1, "crowbar count")
		eq(CampKit.Contents.bandage, 2, "bandage count")
		eq(CampKit.Contents.battery, 1, "battery count")
		eq(CampKit.Contents.zip_soda, 1, "zip soda count")
		local n = 0
		for id, count in CampKit.Contents do
			n += 1
			check(ItemDb.get(id) ~= nil, id .. " exists in ItemDb")
			check(type(count) == "number" and count >= 1, id .. " has a positive count")
		end
		eq(n, 4, "four kit entries")
		check(table.isfrozen(CampKit.Contents), "contents are frozen")
		local ok = pcall(function()
			CampKit.Contents.crowbar = 9
		end)
		check(not ok, "frozen contents refuse writes")
		eq(CampKit.Contents.crowbar, 1, "crowbar count unchanged")
	end)

	test("ot-404: claim needs a loadout with no weapon", function()
		eq(CampKit.canClaim({}), true, "empty loadout")
		eq(CampKit.canClaim({ bandage = 2, battery = 1, zip_soda = 1 }), true, "supplies only")
		eq(CampKit.canClaim({ crowbar = 0, bandage = 1 }), true, "zero of a weapon is none")
		eq(CampKit.canClaim({ crowbar = 1 }), false, "crowbar is a weapon")
		eq(CampKit.canClaim({ machete = 1, bandage = 2 }), false, "any weapon blocks")
		eq(CampKit.canClaim({ gold_watch = 1 }), true, "loot is not a weapon")
		for id in Weapons do
			eq(CampKit.canClaim({ [id] = 1 }), false, id .. " blocks the claim")
		end
	end)

	test("ot-404: claim accepts the stash loadout shapes", function()
		eq(CampKit.canClaim({ "bandage", "battery" }), true, "list of ids")
		eq(CampKit.canClaim({ "bandage", "nail_bat" }), false, "list with a weapon")
		eq(CampKit.canClaim({ { id = "bandage" }, { id = "zip_soda" } }), true, "list of entries")
		eq(CampKit.canClaim({ { id = "fire_axe" } }), false, "entry with a weapon")
		eq(CampKit.canClaim({ loadout = { bandage = 1 }, loadoutGear = {} }), true, "profile shape, none packed")
		eq(CampKit.canClaim({ loadout = {}, loadoutGear = { "g_0001" } }), false, "packed gear is a weapon")
		eq(CampKit.canClaim({ items = { bandage = 1 }, gear = {} }), true, "raid shape, no gear")
		eq(CampKit.canClaim({ items = {}, gear = { { id = "machete", uid = "g_0002" } } }), false, "raid gear")
		eq(
			CampKit.canClaim({ loadout = { bandage = 1 }, loadoutGear = {}, gear = { { id = "crowbar" } } }),
			true,
			"stash gear is not the loadout"
		)
	end)

	test("ot-404: malformed loadouts cannot claim", function()
		eq(CampKit.canClaim(nil), false, "nil")
		eq(CampKit.canClaim("bandage"), false, "a bare id")
		eq(CampKit.canClaim(1), false, "a number")
		eq(CampKit.canClaim(true), false, "a boolean")
		eq(CampKit.canClaim({ crowbar = "1" }), false, "text count")
		eq(CampKit.canClaim({ bandage = -1 }), false, "negative count")
		eq(CampKit.canClaim({ bandage = 1.5 }), false, "fractional count")
		eq(CampKit.canClaim({ bandage = 0 / 0 }), false, "NaN count")
		eq(CampKit.canClaim({ bandage = math.huge }), false, "infinite count")
		eq(CampKit.canClaim({ loadout = { bandage = "x" } }), false, "malformed nested counts")
		eq(CampKit.canClaim({ loadoutGear = { 1 } }), false, "malformed packed gear")
		eq(CampKit.canClaim({ gear = { { uid = "g_0001" } } }), false, "gear entry without an id")
		eq(CampKit.canClaim({ [1] = {} }), false, "list entry without an id")
	end)

	test("ot-404: camp items are marked by id or entry", function()
		for id in CampKit.Contents do
			eq(CampKit.isCampItem(id), true, id .. " as an id")
			eq(CampKit.isCampItem({ id = id }), true, id .. " as an entry")
			eq(CampKit.isCampItem(ItemDb.get(id)), true, id .. " as an ItemDb entry")
		end
		eq(CampKit.isCampItem({ id = "gold_watch", camp = true }), true, "camp-marked entry")
		for _, item in { "gold_watch", "machete", "medkit", "cloth" } do
			eq(CampKit.isCampItem(item), false, item .. " is not a camp item")
			eq(CampKit.isCampItem({ id = item }), false, item .. " entry is not a camp item")
		end
		eq(CampKit.isCampItem(nil), false, "nil")
		eq(CampKit.isCampItem(""), false, "empty id")
		eq(CampKit.isCampItem({}), false, "entry without an id")
		eq(CampKit.isCampItem(5), false, "a number")
	end)

	test("ot-404: value, sell and salvage answers", function()
		for id in CampKit.Contents do
			local base = ItemDb.get(id).value
			eq(CampKit.value(id, base), 0, id .. " is worth 0")
			eq(CampKit.value({ id = id }, base), 0, id .. " entry is worth 0")
			eq(CampKit.canSell(id), false, id .. " cannot be sold")
			eq(CampKit.canSell({ id = id }), false, id .. " entry cannot be sold")
			eq(CampKit.canSalvage(id), false, id .. " cannot be salvaged")
			eq(CampKit.canSalvage({ id = id }), false, id .. " entry cannot be salvaged")
		end
		for _, id in { "gold_watch", "machete", "medkit" } do
			local base = ItemDb.get(id).value
			eq(CampKit.value(id, base), base, id .. " keeps its value")
			eq(CampKit.value({ id = id, value = base }), base, id .. " entry keeps its value")
			eq(CampKit.canSell(id), true, id .. " can be sold")
			eq(CampKit.canSalvage(id), true, id .. " passes the camp salvage gate")
		end
		eq(CampKit.value("gold_watch", 120), 120, "given base value is kept")
		eq(CampKit.value(nil, 120), 120, "unknown item keeps the given value")
		eq(CampKit.canSell(nil), false, "nil cannot be sold")
		eq(CampKit.canSalvage(nil), false, "nil cannot be salvaged")
		eq(CampKit.canSell({}), false, "id-less entry cannot be sold")
	end)

	test("ot-404: storage allows the stash and refuses the vault for camp items", function()
		for id in CampKit.Contents do
			eq(CampKit.canStore(id, "stash"), true, id .. " may enter the stash")
			eq(CampKit.canStore(id, "vault"), false, id .. " may never enter the vault")
			eq(CampKit.canStore({ id = id }, "stash"), true, id .. " entry may enter the stash")
			eq(CampKit.canStore({ id = id }, "vault"), false, id .. " entry may never enter the vault")
		end
		for _, id in { "gold_watch", "machete", "medkit" } do
			eq(CampKit.canStore(id, "stash"), true, id .. " may enter the stash")
			eq(CampKit.canStore(id, "vault"), true, id .. " may enter the vault")
		end
		eq(CampKit.canStore("bandage", "bank"), false, "unknown destination")
		eq(CampKit.canStore("bandage", nil), false, "missing destination")
		eq(CampKit.canStore(nil, "stash"), false, "missing item")
		eq(CampKit.canStore({}, "stash"), false, "id-less entry")
	end)
end
