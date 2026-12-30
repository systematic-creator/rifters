--!strict
-- One state per player. Only queues persist. Index 1 is active, followed by queued effects.
local BoosterTimers = {}
type Queues = { [string]: { number } }
export type State = {
	queues: Queues,
	raidId: string?,
	elapsed: number,
	covered: Queues,
	completed: { [string]: number },
}

local function empty(): Queues
	return { xp = {}, resource = {} }
end

local function positive(value: any): boolean
	return type(value) == "number" and value > 0 and value < math.huge
end

-- Accept legacy single balances as well as FIFO snapshots. Read only numeric
-- slots so storage metadata cannot become timer time.
function BoosterTimers.restore(saved: any): State
	local queues = empty()
	if type(saved) == "table" then
		for kind, queue in queues do
			local raw = saved[kind]
			if type(raw) == "table" then
				for _, seconds in ipairs(raw) do
					if positive(seconds) then
						table.insert(queue, seconds)
					end
				end
			elseif positive(raw) then
				table.insert(queue, raw)
			end
		end
	end
	return { queues = queues, raidId = nil, elapsed = 0, covered = empty(), completed = { xp = 0, resource = 0 } }
end

function BoosterTimers.enqueue(state: State, kind: string, seconds: number): State
	if (kind ~= "xp" and kind ~= "resource") or not positive(seconds) then
		return state
	end
	local result = table.clone(state)
	result.queues = table.clone(state.queues)
	result.queues[kind] = table.clone(state.queues[kind])
	table.insert(result.queues[kind], seconds)
	return result
end

function BoosterTimers.startRaid(state: State, raidId: string): State
	if state.raidId ~= nil or type(raidId) ~= "string" or raidId == "" then
		return state
	end
	return {
		queues = state.queues,
		raidId = raidId,
		elapsed = 0,
		covered = empty(),
		completed = { xp = 0, resource = 0 },
	}
end

-- activeSeconds is cumulative server-measured active time for this player in
-- this raid. Pass the originating raidId with deferred ticks to reject stale work.
function BoosterTimers.tick(state: State, activeSeconds: number, raidId: string?): State
	if
		not state.raidId
		or (raidId ~= nil and raidId ~= state.raidId)
		or not positive(activeSeconds)
		or activeSeconds <= state.elapsed
	then
		return state
	end
	local queues = empty()
	local covered = empty()
	local completed = table.clone(state.completed)
	for kind, queue in state.queues do
		local budget = activeSeconds - state.elapsed
		local history = table.clone(state.covered[kind])
		covered[kind] = history
		for _, remaining in queue do
			local used = math.min(budget, remaining)
			if used > 0 then
				local index = completed[kind] + 1
				history[index] = (history[index] or 0) + used
				if used == remaining then
					completed[kind] = index
				end
				budget -= used
			end
			if remaining > used then
				table.insert(queues[kind], remaining - used)
			end
		end
	end
	return { queues = queues, raidId = state.raidId, elapsed = activeSeconds, covered = covered, completed = completed }
end

function BoosterTimers.endRaid(state: State, raidId: string): State
	if not state.raidId or raidId ~= state.raidId then
		return state
	end
	local result = table.clone(state)
	result.raidId = nil
	return result
end

-- Shares in activation order, including an unfinished effect at raid end.
function BoosterTimers.shares(state: State): Queues
	local shares = empty()
	for kind, history in state.covered do
		for i, seconds in history do
			shares[kind][i] = seconds / state.elapsed
		end
	end
	return shares
end

return BoosterTimers
