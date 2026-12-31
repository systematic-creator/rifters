--!strict
-- Tests: OT-524 guide quests as optional filler lessons (spec 08 section 10,
-- D270, D271, D390). Guide quests give small, encouraging rewards relevant to
-- the guided task (D390); the reward amounts come from a later listing, so
-- these tests never assert that a guide quest pays no reward.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local Guide = ctx.loadModule(ctx.SHARED .. "GuideQuests.luau")

	local ALL_SYSTEMS = { "salvage", "materials", "safe_pocket", "gathering", "crafting", "rift_challenge" }

	local function idsOf(quests: { any }): { string }
		local out: { string } = {}
		for _, quest in quests do
			table.insert(out, quest.id)
		end
		return out
	end

	test("OT-524 data: a small Filler list of one- or two-step lessons", function()
		local ok, problems = Guide.validate()
		check(ok, "validate: " .. table.concat(problems, "; "))
		eq(Guide.Label, "Filler", "guide quests are labelled Filler (D271)")
		check(#Guide.Quests >= 4 and #Guide.Quests <= 8, "the guide quest list stays small")
		local seenIds: { [string]: boolean } = {}
		for _, quest in Guide.Quests do
			check(not seenIds[quest.id], `guide quest id {quest.id} is used once`)
			seenIds[quest.id] = true
			eq(quest.label, "Filler", `{quest.id} carries the Filler label`)
			eq(quest.required, false, `{quest.id} is never required`)
			eq(quest.blocksMain, false, `{quest.id} never blocks a main quest`)
			check(#quest.steps >= 1 and #quest.steps <= 2, `{quest.id} has one or two steps`)
			check(table.find(ALL_SYSTEMS, quest.system) ~= nil, `{quest.id} teaches a named system`)
			check(type(quest.title) == "string" and quest.title ~= "", `{quest.id} has a title`)
			for _, step in quest.steps do
				check(type(step.text) == "string" and step.text ~= "", `{quest.id} step {step.id} has text`)
			end
		end
		-- The examples named in spec 08 section 10 are all taught.
		for _, system in { "salvage", "materials", "safe_pocket", "rift_challenge" } do
			local taught = false
			for _, quest in Guide.Quests do
				if quest.system == system then
					taught = true
				end
			end
			check(taught, `a guide quest teaches {system}`)
		end
		-- Player-facing copy keeps the Rifters terms and stays 13+ and alcohol-free.
		for _, quest in Guide.Quests do
			for _, step in quest.steps do
				for _, banned in { "Robux", "alcohol", "beer", "wine" } do
					check(string.find(step.text, banned, 1, true) == nil, `{quest.id} copy has no {banned}`)
				end
			end
		end
	end)

	test("OT-524 availability: only systems the player has reached appear (D270)", function()
		eq(#Guide.available(nil, nil), 0, "no reached systems, no guide quests")
		eq(#Guide.available({}, nil), 0, "an empty reached set shows nothing")
		eq(#Guide.available("salvage", nil), 0, "a malformed reached set shows nothing")
		eq(#Guide.available({ unknown_system = true }, nil), 0, "an unknown system teaches nothing")

		local salvageOnly = Guide.available({ salvage = true }, nil)
		eq(#salvageOnly, 1, "reaching salvage shows its lesson only")
		eq(salvageOnly[1].id, "guide_salvage", "the salvage lesson")
		check(Guide.isAvailable("guide_salvage", { salvage = true }), "salvage lesson is available")
		check(not Guide.isAvailable("guide_safe_pocket", { salvage = true }), "Safe Pocket waits until reached")
		check(not Guide.isAvailable("guide_salvage", {}), "nothing is available before its system is reached")
		check(not Guide.isAvailable("no_such_quest", ALL_SYSTEMS), "an unknown quest is never available")
		check(not Guide.isAvailable(nil, ALL_SYSTEMS), "a missing quest id is never available")

		-- A list of reached systems reads the same as a set.
		local listed = Guide.available({ "salvage", "materials" }, nil)
		eq(table.concat(idsOf(listed), ","), "guide_salvage,guide_materials_tab", "list form, in board order")

		local everything = Guide.available(ALL_SYSTEMS, nil)
		eq(#everything, #Guide.Quests, "reaching every system shows the whole list")
		-- Delayed hints never gate access: availability only adds lessons, so a
		-- player who reached nothing simply sees none (D270).
		eq(#Guide.available({ rift_challenge = true }, nil), 1, "one reached system, one lesson")
	end)

	test("OT-524 completion: completing a guide quest marks the lesson as seen", function()
		local seen: { [string]: boolean } = {}
		check(not Guide.isSeen(seen, "guide_salvage"), "a new player has seen nothing")
		local ok, after = Guide.complete(seen, "guide_salvage")
		check(ok, "a known guide quest completes")
		eq(after.guide_salvage, true, "completion marks the lesson as seen")
		eq(seen.guide_salvage, nil, "the input seen block is unchanged")
		check(Guide.isSeen(after, "guide_salvage"), "the lesson reads as seen")
		check(not Guide.isSeen(after, "guide_materials_tab"), "other lessons stay unseen")

		local againOk, again = Guide.complete(after, "guide_salvage")
		check(againOk, "completing again still counts")
		eq(again.guide_salvage, true, "marking seen is idempotent")

		local unknownOk, unknownAfter = Guide.complete(after, "no_such_quest")
		check(not unknownOk, "an unknown quest does not complete")
		eq(unknownAfter.no_such_quest, nil, "an unknown quest marks nothing")
		eq(unknownAfter.guide_salvage, true, "known seen marks survive")

		-- Seen lessons leave the board list; unseen reached lessons stay.
		local board = Guide.available(ALL_SYSTEMS, after)
		eq(#board, #Guide.Quests - 1, "the seen lesson leaves the available list")
		for _, quest in board do
			check(quest.id ~= "guide_salvage", "the seen lesson is not offered again")
		end
	end)

	test("OT-524 seen marker: saved blocks are read safely", function()
		local clean = Guide.sanitizeSeen({
			guide_salvage = true,
			guide_materials_tab = false,
			no_such_quest = true,
			junk = "yes",
		})
		eq(clean.guide_salvage, true, "a true mark on a known quest is kept")
		eq(clean.guide_materials_tab, nil, "only true marks count")
		eq(clean.no_such_quest, nil, "unknown quest ids are dropped")
		eq(clean.junk, nil, "malformed entries are dropped")
		eq(next(Guide.sanitizeSeen(nil)), nil, "a missing block reads as unseen")
		eq(next(Guide.sanitizeSeen("junk")), nil, "a malformed block reads as unseen")
		check(not Guide.isSeen(nil, "guide_salvage"), "no block, nothing seen")
		check(not Guide.isSeen({ guide_salvage = true }, "no_such_quest"), "an unknown quest is never seen")
		local marked = Guide.markSeen(nil, "guide_rift_challenge")
		eq(marked.guide_rift_challenge, true, "markSeen starts from an empty block")
	end)

	test("OT-524 board rules: never required, never expire, never block a main quest", function()
		for _, quest in Guide.Quests do
			eq(Guide.isRequired(quest.id), false, `{quest.id} is never required`)
			eq(Guide.isExpired(quest.id, 0), false, `{quest.id} does not expire at the epoch`)
			eq(Guide.isExpired(quest.id, 4102444800), false, `{quest.id} does not expire far in the future`)
			eq(Guide.blocksMainQuest(quest.id), false, `{quest.id} never blocks a main quest`)
		end
		eq(Guide.isRequired("no_such_quest"), false, "an unknown quest is not required")
		eq(Guide.isExpired("no_such_quest", 4102444800), false, "an unknown quest does not expire")
		eq(Guide.blocksMainQuest("no_such_quest"), false, "an unknown quest blocks nothing")
		eq(Guide.blocksMainQuest(nil), false, "a missing quest blocks nothing")
		-- Even with every lesson unseen, no main quest is blocked: the guide
		-- list only ever adds optional lessons beside the main questline.
		local unseen = Guide.available(ALL_SYSTEMS, nil)
		eq(#unseen, #Guide.Quests, "all lessons can wait unseen")
		for _, quest in unseen do
			eq(Guide.blocksMainQuest(quest.id), false, "an unseen lesson blocks no main quest")
		end
	end)

	test("OT-524 rewards: the module is ready for the D390 reward field", function()
		-- D390 pays small, relevant rewards; a later listing fills the amounts
		-- in. Here the reader simply returns whatever a quest carries.
		for _, quest in Guide.Quests do
			eq(Guide.rewardFor(quest.id), quest.reward, `{quest.id} reward reads through rewardFor`)
		end
		eq(Guide.rewardFor("no_such_quest"), nil, "an unknown quest has no reward to read")
		eq(Guide.rewardFor(nil), nil, "a missing quest id has no reward to read")
	end)

	test("OT-524 pure: no requires or live wiring", function()
		local path = ctx.GAME .. "/shared/src/shared/GuideQuests.luau"
		local src = ctx.fs.readFile(path)
		check(string.find(src, "require%(") == nil, "GuideQuests has no requires")
		for _, word in { "DataStore", "MemoryStore", "MessagingService", "Remote", "Players", "game:" } do
			check(string.find(src, word, 1, true) == nil, `no {word} in GuideQuests`)
		end
	end)
end
