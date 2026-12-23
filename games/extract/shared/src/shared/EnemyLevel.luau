--!strict
-- Enemy levels (OT-190; docs/enemy_levels.md sections 3 to 6). Pure: the seeded level roll,
-- the per-level scale factors for killers and mobs, the loot tier, the outgrown edge and the
-- reward taper. Every formula is the owner's balance contract (t80u); the numbers live in
-- Config.Enemy. Server only: a client never sends or computes a level.
--   * Today's Killers/ and Mobs/ data is defined at level L0 = 5, so a level-5 enemy is
--     exactly today's enemy.
--   * Speeds, turn rates, windup, recovery and ranges never scale (the factors are exactly 1),
--     and a scaled hit never passes 60 (killer) or 15 (mob).
local Config = require(script.Parent.Config)

local EnemyLevel = {}

export type Band = { min: number, max: number }
export type Kind = "killer" | "mob"
export type Scale = {
	health: number,
	damage: number,
	senses: number,
	cooldown: number,
	speed: number,
	windup: number,
	recovery: number,
	range: number,
}
export type RollInfo = { base: number, raidRoll: number, spawnRoll: number, nudge: number }

local E = Config.Enemy

local function clamp(x: number, a: number, b: number): number
	return math.max(a, math.min(b, x))
end

-- Half away from zero (math.round's rule, written out so the contract is explicit).
function EnemyLevel.round(x: number): number
	local s = if x < 0 then -1 elseif x > 0 then 1 else 0
	return s * math.floor(math.abs(x) + 0.5)
end

-- FNV-1a, 32 bits: the seed hash of "<raidId>:<regionId>:<kind>".
function EnemyLevel.hash(text: string): number
	local h = 2166136261
	for i = 1, #text do
		h = bit32.bxor(h, string.byte(text, i))
		-- h * 16777619 mod 2^32, split so no step leaves the exact range of a double
		h = (bit32.band(h, 0xFFFF) * 16777619 + bit32.lshift((bit32.rshift(h, 16) * 16777619) % 0x10000, 16))
			% 0x100000000
	end
	return h
end

-- A small deterministic generator (xorshift32): the same seed draws the same sequence in the
-- game, in Lune and in tools, so a bug report can be replayed anywhere.
local function generator(seed: number): () -> number
	local x = if seed == 0 then 0x9E3779B9 else seed
	return function(): number
		x = bit32.bxor(x, bit32.lshift(x, 13))
		x = bit32.bxor(x, bit32.rshift(x, 17))
		x = bit32.bxor(x, bit32.lshift(x, 5))
		return x
	end
end

local function rollIn(draw: () -> number): number
	local lo, hi = E.Roll[1], E.Roll[2]
	return lo + draw() % (hi - lo + 1)
end

-- The party nudge: clamp(round((partyAvg - mid) * 0.15), -1, +1). 0 for a missing average.
function EnemyLevel.nudge(band: Band, partyAvg: number?): number
	if type(partyAvg) ~= "number" or partyAvg ~= partyAvg or math.abs(partyAvg) == math.huge then
		return 0
	end
	local mid = (band.min + band.max) / 2
	return clamp(EnemyLevel.round((partyAvg - mid) * E.NudgeRate), -E.NudgeMax, E.NudgeMax)
end

-- The level of the spawnIndex-th enemy (1, 2, ... in spawn order) of one kind in a region:
--   level = clamp(ceil(mid) + raidRoll + spawnRoll + nudge, bandMin, bandMax)
-- seeded by hash(seed .. ":" .. kind), where seed is "<raidId>:<regionId>". raidRoll is the
-- generator's first draw (once per raid and kind); spawnRoll is draw spawnIndex + 1. Returns
-- the level and its parts (for the enemy_level analytics event).
function EnemyLevel.roll(
	seed: string,
	band: Band,
	partyAvg: number?,
	kind: Kind,
	spawnIndex: number
): (number, RollInfo)
	local draw = generator(EnemyLevel.hash(`{seed}:{kind}`))
	local raidRoll = rollIn(draw)
	local spawnRoll = 0
	for _ = 1, math.max(1, math.floor(spawnIndex)) do
		spawnRoll = rollIn(draw)
	end
	local base = math.ceil((band.min + band.max) / 2)
	local nudge = EnemyLevel.nudge(band, partyAvg)
	local level = clamp(base + raidRoll + spawnRoll + nudge, band.min, band.max)
	return level, { base = base, raidRoll = raidRoll, spawnRoll = spawnRoll, nudge = nudge }
end

local function factors(rows: any, level: number): Scale
	local dL = level - E.L0
	local function f(row: { number }): number
		return clamp(1 + row[1] * dL, row[2], row[3])
	end
	return {
		health = f(rows.health),
		damage = f(rows.damage),
		senses = f(rows.senses),
		cooldown = f(rows.cooldown),
		speed = 1,
		windup = 1,
		recovery = 1,
		range = 1,
	}
end

-- A killer's multipliers at a level (relative to the level-5 data). Senses are sightDark,
-- sightLit and hearing (close never changes); cooldown multiplies ability cooldowns.
function EnemyLevel.killerScale(level: number): Scale
	return factors(E.Killer, level)
end

-- A mob's multipliers at a level. Senses are aggro, aggroLit and hearing (leash never changes).
function EnemyLevel.mobScale(level: number): Scale
	return factors(E.Mob, level)
end

-- A killer hit at a level, never above 60.
function EnemyLevel.killerHit(baseDamage: number, level: number): number
	return math.min(E.KillerHitCap, baseDamage * EnemyLevel.killerScale(level).damage)
end

-- A mob hit at a level, never above 15.
function EnemyLevel.mobHit(baseDamage: number, level: number): number
	return math.min(E.MobHitCap, baseDamage * EnemyLevel.mobScale(level).damage)
end

-- The loot pool tier of an enemy: 1 + floor((level - 1) / 8), from 1 to 6.
function EnemyLevel.lootTier(level: number): number
	return clamp(1 + math.floor((level - 1) / E.LootTierStep), 1, E.LootTierMax)
end

-- The outgrown edge for a player d levels above the band's max: clamp(0.005 * d, 0, 0.10).
-- Damage dealt *= 1 + edge, damage taken *= 1 - edge.
function EnemyLevel.edge(d: number): number
	return clamp(E.EdgeRate * d, 0, E.EdgeMax)
end

-- The reward taper for a player d levels above the band's max: 1 up to d = 2, then
-- clamp(1 - 0.06 * (d - 2), 0.25, 1).
function EnemyLevel.taper(d: number): number
	if d <= E.TaperGrace then
		return 1
	end
	return clamp(1 - E.TaperRate * (d - E.TaperGrace), E.TaperFloor, 1)
end

return EnemyLevel
