--!strict
-- Guide quests for Rifters (spec 08 section 10, D270, D271, D390).
-- Pure: no Roblox services, no requires and no side effects, so offline tests
-- drive it. Nothing requires it yet; a later caller wires it to the board
-- and the profile save.
--
-- Advanced hints and refreshers are short optional guide quests framed as
-- "filler" quests (D271). Later systems are taught by delaying hints, not
-- access (D270): a guide quest appears only once the player has reached the
-- system it teaches. Guide quests sit on the board under the "Filler" label,
-- are never required, never expire and never block a main quest. Completing
-- one marks the lesson as seen.
--
-- Guide quests give small, encouraging rewards relevant to the guided task
-- (D390, replacing D358). The reward amounts are added by a later listing,
-- so each quest carries an optional `reward` field that stays empty here;
-- `rewardFor` reads it, ready for that listing to fill in.
local GuideQuests = {}

-- The board label for every guide quest (D271).
GuideQuests.Label = "Filler"

-- A small, encouraging reward relevant to the guided task (D390). Filled in
-- by a later listing; no amounts are set here.
export type Reward = {
	credits: number?,
	items: { { id: string, count: number } }?,
}

export type Step = {
	id: string,
	text: string,
}

export type GuideQuest = {
	id: string,
	title: string,
	-- The system a player must have reached before this lesson appears (D270).
	system: string,
	label: string,
	required: boolean,
	blocksMain: boolean,
	steps: { Step },
	reward: Reward?,
}

-- The guide quest list, in board order. Internal ids never change. Each
-- quest is one or two short steps using a system the player has reached.
GuideQuests.Quests = table.freeze({
	table.freeze({
		id = "guide_salvage",
		title = "Salvage a Spare Find",
		system = "salvage",
		label = "Filler",
		required = false,
		blocksMain = false,
		steps = table.freeze({
			table.freeze({
				id = "salvage_one",
				text = "Salvage one spare item at the Blacksmith in the Rifters hub.",
			}),
		}),
	}),
	table.freeze({
		id = "guide_materials_tab",
		title = "Check Your Materials",
		system = "materials",
		label = "Filler",
		required = false,
		blocksMain = false,
		steps = table.freeze({
			table.freeze({
				id = "open_materials",
				text = "Open the Materials tab in your Character menu.",
			}),
			table.freeze({
				id = "find_material",
				text = "Find one material a crafting station can use.",
			}),
		}),
	}),
	table.freeze({
		id = "guide_safe_pocket",
		title = "Use Your Safe Pocket",
		system = "safe_pocket",
		label = "Filler",
		required = false,
		blocksMain = false,
		steps = table.freeze({
			table.freeze({
				id = "fill_pocket",
				text = "Put one item you want to keep into your Safe Pocket.",
			}),
			table.freeze({
				id = "swap_pocket",
				text = "Swap the Safe Pocket item once to see how it holds a full stack.",
			}),
		}),
	}),
	table.freeze({
		id = "guide_gathering",
		title = "Gather and Bank Materials",
		system = "gathering",
		label = "Filler",
		required = false,
		blocksMain = false,
		steps = table.freeze({
			table.freeze({
				id = "gather_materials",
				text = "Gather materials while delving in a Realm raid.",
			}),
			table.freeze({
				id = "bank_materials",
				text = "Extract to bank what you gathered for your next visit.",
			}),
		}),
	}),
	table.freeze({
		id = "guide_crafting_station",
		title = "Visit a Crafting Station",
		system = "crafting",
		label = "Filler",
		required = false,
		blocksMain = false,
		steps = table.freeze({
			table.freeze({
				id = "open_station",
				text = "Open a crafting station in the hub and look at one recipe.",
			}),
		}),
	}),
	table.freeze({
		id = "guide_rift_challenge",
		title = "Try a Rift Challenge",
		system = "rift_challenge",
		label = "Filler",
		required = false,
		blocksMain = false,
		steps = table.freeze({
			table.freeze({
				id = "find_challenge",
				text = "Find a floating Rift Challenge during a raid in any Realm.",
			}),
			table.freeze({
				id = "start_or_skip",
				text = "Start the Rift Challenge when you feel ready, or leave it and keep delving.",
			}),
		}),
	}),
}) :: { GuideQuest }

local byId: { [string]: GuideQuest } = {}
for _, quest in GuideQuests.Quests do
	byId[quest.id] = quest
end

-- The systems these lessons teach, in board order.
GuideQuests.Systems = table.freeze({
	"salvage",
	"materials",
	"safe_pocket",
	"gathering",
	"crafting",
	"rift_challenge",
})

function GuideQuests.quest(questId: any): GuideQuest?
	if type(questId) ~= "string" then
		return nil
	end
	return byId[questId]
end

function GuideQuests.isGuideQuest(questId: any): boolean
	return GuideQuests.quest(questId) ~= nil
end

-- The reward a completed guide quest pays (D390), or nil while the later
-- listing has not filled the quest's reward in yet.
function GuideQuests.rewardFor(questId: any): Reward?
	local quest = GuideQuests.quest(questId)
	if quest == nil then
		return nil
	end
	return quest.reward
end

-- Reached systems arrive as a set ({ salvage = true }) or as a list
-- ({ "salvage" }); both read the same way. Anything else means none reached.
local function reachedSet(reachedSystems: any): { [string]: boolean }
	local reached: { [string]: boolean } = {}
	if type(reachedSystems) ~= "table" then
		return reached
	end
	for key, value in reachedSystems do
		if type(value) == "string" then
			reached[value] = true
		elseif value == true and type(key) == "string" then
			reached[key] = true
		end
	end
	return reached
end

-- Has the player reached the system this quest teaches (D270)?
function GuideQuests.isAvailable(questId: any, reachedSystems: any): boolean
	local quest = GuideQuests.quest(questId)
	if quest == nil then
		return false
	end
	return reachedSet(reachedSystems)[quest.system] == true
end

-- The lessons shown to this player: guide quests whose system the player has
-- reached and whose lesson is not seen yet, in board order.
function GuideQuests.available(reachedSystems: any, seen: any): { GuideQuest }
	local reached = reachedSet(reachedSystems)
	local cleanSeen = GuideQuests.sanitizeSeen(seen)
	local out: { GuideQuest } = {}
	for _, quest in GuideQuests.Quests do
		if reached[quest.system] == true and cleanSeen[quest.id] ~= true then
			table.insert(out, quest)
		end
	end
	return out
end

-- Seen marker ------------------------------------------------------------------
-- The saved marker is a plain set: { ["<questId>"] = true } for each lesson
-- the player has completed (spec 08 section 17.1).

-- Reads a saved seen block safely: only known guide quests marked true are
-- kept, and anything malformed reads as unseen.
function GuideQuests.sanitizeSeen(seen: any): { [string]: boolean }
	local out: { [string]: boolean } = {}
	if type(seen) ~= "table" then
		return out
	end
	for questId, value in seen do
		if value == true and GuideQuests.isGuideQuest(questId) then
			out[questId] = true
		end
	end
	return out
end

function GuideQuests.isSeen(seen: any, questId: any): boolean
	if not GuideQuests.isGuideQuest(questId) then
		return false
	end
	return GuideQuests.sanitizeSeen(seen)[questId :: string] == true
end

-- Returns a fresh seen block with this lesson marked seen. The input block
-- is unchanged, marking is idempotent, and an unknown quest marks nothing.
function GuideQuests.markSeen(seen: any, questId: any): { [string]: boolean }
	local out = GuideQuests.sanitizeSeen(seen)
	if GuideQuests.isGuideQuest(questId) then
		out[questId :: string] = true
	end
	return out
end

-- Completing a guide quest marks its lesson as seen (D390). Returns whether
-- the quest is a known guide quest, and the fresh seen block.
function GuideQuests.complete(seen: any, questId: any): (boolean, { [string]: boolean })
	if not GuideQuests.isGuideQuest(questId) then
		return false, GuideQuests.sanitizeSeen(seen)
	end
	return true, GuideQuests.markSeen(seen, questId)
end

-- Board rules ------------------------------------------------------------------

-- Guide quests are never required (D271).
function GuideQuests.isRequired(questId: any): boolean
	local quest = GuideQuests.quest(questId)
	return quest ~= nil and quest.required
end

-- Guide quests never expire, whatever the clock says (D271).
function GuideQuests.isExpired(_questId: any, _now: any): boolean
	return false
end

-- A guide quest never blocks a main quest, and an unfinished or unseen guide
-- quest never blocks one either (D271).
function GuideQuests.blocksMainQuest(questId: any): boolean
	local quest = GuideQuests.quest(questId)
	return quest ~= nil and quest.blocksMain
end

-- Checks the list shape. Returns true, or false and the problems.
function GuideQuests.validate(): (boolean, { string })
	local problems: { string } = {}
	local seenIds: { [string]: boolean } = {}
	for _, quest in GuideQuests.Quests do
		if seenIds[quest.id] then
			table.insert(problems, `duplicate guide quest id {quest.id}`)
		end
		seenIds[quest.id] = true
		if quest.label ~= GuideQuests.Label then
			table.insert(problems, `{quest.id}: label is not {GuideQuests.Label}`)
		end
		if quest.required then
			table.insert(problems, `{quest.id}: a guide quest is never required`)
		end
		if quest.blocksMain then
			table.insert(problems, `{quest.id}: a guide quest never blocks a main quest`)
		end
		if type(quest.system) ~= "string" or quest.system == "" then
			table.insert(problems, `{quest.id}: a guide quest names the system it teaches`)
		end
		if #quest.steps < 1 or #quest.steps > 2 then
			table.insert(problems, `{quest.id}: a guide quest has one or two steps`)
		end
		local seenSteps: { [string]: boolean } = {}
		for _, step in quest.steps do
			if seenSteps[step.id] then
				table.insert(problems, `{quest.id}: duplicate step id {step.id}`)
			end
			seenSteps[step.id] = true
			if type(step.text) ~= "string" or step.text == "" then
				table.insert(problems, `{quest.id}: step {step.id} has no text`)
			end
		end
	end
	return #problems == 0, problems
end

return table.freeze(GuideQuests)
