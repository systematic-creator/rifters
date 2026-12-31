-- Tests: OT-528 (spec 08 section 14; D263, D273, D294, D355), the variant queue rules.
-- PartyQueueRules: normal and variant versions of a map have separate queues (D273), a
-- partly filled queue never launches on its own (D263), a variant queue offers to merge
-- into the normal queue after 90 s and merges only by choice, marked merged, still manual
-- (D294, D355), and waiting counts per queue come back for display.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-528 variant queue rules")

	local R = loadModule(GAME .. "/shared/src/shared/PartyQueueRules.luau")
	local MAP = "slasher_town"
	local function capOf(p: any): number
		return R.cap(p, 4)
	end
	local function isOpen(_id: string): boolean
		return true
	end

	-- a Fill On party of `uids` (first leads) on the map, queued for `variant`, all ready
	local function queued(book: any, uids: { number }, variant: string, now: number): any
		local leader = uids[1]
		local p = R.ensure(book, leader)
		assert(R.setMode(book, leader, "party"))
		for i = 2, #uids do
			assert(R.invite(book, leader, uids[i], now))
			assert(R.accept(book, uids[i], p.id, now))
		end
		assert(R.setFill(book, leader, true))
		assert(R.pickMap(book, leader, MAP, isOpen))
		assert(R.setVariant(book, leader, variant))
		for _, uid in uids do
			assert(R.setReady(book, uid, true))
		end
		R.tick(book, now, capOf)
		return p
	end
	local function countFor(counts: { any }, variant: string): any
		for _, row in counts do
			if row.mapId == MAP and row.variant == variant and row.mode == "party" then
				return row
			end
		end
		return nil
	end

	test("ot-528: a queue key includes the map and the variant, so the two never share a queue", function()
		eq(R.queueKey(MAP, "normal", "party"), R.queueKey(MAP, "normal", "party"), "same triple, same key")
		check(
			R.queueKey(MAP, "normal", "party") ~= R.queueKey(MAP, "variant", "party"),
			"normal and variant keys differ"
		)
		check(R.queueKey(MAP, "variant", "party") ~= R.queueKey(MAP, "variant", "duos"), "modes differ")
		check(R.queueKey(MAP, "normal", "party") ~= R.queueKey("dust_creek", "normal", "party"), "maps differ")
		eq(R.MergeOfferSeconds, 90, "D355: the merge offer comes after 90 s")
		local book = R.newBook()
		local fresh = R.ensure(book, 9)
		eq(fresh.variant, "normal", "a new party queues for the normal version")
		check(not R.setVariant(book, 9, "chaos"), "only normal or variant")
		-- same map, same mode, Fill On: the normal and variant parties pack apart
		local normal = queued(book, { 1, 2 }, "normal", 0)
		local variant = queued(book, { 3 }, "variant", 0)
		eq(#R.tick(book, 0, capOf), 0, "2 plus 1 across two queues never fills a pack")
		eq(#R.packs(book, capOf), 2, "two separate packs")
		local normalPack = R.packOf(book, normal, capOf)
		local variantPack = R.packOf(book, variant, capOf)
		check(normalPack ~= nil and variantPack ~= nil, "both waiting")
		check(normalPack.key ~= variantPack.key, "different queue keys")
		eq(normalPack.size, 2, "the normal pack holds its own players")
		eq(variantPack.size, 1, "the variant pack holds its own player")
	end)

	test("ot-528: a partly filled queue never launches on its own, only on Launch Now or when full", function()
		local book = R.newBook()
		local a = queued(book, { 1, 2 }, "variant", 0)
		queued(book, { 3 }, "variant", 0)
		eq(R.launchState(a, 4), "queue", "queued with open seats")
		for _, now in { 0, 60, 600, 100000 } do
			eq(#R.tick(book, now, capOf), 0, `no automatic launch at {now} s`)
		end
		eq(a.variant, "variant", "waiting never merges a queue on its own")
		check(a.merged ~= true, "not marked merged")
		-- Launch Now is the manual way out, with whoever is in the pack
		local group = R.launchNow(book, 1, R.LaunchNowSeconds, capOf)
		check(group ~= nil, "the leader launches the partly filled queue by choice")
		eq(#R.members(group), 3, "3 of 4 launch together")
		-- when a queue fills, it launches
		local book2 = R.newBook()
		queued(book2, { 1, 2 }, "variant", 0)
		queued(book2, { 3, 4 }, "variant", 0)
		local launches = R.tick(book2, 0, capOf)
		eq(#launches, 1, "a full variant queue launches")
		eq(#R.members(launches[1]), 4, "four Rifters in one server")
	end)

	test("ot-528: the merge offer comes only after 90 s, and only for a variant queue", function()
		local book = R.newBook()
		local variant = queued(book, { 1 }, "variant", 100)
		local normal = queued(book, { 2 }, "normal", 100)
		eq(R.mergeOfferIn(variant, 100), 90, "the full wait at the start")
		eq(R.mergeOfferIn(variant, 189), 1, "one second left")
		local ok, err = R.mergeIntoNormal(book, 1, 189)
		check(not ok, "no merge before 90 s")
		check(type(err) == "string" and string.find(err, "Merge offer in", 1, true) ~= nil, "says how long")
		eq(variant.variant, "variant", "still in the variant queue")
		eq(R.mergeOfferIn(variant, 190), 0, "offered at 90 s")
		eq(R.mergeOfferIn(normal, 100000), nil, "a normal queue is never offered a merge")
		check(not R.mergeIntoNormal(book, 2, 100000), "a normal party cannot merge")
		-- a variant party that is not waiting gets no offer
		local book2 = R.newBook()
		local idle = R.ensure(book2, 5)
		assert(R.setVariant(book2, 5, "variant"))
		eq(R.mergeOfferIn(idle, 100000), nil, "not queued: no offer")
	end)

	test("ot-528: the merge happens only by choice and is marked merged", function()
		local book = R.newBook()
		local variant = queued(book, { 1, 2 }, "variant", 0)
		queued(book, { 3 }, "normal", 0)
		eq(#R.tick(book, 100000, capOf), 0, "time alone launches nothing partly filled")
		eq(variant.variant, "variant", "time alone merges nothing")
		check(variant.merged ~= true, "unmarked before the choice")
		check(not R.mergeIntoNormal(book, 2, 100), "a member cannot choose the merge")
		eq(variant.variant, "variant", "still variant after a refused merge")
		assert(R.mergeIntoNormal(book, 1, 100))
		eq(variant.variant, "normal", "now in the normal queue of the same map")
		eq(variant.merged, true, "marked as merged")
		check(variant.queuedAt ~= nil, "still waiting in line")
		check(R.allReady(variant), "still ready")
		eq(R.mergeOfferIn(variant, 100000), nil, "no second offer")
		check(not R.mergeIntoNormal(book, 1, 100000), "no merging twice")
		-- the merged party now packs with the normal queue
		local pack = R.packOf(book, variant, capOf)
		check(pack ~= nil, "packed")
		eq(pack.size, 3, "2 merged plus 1 normal in one pack")
		eq(pack.key, R.queueKey(MAP, "normal", "party"), "under the normal queue key")
		local view = R.view(book, 1, 100, capOf)
		eq(view.variant, "normal", "the screen shows the normal queue")
		eq(view.merged, true, "the screen shows the merge happened")
	end)

	test("ot-528: a merged queue still launches only on Launch Now", function()
		local book = R.newBook()
		local variant = queued(book, { 1 }, "variant", 0)
		queued(book, { 2 }, "normal", 0)
		assert(R.mergeIntoNormal(book, 1, 90))
		for _, now in { 90, 600, 100000 } do
			eq(#R.tick(book, now, capOf), 0, `the merged queue waits at {now} s`)
		end
		eq(R.launchState(variant, 4), "queue", "still queued after merging")
		local group = R.launchNow(book, 1, 100000, capOf)
		check(group ~= nil, "Launch Now launches the merged queue")
		local members = R.members(group)
		eq(#members, 2, "the merged party and the normal party launch together")
		check(table.find(members, 1) ~= nil and table.find(members, 2) ~= nil, "both players go")
	end)

	test("ot-528: waiting counts per queue come back for display", function()
		local book = R.newBook()
		eq(#R.queueCounts(book, capOf), 0, "nobody waiting, no rows")
		queued(book, { 1, 2 }, "normal", 10)
		queued(book, { 3 }, "variant", 20)
		queued(book, { 4 }, "variant", 30)
		local counts = R.queueCounts(book, capOf)
		eq(#counts, 2, "one row per queue")
		local normalRow = countFor(counts, "normal")
		local variantRow = countFor(counts, "variant")
		check(normalRow ~= nil and variantRow ~= nil, "both queues listed")
		eq(normalRow.waiting, 2, "players waiting in the normal queue")
		eq(normalRow.parties, 1, "parties waiting in the normal queue")
		eq(normalRow.cap, 4, "the queue's pack size")
		eq(normalRow.since, 10, "waiting since the first party queued")
		eq(variantRow.waiting, 2, "players waiting in the variant queue")
		eq(variantRow.parties, 2, "parties waiting in the variant queue")
		eq(variantRow.since, 20, "the longest-waiting variant party sets the row")
		-- after the longest-waiting variant party merges, its players count as normal
		assert(R.mergeIntoNormal(book, 3, 110))
		counts = R.queueCounts(book, capOf)
		eq(countFor(counts, "normal").waiting, 3, "the merged player counts in the normal queue")
		eq(countFor(counts, "variant").waiting, 1, "the unmerged party still counts as variant")
		local view = R.view(book, 3, 110, capOf)
		eq(#view.queueCounts, 2, "the player's view carries the counts for display")
	end)
end
