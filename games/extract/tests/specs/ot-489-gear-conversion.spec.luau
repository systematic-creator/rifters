-- Tests: OT-489 one gear system, step 1 (spec 05 section 2, D224, D302, D328): catalog
-- weapons are Weapon-slot bases with their ids unchanged, their prefixes stay a legacy list
-- with their values, one inventory view reads both collections with no save change, and
-- Combat reads one held weapon (bonuses never stack). Loaded by games/extract/tests/run.luau.
-- Do not run this file directly.
return function(ctx: any)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local SHARED = ctx.SHARED
	local ItemDb = ctx.ItemDb
	local Config = ctx.Config
	local Stash = ctx.Stash
	local CLIENT = ctx.GAME .. "/shared/src/client/"

	print("ot-489 gear conversion")

	local A = ctx.loadModule(SHARED .. "GearAffixes.luau")
	local G = ctx.loadModule(SHARED .. "GearSlots.luau", {
		script = { Parent = { GearAffixes = "GearAffixes" } },
		require = function(name: string): any
			assert(name == "GearAffixes", "GearSlots requires only GearAffixes")
			return A
		end,
	})
	local Inventory = ctx.loadModule(SHARED .. "Inventory.luau")
	local Weapons = ctx.loadModule(SHARED .. "Weapons.luau")
	local WeaponAffix = ctx.loadModule(SHARED .. "WeaponAffix.luau")

	local function deep(v: any): any
		if type(v) ~= "table" then
			return v
		end
		local out = {}
		for k, x in v do
			out[k] = deep(x)
		end
		return out
	end
	local function same(a: any, b: any): boolean
		if type(a) ~= type(b) then
			return false
		end
		if type(a) ~= "table" then
			return a == b
		end
		for k, v in a do
			if not same(v, b[k]) then
				return false
			end
		end
		for k in b do
			if a[k] == nil then
				return false
			end
		end
		return true
	end

	-- a saved profile with both collections: two catalog weapons (one above the D49 common cap
	-- of 40, one with an unknown future prefix) and two rolled pieces (one equipped)
	local function sampleCatalog(): { any }
		return {
			{ uid = "g_0001", id = "crowbar", rarity = "common", level = 47, prefixes = {}, durability = 9 },
			{
				uid = "g_0002",
				id = "fire_axe",
				rarity = "rare",
				level = 30,
				prefixes = { "keen", "future_prefix" },
				durability = 5,
				bound = true,
				packed = true,
			},
		}
	end
	local function sampleOwned(): { any }
		local edge = G.roll(11, 20, "weapon", "rare")
		edge.uid = "g_0003"
		local coat = G.roll(12, 12, "armor", "uncommon")
		coat.uid = "g_0004"
		return { edge, coat }
	end

	test("OT-489 catalog weapons are Weapon-slot bases; ids unchanged; drops still roll the rest", function()
		local ids = {}
		for id in Weapons do
			table.insert(ids, id)
		end
		table.sort(ids)
		local listed = {}
		for _, b in G.CatalogWeaponBases do
			table.insert(listed, b.id)
			local item = ItemDb.get(b.id)
			check(item ~= nil and item.category == "weapon", b.id .. " is a catalog weapon")
			eq(b.name, item and item.name, b.id .. " keeps its catalog name")
			check(G.isCatalogWeapon(b.id), b.id .. " is recognised")
			check(G.baseOf("weapon", b.id) ~= nil, b.id .. " is a Weapon-slot base")
			eq(G.baseOf("armor", b.id), nil, b.id .. " is not an Armor base")
		end
		table.sort(listed)
		eq(table.concat(listed, ","), table.concat(ids, ","), "exactly the 12 catalog weapons")
		eq(#listed, 12, "12 weapons")

		-- a Weapon piece on a catalog base is valid; the same base in another slot is not
		local piece = G.roll(7, 10, "weapon", "uncommon")
		piece.base = "machete"
		check(G.valid(piece), "a Weapon piece on a catalog base is valid")
		local wrong = G.roll(8, 10, "armor", "common")
		wrong.base = "machete"
		check(not G.valid(wrong), "not as armor")
		eq(G.displayName(piece), "Uncommon Machete (Lv 10)", "named from the catalog")

		-- the drop table is unchanged: rolls never pick a catalog base
		for seed = 1, 400 do
			local g = G.roll(seed, 10)
			check(not G.isCatalogWeapon(g.base), "seed " .. seed .. " rolls a rolled base")
		end
	end)

	test("OT-489 catalog prefixes stay a legacy list with their own values", function()
		local ids = {}
		for _, def in WeaponAffix.Prefixes do
			table.insert(ids, def.id)
			check(G.isLegacyPrefix(def.id), def.id .. " is a legacy prefix")
			eq(A.get(def.id), nil, def.id .. " is never rewritten as a gear affix")
		end
		eq(table.concat(G.LegacyPrefixes, ","), table.concat(ids, ","), "the same list, in order")
		check(not G.isLegacyPrefix("crit"), "a gear affix is not a legacy prefix")
		-- the view keeps prefixes exactly as saved, unknown ones included
		local rows = Inventory.gearView(sampleCatalog(), nil, nil, ItemDb, G)
		eq(table.concat(rows[2].legacyPrefixes, ","), "keen,future_prefix", "prefixes as saved")
		eq(#rows[2].affixes, 0, "and no gear affixes are made up for them")
		-- and the catalog weapon's stats still come from WeaponAffix's prefix values
		local keen = WeaponAffix.stats(sampleCatalog()[2], Weapons, Config.WeaponAffix)
		local plain = WeaponAffix.stats(
			{ uid = "x", id = "fire_axe", rarity = "rare", level = 30, prefixes = {} },
			Weapons,
			Config.WeaponAffix
		)
		check(keen.swingTime < plain.swingTime, "Keen still swings faster (its legacy value)")
	end)

	test("OT-489 one inventory view shows both collections, each piece once, with no stat lost", function()
		local catalog, owned = sampleCatalog(), sampleOwned()
		local before = deep({ catalog, owned })
		local rows = Inventory.gearView(catalog, owned, { weapon = "g_0003" }, ItemDb, G)
		eq(#rows, 4, "both collections")
		local keys = {}
		for _, r in rows do
			check(not keys[r.key], "unique key " .. r.key)
			keys[r.key] = true
		end
		eq(rows[1].kind, "catalog", "catalog weapons")
		eq(rows[1].name, "Crowbar", "catalog name")
		eq(rows[1].slot, "weapon", "in the Weapon slot")
		eq(rows[1].base, "crowbar", "the catalog id is the base (D15)")
		eq(rows[1].level, 47, "a level above the D49 cap is shown as saved (D302)")
		eq(rows[1].durability, 9, "durability as saved")
		eq(rows[2].bound, true, "bound kept")
		eq(rows[2].packed, true, "packed kept")
		eq(rows[3].kind, "gear", "rolled pieces")
		eq(rows[3].level, owned[1].itemLevel, "item level as saved")
		eq(rows[3].equipped, true, "the equipped weapon piece")
		eq(rows[4].equipped, false, "the coat is not equipped")
		eq(rows[4].slot, "armor", "its own slot")
		for i, r in owned[1].affixes do
			eq(rows[3].affixes[i].value, r.value, "affix value as saved")
		end
		check(same(before, { catalog, owned }), "the saved records are never changed")
		-- missing collections are fine; junk entries are skipped from the view only
		eq(#Inventory.gearView(nil, nil, nil, ItemDb, G), 0, "nothing to show")
		eq(#Inventory.gearView({ "junk", { id = "crowbar" } }, { 5 }, "x", ItemDb, G), 0, "junk skipped")
		-- a level that is not a number reads as 1 in the view only
		eq(Inventory.gearView({ { uid = "u", id = "crowbar", level = 0 / 0 } }, nil, nil, ItemDb, G)[1].level, 1, "NaN")
	end)

	test("OT-489 old profiles load unchanged and show in the one view", function()
		local p = Stash.defaultProfile(Config)
		p.gear = sampleCatalog()
		p.gearSerial = 4
		local loaded = Stash.sanitize(deep(p), ItemDb, Config)
		local again = Stash.sanitize(deep(loaded), ItemDb, Config)
		check(same(loaded.gear, again.gear), "the catalog weapons round-trip unchanged")
		local rows = Inventory.gearView(loaded.gear, loaded.ownedGear, loaded.equipped, ItemDb, G)
		eq(#rows, #loaded.gear + #(loaded.ownedGear or {}), "every saved piece is in the view")
		local saved: { [string]: any } = {}
		for _, g in loaded.gear do
			saved[g.uid] = g
		end
		for _, r in rows do
			if r.kind == "catalog" then
				local g = saved[r.uid]
				eq(r.level, g.level, r.uid .. ": no level lost")
				eq(r.rarity, g.rarity, r.uid .. ": no rarity lost")
				eq(#r.legacyPrefixes, #(g.prefixes or {}), r.uid .. ": no prefix lost")
			end
		end
	end)

	test("OT-489 Combat reads one held weapon; bonuses never stack", function()
		local catalog = { uid = "g_0001", id = "crowbar" }
		local piece = { uid = "g_0003", slot = "weapon", base = "rift_edge" }
		local w, kind = Inventory.heldWeapon(catalog, piece, "gear")
		check(w == piece and kind == "gear", "the player chose the rolled weapon")
		w, kind = Inventory.heldWeapon(catalog, piece, "catalog")
		check(w == catalog and kind == "catalog", "the player chose the catalog weapon")
		w, kind = Inventory.heldWeapon(catalog, piece, nil)
		check(w == catalog and kind == "catalog", "no choice yet: the catalog weapon stays in hand")
		w, kind = Inventory.heldWeapon(catalog, piece, "both")
		check(w == catalog and kind == "catalog", "never both")
		w, kind = Inventory.heldWeapon(nil, piece, "catalog")
		check(w == piece and kind == "gear", "only one selected")
		w, kind = Inventory.heldWeapon(catalog, nil, "gear")
		check(w == catalog and kind == "catalog", "only one selected")
		eq(Inventory.heldWeapon(nil, nil, "gear"), nil, "nothing held")
		local results = { Inventory.heldWeapon(catalog, piece, "gear") }
		eq(#results, 2, "one weapon and its kind, never two weapons")
	end)

	test("OT-489 HubState sends the rolled pieces and equipped, read-only, from the saved profile", function()
		local p = Stash.defaultProfile(Config)
		p.gear = sampleCatalog()
		p.ownedGear = sampleOwned()
		p.equipped = { weapon = "g_0003", armor = "not_owned" }
		local before = deep(p)
		local pieces, equipped = Inventory.ownedGearPayload(p)
		eq(#pieces, 2, "every rolled piece is sent")
		eq(equipped.weapon, "g_0003", "the equipped weapon piece")
		eq(equipped.armor, nil, "a uid the player does not own is not sent")
		for i, piece in pieces do
			local saved = p.ownedGear[i]
			eq(piece.uid, saved.uid, "uid")
			eq(piece.base, saved.base, "base")
			eq(piece.rarity, saved.rarity, "rarity")
			eq(piece.itemLevel, saved.itemLevel, "saved item level")
			check(piece ~= saved and piece.affixes ~= saved.affixes, "copies, never the saved tables")
			for j, r in saved.affixes do
				eq(piece.affixes[j].value, r.value, "saved affix value")
			end
		end
		-- a client that edits what it got cannot touch the save
		pieces[1].itemLevel = 999
		pieces[1].affixes[1] = nil
		check(same(before, p), "the profile is never changed")
		-- the payload is what the grid reads: both collections, through the one view
		local rows = Inventory.gearView(p.gear, Inventory.ownedGearPayload(p), equipped, ItemDb, G)
		eq(#rows, 4, "the hub inventory shows both collections")
		eq(rows[3].equipped, true, "and marks the equipped piece")
		-- old profiles with no rolled pieces send empty lists
		local empty, none = Inventory.ownedGearPayload({ gear = {} })
		eq(#empty, 0, "no rolled pieces")
		eq(next(none), nil, "nothing equipped")

		-- HubServer sends exactly this in HubState, beside the catalog list, and refreshes it
		local hub = ctx.fs.readFile(ctx.GAME .. "/shared/src/server/HubServer.luau")
		check(hub:find("local ownedGear, equipped = Inventory.ownedGearPayload(profile)", 1, true) ~= nil, "built")
		local state = hub:match('Remotes%.fire%("HubState", player, (%b{})%)')
		check(state ~= nil, "the HubState payload")
		check(state and state:find("ownedGear = ownedGear,", 1, true) ~= nil, "sends ownedGear")
		check(state and state:find("equipped = equipped,", 1, true) ~= nil, "sends equipped")
		check(state and state:find("gear = gearView(profile),", 1, true) ~= nil, "the catalog list is unchanged")
		check(hub:find("HubServer.refresh = sendState", 1, true) ~= nil, "a refresh resends it")
		local smith = ctx.fs.readFile(ctx.GAME .. "/shared/src/server/Blacksmith.luau")
		check(smith:find("d.refresh(player)", 1, true) ~= nil, "a gear change at the Blacksmith refreshes HubState")
	end)

	test("OT-489 the inventory grid draws both collections through the one view", function()
		local src = ctx.fs.readFile(CLIENT .. "InventoryGrid.luau")
		check(src:find("Inventory.gearView(nil, owned, equipped, ItemDb, GearSlots)", 1, true) ~= nil, "one view")
		check(src:find("s.ownedGear", 1, true) ~= nil, "reads the rolled pieces from HubState")
		check(src:find("view.ownedGear", 1, true) ~= nil, "or from the screen")
		check(src:find('if g.kind == "gear" then\n\t\treturn {}', 1, true) ~= nil, "rolled pieces: inspect only")
		check(not src:find("ownedGear[", 1, true), "it never writes the list")
	end)
end
