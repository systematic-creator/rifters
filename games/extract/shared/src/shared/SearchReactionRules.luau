--!strict
-- Pure Searching reaction rules for container search and lure noise (spec 06
-- section 22.4, D375, D378, D394). No Roblox APIs, no spawning and no clock
-- reads: the caller passes the noise, the mobs and the current time in, and
-- applies the returned phases through the mob director and runtime.
--
-- A mob or elite that hears a loud search enters Searching: it walks to the
-- noise at walk speed, looks around for 8 s, then returns to its post. It
-- attacks only if it sees a player; noise alone never makes it attack. While
-- Searching and not spotted it counts as unaware for ambush (D170, D233).
-- Elites react only within 50% of the noise's normal radius and count toward
-- the 3-searcher cap. Bosses, quest bosses and region bosses react only
-- within 50% of the normal radius and inside their arena or leash; they turn
-- and investigate but never leave their arena, and they do not count toward
-- the cap (D394). Searching never adds mobs (D235).
local SearchReactionRules = {}

export type Point = { x: number, y: number?, z: number }
export type Phase = "walk" | "look" | "return" | "done" | "spotted"
export type Noise = {
	position: Point?,
	pos: Point?,
	at: Point?,
	radius: number?,
	normalRadius: number?,
	now: number?,
	time: number?,
}
export type Listener = {
	id: any,
	kind: string,
	position: Point?,
	home: Point?,
	leash: number?,
	fighting: boolean?,
	lastSearchReactAt: number?,
}
export type BossListener = {
	id: any,
	kind: string,
	position: Point?,
	home: Point?,
	leash: number?,
	fighting: boolean?,
	lastSearchReactAt: number?,
	arena: { center: Point?, position: Point?, radius: number? }?,
	arenaCenter: Point?,
	arenaRadius: number?,
}
export type SearchState = {
	phase: Phase,
	noise: Point?,
	home: Point?,
	startedAt: number?,
	lookStartedAt: number?,
	lookUntil: number?,
	spotted: boolean?,
}

SearchReactionRules.MaxSearchers = 3 -- at most 3 mobs react to one noise (D378, D30)
SearchReactionRules.ReactCooldownSeconds = 6 -- ignore new search noises for 6 s after starting (D378)
SearchReactionRules.LookSeconds = 8 -- look around for 8 s after arriving (D378)
SearchReactionRules.EliteRadiusFactor = 0.5 -- elites react within 50% of the normal radius (D394)
SearchReactionRules.BossRadiusFactor = 0.5 -- bosses react within 50% of the normal radius (D394)

local function finite(n: any): boolean
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

-- Plain positions are { x, z } or { x, y, z }; array { x, z } and Vector3-like
-- { X, Z } tables are read too, so callers may pass what they already hold.
local function pointXZ(p: any): (number?, number?)
	if type(p) ~= "table" then
		return nil, nil
	end
	local x, z = p.x, p.z
	if not finite(x) or not finite(z) then
		x, z = p.X, p.Z
	end
	if not finite(x) or not finite(z) then
		x, z = p[1], p[2]
	end
	if finite(x) and finite(z) then
		return x, z
	end
	return nil, nil
end

local function distance(a: any, b: any): number?
	local ax, az = pointXZ(a)
	local bx, bz = pointXZ(b)
	if ax == nil or az == nil or bx == nil or bz == nil then
		return nil
	end
	local dx, dz = ax - bx, az - bz
	return math.sqrt(dx * dx + dz * dz)
end

local function noisePosition(noise: any): any
	if type(noise) ~= "table" then
		return nil
	end
	return noise.position or noise.pos or noise.at
end

local function noiseNow(noise: any): number?
	if type(noise) ~= "table" then
		return nil
	end
	if finite(noise.now) then
		return noise.now
	elseif finite(noise.at) and type(noise.at) == "number" then
		return noise.at
	elseif finite(noise.time) then
		return noise.time
	end
	return nil
end

local function normalRadius(noise: any): number?
	if type(noise) ~= "table" then
		return nil
	end
	if finite(noise.normalRadius) and noise.normalRadius >= 0 then
		return noise.normalRadius
	elseif finite(noise.radius) and noise.radius >= 0 then
		return noise.radius
	end
	return nil
end

local function finalRadius(noise: any): number?
	if type(noise) ~= "table" then
		return nil
	end
	if finite(noise.radius) and noise.radius >= 0 then
		return noise.radius
	end
	return normalRadius(noise)
end

local function inCooldown(mob: any, now: number?): boolean
	if now == nil or not finite(mob.lastSearchReactAt) then
		return false
	end
	return now - mob.lastSearchReactAt < SearchReactionRules.ReactCooldownSeconds
end

local function withinLeash(noisePos: any, mob: any): boolean
	if not finite(mob.leash) then
		return true
	end
	local home = mob.home or mob.position
	local d = distance(noisePos, home)
	return d ~= nil and d <= mob.leash
end

local function sortedIds(candidates: { { id: any, dist: number } }): { any }
	table.sort(candidates, function(a: { id: any, dist: number }, b: { id: any, dist: number }): boolean
		if a.dist ~= b.dist then
			return a.dist < b.dist
		end
		return tostring(a.id) < tostring(b.id)
	end)
	local out: { any } = {}
	for _, c in candidates do
		table.insert(out, c.id)
	end
	return out
end

-- A fresh Searching state at its post, about to walk to the noise.
function SearchReactionRules.new(noisePos: Point?, homePos: Point?, now: number?): SearchState
	return {
		phase = "walk",
		noise = noisePos,
		home = homePos,
		startedAt = now,
		spotted = false,
	}
end

-- The mob and elite ids that should enter Searching for `noise`, nearest
-- first, at most MaxSearchers. Boss tiers are handled separately and never
-- returned here. Invalid or incomplete entries are skipped, never spawned.
function SearchReactionRules.chooseListeners(noise: any, mobs: any): { any }
	local out: { any } = {}
	local noisePos = noisePosition(noise)
	local radius = finalRadius(noise)
	local normal = normalRadius(noise)
	if noisePos == nil or radius == nil or normal == nil or type(mobs) ~= "table" then
		return out
	end
	local now = noiseNow(noise)
	local candidates: { { id: any, dist: number } } = {}
	for _, mob in mobs do
		if type(mob) ~= "table" or mob.id == nil then
			continue
		end
		if mob.kind ~= "mob" and mob.kind ~= "elite" then
			continue
		end
		if mob.fighting == true then
			continue
		end
		local limit = if mob.kind == "elite" then normal * SearchReactionRules.EliteRadiusFactor else radius
		local d = distance(mob.position or mob.home, noisePos)
		if d == nil or d > limit then
			continue
		end
		if not withinLeash(noisePos, mob) then
			continue
		end
		if inCooldown(mob, now) then
			continue
		end
		table.insert(candidates, { id = mob.id, dist = d })
	end
	local sorted = sortedIds(candidates)
	for i = 1, math.min(SearchReactionRules.MaxSearchers, #sorted) do
		out[i] = sorted[i]
	end
	return out
end

-- The boss, quest boss and region boss ids that should react to `noise`,
-- nearest first and with no cap. A boss reacts only within 50% of the
-- noise's normal radius and only when the noise is inside its arena (when
-- arena data is given) or within its leash of home. Returning an id never
-- moves the boss: the caller turns and investigates inside the arena.
function SearchReactionRules.chooseBossListeners(noise: any, bosses: any): { any }
	local out: { any } = {}
	local noisePos = noisePosition(noise)
	local normal = normalRadius(noise)
	if noisePos == nil or normal == nil or type(bosses) ~= "table" then
		return out
	end
	local now = noiseNow(noise)
	local limit = normal * SearchReactionRules.BossRadiusFactor
	local candidates: { { id: any, dist: number } } = {}
	for _, boss in bosses do
		if type(boss) ~= "table" or boss.id == nil then
			continue
		end
		if boss.kind ~= "boss" and boss.kind ~= "quest_boss" and boss.kind ~= "region_boss" then
			continue
		end
		if boss.fighting == true then
			continue
		end
		local d = distance(boss.position or boss.home, noisePos)
		if d == nil or d > limit then
			continue
		end
		if inCooldown(boss, now) then
			continue
		end
		local arenaCenter, arenaRadius = boss.arenaCenter, boss.arenaRadius
		if type(boss.arena) == "table" then
			arenaCenter = arenaCenter or boss.arena.center or boss.arena.position
			if arenaRadius == nil then
				arenaRadius = boss.arena.radius
			end
		end
		if arenaCenter ~= nil and finite(arenaRadius) then
			local inside = distance(noisePos, arenaCenter)
			if inside == nil or inside > arenaRadius then
				continue
			end
		elseif not withinLeash(noisePos, boss) then
			continue
		end
		table.insert(candidates, { id = boss.id, dist = d })
	end
	return sortedIds(candidates)
end

local function phaseOf(state: any): string?
	if type(state) == "string" then
		return state
	elseif type(state) == "table" and type(state.phase) == "string" then
		return state.phase
	end
	return nil
end

-- Advance one Searching state and return its new phase. `arrived` says the
-- mob has reached its current goal (the noise in walk, its post in return);
-- the caller moves it toward the noise at walk speed, then home. Seeing a
-- player in any phase returns "spotted" and hands over to normal sight
-- behaviour. A plain phase string is accepted for the timed phases' callers,
-- but the 8 s look needs the table form so its start can be recorded.
function SearchReactionRules.step(state: any, now: number, arrived: boolean?, seesPlayer: boolean?): Phase
	if seesPlayer == true then
		if type(state) == "table" then
			state.phase = "spotted"
			state.spotted = true
		end
		return "spotted"
	end
	local phase = phaseOf(state) or "walk"
	if phase == "spotted" then
		return "spotted"
	elseif phase == "done" then
		return "done"
	elseif phase == "walk" then
		if arrived == true then
			if type(state) == "table" then
				state.phase = "look"
				state.lookStartedAt = now
				state.lookUntil = now + SearchReactionRules.LookSeconds
			end
			return "look"
		end
		return "walk"
	elseif phase == "look" then
		if type(state) == "table" then
			if not finite(state.lookStartedAt) and not finite(state.lookUntil) then
				state.lookStartedAt = now
				state.lookUntil = now + SearchReactionRules.LookSeconds
				return "look"
			end
			local untilAt = state.lookUntil
			if not finite(untilAt) then
				untilAt = state.lookStartedAt + SearchReactionRules.LookSeconds
			end
			if finite(now) and now >= untilAt then
				state.phase = "return"
				return "return"
			end
			return "look"
		end
		return "look"
	elseif phase == "return" then
		if arrived == true then
			if type(state) == "table" then
				state.phase = "done"
			end
			return "done"
		end
		return "return"
	end
	return "done"
end

-- True while Searching and not spotted, for ambush (D170, D233). Once the
-- mob spots a player, or finishes and returns to its post, it is not unaware
-- through Searching.
function SearchReactionRules.isUnaware(state: any): boolean
	if type(state) == "table" and state.spotted == true then
		return false
	end
	local phase = phaseOf(state)
	return phase == "walk" or phase == "look" or phase == "return" or phase == "searching"
end

return table.freeze(SearchReactionRules)
