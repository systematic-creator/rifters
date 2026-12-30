-- Tests: OT-443 a broken catalog weapon is kept for repair instead of deleted (D46)
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(t)
	local Config = t.Config
	local GAME = t.GAME
	local ItemDb = t.ItemDb
	local Stash = t.Stash
	local check = t.check
	local eq = t.eq
	local fs = t.fs
	local test = t.test
	local WeaponAffix = t.stashDeps.WeaponAffix
	local Weapons = t.stashDeps.Weapons
	local affixConfig = Config.WeaponAffix

	local function sanitize(raw: any): any
		return WeaponAffix.sanitizeInstance(raw, ItemDb, Weapons, affixConfig)
	end

	test("OT-443 broken weapon: sanitizeInstance keeps durability 0 and turns negative into 0", function()
		local zero = sanitize({ uid = "g_0b01", id = "crowbar", rarity = "common", level = 3, durability = 0 })
		check(zero ~= nil, "a broken weapon is kept")
		eq(zero and zero.durability, 0, "durability stays 0")
		for _, v in { -1, -5.5, -1e9 } do
			local neg = sanitize({ uid = "g_0b02", id = "crowbar", rarity = "common", level = 3, durability = v })
			check(neg ~= nil, `durability {v} is kept`)
			eq(neg and neg.durability, 0, `durability {v} becomes 0`)
		end
		-- missing or non-numeric durability keeps today's fallback (the weakest remaining hit)
		eq(sanitize({ uid = "g_0b03", id = "crowbar", rarity = "common", level = 3 }).durability, 1, "missing: 1")
		eq(sanitize({ uid = "g_0b04", id = "crowbar", durability = "x" }).durability, 1, "non-numeric: 1")
		eq(sanitize({ uid = "g_0b05", id = "crowbar", durability = 0 / 0 }).durability, 1, "NaN: 1")
		-- never raised: a high value is still clamped to the maximum, a positive value is kept
		local hi = sanitize({ uid = "g_0b06", id = "crowbar", durability = 1e9 })
		eq(hi.durability, WeaponAffix.stats(hi, Weapons, affixConfig).maxDurability, "clamped to max")
		eq(sanitize({ uid = "g_0b07", id = "crowbar", durability = 2 }).durability, 2, "kept")
		-- non-weapons are still dropped
		eq(sanitize({ uid = "g_0b08", id = "battery", durability = 0 }), nil, "not a weapon")
	end)

	test("OT-443 broken weapon: a saved broken weapon survives a sanitize round trip", function()
		local broken = {
			uid = "g_0b10",
			id = "fire_axe",
			rarity = "legendary",
			level = 40,
			prefixes = { "keen" },
			seed = 7,
			durability = 0,
		}
		local p = Stash.sanitize({ version = 10, stash = { fire_axe = 1 }, gear = { broken } }, ItemDb, Config)
		local kept: any = nil
		for _, g in p.gear do
			if g.uid == "g_0b10" then
				kept = g
			end
		end
		check(kept ~= nil, "the broken weapon is still in the stash gear")
		if kept then
			eq(kept.durability, 0, "still broken: never a free repair")
			eq(kept.rarity, "legendary", "rarity kept")
			eq(kept.level, 40, "level kept")
			eq(#kept.prefixes, 1, "prefixes kept")
			eq(kept.prefixes[1], "keen", "the prefix is kept")
		end
		local again = Stash.sanitize(p, ItemDb, Config)
		local twice: any = nil
		for _, g in again.gear do
			if g.uid == "g_0b10" then
				twice = g
			end
		end
		check(twice ~= nil and twice.durability == 0, "a second load keeps it broken")
	end)

	test("OT-443 broken weapon: the break branch keeps the instance and the backpack count", function()
		local src = fs.readFile(GAME .. "/shared/src/server/Melee.luau")
		local branch = string.match(src, "if broke then(.-)\n\telse\n\t\tpublish%(player, s%)")
		check(branch ~= nil, "the break branch was found")
		branch = branch or ""
		check(string.find(branch, "table.remove(raid.gear", 1, true) == nil, "the instance stays in raid.gear")
		check(string.find(branch, "onBroken(", 1, true) == nil, "onBroken is not called: the count stays")
		check(string.find(branch, "gear.durability = 0", 1, true) ~= nil, "kept at durability 0")
		check(string.find(branch, "Melee.unequip(player)", 1, true) ~= nil, "a break unequips")
		local msg = string.match(branch, "message%(`([^`]*)`%)")
		eq(msg, 'Your {itemId:gsub("_", " ")} broke. Repair it at the Hub Blacksmith.', "the repair message")
		check(msg ~= nil and #msg <= 72, "short for a phone")
	end)

	test("OT-443 broken weapon: a broken weapon cannot be equipped or swung", function()
		local src = fs.readFile(GAME .. "/shared/src/server/Melee.luau")
		local find = string.match(src, "local function findRaidGear.-\nend")
		check(find ~= nil, "findRaidGear found")
		check(
			find ~= nil and string.find(find, "gear.durability > 0", 1, true) ~= nil,
			"only an instance with durability above 0 is picked"
		)
		check(string.find(src, "findRaidGear(player, itemId)", 1, true) ~= nil, "equip goes through findRaidGear")
	end)
end
