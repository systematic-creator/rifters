--!strict
-- Tests: OT-530 region cards (spec 08 sections 4.2 and 13, spec 05 section 11, D324, D332, D383).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local Card = ctx.loadModule(ctx.SHARED .. "RegionCardModel.luau")
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test

	local function has(text: string, needle: string): boolean
		return string.find(text, needle, 1, true) ~= nil
	end

	local function materialIds(card: any): string
		local parts: { string } = {}
		for _, material in card.favourites do
			table.insert(parts, material.id)
		end
		return table.concat(parts, ",")
	end

	test("OT-530 tier 1 card shows no tier warning", function()
		local card = Card.build({ regionId = "slasher_town", tier = 1 })
		eq(card.name, "Slasher Town", "name")
		eq(card.tier, 1, "tier 1")
		eq(card.levelBand.min, 1, "tier 1 band min")
		eq(card.levelBand.max, 8, "tier 1 band max")
		eq(card.levelBandText, "Lv 1 to 8", "tier 1 band text")
		eq(card.showTierWarning, false, "tier 1 shows no warning")
		eq(card.tierWarningText, nil, "tier 1 has no warning text")
		eq(Card.warningText(1), nil, "warningText is nil at tier 1")
		eq(card.tierWarningBlocks, false, "no warning never blocks")
		eq(card.recommendedLevel, 1, "tier 1 recommended level")
		eq(card.recommendedPrestige, 0, "tier 1 recommended prestige rank")
	end)

	test("OT-530 higher tier warning names the recommended level and prestige rank and offers Continue", function()
		local card = Card.build({ regionId = "whisperwood", tier = 5 })
		eq(card.tier, 5, "tier 5")
		eq(card.levelBandText, "Lv 34 to 45", "tier 5 band text")
		eq(card.showTierWarning, true, "a higher tier shows the warning")
		check(card.tierWarningText ~= nil, "warning text is present")
		local text = card.tierWarningText :: string
		check(has(text, "recommended level 35"), "warning names the recommended level from spec 05 section 11")
		check(has(text, "prestige rank 1"), "warning names the recommended prestige rank from spec 05 section 11")
		check(has(text, "Continue"), "warning always offers Continue")
		eq(card.continueLabel, "Continue", "the Continue choice is always there")
		eq(card.tierWarningBlocks, false, "the warning never blocks entry")
		eq(card.recommendedLevel, 35, "recommended level field")
		eq(card.recommendedPrestige, 1, "recommended prestige field")

		-- Every higher tier follows the spec 05 section 11 table (D332).
		local expected = {
			[2] = { 8, 0 },
			[3] = { 16, 0 },
			[4] = { 25, 0 },
			[6] = { 45, 1 },
			[7] = { 55, 2 },
			[11] = { 95, 5 },
		}
		for tier, want in expected do
			local info = Card.tierInfo(tier)
			eq(info.recommendedLevel, want[1], `tier {tier} recommended level`)
			eq(info.recommendedPrestige, want[2], `tier {tier} recommended prestige rank`)
			local warning = Card.warningText(tier)
			check(warning ~= nil and has(warning, "Continue"), `tier {tier} warning offers Continue`)
		end
	end)

	test("OT-530 locked card shows the main questline that opens it, for every player", function()
		local forest = Card.build({ regionId = "forest_cabin", tier = 1, unlocked = false })
		eq(forest.locked, true, "Forest Cabin is locked")
		eq(forest.unlocked, false, "Forest Cabin is not unlocked")
		check(has(forest.unlockRequirementText, "Forest Cabin"), "the requirement names Forest Cabin")
		check(has(forest.unlockRequirementText, "Slasher Town"), "the requirement names the opening questline's region")
		check(has(forest.unlockRequirementText, "main questline"), "the requirement names the main questline")
		check(has(forest.unlockRequirementText, "quest board"), "the requirement points to the quest board")

		local rust = Card.build({ regionId = "rust_junction", tier = 1, unlocked = false })
		eq(rust.locked, true, "Rust Junction is locked")
		check(has(rust.unlockRequirementText, "Rust Junction"), "the requirement names Rust Junction")
		check(has(rust.unlockRequirementText, "Dust Creek"), "the requirement names the opening questline's region")
		check(has(rust.unlockRequirementText, "main questline"), "Rust Junction names the main questline")

		-- D383: the same friendly wording for every player, existing players
		-- included, so there is no separate existing-player wording to show.
		local again = Card.build({ regionId = "forest_cabin", tier = 1, unlocked = false })
		eq(again.unlockRequirementText, forest.unlockRequirementText, "locked wording is the same for every player")

		-- A caller-named questline wins, and an open card needs no questline.
		local named = Card.build({
			regionId = "forest_cabin",
			tier = 1,
			unlocked = false,
			lockedByName = "Lantern's Rest",
		})
		check(has(named.unlockRequirementText, "Lantern's Rest"), "a named Realm questline is shown")
		check(has(named.unlockRequirementText, "main questline"), "the named wording still says main questline")

		local open = Card.build({ regionId = "slasher_town", tier = 1 })
		eq(open.locked, false, "the first region is open")
		eq(open.unlockRequirementText, "Open", "an open card shows no questline requirement")
	end)

	test("OT-530 cards list the three favourite materials", function()
		local expected = {
			slasher_town = "lumber,cloth,paper",
			forest_cabin = "lumber,stone,leather",
			dust_creek = "stone,scrap_metal,leather",
			rust_junction = "scrap_metal,mech_parts,wire",
			sundered_realm = "stone,mech_parts,lumber",
			whisperwood = "lumber,chemicals,leather",
			cartoon = "plastic,rubber,cloth",
		}
		for regionId, ids in expected do
			local card = Card.build({ regionId = regionId, tier = 1 })
			eq(#card.favourites, 3, `{regionId} lists three favourites`)
			eq(materialIds(card), ids, `{regionId} favourite ids in spec 02 order`)
		end

		local town = Card.build({ regionId = "slasher_town", tier = 1 })
		eq(town.favourites[1].name, "Lumber", "first favourite name")
		eq(town.favourites[2].name, "Cloth", "second favourite name")
		eq(town.favourites[3].name, "Paper", "third favourite name")
		eq(town.favouritesText, "Lumber, Cloth, Paper", "favourites shown as one line")
		eq(Card.favouritesFor("rust_junction")[2].name, "Mechanical Parts", "favouritesFor names Mechanical Parts")

		-- Caller favourites are capped at three and the card is a fresh copy.
		local custom = Card.build({
			regionId = "nowhere",
			tier = 1,
			favourites = { "wire", "glass", "lumber", "cloth" },
		})
		eq(#custom.favourites, 3, "caller favourites stop at three")
		eq(materialIds(custom), "wire,glass,lumber", "caller favourites keep their order")
		custom.favourites[1].name = "Changed"
		eq(Card.build({ regionId = "slasher_town", tier = 1 }).favourites[1].name, "Lumber", "cards share no tables")

		eq(#Card.build({ regionId = "nowhere", tier = 1 }).favourites, 0, "an unknown region invents no favourites")
	end)

	test("OT-530 card fields, overrides and damaged input stay safe", function()
		local card = Card.build({
			regionId = "forest_cabin",
			name = "Forest Cabin",
			tier = 2,
			levelBand = { min = 7, max = 16 },
			unlocked = true,
		})
		eq(card.regionId, "forest_cabin", "region id is kept")
		eq(card.name, "Forest Cabin", "caller name wins")
		eq(card.levelBandText, "Lv 7 to 16", "caller level band wins")
		eq(card.showTierWarning, true, "tier 2 warns even when the region is open")
		eq(card.locked, false, "an unlocked higher-tier card is not locked")

		-- A damaged tier or band falls back to tier 1 instead of erroring.
		local damaged = Card.build({ regionId = "slasher_town", tier = "high", levelBand = { min = 9, max = 2 } })
		eq(damaged.tier, 1, "a damaged tier reads as tier 1")
		eq(damaged.levelBandText, "Lv 1 to 8", "a damaged band reads as the tier band")
		eq(damaged.showTierWarning, false, "a damaged tier shows no warning")
		eq(Card.build(nil).name, "Region", "no input still builds a card")
		eq(Card.build({}).tier, 1, "empty input is tier 1")
	end)

	test("OT-530 pure: no requires or Roblox engine APIs", function()
		local src = ctx.fs.readFile(ctx.GAME .. "/shared/src/shared/RegionCardModel.luau")
		check(string.find(src, "require%(") == nil, "no requires")
		for _, word in { "game:", "workspace", "Instance", "Vector3", "CFrame", "Color3", "Enum%." } do
			check(string.find(src, word) == nil, `no {word}`)
		end
	end)
end
