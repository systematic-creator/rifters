--!strict
-- Tests: Rust Lands merge rules (combined ledger, side-by-side shops).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local Merge = ctx.loadModule(ctx.SHARED .. "RustLandsMerge.luau")
	local western = ctx.loadModule(ctx.SHARED .. "Factions/western.luau")
	local postapoc = ctx.loadModule(ctx.SHARED .. "Factions/postapoc.luau")
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test

	print("rust lands merge rules")

	test("the merged faction keeps both internal ids and the Ashfall Union name", function()
		eq(#Merge.Ids, 2, "two merged ids")
		eq(Merge.Ids[1], "western", "first merged id")
		eq(Merge.Ids[2], "postapoc", "second merged id")
		eq(Merge.Name, "Ashfall Union", "merged faction name")
		check(Merge.isMergedId("western"), "western is a merged id")
		check(Merge.isMergedId("postapoc"), "postapoc is a merged id")
		check(not Merge.isMergedId("horror"), "horror is not a merged id")
		check(not Merge.isMergedId("Ashfall Union"), "the display name is not an id")
		check(not Merge.isMergedId(nil), "nil is not a merged id")
		check(not Merge.isMergedId(5), "a number is not a merged id")
	end)

	test("combined standing adds both CP ledgers together", function()
		local merged = Merge.combinedStanding({
			western = { cp = 40, cpTotal = 120, quests = {} },
			postapoc = { cp = 25, cpTotal = 230, quests = {} },
		})
		eq(merged.cp, 65, "spendable CP is the sum")
		eq(merged.cpTotal, 350, "lifetime CP is the sum")
		eq(merged.tier, 3, "tier from the merged lifetime CP")
	end)

	test("combined standing counts a missing id as zero", function()
		local onlyWestern = Merge.combinedStanding({ western = { cp = 10, cpTotal = 90, quests = {} } })
		eq(onlyWestern.cp, 10, "western spendable CP only")
		eq(onlyWestern.cpTotal, 90, "western lifetime CP only")
		eq(onlyWestern.tier, 1, "tier from the one ledger")
		local onlyPostapoc = Merge.combinedStanding({ postapoc = { cp = 7, cpTotal = 150, quests = {} } })
		eq(onlyPostapoc.cp, 7, "post-apoc spendable CP only")
		eq(onlyPostapoc.cpTotal, 150, "post-apoc lifetime CP only")
		eq(onlyPostapoc.tier, 2, "tier from the one ledger")
	end)

	test("combined standing is zero when both ids are missing", function()
		for _, factions in { {}, nil, "junk", 5 } do
			local merged = Merge.combinedStanding(factions)
			eq(merged.cp, 0, "no spendable CP")
			eq(merged.cpTotal, 0, "no lifetime CP")
			eq(merged.tier, 1, "the starting tier")
		end
		local unrelated = Merge.combinedStanding({ horror = { cp = 500, cpTotal = 500, quests = {} } })
		eq(unrelated.cpTotal, 0, "other factions never count")
	end)

	test("combined standing counts malformed or negative values as zero", function()
		local merged = Merge.combinedStanding({
			western = { cp = "40", cpTotal = -120, quests = {} },
			postapoc = { cp = -5, cpTotal = 0 / 0, quests = {} },
		})
		eq(merged.cp, 0, "text and negative spendable CP count as zero")
		eq(merged.cpTotal, 0, "negative and NaN lifetime CP count as zero")
		eq(merged.tier, 1, "the starting tier")
		local junkEntries = Merge.combinedStanding({ western = "junk", postapoc = 12 })
		eq(junkEntries.cpTotal, 0, "non-table standings count as zero")
		local mixed = Merge.combinedStanding({
			western = { cp = math.huge, cpTotal = 100, quests = {} },
			postapoc = { cp = 20, cpTotal = 50, quests = {} },
		})
		eq(mixed.cp, 20, "infinite spendable CP counts as zero")
		eq(mixed.cpTotal, 150, "the sound ledger still counts")
	end)

	test("the merged tier comes from the summed lifetime CP, not from either ledger alone", function()
		-- 150 lifetime CP each is tier 2 alone; added together it is 300, tier 3.
		local merged = Merge.combinedStanding({
			western = { cp = 0, cpTotal = 150, quests = {} },
			postapoc = { cp = 0, cpTotal = 150, quests = {} },
		})
		eq(merged.tier, 3, "the sum reaches the next tier")
		eq(Merge.combinedStanding({ western = { cpTotal = 1999 } }).tier, 4, "just below the top tier")
		eq(Merge.combinedStanding({ western = { cpTotal = 2000 } }).tier, 5, "the top tier")
		eq(Merge.combinedStanding({ postapoc = { cpTotal = 99 } }).tier, 1, "just below tier 2")
		eq(Merge.combinedStanding({ postapoc = { cpTotal = 100 } }).tier, 2, "tier 2")
	end)

	test("combined standing is idempotent and leaves the input table unchanged", function()
		local factions = {
			western = { cp = 40, cpTotal = 120, quests = { a = { progress = 1, claimed = false } } },
			postapoc = { cp = 25, cpTotal = 230, quests = {} },
		}
		local first = Merge.combinedStanding(factions)
		local second = Merge.combinedStanding(factions)
		eq(second.cp, first.cp, "same spendable CP on the second call")
		eq(second.cpTotal, first.cpTotal, "same lifetime CP on the second call (no double counting)")
		eq(second.tier, first.tier, "same tier on the second call")
		eq(factions.western.cp, 40, "western spendable CP untouched")
		eq(factions.western.cpTotal, 120, "western lifetime CP untouched")
		eq(factions.postapoc.cp, 25, "post-apoc spendable CP untouched")
		eq(factions.postapoc.cpTotal, 230, "post-apoc lifetime CP untouched")
		eq(factions.merged, nil, "no merged entry is written back")
		eq(factions.western.quests.a.progress, 1, "quest progress untouched")
	end)

	test("both old shop lists stay side by side, labelled, with unchanged entries", function()
		local lists = Merge.shopLists(western, postapoc)
		eq(#lists, 2, "two lists side by side")
		eq(lists[1].id, "western", "the western list comes first")
		eq(lists[1].label, "Dust Creek Outfit", "the western lore name")
		eq(lists[2].id, "postapoc", "the post-apoc list comes second")
		eq(lists[2].label, "Rust Caravan", "the post-apoc lore name")
		eq(#lists[1].shop, #western.shop, "every western offer is kept")
		eq(#lists[2].shop, #postapoc.shop, "every post-apoc offer is kept")
		for i, offer in western.shop do
			eq(lists[1].shop[i], offer, "western entry " .. i .. " unchanged and in order")
		end
		for i, offer in postapoc.shop do
			eq(lists[2].shop[i], offer, "post-apoc entry " .. i .. " unchanged and in order")
		end
		eq(western.shop[1].id, "western_trail_canteen", "the western shop itself is untouched")
		eq(postapoc.shop[1].id, "postapoc_road_rations", "the post-apoc shop itself is untouched")
	end)

	test("shop lists tolerate missing or malformed factions", function()
		local lists = Merge.shopLists(nil, nil)
		eq(#lists, 2, "still two labelled lists")
		eq(lists[1].label, "Dust Creek Outfit", "the western label stays")
		eq(lists[2].label, "Rust Caravan", "the post-apoc label stays")
		eq(#lists[1].shop, 0, "no western offers")
		eq(#lists[2].shop, 0, "no post-apoc offers")
		local bare = Merge.shopLists(western.shop, postapoc.shop)
		eq(#bare[1].shop, #western.shop, "a bare western shop list is kept")
		eq(bare[2].shop[1], postapoc.shop[1], "a bare post-apoc shop list is kept")
	end)
end
