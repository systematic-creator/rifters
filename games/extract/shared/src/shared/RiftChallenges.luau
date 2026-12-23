--!strict
-- Optional colour-coded Rift Challenges (OT-299, Bible rev 42 D173). Pure and seeded: every
-- decision the server makes (when and where a floating rift appears, its rarity, objective,
-- enemy pool, time limit and reward) is a function of a seed and plain data, so the Lune spec
-- checks them all. RiftChallengeServer only applies them.
--
--   * Optional: a challenge rift floats in place and does nothing until a Rifter holds its
--     prompt. Ignoring it costs nothing; it fades after a while.
--   * Rarity (common most often, legendary rare) sets the objective, the enemy pool, the time
--     limit and the reward:
--       - Common to Rare: mobs of the current region, with a timed defeat, waves or survival.
--       - Epic: adds a chance of elites (stronger copies of local mobs, still inside the mob
--         rules) or mobs of another region of the same genre.
--       - Legendary: adds a chance of a higher-rank boss and a very small chance of a mob
--         from another genre bleeding in.
--   * Rewards are extra rolls through the normal mob loot path (MobLoot), so the per-raid
--     loot caps, the reward taper and the Rift Escalation rarity shift all still apply; a
--     challenge during Rift Escalation adds rolls on top.
--
-- Colour is never the only cue: every rarity has a name, a shape and a crack pattern.
local RiftChallenges = {}

export type Rarity = string -- "common" | "uncommon" | "rare" | "epic" | "legendary"
export type Objective = string -- "defeat" | "waves" | "survive"

RiftChallenges.Rarities = table.freeze({ "common", "uncommon", "rare", "epic", "legendary" }) :: { string }
RiftChallenges.Weights = table.freeze({ common = 50, uncommon = 28, rare = 14, epic = 6, legendary = 2 })

-- Display: a name, a shape and a pattern for every rarity, so colour is never the only cue.
RiftChallenges.Look = table.freeze({
	common = table.freeze({ label = "Common Rift", shape = "crack", shards = 3, pattern = "single" }),
	uncommon = table.freeze({ label = "Uncommon Rift", shape = "crack", shards = 4, pattern = "forked" }),
	rare = table.freeze({ label = "Rare Rift", shape = "diamond", shards = 5, pattern = "forked" }),
	epic = table.freeze({ label = "Epic Rift", shape = "star", shards = 6, pattern = "ring" }),
	legendary = table.freeze({ label = "Legendary Rift", shape = "crown", shards = 8, pattern = "double_ring" }),
})

-- Spawning (per raid): the first rift at FirstAt (seconds into the raid), then one every Gap,
-- at most MaxPerRaid and never more than one waiting or running at a time. A rift that is
-- never activated fades after Linger seconds. No rift appears in the last EndBuffer seconds.
RiftChallenges.FirstAt = { 120, 210 }
RiftChallenges.Gap = { 240, 360 }
RiftChallenges.MaxPerRaid = 3
RiftChallenges.Linger = 150
RiftChallenges.EndBuffer = 150
RiftChallenges.MinFromExits = 40 -- studs from any evac or rift point (an exit is never a fight)
RiftChallenges.MinFromPlayers = 25 -- never on top of a Rifter

-- The objectives a rarity may roll (equal weights within the list).
RiftChallenges.Objectives = (
	table.freeze({
		common = { "defeat" },
		uncommon = { "defeat", "waves" },
		rare = { "waves", "survive" },
		epic = { "defeat", "waves", "survive" },
		legendary = { "waves", "survive" },
	}) :: any
) :: { [string]: { string } }

-- Per rarity: enemies (total for defeat, per wave for waves, at once for survive), waves,
-- seconds (the time limit, or the hold for survive) and reward rolls.
RiftChallenges.Tuning = table.freeze({
	common = table.freeze({ enemies = 3, waves = 2, seconds = 60, survive = 45, rolls = 1 }),
	uncommon = table.freeze({ enemies = 4, waves = 2, seconds = 75, survive = 50, rolls = 1 }),
	rare = table.freeze({ enemies = 4, waves = 3, seconds = 90, survive = 60, rolls = 2 }),
	epic = table.freeze({ enemies = 5, waves = 3, seconds = 105, survive = 70, rolls = 2 }),
	legendary = table.freeze({ enemies = 5, waves = 4, seconds = 120, survive = 80, rolls = 3 }),
})
RiftChallenges.MaxAlive = 6 -- challenge enemies alive at once (mobs stay few and weak by rule)
RiftChallenges.SurviveRadius = 28 -- studs from the rift a survive objective counts
RiftChallenges.WaveSeconds = 8 -- a survive objective's top-up interval

-- Enemy pool chances by rarity: elite and other-region (epic up), boss and cross-genre
-- (legendary). Elites are local mobs on a stronger copy inside the mob rules.
RiftChallenges.EliteChance = table.freeze({ epic = 0.25, legendary = 0.35 })
RiftChallenges.OtherRegionChance = table.freeze({ epic = 0.2, legendary = 0.25 })
RiftChallenges.BossChance = table.freeze({ legendary = 0.3 })
RiftChallenges.CrossGenreChance = table.freeze({ legendary = 0.03 }) -- very small
RiftChallenges.Elite = table.freeze({ health = 1.6, damage = 1.2 }) -- an elite copy (speed unchanged)

-- Rift Escalation (OT-287): one extra reward roll per EscalationTiersPerRoll tiers, at most
-- MaxEscalationRolls; the escalation rarity shift is applied by MobLoot as for every kill.
RiftChallenges.EscalationTiersPerRoll = 2
RiftChallenges.MaxEscalationRolls = 2

-- The reward table every challenge rolls (through MobLoot's caps), from the default caches.
RiftChallenges.RewardTable = "rare_cache"

-- A seeded LCG (Numerical Recipes): deterministic on every platform, 0 <= r < 1.
function RiftChallenges.rng(seed: number): () -> number
	local state = math.floor(math.abs(seed)) % 2147483647
	if state == 0 then
		state = 1
	end
	return function(): number
		state = (1103515245 * state + 12345) % 2147483648
		return state / 2147483648
	end
end

local function between(r: () -> number, range: { number }): number
	return range[1] + r() * (range[2] - range[1])
end

-- The raid's rift schedule: times (seconds into the raid) at which a rift may appear, given
-- the raid's length. Seeded: the same seed gives the same schedule.
function RiftChallenges.schedule(seed: number, raidSeconds: number): { number }
	local r = RiftChallenges.rng(seed)
	local out: { number } = {}
	local at = between(r, RiftChallenges.FirstAt)
	while #out < RiftChallenges.MaxPerRaid and at <= raidSeconds - RiftChallenges.EndBuffer do
		table.insert(out, math.floor(at))
		at += between(r, RiftChallenges.Gap)
	end
	return out
end

-- Whether a new rift may appear now: it is on the schedule, none is waiting or running, and
-- the raid has time left.
function RiftChallenges.mayAppear(elapsed: number, raidSeconds: number, dueAt: number?, busy: boolean): boolean
	if busy or dueAt == nil then
		return false
	end
	return elapsed >= dueAt and elapsed <= raidSeconds - RiftChallenges.EndBuffer
end

-- The rarity for a roll r (0 <= r < 1), by the weights (common most often).
function RiftChallenges.rarityFor(r: number): Rarity
	local total = 0
	for _, id in RiftChallenges.Rarities do
		total += RiftChallenges.Weights[id]
	end
	local pick = math.clamp(r, 0, 0.999999) * total
	for _, id in RiftChallenges.Rarities do
		pick -= RiftChallenges.Weights[id]
		if pick < 0 then
			return id
		end
	end
	return "common"
end

function RiftChallenges.objectiveFor(rarity: Rarity, r: number): Objective
	local list = RiftChallenges.Objectives[rarity] or RiftChallenges.Objectives.common
	return list[math.clamp(math.floor(r * #list) + 1, 1, #list)]
end

-- Where a rift appears: the first candidate (in seeded order) far enough from every exit and
-- every Rifter. Candidates are plain { x, y, z } points (mob and patrol markers). nil: none.
function RiftChallenges.pickSpot(
	seed: number,
	candidates: { { number } },
	exits: { { number } },
	players: { { number } }
): { number }?
	local order: { number } = {}
	for i in candidates do
		table.insert(order, i)
	end
	local r = RiftChallenges.rng(seed)
	for i = #order, 2, -1 do
		local j = math.floor(r() * i) + 1
		order[i], order[j] = order[j], order[i]
	end
	local function far(p: { number }, list: { { number } }, min: number): boolean
		for _, q in list do
			local dx, dz = p[1] - q[1], p[3] - q[3]
			if dx * dx + dz * dz < min * min then
				return false
			end
		end
		return true
	end
	for _, i in order do
		local p = candidates[i]
		if far(p, exits, RiftChallenges.MinFromExits) and far(p, players, RiftChallenges.MinFromPlayers) then
			return p
		end
	end
	return nil
end

export type Pools = {
	region: { string }, -- mob ids of the region the rift is in (the manifest's spawns)
	otherRegions: { string }, -- mob ids of the map's other regions (same genre)
	crossGenre: { string }, -- mob ids of other genres (MobRegistry)
}
export type Enemy = { kind: "mob" | "boss", id: string, elite: boolean, source: string }

-- One challenge enemy for this rarity, drawn with r(): local mobs at every rarity; at Epic a
-- chance of an elite or another region's mob; at Legendary a chance of a boss (the caller
-- spawns a boss, or an elite stand-in) and a very small chance of a cross-genre mob.
function RiftChallenges.enemyFor(rarity: Rarity, pools: Pools, r: () -> number): Enemy?
	local function pick(list: { string }): string?
		if #list == 0 then
			return nil
		end
		return list[math.clamp(math.floor(r() * #list) + 1, 1, #list)]
	end
	local cross = RiftChallenges.CrossGenreChance[rarity] or 0
	local other = RiftChallenges.OtherRegionChance[rarity] or 0
	local elite = RiftChallenges.EliteChance[rarity] or 0
	local roll = r()
	if roll < cross then
		local id = pick(pools.crossGenre)
		if id then
			return { kind = "mob", id = id, elite = false, source = "cross_genre" }
		end
	end
	roll = r()
	if roll < other then
		local id = pick(pools.otherRegions)
		if id then
			return { kind = "mob", id = id, elite = false, source = "other_region" }
		end
	end
	local id = pick(pools.region) or pick(pools.otherRegions)
	if not id then
		return nil
	end
	return { kind = "mob", id = id, elite = r() < elite, source = "region" }
end

-- Whether this challenge brings a boss (Legendary only), for roll r.
function RiftChallenges.bringsBoss(rarity: Rarity, r: number): boolean
	return r < (RiftChallenges.BossChance[rarity] or 0)
end

-- The boss a Legendary rift brings (D173 "higher-rank bosses"): one of the bosses the map itself
-- places (`placed`, the manifest's `killers` archetype ids), preferring those whose genres include
-- the rift's genre, picked by `r`. A map whose regions have a genre no boss lists (the Sundered
-- Realm is `fantasy`, its bosses are horror archetypes) still gets one of its own bosses. nil
-- only when the map places no boss that `archetypes` knows (the server then sends an elite
-- stand-in). Without `placed`, any archetype of the genre.
function RiftChallenges.bossFor(archetypes: { any }, genre: string, r: number, placed: { string }?): string?
	local allowed: { [string]: boolean }? = nil
	if placed then
		local set: { [string]: boolean } = {}
		for _, id in placed do
			if type(id) == "string" then
				set[id] = true
			end
		end
		allowed = set
	end
	local fits: { string } = {}
	local others: { string } = {}
	for _, a in archetypes do
		if type(a) == "table" and type(a.id) == "string" and (allowed == nil or allowed[a.id]) then
			local match = false
			for _, g in if type(a.genres) == "table" then a.genres else {} do
				if g == genre then
					match = true
					break
				end
			end
			if match then
				table.insert(fits, a.id)
			elseif allowed then
				table.insert(others, a.id) -- placed on this map, another genre
			end
		end
	end
	if #fits == 0 then
		fits = others
	end
	if #fits == 0 then
		return nil
	end
	table.sort(fits)
	local i = math.floor(math.clamp(if r == r then r else 0, 0, 0.999999) * #fits) + 1
	return fits[i]
end

export type Plan = {
	rarity: Rarity,
	objective: Objective,
	seconds: number, -- time limit (defeat, waves) or the hold (survive)
	waves: number, -- 1 for defeat and survive
	perWave: number,
	boss: boolean,
	rolls: number, -- reward rolls before Rift Escalation
	label: string,
}

-- A whole challenge from a seed: rarity, objective, timings and reward rolls.
function RiftChallenges.plan(seed: number): Plan
	local r = RiftChallenges.rng(seed)
	local rarity = RiftChallenges.rarityFor(r())
	local objective = RiftChallenges.objectiveFor(rarity, r())
	local t = RiftChallenges.Tuning[rarity]
	return {
		rarity = rarity,
		objective = objective,
		seconds = if objective == "survive" then t.survive else t.seconds,
		waves = if objective == "waves" then t.waves else 1,
		perWave = t.enemies,
		boss = RiftChallenges.bringsBoss(rarity, r()),
		rolls = t.rolls,
		label = RiftChallenges.Look[rarity].label,
	}
end

-- Reward rolls for a won challenge at Rift Escalation tier `tier` (0 before the timer).
function RiftChallenges.rewardRolls(rarity: Rarity, tier: number?): number
	local base = RiftChallenges.Tuning[rarity].rolls
	local t = if type(tier) == "number" and tier == tier then math.max(0, math.floor(tier)) else 0
	local bonus = math.min(RiftChallenges.MaxEscalationRolls, t // RiftChallenges.EscalationTiersPerRoll)
	return base + bonus
end

-- The reward table for a genre: the cache table's rows that fit the genre (or "all"), with
-- the same weights. nil when the table is missing or nothing fits.
function RiftChallenges.rewardTableFor(lootTable: any, genre: string, rolls: number?): any?
	if type(lootTable) ~= "table" or type(lootTable.entries) ~= "table" then
		return nil
	end
	local entries = {}
	for _, row in lootTable.entries do
		local fits = type(row.genres) ~= "table"
		for _, g in if type(row.genres) == "table" then row.genres else {} do
			fits = fits or g == "all" or g == genre
		end
		if fits then
			table.insert(entries, row)
		end
	end
	if #entries == 0 then
		return nil
	end
	return { rolls = math.max(1, math.floor(rolls or 1)), entries = entries }
end

-- The objective's text for the HUD (Rifters, never "player").
function RiftChallenges.objectiveText(objective: Objective, left: number, progress: number, goal: number): string
	local secs = math.max(0, math.ceil(left))
	if objective == "defeat" then
		return `Defeat the rift spawn: {progress}/{goal} · {secs} s`
	elseif objective == "waves" then
		return `Hold back the waves: wave {math.min(progress + 1, goal)}/{goal} · {secs} s`
	end
	return `Hold the rift: {secs} s left`
end

-- Server state machine for one objective: the result of a tick. `killed` counts this
-- challenge's enemies defeated, `alive` those still standing, `near` whether any participant
-- is within SurviveRadius (survive), `wave` the waves cleared so far.
export type Tick = { now: number, startedAt: number, killed: number, alive: number, near: boolean, wave: number }
function RiftChallenges.status(plan: Plan, t: Tick): "running" | "won" | "lost"
	local elapsed = t.now - t.startedAt
	if plan.objective == "survive" then
		if not t.near then
			return "lost"
		end
		return if elapsed >= plan.seconds then "won" else "running"
	end
	local goal = if plan.objective == "waves" then plan.waves else 1
	if t.wave >= goal and t.alive == 0 then
		return "won"
	end
	return if elapsed >= plan.seconds then "lost" else "running"
end

return table.freeze(RiftChallenges)
