--!strict
-- D392. Nil state means no claim history. The hub handles grants and daily Credit caps.
export type State = { lastClaimedUtcDay: number, cycleDay: number }
export type Reward = { commonMaterials: number, credits: number, titleId: string? }
export type Status = "claimable" | "alreadyClaimedToday" | "restarted"

local LoginRewards = {}

-- Provisional amounts pending economy research.
local DailyRewards: { Reward } = {
	{ commonMaterials = 3, credits = 0 },
	{ commonMaterials = 0, credits = 25 },
	{ commonMaterials = 4, credits = 0 },
	{ commonMaterials = 0, credits = 40 },
	{ commonMaterials = 5, credits = 0 },
	{ commonMaterials = 0, credits = 50 },
	{ commonMaterials = 0, credits = 75 },
}

function LoginRewards.utcDay(now: number): number
	return math.floor(now / 86400)
end

function LoginRewards.status(state: State?, now: number): Status
	if state then
		local elapsed = LoginRewards.utcDay(now) - state.lastClaimedUtcDay
		if elapsed <= 0 then
			return "alreadyClaimedToday"
		elseif elapsed > 1 then
			return "restarted"
		end
	end
	return "claimable"
end

-- Returns the next state and reward, or two nils when refused. Part 2 supplies the title id.
function LoginRewards.claim(state: State?, now: number, titleId: string?): (State?, Reward?)
	local status = LoginRewards.status(state, now)
	if status == "alreadyClaimedToday" then
		return nil, nil
	end

	local day = 1
	if state and status == "claimable" then
		day = state.cycleDay % #DailyRewards + 1
	end
	local reward = table.clone(DailyRewards[day])
	if day == #DailyRewards then
		reward.titleId = titleId
	end
	return { lastClaimedUtcDay = LoginRewards.utcDay(now), cycleDay = day }, reward
end

return LoginRewards
