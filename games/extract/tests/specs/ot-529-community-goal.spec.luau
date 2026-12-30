-- Tests: OT-529 global community goal, pure rules (spec 08 section 15, D272, D356, D167).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local Goal = ctx.loadModule(ctx.GAME .. "/shared/src/shared/CommunityGoal.luau")

	local TITLE = { kind = "title", id = "title_rift_neighbor" }
	local function goal(target: number?, id: string?)
		return { id = id or "goal_1", target = target, reward = { kind = TITLE.kind, id = TITLE.id } }
	end

	test("OT-529 map servers batch extractions before sending them", function()
		local batch = Goal.newBatch()
		eq(batch.count, 0, "an empty batch")
		batch = Goal.addToBatch(batch, 3)
		batch = Goal.addToBatch(batch, 2)
		batch = Goal.addToBatch(batch, -4)
		batch = Goal.addToBatch(batch, 0 / 0)
		eq(batch.count, 5, "only whole positive counts add")
		local n, empty = Goal.takeBatch(batch)
		eq(n, 5, "the batch sends 5")
		eq(empty.count, 0, "taking leaves an empty batch")
		eq(batch.count, 5, "the taken batch is unchanged")

		local g = goal(100)
		local counter, accepted = Goal.addBatch(nil, g, 5)
		eq(accepted, 5, "accepted")
		counter = Goal.addBatch(counter, g, 7)
		eq(counter.count, 12, "batches from several servers add up")
		local before = counter.count
		Goal.addBatch(counter, g, 10)
		eq(counter.count, before, "the input counter is never changed")
	end)

	test("OT-529 a goal with no approved target is inactive", function()
		local g = goal(nil)
		check(Goal.validate(g), "valid without a target")
		check(not Goal.isActive(g), "but inactive")
		local counter, accepted = Goal.addBatch(nil, g, 50)
		eq(accepted, 0, "counts nothing")
		eq(counter.count, 0, "the counter stays 0")
		eq(Goal.progress(counter, g), 0, "no progress shown")
		check(not Goal.isComplete({ goal = "goal_1", count = 9999 }, g), "never complete")
		local c = Goal.recordExtraction(nil, g)
		check(not Goal.isContributor(c, g), "extractions during an inactive goal do not contribute")
		local grant = Goal.grant(c, nil, g)
		check(not grant.granted, "no grant")
		eq(grant.reason, "inactive", "reason")
		for _, bad in { 0, -10, 2.5, 0 / 0 } do
			check(not Goal.isActive(goal(bad)), `target {tostring(bad)} is not an approved target`)
		end
	end)

	test("OT-529 progress reaches completion at the target", function()
		local g = goal(10)
		local counter = Goal.addBatch(nil, g, 4)
		eq(Goal.progress(counter, g), 0.4, "40%")
		check(not Goal.isComplete(counter, g), "not complete at 4 of 10")
		counter = Goal.addBatch(counter, g, 5)
		check(not Goal.isComplete(counter, g), "not complete at 9 of 10")
		counter = Goal.addBatch(counter, g, 1)
		check(Goal.isComplete(counter, g), "complete at exactly 10")
		eq(Goal.progress(counter, g), 1, "100%")
		counter = Goal.addBatch(counter, g, 6)
		eq(counter.count, 16, "the counter keeps counting past the target")
		eq(Goal.progress(counter, g), 1, "progress stays at 100%")
		-- a counter from an earlier cycle starts again for a new goal
		local nextGoal = goal(10, "goal_2")
		eq(Goal.counter(counter, nextGoal).count, 0, "a new goal starts at 0")
		check(not Goal.isComplete(counter, nextGoal), "not complete for the new goal")
	end)

	test("OT-529 each contributor gets the cosmetic once", function()
		local g = goal(3)
		local done = Goal.addBatch(nil, g, 3)
		local c = Goal.recordExtraction(nil, g)
		c = Goal.recordExtraction(c, g)
		check(Goal.isContributor(c, g), "two extractions: a contributor")
		eq(c.goal_1.extractions, 2, "counted")

		local early = Goal.grant(c, Goal.addBatch(nil, g, 1), g)
		check(not early.granted, "no grant before completion")
		eq(early.reason, "not_complete", "reason")

		local first, after = Goal.grant(c, done, g)
		check(first.granted, "granted at completion")
		eq(first.reward and first.reward.kind, "title", "the cosmetic kind")
		eq(first.reward and first.reward.id, TITLE.id, "the cosmetic id")
		check(not c.goal_1.granted, "the input contribution is unchanged")
		local second = Goal.grant(after, done, g)
		check(not second.granted, "never twice")
		eq(second.reason, "already_granted", "reason")
		-- more extractions after the grant still give nothing more
		local more = Goal.recordExtraction(after, g)
		check(not Goal.grant(more, done, g).granted, "still once")

		local none = Goal.grant(nil, done, g)
		check(not none.granted, "a player with no extraction gets nothing")
		eq(none.reason, "not_contributor", "reason")

		-- the cosmetic can return in a later cycle: a new goal id is a new grant
		local g2 = goal(3, "goal_2")
		local c2 = Goal.recordExtraction(after, g2)
		local again = Goal.grant(c2, Goal.addBatch(nil, g2, 3), g2)
		check(again.granted, "granted again in a later cycle")
		check(c2.goal_1.granted, "the earlier cycle's grant is kept")
	end)

	test("OT-529 no Credits, materials, XP, FP or region rewards", function()
		for _, kind in { "credits", "materials", "xp", "fp", "region", "item" } do
			local ok = Goal.validate({ id = "g", target = 10, reward = { kind = kind, id = "x" } })
			check(not ok, `reward kind {kind} is refused`)
		end
		for _, extra in { "credits", "materials", "xp", "fp", "amount" } do
			local reward: { [string]: any } = { kind = "title", id = "t" }
			reward[extra] = 100
			check(not Goal.validate({ id = "g", target = 10, reward = reward }), `reward with {extra} is refused`)
		end
		for _, field in { "region", "unlocks", "credits", "fp" } do
			local def: { [string]: any } = { id = "g", target = 10, reward = { kind = "title", id = "t" } }
			def[field] = "x"
			check(not Goal.validate(def), `goal with {field} is refused`)
			check(not Goal.isActive(def), `and inactive`)
		end
		check(
			Goal.validate({ id = "g", target = 10, reward = { kind = "banner_trim", id = "trim_ember" } }),
			"banner trim ok"
		)
		check(not Goal.validate({ id = "g", target = 10 }), "a goal needs a reward")
		check(not Goal.validate({ id = "", target = 10, reward = TITLE }), "a goal needs an id")
		check(not Goal.validate({ id = "g", target = 10, reward = { kind = "title" } }), "a reward needs an id")
		-- a granted reward carries only the cosmetic
		local g = goal(1)
		local grant = Goal.grant(Goal.recordExtraction(nil, g), Goal.addBatch(nil, g, 1), g)
		local keys = {}
		for k in grant.reward :: any do
			table.insert(keys, k)
		end
		table.sort(keys)
		eq(table.concat(keys, ","), "id,kind", "only kind and id")
	end)

	test("OT-529 damaged saves are read safely", function()
		local g = goal(10)
		eq(Goal.counter({ goal = "goal_1", count = -5 } :: any, g).count, 0, "negative count reads as 0")
		eq(Goal.counter({ goal = "goal_1", count = "x" } :: any, g).count, 0, "non-number reads as 0")
		eq(Goal.counter("x" :: any, g).count, 0, "a malformed counter starts at 0")
		local c = Goal.recordExtraction({ goal_1 = { extractions = "x", granted = "yes" } } :: any, g)
		eq(c.goal_1.extractions, 1, "a damaged entry restarts and counts this extraction")
		eq(c.goal_1.granted, false, "only true means granted")
	end)

	test("OT-529 pure: no requires, storage or live wiring", function()
		local src = ctx.fs.readFile(ctx.GAME .. "/shared/src/shared/CommunityGoal.luau")
		check(string.find(src, "require%(") == nil, "no requires")
		for _, word in { "DataStore", "MemoryStore", "MessagingService", "Remote", "Players", "game:" } do
			check(string.find(src, word, 1, true) == nil, `no {word}`)
		end
	end)
end
