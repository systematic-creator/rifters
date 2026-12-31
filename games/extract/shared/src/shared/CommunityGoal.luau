--!strict
-- Global community goal, pure rules (spec 08 section 15, D272, D356, D167, D125).
-- Map servers batch successful extractions; the batches are added to one global counter
-- toward an owner-approved target. A goal with no approved target is inactive and counts
-- nothing. Every player with at least one extraction during the goal is a contributor and
-- gets the goal's one cosmetic (a title or a hub banner trim) once, after the goal is
-- complete. Community goals never pay Credits, materials, XP or FP and never gate a
-- region. No requires and no storage: callers own the global store and the profile save.
local CommunityGoal = {}

-- The only reward kinds a community goal may give.
CommunityGoal.RewardKinds = table.freeze({ title = true, banner_trim = true })

export type Reward = { kind: string, id: string }
export type Goal = { id: string, target: number?, reward: Reward }
export type Counter = { goal: string, count: number }
export type Batch = { count: number }
export type Entry = { extractions: number, granted: boolean }
export type Contribution = { [string]: Entry }
export type Grant = { granted: boolean, reward: Reward?, reason: string }

local function whole(n: any): number
	if type(n) ~= "number" or n ~= n or n == math.huge or n == -math.huge then
		return 0
	end
	return math.max(0, math.floor(n))
end

-- Checks a goal definition. Returns true, or false and the first problem.
-- The reward must be exactly one cosmetic: { kind = "title" | "banner_trim", id = "..." }.
-- Any other field on the reward (credits, materials, xp, fp, region) makes it invalid.
function CommunityGoal.validate(goal: any): (boolean, string?)
	if type(goal) ~= "table" then
		return false, "goal is not a table"
	end
	if type(goal.id) ~= "string" or goal.id == "" then
		return false, "goal has no id"
	end
	local reward = goal.reward
	if type(reward) ~= "table" then
		return false, "goal has no reward"
	end
	if not CommunityGoal.RewardKinds[reward.kind] then
		return false, `reward kind {tostring(reward.kind)} is not a cosmetic`
	end
	if type(reward.id) ~= "string" or reward.id == "" then
		return false, "reward has no cosmetic id"
	end
	for key in reward do
		if key ~= "kind" and key ~= "id" then
			return false, `reward field {tostring(key)} is not allowed`
		end
	end
	for _, key in { "region", "unlocks", "credits", "materials", "xp", "fp" } do
		if goal[key] ~= nil then
			return false, `goal field {key} is not allowed`
		end
	end
	if goal.target ~= nil and (whole(goal.target) < 1 or whole(goal.target) ~= goal.target) then
		return false, "target is not a positive whole number"
	end
	return true, nil
end

-- A goal is active only when it is valid and has an approved target (D356).
function CommunityGoal.isActive(goal: Goal?): boolean
	if goal == nil or not CommunityGoal.validate(goal) then
		return false
	end
	return goal.target ~= nil
end

-- Map server side: an empty batch, adding one server's extractions, and taking the batch
-- to send (which leaves an empty one behind).
function CommunityGoal.newBatch(): Batch
	return { count = 0 }
end

function CommunityGoal.addToBatch(batch: Batch, extractions: number): Batch
	return { count = whole(batch.count) + whole(extractions) }
end

function CommunityGoal.takeBatch(batch: Batch): (number, Batch)
	return whole(batch.count), CommunityGoal.newBatch()
end

-- The global counter for a goal. A counter saved for another goal (an earlier cycle) or a
-- malformed one starts at 0.
function CommunityGoal.counter(saved: Counter?, goal: Goal): Counter
	if type(saved) ~= "table" or saved.goal ~= goal.id then
		return { goal = goal.id, count = 0 }
	end
	return { goal = goal.id, count = whole(saved.count) }
end

-- Adds a batch of extractions to the global counter. An inactive goal counts nothing.
-- Returns the new counter and the extractions accepted. The input is never changed.
function CommunityGoal.addBatch(saved: Counter?, goal: Goal, extractions: number): (Counter, number)
	local cur = CommunityGoal.counter(saved, goal)
	if not CommunityGoal.isActive(goal) then
		return cur, 0
	end
	local n = whole(extractions)
	return { goal = goal.id, count = cur.count + n }, n
end

-- Progress toward the target, 0..1. An inactive goal shows 0.
function CommunityGoal.progress(saved: Counter?, goal: Goal): number
	if not CommunityGoal.isActive(goal) then
		return 0
	end
	local target = goal.target :: number
	return math.min(1, CommunityGoal.counter(saved, goal).count / target)
end

function CommunityGoal.isComplete(saved: Counter?, goal: Goal): boolean
	if not CommunityGoal.isActive(goal) then
		return false
	end
	return CommunityGoal.counter(saved, goal).count >= (goal.target :: number)
end

-- Player side: records one of the player's successful extractions during an active goal.
-- Returns the new contribution table (input unchanged).
local function copyContribution(contribution: Contribution?): Contribution
	local out: Contribution = {}
	if type(contribution) == "table" then
		for id, entry in contribution do
			if type(id) == "string" and type(entry) == "table" then
				out[id] = { extractions = whole(entry.extractions), granted = entry.granted == true }
			end
		end
	end
	return out
end

function CommunityGoal.recordExtraction(contribution: Contribution?, goal: Goal): Contribution
	local out = copyContribution(contribution)
	if CommunityGoal.isActive(goal) then
		local entry = out[goal.id] or { extractions = 0, granted = false }
		out[goal.id] = { extractions = entry.extractions + 1, granted = entry.granted }
	end
	return out
end

-- Whether a player contributed to a goal: at least one extraction during it.
function CommunityGoal.isContributor(contribution: Contribution?, goal: Goal): boolean
	local entry = type(contribution) == "table" and contribution[goal.id]
	return type(entry) == "table" and whole(entry.extractions) >= 1
end

-- Grants the goal's cosmetic to a contributor once the goal is complete, at most once per
-- goal. Returns the grant (with the cosmetic when granted) and the new contribution table.
function CommunityGoal.grant(contribution: Contribution?, saved: Counter?, goal: Goal): (Grant, Contribution)
	local out = copyContribution(contribution)
	if not CommunityGoal.isActive(goal) then
		return { granted = false, reason = "inactive" }, out
	end
	if not CommunityGoal.isComplete(saved, goal) then
		return { granted = false, reason = "not_complete" }, out
	end
	local entry = out[goal.id]
	if entry == nil or entry.extractions < 1 then
		return { granted = false, reason = "not_contributor" }, out
	end
	if entry.granted then
		return { granted = false, reason = "already_granted" }, out
	end
	out[goal.id] = { extractions = entry.extractions, granted = true }
	return { granted = true, reward = { kind = goal.reward.kind, id = goal.reward.id }, reason = "granted" }, out
end

return CommunityGoal
