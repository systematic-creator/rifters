--!strict
-- D38 rounds each step before adding it to the lifetime XP threshold.
local LevelCurve = { Cap = 50 }
local totals = { 0 }
for level = 1, LevelCurve.Cap - 1 do
	totals[level + 1] = totals[level] + math.round(80 * level ^ 1.2)
end

function LevelCurve.total(level: number): number
	return totals[math.clamp(math.floor(level), 1, LevelCurve.Cap)]
end

function LevelCurve.level(xp: number): number
	local low, high = 1, LevelCurve.Cap
	while low < high do
		local mid = math.ceil((low + high) / 2)
		if totals[mid] <= xp then
			low = mid
		else
			high = mid - 1
		end
	end
	return low
end

-- Fraction of this level earned. Excess XP stays on the profile at cap.
function LevelCurve.progress(xp: number): number
	local level = LevelCurve.level(xp)
	if level == LevelCurve.Cap then
		return 1
	end
	return math.max(0, xp - totals[level]) / (totals[level + 1] - totals[level])
end

-- D39 awards one free point per level gained. The class places the rest.
function LevelCurve.statPoints(level: number, perLevel: number)
	assert(perLevel == 2 or perLevel == 3, "Expected 2 or 3 class points per level")
	local gained = math.clamp(math.floor(level), 1, LevelCurve.Cap) - 1
	return { total = gained * perLevel, free = gained, automatic = gained * (perLevel - 1) }
end

return table.freeze(LevelCurve)
