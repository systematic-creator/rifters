-- Tests: OT-501 free Camp Kit, part 2 (spec 06 section 4.2, D89, D107). A kit is claimed at the
-- stash only while nothing packed is a weapon, and joins the next raid; kit items are worth 0,
-- cannot be sold or salvaged, stay out of the vault, and the ones brought back go to the camp
-- stash, apart from the stash a trader, a bench or a deliver quest reads. Loaded by
-- games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local fs = ctx.fs
	local Config = ctx.Config
	local ItemDb = ctx.ItemDb
	local SHARED = ctx.SHARED
	local SRC = ctx.GAME .. "/shared/src/"

	print("ot-501 camp kit claim")

	local CampKit = ctx.loadModule(SHARED .. "CampKit.luau")
	local deps = {
		Config = Config,
		ItemDb = ItemDb,
		Weapons = ctx.loadModule(SHARED .. "Weapons.luau"),
		WeaponAffix = ctx.loadModule(SHARED .. "WeaponAffix.luau"),
		CampKit = CampKit,
	}
	local Stash = ctx.loadModule(SHARED .. "Stash.luau", {
		script = {
			Parent = {
				Config = "Config",
				ItemDb = "ItemDb",
				Weapons = "Weapons",
				WeaponAffix = "WeaponAffix",
				CampKit = "CampKit",
			},
		},
		require = function(name: string): any
			return deps[name] or error("no module " .. tostring(name))
		end,
	})
	local CAP = Config.StashItemCap

	local function fresh(): any
		local p = Stash.defaultProfile(Config)
		p.stash = { bandage = 3, battery = 1 }
		return p
	end
	-- counts compare by value (eq compares tables by reference)
	local function same(a: any, b: any, label: string)
		local function text(t: any): string
			if type(t) ~= "table" then
				return tostring(t)
			end
			local keys = {}
			for k in t do
				table.insert(keys, k)
			end
			table.sort(keys)
			local parts = {}
			for _, k in keys do
				table.insert(parts, `{k}={t[k]}`)
			end
			return "{" .. table.concat(parts, ",") .. "}"
		end
		eq(text(a), text(b), label)
	end
	local function campGear(p: any): { any }
		local out = {}
		for _, g in p.gear do
			if g.camp == true then
				table.insert(out, g)
			end
		end
		return out
	end

	test("OT-501 a kit is claimed only with no weapon packed, once, outside a raid", function()
		same(Stash.CampKitContents, CampKit.Contents, "the kit is the CampKit contents (D89)")
		local p = fresh()
		local ok, why = Stash.claimCampKit(p)
		check(ok and why == nil, "no weapon packed: claimed")
		check(p.campKit == true, "recorded for the next raid")
		ok, why = Stash.claimCampKit(p)
		check(not ok and why == "claimed", "one kit at a time")

		local armed = fresh()
		local blade = Stash.newGear(armed, "machete")
		table.insert(armed.gear, blade)
		table.insert(armed.loadoutGear, blade.uid)
		ok, why = Stash.claimCampKit(armed)
		check(not ok and why == "has_weapon", "a packed weapon: no kit")
		eq(armed.campKit, nil, "nothing recorded")
		-- a weapon in the stash that is not packed does not block the claim
		local owner = fresh()
		table.insert(owner.gear, Stash.newGear(owner, "machete"))
		check(Stash.claimCampKit(owner), "an unpacked weapon in the stash does not count")

		local busy = fresh()
		check(Stash.beginRaid(busy, "slasher_town", "r1", 100), "raid started")
		ok, why = Stash.claimCampKit(busy)
		check(not ok and why == "in_raid", "not during a raid")
	end)

	test("OT-501 the kit joins the next raid; the stash pays for none of it", function()
		local p = fresh()
		p.loadout = { bandage = 1 }
		Stash.claimCampKit(p)
		check(Stash.beginRaid(p, "slasher_town", "r1", 100), "raid started")
		local raid = p.raid
		eq(p.campKit, nil, "the claim is used")
		eq(p.stash.bandage, 2, "only the packed bandage left the stash")
		eq(p.stash.battery, 1, "the kit battery is not taken from the stash")
		eq(raid.items.bandage, 3, "1 packed + 2 kit bandages")
		eq(raid.items.battery, 1, "kit battery")
		eq(raid.items.zip_soda, 1, "kit Zip Soda")
		eq(raid.items.crowbar, 1, "the kit crowbar (weapon count mirror)")
		eq(#raid.gear, 1, "one weapon instance")
		check(raid.gear[1].id == "crowbar" and raid.gear[1].camp == true, "the crowbar is a kit weapon")
		same(raid.camp, CampKit.Contents, "the raid records the kit units")
		-- packing a weapon after claiming drops the claim at deploy (no weapon, no kit)
		local q = fresh()
		Stash.claimCampKit(q)
		local blade = Stash.newGear(q, "machete")
		table.insert(q.gear, blade)
		table.insert(q.loadoutGear, blade.uid)
		check(Stash.beginRaid(q, "slasher_town", "r2", 100), "raid started")
		eq(q.raid.camp, nil, "no kit with a weapon packed")
		eq(q.raid.items.crowbar, nil, "no kit crowbar")
		eq(q.campKit, nil, "and the claim is spent")
	end)

	test("OT-501 kit items brought back go to the camp stash, never the stash", function()
		local p = fresh()
		Stash.claimCampKit(p)
		Stash.beginRaid(p, "slasher_town", "r1", 100)
		local kitCrowbar = p.raid.gear[1]
		-- used one kit bandage, found 2 more bandages and a scrap
		local carried = { bandage = 3, battery = 1, zip_soda = 1, crowbar = 1, scrap = 1 }
		Stash.extract(p, carried, 50, "slasher_town", 200, CAP)
		eq(p.stash.bandage, 3 + 1, "3 at home + the 1 found bandage beyond the 2 kit ones")
		eq(p.stash.battery, 1, "the kit battery did not join the stash")
		eq(p.stash.zip_soda, nil, "nor the Zip Soda")
		eq(p.stash.scrap, 1, "found loot banks as usual")
		same(p.campStash, { bandage = 2, battery = 1, zip_soda = 1 }, "kit units in the camp stash")
		local camp = campGear(p)
		eq(#camp, 1, "the kit crowbar came back")
		eq(camp[1].uid, kitCrowbar.uid, "the same instance")
		eq(Stash.gearValue(camp[1], ItemDb, Config), 0, "a kit weapon is worth 0")
		local plain = Stash.newGear(p, "crowbar")
		check(Stash.gearValue(plain, ItemDb, Config) > 0, "a found crowbar keeps its value")
		-- a kit unit used up in the raid is simply gone
		local q = fresh()
		Stash.claimCampKit(q)
		Stash.beginRaid(q, "slasher_town", "r2", 100)
		Stash.extract(q, { bandage = 1 }, 0, "slasher_town", 200, CAP)
		same(q.campStash, { bandage = 1 }, "only what was carried out")
		eq(#campGear(q), 0, "the crowbar was dropped")
	end)

	test("OT-501 kit items cannot be sold, salvaged, delivered or vaulted", function()
		local p = fresh()
		Stash.claimCampKit(p)
		Stash.beginRaid(p, "slasher_town", "r1", 100)
		Stash.extract(p, { crowbar = 1, battery = 1 }, 0, "slasher_town", 200, CAP)
		local kit = campGear(p)[1]
		-- the trader, the salvage bench and faction deliver claims take instances through
		-- cheapestGear(sellableOnly): the kit crowbar is never offered
		eq(#Stash.cheapestGear(p, "crowbar", 1, ItemDb, Config, true), 0, "never sold or salvaged by id")
		table.insert(p.gear, Stash.newGear(p, "crowbar"))
		local sold = Stash.cheapestGear(p, "crowbar", 2, ItemDb, Config, true)
		eq(#sold, 1, "only the found crowbar")
		check(sold[1].camp ~= true, "not the kit one")
		check(Stash.isCampGear(kit), "the uid is a kit weapon (HubServer refuses its sale and salvage)")
		-- the vault
		check(not Stash.mayVault(p, kit.uid), "a kit weapon never goes in the vault")
		check(Stash.mayVault(p, sold[1].uid), "a found weapon may")
		check(Stash.mayVault(p, "bandage"), "stash counts hold no kit units")
		check(not Stash.mayVault(p, "zip_soda"), "kit units are not in the stash to move")
		eq(p.campStash.battery, 1, "the kit battery sits in the camp stash")
		eq(p.stash.battery, 1, "apart from the stash battery a trader can buy")
		-- the CampKit rules agree
		check(not CampKit.canSell({ id = "crowbar", camp = true }), "rules: no sale")
		check(not CampKit.canSalvage({ id = "crowbar", camp = true }), "rules: no salvage")
		check(not CampKit.canStore({ id = "crowbar", camp = true }, "vault"), "rules: no vault")
		check(CampKit.canStore({ id = "crowbar", camp = true }, "stash"), "rules: stash is fine")
		eq(CampKit.value({ id = "crowbar", camp = true }, 40), 0, "rules: worth 0")
	end)

	test("OT-501 a cancelled deploy returns the claim; a recover banks kit units apart; death loses them", function()
		local p = fresh()
		p.loadout = { bandage = 1 }
		Stash.claimCampKit(p)
		Stash.beginRaid(p, "slasher_town", "r1", 100)
		Stash.cancelRaid(p, CAP)
		eq(p.stash.bandage, 3, "the packed bandage is back")
		eq(p.stash.zip_soda, nil, "no kit item joined the stash")
		eq(#campGear(p), 0, "the kit crowbar is not kept")
		eq(p.campKit, true, "the claim is back for the retry")
		eq(p.campStash, nil, "nothing banked")

		local r = fresh()
		Stash.claimCampKit(r)
		Stash.beginRaid(r, "slasher_town", "r2", 100)
		Stash.checkpoint(r, { bandage = 2, battery = 1, crowbar = 1, scrap = 2 }, 150)
		Stash.recover(r, 300, CAP)
		eq(r.stash.scrap, 2, "found loot back")
		eq(r.stash.bandage, 3, "stash bandages unchanged")
		same(r.campStash, { bandage = 2, battery = 1 }, "kit units to the camp stash")
		eq(#campGear(r), 1, "the kit crowbar back as a kit weapon")

		local d = fresh()
		Stash.claimCampKit(d)
		Stash.beginRaid(d, "slasher_town", "r3", 100)
		Stash.lose(d, "slasher_town", "died", 200)
		eq(d.campStash, nil, "lost with the raid")
		eq(#campGear(d), 0, "and the crowbar")
	end)

	test("OT-501 the save keeps kit state; hostile values add nothing", function()
		local p = fresh()
		Stash.claimCampKit(p)
		Stash.beginRaid(p, "slasher_town", "r1", 100)
		local serde = require("@lune/serde")
		local raw = serde.decode("json", serde.encode("json", p))
		local back = Stash.sanitize(raw, ItemDb, Config)
		same(back.raid.camp, CampKit.Contents, "the raid's kit units survive a save")
		check(back.raid.gear[1].camp == true, "the kit crowbar stays a kit weapon")
		Stash.extract(back, { battery = 1, crowbar = 1 }, 0, "slasher_town", 200, CAP)
		local again = Stash.sanitize(serde.decode("json", serde.encode("json", back)), ItemDb, Config)
		same(again.campStash, { battery = 1 }, "the camp stash survives a save")
		eq(#campGear(again), 1, "and the kit weapon in the stash")
		-- hostile or absent
		local old = Stash.sanitize({ version = 10, coins = 5 }, ItemDb, Config)
		check(old.campKit == nil and old.campStash == nil, "a record without them loads with none")
		eq(old.version, Stash.Version, "no version bump")
		local bad = Stash.sanitize({
			version = 10,
			campKit = "yes",
			campStash = { bandage = -4, nope = 9, crowbar = 3, battery = 1e12 },
		}, ItemDb, Config)
		eq(bad.campKit, nil, "only true is a claim")
		same(bad.campStash, { battery = CAP }, "clamped; unknown ids and weapon counts dropped")
	end)

	test("OT-501 the hub claims at deploy and refuses kit sales and salvage", function()
		local hub = fs.readFile(SRC .. "server/HubServer.luau")
		local claimAt = hub:find("HubServer.claimCampKit(profile) -- OT-501", 1, true)
		local beginAt = hub:find("if Stash.beginRaid(profile, squad.mapId", 1, true)
		check(claimAt ~= nil and beginAt ~= nil and claimAt < beginAt, "claimed at the stash before the raid starts")
		check(hub:find("return Stash.claimCampKit(profile)", 1, true) ~= nil, "the Stash rule decides")
		check(
			hub:find(
				"elseif g and Stash.isCampGear(g) then\n\t\t\t\t\tmessage(player, HubServer.CampKitNoSale)",
				1,
				true
			) ~= nil,
			"the trader refuses a kit weapon"
		)
		check(
			hub:find("elseif Stash.isCampGear(g) then\n\t\t\t\treturn false, HubServer.CampKitNoSalvage", 1, true)
				~= nil,
			"the salvage bench refuses a kit weapon"
		)
		check(hub:find("campStash = profile.campStash or {}", 1, true) ~= nil, "the hub shows the camp stash")
	end)
end
