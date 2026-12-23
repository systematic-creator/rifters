-- Tests: OT-288 (D169, D170), equippable gear: Weapon, Armor and Relic slots, seeded affix
-- rolls (including the stealth affixes), affix counts and value ranges by rarity and item
-- level, the combined caps, equip rules, gear power, and the server-side drop wiring.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local LootTables = _ExtractTestCtx.LootTables
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-288 equippable gear")

	local A = loadModule(SHARED .. "GearAffixes.luau")
	local G = loadModule(SHARED .. "GearSlots.luau", {
		script = { Parent = { GearAffixes = "GearAffixes" } },
		require = function(name: string): any
			assert(name == "GearAffixes", "GearSlots requires only GearAffixes")
			return A
		end,
	})

	local RARITIES = { "common", "uncommon", "rare", "epic", "legendary" }

	test("ot-288: three slots, named bases, and a seed always gives the same piece", function()
		eq(table.concat(G.Slots, ","), "weapon,armor,relic", "the three slots")
		for _, slot in G.Slots do
			check(#G.Bases[slot] >= 2, slot .. " has bases")
			check(type(G.SlotNames[slot]) == "string", slot .. " has a name")
		end
		local a = G.roll(12345, 10)
		local b = G.roll(12345, 10)
		eq(a.slot, b.slot, "same slot")
		eq(a.base, b.base, "same base")
		eq(a.rarity, b.rarity, "same rarity")
		eq(#a.affixes, #b.affixes, "same affix count")
		for i, r in a.affixes do
			eq(r.id, b.affixes[i].id, "same affix")
			eq(r.value, b.affixes[i].value, "same value")
		end
		local differs = false
		for seed = 1, 40 do
			local c = G.roll(seed, 10)
			if c.slot ~= a.slot or c.base ~= a.base or c.rarity ~= a.rarity then
				differs = true
			end
			check(G.valid(c), "seed " .. seed .. " rolls a valid piece")
		end
		check(differs, "different seeds give different pieces")
		eq(G.roll(7, 5, "armor").slot, "armor", "a forced slot")
		eq(G.roll(7, 5, nil, "epic").rarity, "epic", "a forced rarity")
		eq(G.roll(7, 0 / 0).itemLevel, 1, "NaN level is 1")
		eq(G.roll(7, 999).itemLevel, A.MaxItemLevel, "level capped")
	end)

	test("ot-288: affix count by rarity, distinct affixes the slot allows, values in range", function()
		eq(
			table.concat({ A.Count.common, A.Count.uncommon, A.Count.rare, A.Count.epic, A.Count.legendary }, ","),
			"0,1,2,3,4",
			"counts"
		)
		for _, slot in G.Slots do
			check(#A.forSlot(slot) >= A.Count.legendary, slot .. " has enough affixes for a Legendary")
			for _, rarity in RARITIES do
				for seed = 1, 25 do
					for _, level in { 1, 20, 50 } do
						local g = G.roll(seed * 97 + level, level, slot, rarity)
						eq(#g.affixes, A.Count[rarity], `{slot} {rarity}: affix count`)
						local seen = {}
						for _, r in g.affixes do
							local a = A.get(r.id)
							check(a ~= nil and not seen[r.id], "a known, distinct affix")
							seen[r.id] = true
							check(table.find(a.slots, slot) ~= nil, r.id .. " allowed on " .. slot)
							local lo, hi = A.range(a, rarity, level)
							check(r.value >= lo and r.value <= hi and r.value <= a.cap, r.id .. " in range")
							check(r.value == math.floor(r.value), "whole numbers")
						end
						check(G.valid(g), "valid")
					end
				end
			end
		end
	end)

	test("ot-288: ranges grow with item level and rarity, never past an affix cap", function()
		for _, a in A.Pool do
			local lo1, hi1 = A.range(a, "common", 1)
			local _, hi50 = A.range(a, "legendary", 50)
			check(lo1 >= 1 and lo1 <= hi1, a.id .. ": a sane range")
			check(hi50 >= hi1, a.id .. ": a top level, top rarity piece rolls at least as high")
			check(hi50 <= a.cap, a.id .. ": the cap holds")
			local _, hiRare = A.range(a, "rare", 25)
			check(hiRare >= hi1 and hiRare <= hi50, a.id .. ": between")
		end
	end)

	test("ot-288: the D170 stealth affixes roll on every slot", function()
		for _, id in { "quiet", "ambush", "prowl" } do
			local a = A.get(id)
			check(a ~= nil and a.stealth == true, id .. " is a stealth affix")
			for _, slot in G.Slots do
				check(table.find(a.slots, slot) ~= nil, id .. " on " .. slot)
			end
		end
		eq(A.text({ id = "quiet", value = 3 }), "-3% Noise", "-Noise")
		eq(A.text({ id = "ambush", value = 4 }), "+4% Ambush Damage", "+Ambush Damage")
		eq(A.text({ id = "prowl", value = 2 }), "+2% Crouch Speed", "+Crouch Speed")
		eq(A.text({ id = "crit", value = 2 }), "+2% Crit", "+Crit")
		eq(A.text({ id = "nope", value = 2 }), "", "unknown affix")
	end)

	test("ot-288: no gear set passes the combined caps (Bible 3.15)", function()
		-- the Bible's caps for the stats gear touches
		check(A.Caps.damage <= 15, "damage +15 %")
		check(A.Caps.guard <= 10, "damage taken -10 %")
		check(A.Caps.health <= 15, "max health +15")
		check(A.Caps.stamina <= 25, "stamina +25 %")
		check(A.Caps.search <= 25, "search time -25 %")
		for _, a in A.Pool do
			check(A.Caps[a.stat] ~= nil, a.id .. " adds to a capped stat")
		end
		-- three maxed Legendary pieces of every kind: the totals still clamp
		local lists = {}
		for _, slot in G.Slots do
			for seed = 1, 30 do
				table.insert(lists, G.roll(seed, 50, slot, "legendary").affixes)
			end
		end
		table.insert(
			lists,
			{ { id = "realm_damage", value = 1e9 }, { id = "vitality", value = 0 / 0 }, { id = "x", value = 5 } }
		)
		for stat, v in A.totals(lists) do
			check(v <= A.Caps[stat], stat .. " clamped to its cap")
		end
		eq(next(A.totals({})), nil, "no gear, no stats")
	end)

	test("ot-288: equip rules, gear power and names", function()
		local armor = G.roll(99, 12, "armor", "rare")
		local ok, why = G.canEquip(armor, 5)
		check(not ok and why == "level", "too low a level")
		check(G.canEquip(armor, G.requiredLevel(armor)), "at the required level")
		ok, why = G.canEquip({ slot = "boots" }, 50)
		check(not ok and why == "invalid", "a malformed piece")
		local tampered = table.clone(armor)
		tampered.affixes = { { id = "crit", value = 1 } } -- crit is not an armor affix
		check(not G.valid(tampered), "an affix the slot does not allow")
		local loadout = {}
		local after, previous = G.equip(loadout, armor, 20)
		eq(after.armor, armor, "equipped")
		eq(previous, nil, "nothing replaced")
		eq(loadout.armor, nil, "the old loadout is unchanged")
		local better = G.roll(5, 14, "armor", "epic")
		local again, replaced = G.equip(after, better, 20)
		eq(again.armor, better, "the new piece")
		eq(replaced, armor, "the old piece comes back")
		local none = G.equip(after, better, 1)
		eq(none, nil, "refused below the level")

		local low = G.roll(3, 5, "relic", "common")
		local high = G.roll(3, 30, "relic", "common")
		check(G.power(high) > G.power(low), "power grows with item level")
		local plain = G.roll(4, 20, "weapon", "common")
		local legendary = G.roll(4, 20, "weapon", "legendary")
		check(G.power(legendary) > G.power(plain), "power grows with rarity")
		eq(G.loadoutPower({ weapon = plain, armor = armor }), G.power(plain) + G.power(armor), "loadout power sums")
		local name = G.displayName(armor)
		check(name:find("Rare", 1, true) ~= nil and name:find("Lv 12", 1, true) ~= nil, "display name: " .. name)
	end)

	test("ot-288: rarity weights keep Legendary rare", function()
		local counts = {}
		local n = 4000
		for seed = 1, n do
			local r = G.roll(seed * 7919, 10).rarity
			counts[r] = (counts[r] or 0) + 1
		end
		check((counts.common or 0) > (counts.uncommon or 0), "common is the most common")
		check((counts.legendary or 0) / n < 0.03, "Legendary under 3 %")
		check((counts.epic or 0) / n < 0.08, "Epic under 8 %")
	end)

	test("ot-288: drops are server-rolled, small, and off until a Rifter can keep them", function()
		eq(G.DropsLive, false, "gear drops stay off until OT-285 (the profile's gear slots)")
		local withGear = 0
		for name, t in LootTables do
			if t.gear ~= nil then
				withGear += 1
				check(type(t.gear) == "number" and t.gear > 0 and t.gear <= 0.1, name .. ": a small chance")
			end
		end
		eq(withGear, 4, "storage, valuables, rare_cache and weapons")
		local src = fs.readFile(GAME .. "/shared/src/server/LootSpawner.luau")
		check(
			src:find("function LootSpawner.rollGear(lootLevel: number?, seed: number)", 1, true) ~= nil,
			"server roll"
		)
		check(src:find("GearSlots.DropsLive", 1, true) ~= nil, "gated by DropsLive")
		check(src:find("GearSlots.valid(gear)", 1, true) ~= nil, "only valid pieces spawn")
		check(src:find('SetAttribute("EX_GearStore"', 1, true) ~= nil, "the piece stays on the server")
		check(src:find("LootSpawner.gearDrops(lootTable.gear, random)", 1, true) ~= nil, "rolled with each table roll")
		for _, file in { "GearSlots.luau", "GearAffixes.luau" } do
			local text = fs.readFile(SHARED .. file)
			check(
				not text:find("Robux", 1, true) and not text:find("MarketplaceService", 1, true),
				file .. ": never sold"
			)
		end
	end)
end
