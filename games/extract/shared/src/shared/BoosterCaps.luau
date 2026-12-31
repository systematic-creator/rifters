--!strict
-- Spec 11 section 5. Cap checks only. Product availability stays with PremiumConfig.
local BoosterCaps = {}
local DAILY_LIMIT = 2
local QUEUE_SECONDS = 3600

export type Daily = { day: number, xp: number, resource: number }
type Queues = { [string]: { number } }

-- Pass server Unix seconds and BoosterTimers.queues (including the active head).
-- Returns the next paid counts on success, nil on rejection. The caller owns
-- enqueueing, weekly eligibility and committing the counts with the grant.
function BoosterCaps.tryGrant(
	daily: Daily?,
	queues: Queues,
	now: number,
	kind: string,
	tier: number,
	seconds: number,
	source: "paid" | "weekly",
	approved: { [string]: boolean }?
): Daily?
	if kind ~= "xp" and kind ~= "resource" then
		return nil
	end
	if source ~= "paid" and source ~= "weekly" then
		return nil
	end
	if tier ~= 1 then
		if source ~= "paid" or (tier ~= 2 and tier ~= 3) then
			return nil
		end
		if not approved or approved[kind .. "_booster_" .. tostring(tier)] ~= true then
			return nil
		end
	end

	if not (seconds > 0 and seconds <= QUEUE_SECONDS) then
		return nil
	end
	local total = seconds
	for _, remaining in queues[kind] do
		total += remaining
		if total > QUEUE_SECONDS then
			return nil
		end
	end

	if not (now >= 0 and now < math.huge) then
		return nil
	end
	local day = math.floor(now / 86400)
	if daily and daily.day > day then
		return nil
	end
	local nextDaily: Daily = if daily and daily.day == day
		then table.clone(daily)
		else { day = day, xp = 0, resource = 0 }
	if source == "paid" then
		if nextDaily[kind] >= DAILY_LIMIT then
			return nil
		end
		nextDaily[kind] += 1
	end
	return nextDaily
end

return BoosterCaps
