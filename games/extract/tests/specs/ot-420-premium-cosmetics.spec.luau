--!strict
-- Tests: OT-420, first premium cosmetics as pure data with equip and display
-- rules (Game Bible rev 70, section 14). No asset ids, no prices, and every
-- product stays disabled: this spec only checks data and pure rules.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(t: any)
	local Premium = t.loadModule(t.SHARED .. "PremiumCosmetics.luau")
	local Cosmetics = t.Cosmetics
	local check = t.check
	local eq = t.eq
	local test = t.test

	print("ot-420 premium cosmetics")

	test("ot-420: list holds exactly the two first cosmetics in display order", function()
		check(table.isfrozen(Premium) and table.isfrozen(Premium.List), "module and list are frozen")
		eq(#Premium.List, 2, "two cosmetics")
		local beam = Premium.List[1]
		eq(beam.id, "cosmetic_glasswing_beam", "beam id")
		eq(beam.name, "Glasswing Beam", "beam name")
		eq(beam.kind, "beam", "beam kind")
		eq(#beam.color, 3, "beam colour has three channels")
		local pack = Premium.List[2]
		eq(pack.id, "cosmetic_patched_wanderer_pack", "pack id")
		eq(pack.name, "Patched Wanderer Pack", "pack name")
		eq(pack.kind, "backpack", "pack kind")
		eq(#pack.color, 3, "pack colour has three channels")
		check(type(pack.material) == "string" and #pack.material > 0, "pack names a primitive material")
		for _, entry in Premium.List do
			check(table.isfrozen(entry) and table.isfrozen(entry.color), entry.id .. ": entry and colour frozen")
			eq(Premium.get(entry.id), entry, entry.id .. ": get by id")
			eq(Premium.ById[entry.id], entry, entry.id .. ": ById by id")
			check(Premium.isPremiumCosmetic(entry.id), entry.id .. ": is a premium cosmetic")
		end
		eq(Premium.get("cosmetic_folded_star_pack"), nil, "no third cosmetic is invented")
	end)

	test("ot-420: ids are unique and disjoint from earned Cosmetics ids", function()
		local seen = {}
		for _, entry in Premium.List do
			check(seen[entry.id] == nil, entry.id .. ": unique")
			seen[entry.id] = true
			eq(Cosmetics.get(entry.id), nil, entry.id .. ": not an earned cosmetic id")
		end
		for _, earned in Cosmetics.List do
			check(seen[earned.id] == nil, earned.id .. ": earned id is not premium")
			eq(Premium.get(earned.id), nil, earned.id .. ": earned id does not resolve as premium")
		end
		local glasswing = Premium.get("cosmetic_glasswing_beam")
		for _, earned in Cosmetics.List do
			check(
				table.concat(glasswing.color, ",") ~= table.concat(earned.color, ","),
				"glasswing differs from " .. earned.id
			)
		end
		check(
			table.concat(glasswing.color, ",") ~= table.concat(Cosmetics.defaultBeam, ","),
			"glasswing differs from the default beam"
		)
	end)

	test("ot-420: beam brightness and range equal the default beam, with no gameplay value", function()
		local beam = Premium.get("cosmetic_glasswing_beam")
		-- The server SpotLight defaults asserted by the flashlight cosmetics spec.
		eq(beam.brightness, 3, "brightness matches the default beam")
		eq(beam.range, 60, "range matches the default beam")
		eq(Premium.BeamBrightness, beam.brightness, "module brightness matches the beam entry")
		eq(Premium.BeamRange, beam.range, "module range matches the beam entry")
		eq(
			table.concat(Premium.DefaultBeam, ","),
			table.concat(Cosmetics.defaultBeam, ","),
			"default beam matches Cosmetics"
		)
		local pack = Premium.get("cosmetic_patched_wanderer_pack")
		eq(pack.brightness, nil, "backpack carries no beam brightness")
		eq(pack.range, nil, "backpack carries no beam range")
	end)

	test("ot-420: no asset id, price or product id fields anywhere", function()
		local allowed =
			{ id = true, name = true, kind = true, color = true, brightness = true, range = true, material = true }
		for _, entry in Premium.List do
			for key in entry do
				check(allowed[key] == true, entry.id .. ": unexpected field " .. tostring(key))
			end
			eq(entry.assetId, nil, entry.id .. ": no asset id")
			eq(entry.price, nil, entry.id .. ": no price")
			eq(entry.productId, nil, entry.id .. ": no product id")
			eq(entry.passId, nil, entry.id .. ": no pass id")
		end
		local src = t.fs.readFile(t.SHARED .. "PremiumCosmetics.luau")
		for _, banned in
			{ 'GetService("MarketplaceService")', "rbxassetid", "assetId =", "productId =", "passId =", "price =" }
		do
			check(string.find(src, banned, 1, true) == nil, "module source has no " .. banned)
		end
	end)

	test("ot-420: equip is refused without an entitlement for that id", function()
		local beamId = "cosmetic_glasswing_beam"
		local packId = "cosmetic_patched_wanderer_pack"
		check(Premium.canEquip(beamId, { [beamId] = true }), "entitled beam equips")
		check(Premium.canEquip(packId, { [packId] = true }), "entitled pack equips")
		check(Premium.canEquip(beamId, { beamId }), "list-form entitlement equips")
		eq(Premium.canEquip(beamId, {}), false, "empty entitlements refuse")
		eq(Premium.canEquip(beamId, nil), false, "nil entitlements refuse")
		eq(Premium.canEquip(beamId, { [packId] = true }), false, "another cosmetic's entitlement refuses")
		eq(Premium.canEquip(beamId, { [beamId] = false }), false, "a false entitlement refuses")
		eq(Premium.canEquip(beamId, { [beamId] = 1 }), false, "a count is not an entitlement")
		eq(Premium.canEquip(beamId, beamId), false, "a string is not an entitlement table")
		eq(Premium.canEquip("beam_amber", { beam_amber = true }), false, "earned ids never equip as premium")
		eq(Premium.canEquip("unknown_cosmetic", { unknown_cosmetic = true }), false, "unknown ids never equip")
	end)

	test("ot-420: display returns the look, and nil for unknown or malformed ids", function()
		local beam = Premium.display("cosmetic_glasswing_beam")
		eq(beam.kind, "beam", "beam look kind")
		eq(beam.brightness, 3, "beam look brightness")
		eq(beam.range, 60, "beam look range")
		local pack = Premium.display("cosmetic_patched_wanderer_pack")
		eq(pack.kind, "backpack", "pack look kind")
		check(type(pack.material) == "string" and #pack.material > 0, "pack look names its material")
		-- Display is a preview only: it needs no entitlement.
		check(Premium.display("cosmetic_glasswing_beam") ~= nil, "display works without entitlements")
		eq(Premium.display("beam_amber"), nil, "earned ids have no premium display")
		eq(Premium.display("unknown_cosmetic"), nil, "unknown id display")
		eq(Premium.display(nil), nil, "nil id display")
		eq(Premium.display(42), nil, "numeric id display")
		eq(Premium.display({}), nil, "table id display")
		eq(Premium.display(""), nil, "empty id display")
	end)

	test("ot-420: resolveBeam falls back to the earned or default beam", function()
		local beamId = "cosmetic_glasswing_beam"
		local premiumColor = Premium.get(beamId).color
		local earned = Cosmetics.get("beam_amber").color
		local resolved = Premium.resolveBeam(beamId, { [beamId] = true }, earned)
		eq(table.concat(resolved, ","), table.concat(premiumColor, ","), "entitled premium beam wins")
		check(resolved ~= premiumColor, "the resolved colour is a copy the caller may use")
		eq(
			table.concat(Premium.resolveBeam(beamId, {}, earned), ","),
			table.concat(earned, ","),
			"unentitled premium falls back to the earned beam"
		)
		eq(
			table.concat(Premium.resolveBeam(beamId, { [beamId] = true }, nil), ","),
			table.concat(premiumColor, ","),
			"entitled premium needs no earned beam"
		)
		eq(
			table.concat(
				Premium.resolveBeam("cosmetic_patched_wanderer_pack", { cosmetic_patched_wanderer_pack = true }, earned),
				","
			),
			table.concat(earned, ","),
			"a backpack never resolves as a beam"
		)
		eq(
			table.concat(Premium.resolveBeam(nil, nil, earned), ","),
			table.concat(earned, ","),
			"no premium equipped keeps the earned beam"
		)
		eq(
			table.concat(Premium.resolveBeam(nil, nil, Cosmetics.get("beam_amber")), ","),
			table.concat(earned, ","),
			"an earned cosmetic entry resolves to its colour"
		)
		eq(
			table.concat(Premium.resolveBeam(nil, nil, nil), ","),
			table.concat(Cosmetics.defaultBeam, ","),
			"no premium and no earned beam gives the default beam"
		)
		eq(
			table.concat(Premium.resolveBeam("unknown_cosmetic", { unknown_cosmetic = true }, nil), ","),
			table.concat(Cosmetics.defaultBeam, ","),
			"an unknown premium id gives the default beam"
		)
	end)

	test("ot-420: malformed input is handled without errors", function()
		eq(Premium.get(nil), nil, "get nil")
		eq(Premium.get(42), nil, "get a number")
		eq(Premium.get({}), nil, "get a table")
		eq(Premium.get(""), nil, "get an empty string")
		eq(Premium.isPremiumCosmetic(nil), false, "nil is not a premium cosmetic")
		eq(Premium.isPremiumCosmetic(42), false, "a number is not a premium cosmetic")
		eq(Premium.canEquip(nil, nil), false, "canEquip nil, nil")
		eq(Premium.canEquip({}, {}), false, "canEquip a table id")
		eq(Premium.canEquip("cosmetic_glasswing_beam", "owned"), false, "canEquip a string entitlement")
		eq(Premium.canEquip("cosmetic_glasswing_beam", 1), false, "canEquip a numeric entitlement")
		local default = table.concat(Cosmetics.defaultBeam, ",")
		eq(table.concat(Premium.resolveBeam(nil, nil, "beam_amber"), ","), default, "a bare earned id is not a colour")
		eq(
			table.concat(Premium.resolveBeam(nil, nil, { 255, 0 }), ","),
			default,
			"a short colour falls back to default"
		)
		eq(
			table.concat(Premium.resolveBeam(nil, nil, { 255, 0, 999 }), ","),
			default,
			"an out-of-range colour falls back"
		)
		eq(table.concat(Premium.resolveBeam(nil, nil, { "255", 0, 0 }), ","), default, "a string channel falls back")
		eq(table.concat(Premium.resolveBeam({}, {}, {}), ","), default, "all-malformed resolve gives the default beam")
		eq(
			table.concat(Premium.resolveBeam("cosmetic_glasswing_beam", { 200, 220, 255 }), ","),
			"200,220,255",
			"a colour in place of entitlements is the earned beam, never an entitlement"
		)
	end)
end
