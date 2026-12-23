--!strict
-- Killer pressure (t57u; docs/killers.md "Pressure"). Pure decisions, no Roblox state, so Lune
-- can test them. A killer wanders its own territory and only meets a squad that walks into it;
-- on a big map that was rarely. The raid asks this module once a second: it returns at most one
-- killer to send toward the nearest player, and the killer takes it like a noise it heard
-- (`KillerBrain.lure`). The killer still has to find the player: it stalks, then chases, as always.
-- Only killers with a roaming-size territory are lured, never past their own leash.
local KillerPressure = {}

export type KillerView = {
	pos: Vector3,
	home: Vector3,
	radius: number, -- the territory radius in use
	reach: number, -- radius x leash multiplier: beyond it the killer walks home
	state: string, -- the brain state
	present: boolean,
}
export type Lure = { index: number, untilAt: number, refreshAt: number, hunt: boolean? }
export type State = { nextAt: number, lure: Lure? }
export type Order = { index: number, goal: Vector3 }

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function nearest(point: Vector3, players: { Vector3 }): (Vector3?, number)
	local best, bestDistance = nil, math.huge
	for _, p in players do
		local d = flat(point, p)
		if d < bestDistance then
			best, bestDistance = p, d
		end
	end
	return best, bestDistance
end

-- Wandering and investigating killers can be lured; everything else is busy or out of play.
local function lureable(k: KillerView): boolean
	return k.present and (k.state == "wander" or k.state == "investigate")
end

local function engaged(k: KillerView): boolean
	return k.present and not lureable(k) and k.state ~= "return"
end

-- Survive-while-hunted contracts (OT-163; quests.md section 2.3). The one hook into pressure:
-- while a hunt provider names a target (the contract holder's position, from
-- Server/QuestObjectives/SurviveHunted), the lure goes to that target only, follows it every
-- RefreshSeconds and stays locked on the same killer until the provider stops naming one. With
-- no provider (the default) nothing below changes. HuntBusy says, after every step, whether a
-- killer is already hunting someone (no hunt window starts then).
export type Hunt = { target: (now: number) -> Vector3?, lured: (index: number) -> () }
local hunt: Hunt? = nil
KillerPressure.HuntBusy = false

function KillerPressure.setHunt(provider: Hunt?)
	hunt = provider
end

function KillerPressure.new(rng: () -> number, config: any): State
	return { nextAt = config.FirstSeconds + rng() * config.FirstJitter, lure = nil }
end

local function later(state: State, now: number, rng: () -> number, config: any)
	state.lure = nil
	state.nextAt = now + config.IntervalSeconds + rng() * config.IntervalJitter
end

-- A hunt window: lock the nearest roaming killer that can reach the holder, then keep its goal
-- on the holder. While it stalks or chases it is left alone (the lock stays).
local function huntStep(state: State, now: number, killers: { KillerView }, target: Vector3, config: any): Order?
	local lure = state.lure
	if lure and lure.hunt then
		local k = killers[lure.index]
		if not k or not k.present then
			state.lure = nil -- gone: look for another killer next tick
			return nil
		end
		if not lureable(k) or now < lure.refreshAt or flat(target, k.home) > k.reach * config.ReachFraction then
			return nil
		end
		lure.refreshAt = now + config.RefreshSeconds
		return { index = lure.index, goal = target }
	end
	local bestIndex, bestDistance = nil, math.huge
	for index, k in killers do
		if
			lureable(k)
			and k.radius >= config.MinRoamRadius
			and flat(target, k.home) <= k.reach * config.ReachFraction
		then
			local d = flat(target, k.pos)
			if d < bestDistance then
				bestIndex, bestDistance = index, d
			end
		end
	end
	if not bestIndex then
		return nil
	end
	state.lure = { index = bestIndex, untilAt = math.huge, refreshAt = now + config.RefreshSeconds, hunt = true }
	if hunt then
		hunt.lured(bestIndex)
	end
	return { index = bestIndex, goal = target }
end

-- `now` is raid seconds. Returns an order for this tick (a new lure, or the goal refreshed
-- to follow the nearest player), or nil. `hushed[i]` (OT-204) marks players[i] in their
-- arrival hush: never lured toward.
function KillerPressure.step(
	state: State,
	now: number,
	killers: { KillerView },
	players: { Vector3 },
	rng: () -> number,
	config: any,
	hushed: { boolean }?
): Order?
	if hushed then
		local open: { Vector3 } = {}
		for i, p in players do
			if not hushed[i] then
				table.insert(open, p)
			end
		end
		players = open
	end
	if #players == 0 then
		state.lure = nil
		return nil
	end
	local busy = false
	for _, k in killers do
		busy = busy or engaged(k)
	end
	KillerPressure.HuntBusy = busy
	local huntTarget = if hunt then hunt.target(now) else nil
	if huntTarget then
		return huntStep(state, now, killers, huntTarget, config)
	elseif state.lure and state.lure.hunt then
		later(state, now, rng, config) -- the hunt window ended: ordinary pressure resumes later
		return nil
	end
	local lure = state.lure
	if lure then
		local k = killers[lure.index]
		if not k or not lureable(k) or now >= lure.untilAt then
			-- it found someone (or was knocked about), or the lure ran out
			later(state, now, rng, config)
			return nil
		end
		if now < lure.refreshAt then
			return nil
		end
		local target = nearest(k.pos, players)
		if not target or flat(target, k.home) > k.reach * config.ReachFraction then
			later(state, now, rng, config)
			return nil
		end
		lure.refreshAt = now + config.RefreshSeconds
		return { index = lure.index, goal = target }
	end
	if now < state.nextAt then
		return nil
	end
	for _, k in killers do
		if engaged(k) then
			state.nextAt = now + config.EngagedDelay -- something is already hunting: let it play out
			return nil
		end
		if k.present then
			local _, distance = nearest(k.pos, players)
			if distance < config.CalmDistance then
				state.nextAt = now + config.EngagedDelay / 2 -- a killer is already close
				return nil
			end
		end
	end
	local bestIndex, bestDistance, bestGoal = nil, math.huge, nil
	for index, k in killers do
		if lureable(k) and k.radius >= config.MinRoamRadius then
			for _, p in players do
				if flat(p, k.home) <= k.reach * config.ReachFraction then
					local d = flat(p, k.pos)
					if d < bestDistance then
						bestIndex, bestDistance, bestGoal = index, d, p
					end
				end
			end
		end
	end
	if not bestIndex or not bestGoal then
		state.nextAt = now + config.EngagedDelay -- nobody is in reach yet: look again soon
		return nil
	end
	state.lure = { index = bestIndex, untilAt = now + config.LureSeconds, refreshAt = now + config.RefreshSeconds }
	return { index = bestIndex, goal = bestGoal }
end

return KillerPressure
