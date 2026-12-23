--!strict
return function(ctx: any)
	local deps: { [string]: any } = { Config = ctx.Config, ItemDb = ctx.ItemDb }
	for _, name in
		{ "Weapons", "WeaponAffix", "LevelCurve", "GearAffixes", "GearSlots", "ClassKits", "ClassProfile", "Stash" }
	do
		deps[name] = ctx.loadModule(ctx.SHARED .. name .. ".luau", {
			script = { Parent = deps },
			require = function(m: any)
				return m
			end,
		})
	end
	local S, slots = deps.Stash, deps.GearSlots
	local eq, check = ctx.eq, ctx.check
	-- Mirror ProfileStore.clean's separate class handling.
	local function reload(raw: any): any
		local p = S.sanitize(raw, ctx.ItemDb, ctx.Config)
		p.class = deps.ClassProfile.sanitize(raw.class)
		return p
	end
	local function add(p: any, slot: string): any
		local g = slots.roll(#p.ownedGear + 17, 2, slot, "rare")
		g.uid = S.newUid(p)
		g.durability = 7
		table.insert(p.ownedGear, g)
		return g
	end
	ctx.test("OT-297 old and future records keep packed weapons and version", function()
		local p = S.defaultProfile(ctx.Config)
		p.ownedGear = nil
		p.equipped = nil
		local w = S.newGear(p, "ritual_dagger", 1)
		p.gear = { w }
		p.loadoutGear = { w.uid }
		for _, version in { 5, S.Version + 1 } do
			p.version = version
			local q = reload(p)
			eq(q.version, math.max(version, S.Version), "version")
			eq(next(q.equipped), nil, "empty slots")
			eq(q.gear[1].uid, w.uid, "weapon")
			eq(q.loadoutGear[1], w.uid, "packed")
		end
	end)
	ctx.test("OT-297 all slots and class survive saves, death, extraction and recovery", function()
		local p = reload({ class = "runecaller" })
		local originals: any = {}
		for _, slot in slots.Slots do
			local g = add(p, slot)
			originals[slot] = g
			check(S.equip(p, slot, g.uid), "equip " .. slot)
		end
		for _, result in { "death", "extract", "recover" } do
			check(S.beginRaid(p, "dust_creek", result, 100), "deploy")
			p = reload(p)
			if result == "death" then
				S.lose(p, "dust_creek", "death", 101)
			elseif result == "extract" then
				S.extract(p, {}, 0, "dust_creek", 101, 999)
			else
				S.recover(p, 101, 999)
			end
			p = reload(p)
			eq(p.class, "runecaller", "saved class")
			eq(#p.ownedGear, 3, "one per slot")
			for slot, g in originals do
				local saved = S.equippedGear(p)[slot]
				for _, key in { "uid", "slot", "base", "rarity", "itemLevel", "durability", "seed" } do
					eq(saved[key], g[key], key)
				end
				eq(#saved.affixes, #g.affixes, "roll count")
				for i, r in g.affixes do
					eq(saved.affixes[i].id, r.id, "affix")
					eq(saved.affixes[i].value, r.value, "value")
				end
			end
		end
	end)
	ctx.test("OT-297 swaps and unequip preserve ownership and reject invalid references", function()
		local p = reload({})
		local a, b = add(p, "armor"), add(p, "armor")
		check(not S.equip(p, "weapon", a.uid), "wrong slot")
		check(not S.equip(p, "armor", "g_zz"), "missing")
		check(S.equip(p, "armor", a.uid), "first")
		check(not S.equip(p, "armor", a.uid), "duplicate")
		check(S.equip(p, "armor", b.uid), "swap")
		p = reload(p)
		eq(p.equipped.armor, b.uid, "replacement")
		check(S.unequip(p, "armor"), "remove")
		p = reload(p)
		eq(next(p.equipped), nil, "empty")
		eq(#p.ownedGear, 2, "still owned")
		eq(p.ownedGear[1].uid, a.uid, "original")
		eq(p.ownedGear[2].uid, b.uid, "replacement")
	end)
	ctx.test("OT-297 stash and raid weapons reserve their uids", function()
		local p = reload({})
		local w = S.newGear(p, "ritual_dagger", 1)
		p.gear = { w }
		p.loadoutGear = { w.uid }
		local g = add(p, "weapon")
		g.uid = w.uid
		p.equipped.weapon = w.uid
		eq(#reload(p).ownedGear, 0, "stash collision")
		check(S.beginRaid(p, "dust_creek", "raid", 100), "deploy")
		local q = reload(p)
		eq(q.raid.gear[1].uid, w.uid, "raid weapon")
		eq(#q.ownedGear, 0, "raid collision")
		eq(next(q.equipped), nil, "collision removed")
	end)
	ctx.test("OT-297 hostile records cannot upgrade or invent gear", function()
		local p = reload({})
		local g = add(p, "relic")
		g.extra = true
		g.affixes[2] = nil
		g.affixes[1].extra = true
		p.equipped = { armor = g.uid, weapon = "g_zz", relic = g.uid, unknown = g.uid }
		table.insert(p.ownedGear, table.clone(g))
		local q = reload(p)
		eq(#q.ownedGear, 1, "deduplicated")
		eq(q.equipped.armor, nil, "wrong slot")
		eq(q.equipped.weapon, nil, "missing")
		eq(q.equipped.unknown, nil, "unknown")
		local saved = S.equippedGear(q).relic
		eq(saved.extra, nil, "unknown field")
		eq(saved.affixes[1].extra, nil, "unknown roll field")
		eq(#saved.affixes, 1, "no reroll")
		for key, value in
			{
				itemLevel = 0,
				rarity = "mythic",
				durability = -1,
				seed = math.huge,
				affixes = { { id = "quiet", value = 0 / 0 } },
				base = "unknown",
			}
		do
			local bad = table.clone(g)
			bad[key] = value
			p.ownedGear = { bad }
			eq(#reload(p).ownedGear, 0, key)
		end
	end)
end
