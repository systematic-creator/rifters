--!strict
-- Tests: OT-539, first premium emotes as pure data with pose/caption fallback
-- (Game Bible rev 70, section 14; spec 11 section 4). No asset ids, no product
-- ids, no prices, and every emote stays disabled by default: this spec only
-- checks data and the pure canPerform rule.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(t: any)
	local Emotes = t.loadModule(t.SHARED .. "PremiumEmotes.luau")
	local Catalog = t.loadModule(t.SHARED .. "PremiumCatalog.luau")
	local PremiumCosmetics = t.loadModule(t.SHARED .. "PremiumCosmetics.luau")
	local Cosmetics = t.Cosmetics
	local check = t.check
	local eq = t.eq
	local test = t.test

	print("ot-539 premium emotes")

	test("ot-539: list holds the first emotes in display order, frozen", function()
		check(table.isfrozen(Emotes) and table.isfrozen(Emotes.List), "module and list are frozen")
		check(#Emotes.List >= 1, "at least one emote")
		local expected = {
			{ "emote_rift_wave", "Rift Wave", 3 },
			{ "emote_realm_point", "Realm Point", 3 },
			{ "emote_lantern_bow", "Lantern Bow", 4 },
			{ "emote_victory_twirl", "Victory Twirl", 5 },
		}
		eq(#Emotes.List, #expected, "emote count")
		for i, want in expected do
			local entry = Emotes.List[i]
			eq(entry.id, want[1], "id " .. i)
			eq(entry.name, want[2], "name " .. i)
			eq(entry.cooldownSeconds, want[3], "cooldown " .. i)
			check(table.isfrozen(entry), entry.id .. ": entry frozen")
			check(type(entry.pose) == "string" and #entry.pose > 0, entry.id .. ": pose spec present")
			eq(Emotes.get(entry.id), entry, entry.id .. ": get by id")
			eq(Emotes.ById[entry.id], entry, entry.id .. ": ById by id")
			check(Emotes.isPremiumEmote(entry.id), entry.id .. ": is a premium emote")
		end
		eq(Emotes.get("emote_folded_star"), nil, "no extra emote is invented")
	end)

	test("ot-539: every emote defaults disabled and is bound, with no gameplay advantage", function()
		local allowed = {
			id = true,
			name = true,
			pose = true,
			caption = true,
			cooldownSeconds = true,
			bound = true,
			enabledByDefault = true,
		}
		for _, entry in Emotes.List do
			eq(entry.enabledByDefault, false, entry.id .. ": disabled by default")
			eq(entry.bound, true, entry.id .. ": bound to owner")
			check(
				type(entry.cooldownSeconds) == "number" and entry.cooldownSeconds > 0,
				entry.id .. ": positive cooldown"
			)
			for key in entry do
				check(allowed[key] == true, entry.id .. ": unexpected field " .. tostring(key))
			end
			-- No field that could carry a gameplay advantage.
			eq(entry.speed, nil, entry.id .. ": no speed")
			eq(entry.damage, nil, entry.id .. ": no damage")
			eq(entry.credits, nil, entry.id .. ": no Credits value")
			eq(entry.fp, nil, entry.id .. ": no FP value")
			eq(entry.loot, nil, entry.id .. ": no loot")
		end
	end)

	test("ot-539: captions are optional, 13+ and alcohol-free; copy uses Rifters and Realm", function()
		local sawCaption = false
		local sawNoCaption = false
		for _, entry in Emotes.List do
			if entry.caption == nil then
				sawNoCaption = true
			else
				sawCaption = true
				check(type(entry.caption) == "string" and #entry.caption > 0, entry.id .. ": caption non-empty")
			end
			local text =
				string.lower(entry.id .. " " .. entry.name .. " " .. entry.pose .. " " .. (entry.caption or ""))
			for _, banned in { "beer", "wine", "whiskey", "alcohol", "saloon", "blood", "gore", "corpse" } do
				check(string.find(text, banned, 1, true) == nil, entry.id .. ": no banned word " .. banned)
			end
		end
		check(sawCaption, "at least one emote carries a caption line")
		check(sawNoCaption, "caption is optional: at least one emote has none")
		eq(Emotes.get("emote_rift_wave").caption, "Hello, Rifters!", "Rifters caption")
		eq(Emotes.get("emote_victory_twirl").caption, "We made it back to the Realm!", "Realm caption")
	end)

	test("ot-539: no invented asset, product or price ids anywhere", function()
		for _, entry in Emotes.List do
			eq(entry.assetId, nil, entry.id .. ": no asset id")
			eq(entry.animationId, nil, entry.id .. ": no animation id")
			eq(entry.productId, nil, entry.id .. ": no product id")
			eq(entry.passId, nil, entry.id .. ": no pass id")
			eq(entry.price, nil, entry.id .. ": no price")
			check(string.sub(entry.id, 1, 6) == "emote_", entry.id .. ": emote_ prefix")
		end
		local src = t.fs.readFile(t.SHARED .. "PremiumEmotes.luau")
		for _, banned in
			{
				"rbxassetid",
				"assetId =",
				"animationId =",
				"productId =",
				"passId =",
				"price =",
				'GetService("MarketplaceService")',
				"http",
			}
		do
			check(string.find(src, banned, 1, true) == nil, "module source has no " .. banned)
		end
	end)

	test("ot-539: ids are unique and never collide with cosmetic ids", function()
		local seen = {}
		for _, entry in Emotes.List do
			check(seen[entry.id] == nil, entry.id .. ": unique")
			seen[entry.id] = true
			eq(PremiumCosmetics.get(entry.id), nil, entry.id .. ": not a premium cosmetic id")
			eq(Catalog.get(entry.id), nil, entry.id .. ": not a premium catalog key")
			eq(Cosmetics.get(entry.id), nil, entry.id .. ": not an earned cosmetic id")
		end
		for _, cosmetic in PremiumCosmetics.List do
			check(seen[cosmetic.id] == nil, cosmetic.id .. ": cosmetic id is not an emote")
			eq(Emotes.get(cosmetic.id), nil, cosmetic.id .. ": cosmetic id does not resolve as emote")
		end
		for _, product in Catalog.List do
			check(seen[product.key] == nil, product.key .. ": catalog key is not an emote")
			eq(Emotes.get(product.key), nil, product.key .. ": catalog key does not resolve as emote")
		end
		for _, earned in Cosmetics.List do
			check(seen[earned.id] == nil, earned.id .. ": earned id is not an emote")
			eq(Emotes.get(earned.id), nil, earned.id .. ": earned id does not resolve as emote")
		end
	end)

	test("ot-539: canPerform requires an entitlement for that emote", function()
		local wave = "emote_rift_wave"
		local bow = "emote_lantern_bow"
		check(Emotes.canPerform(wave, { [wave] = true }, 100, nil), "entitled wave performs")
		check(Emotes.canPerform(wave, { wave }, 100, nil), "list-form entitlement performs")
		eq(Emotes.canPerform(wave, {}, 100, nil), false, "empty entitlements refuse")
		eq(Emotes.canPerform(wave, nil, 100, nil), false, "nil entitlements refuse")
		eq(Emotes.canPerform(wave, { [bow] = true }, 100, nil), false, "another emote's entitlement refuses")
		eq(Emotes.canPerform(wave, { [wave] = false }, 100, nil), false, "a false entitlement refuses")
		eq(Emotes.canPerform(wave, { [wave] = 1 }, 100, nil), false, "a count is not an entitlement")
		eq(Emotes.canPerform(wave, wave, 100, nil), false, "a string is not an entitlement table")
		eq(
			Emotes.canPerform("cosmetic_glasswing_beam", { cosmetic_glasswing_beam = true }, 100, nil),
			false,
			"cosmetic ids never perform as emotes"
		)
		eq(Emotes.canPerform("unknown_emote", { unknown_emote = true }, 100, nil), false, "unknown ids never perform")
		-- Entitlement alone still never enables a sale: the data stays disabled.
		eq(Emotes.get(wave).enabledByDefault, false, "entitled emote still defaults disabled")
	end)

	test("ot-539: canPerform respects each emote's cooldown", function()
		local wave = "emote_rift_wave" -- 3 s
		local twirl = "emote_victory_twirl" -- 5 s
		local owned = { [wave] = true, [twirl] = true }
		check(Emotes.canPerform(wave, owned, 100, nil), "never used: performs")
		eq(Emotes.canPerform(wave, owned, 100, 100), false, "same instant refuses")
		eq(Emotes.canPerform(wave, owned, 102.9, 100), false, "inside cooldown refuses")
		check(Emotes.canPerform(wave, owned, 103, 100), "exactly at cooldown performs")
		check(Emotes.canPerform(wave, owned, 200, 100), "after cooldown performs")
		eq(Emotes.canPerform(twirl, owned, 104, 100), false, "longer cooldown still refuses at 4 s")
		check(Emotes.canPerform(twirl, owned, 105, 100), "longer cooldown performs at 5 s")
		eq(Emotes.canPerform(wave, owned, 99, 100), false, "a lastUsed in the future refuses")
		eq(Emotes.canPerform(wave, owned, 103, nil), true, "nil lastUsed never blocks")
	end)

	test("ot-539: malformed input is handled without errors", function()
		eq(Emotes.get(nil), nil, "get nil")
		eq(Emotes.get(42), nil, "get a number")
		eq(Emotes.get({}), nil, "get a table")
		eq(Emotes.get(""), nil, "get an empty string")
		eq(Emotes.isPremiumEmote(nil), false, "nil is not a premium emote")
		eq(Emotes.isPremiumEmote(42), false, "a number is not a premium emote")
		local wave = "emote_rift_wave"
		local owned = { [wave] = true }
		eq(Emotes.canPerform(nil, owned, 100, nil), false, "nil id refuses")
		eq(Emotes.canPerform({}, owned, 100, nil), false, "table id refuses")
		eq(Emotes.canPerform(wave, owned, nil, nil), false, "nil now refuses")
		eq(Emotes.canPerform(wave, owned, "100", nil), false, "string now refuses")
		eq(Emotes.canPerform(wave, owned, 0 / 0, nil), false, "NaN now refuses")
		eq(Emotes.canPerform(wave, owned, math.huge, nil), false, "infinite now refuses")
		eq(Emotes.canPerform(wave, owned, -1, nil), false, "negative now refuses")
		eq(Emotes.canPerform(wave, owned, 100, "100"), false, "string lastUsed refuses")
		eq(Emotes.canPerform(wave, owned, 100, 0 / 0), false, "NaN lastUsed refuses")
		eq(Emotes.canPerform(wave, owned, 100, -1), false, "negative lastUsed refuses")
		eq(Emotes.canPerform(wave, owned, 100, {}), false, "table lastUsed refuses")
	end)
end
