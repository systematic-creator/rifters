--!strict
-- Weekly FP allowance (spec 07 section 4, D209, D344). Pure: no requires, no saves.
-- Every faction pays at most 600 FP a week. The week is a fixed UTC week that starts on
-- Monday 00:00 UTC. The Ashfall Union's two records (`western` and `postapoc`) share one
-- allowance (D132). A new week starts the count again; unused allowance never carries over.
-- The one-time Convergence reward is outside the cap (D292) and does not use this module.
local FactionWeeklyCap = {}

FactionWeeklyCap.Allowance = 600
FactionWeeklyCap.DaySeconds = 86400
FactionWeeklyCap.WeekSeconds = 7 * 86400
-- 1970-01-01 was a Thursday; the first Monday 00:00 UTC is four days later.
FactionWeeklyCap.MondayOffset = 4 * 86400

-- Faction records that share one allowance, by the key their FP is counted under.
FactionWeeklyCap.Shared = table.freeze({
	western = "ashfall",
	postapoc = "ashfall",
})

export type Counts = { week: number, counted: { [string]: number } }
export type Payment = { paid: number, left: number, capped: boolean, key: string, week: number }

local function whole(n: any): number
	if type(n) ~= "number" or n ~= n or n == math.huge or n == -math.huge then
		return 0
	end
	return math.max(0, math.floor(n))
end

-- The UTC week number for a time in seconds: week 0 starts Monday 1970-01-05 00:00 UTC.
-- Times before that fall in negative weeks, so the boundaries stay Monday 00:00 UTC.
function FactionWeeklyCap.weekOf(now: number): number
	return math.floor((now - FactionWeeklyCap.MondayOffset) / FactionWeeklyCap.WeekSeconds)
end

-- The time the given week starts (Monday 00:00 UTC), in seconds.
function FactionWeeklyCap.weekStart(week: number): number
	return week * FactionWeeklyCap.WeekSeconds + FactionWeeklyCap.MondayOffset
end

-- The key a faction's FP is counted under: the Ashfall Union's records share one.
function FactionWeeklyCap.keyOf(factionId: string): string
	return FactionWeeklyCap.Shared[factionId] or factionId
end

-- A counter for the week `now` falls in. An older counter (another week, or none) starts
-- empty: unused allowance never carries over.
function FactionWeeklyCap.current(counts: Counts?, now: number): Counts
	local week = FactionWeeklyCap.weekOf(now)
	if type(counts) ~= "table" or counts.week ~= week or type(counts.counted) ~= "table" then
		return { week = week, counted = {} }
	end
	local copy: { [string]: number } = {}
	for key, n in counts.counted do
		if type(key) == "string" then
			copy[key] = math.min(whole(n), FactionWeeklyCap.Allowance)
		end
	end
	return { week = week, counted = copy }
end

-- FP already counted this week for a faction (shared records read the same count).
function FactionWeeklyCap.counted(counts: Counts?, factionId: string, now: number): number
	local cur = FactionWeeklyCap.current(counts, now)
	return cur.counted[FactionWeeklyCap.keyOf(factionId)] or 0
end

-- FP still payable this week for a faction.
function FactionWeeklyCap.remaining(counts: Counts?, factionId: string, now: number): number
	return FactionWeeklyCap.Allowance - FactionWeeklyCap.counted(counts, factionId, now)
end

-- Pays a gain against the allowance. Returns the payment (FP paid, never above what is
-- left; FP left after it; whether the cap is now reached) and the new counter. The input
-- counter is never changed, so a caller can save the result with the FP in one write.
function FactionWeeklyCap.pay(counts: Counts?, factionId: string, gain: number, now: number): (Payment, Counts)
	local cur = FactionWeeklyCap.current(counts, now)
	local key = FactionWeeklyCap.keyOf(factionId)
	local before = cur.counted[key] or 0
	local left = FactionWeeklyCap.Allowance - before
	local paid = math.min(whole(gain), left)
	local after = before + paid
	if paid > 0 then
		cur.counted[key] = after
	end
	return {
		paid = paid,
		left = FactionWeeklyCap.Allowance - after,
		capped = after >= FactionWeeklyCap.Allowance,
		key = key,
		week = cur.week,
	},
		cur
end

return FactionWeeklyCap
