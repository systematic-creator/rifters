--!strict
-- Stateless rules shared by the future mob director, runtime and loot code.
local Weighted = require(script.Parent.Weighted)
local MobRules = {}

export type SpawnState = { alive: number, total: number, cap: number?, raidTotalCap: number, count: number? }
export type MarkerState = { uses: number, perMarkerMax: number, lastSpawnAt: number? }
export type Proximity = { distance: number, inSight: boolean }
export type Drop = { item: string, count: number }

function MobRules.clampDamage(health: number, amount: number, floor: number): number
	return math.max(0, math.min(amount, health - floor))
end

-- Damage a mob or elite hit deals (spec 06, D384): the full amount, never more than the
-- player's health and never negative, so a hit can take a player to 0 and kill them.
-- There is no health floor for mob hits; dodge immunity is checked by the caller.
function MobRules.lethalDamage(health: number, amount: number): number
	if amount ~= amount or health ~= health then
		return 0
	end
	return MobRules.clampDamage(health, amount, 0)
end

function MobRules.attackersAllowed(currentAttackers: number, max: number): boolean
	return currentAttackers < max
end

function MobRules.hitsToKill(mob: any, weapon: any): number
	return if weapon.damage > 0 then math.ceil(mob.stats.health / weapon.damage) else math.huge
end

-- positions is one (distance, line-of-sight) observation per living player.
-- count is the full proposed pack size, so a pack is never partially admitted.
function MobRules.spawnAllowed(
	state: SpawnState,
	marker: MarkerState,
	positions: { Proximity },
	now: number,
	config: any
): (boolean, string?)
	local cap = math.min(state.cap or config.MaxAliveDefault, config.MaxAlive)
	local count = state.count or 1
	if count < 1 or count % 1 ~= 0 then
		return false, "count"
	elseif state.alive + count > cap then
		return false, "alive_cap"
	elseif state.total + count > state.raidTotalCap then
		return false, "raid_cap"
	elseif marker.uses >= marker.perMarkerMax then
		return false, "marker_uses"
	elseif marker.lastSpawnAt ~= nil and now - marker.lastSpawnAt < config.MarkerCooldown then
		return false, "marker_cooldown"
	end
	for _, player in positions do
		if player.distance < config.SpawnClearRadius then
			return false, "player_near"
		elseif player.inSight then
			return false, "player_sight"
		end
	end
	return true, nil
end

function MobRules.respawnDelay(mob: any, rng: () -> number): number
	local range = mob.spawn.respawn
	return range[1] + (range[2] - range[1]) * rng()
end

function MobRules.lootChance(baseChance: number, killsSoFar: number, config: any): number
	return baseChance * math.max(config.LootDecayFloor, config.LootDecay ^ math.max(0, killsSoFar))
end

-- OT-181 amendment (enemy_levels.md section 5): a loot row may carry `minTier` (1 to 6); it
-- is rolled only at that loot tier or above. The table for `lootTier` (default 1): the table
-- itself when no row is held back, else a copy without the rows above the tier.
MobRules.MaxLootTier = 6
function MobRules.tierTable(lootTable: any, lootTier: number?): any
	local tier = lootTier or 1
	local held = false
	for _, e in lootTable.entries do
		if type(e.minTier) == "number" and e.minTier > tier then
			held = true
			break
		end
	end
	if not held then
		return lootTable
	end
	local out = table.clone(lootTable)
	out.entries = {}
	for _, e in lootTable.entries do
		if not (type(e.minTier) == "number" and e.minTier > tier) then
			table.insert(out.entries, e)
		end
	end
	return out
end

function MobRules.dropRoll(
	mob: any,
	killsSoFar: number,
	valueSoFar: number,
	ageSeconds: number,
	itemDb: any,
	rng: () -> number,
	config: any,
	lootTier: number? -- OT-181: the mob's loot tier (OT-195 picks it); 1 when not given
): { Drop }
	local out: { Drop } = {}
	local remaining = config.LootValueCap - math.max(0, valueSoFar)
	if killsSoFar >= config.LootKillCap or remaining <= 0 or ageSeconds < config.NoDropIfKilledWithin then
		return out
	end
	if rng() >= MobRules.lootChance(mob.loot.chance, killsSoFar, config) then
		return out
	end
	for _, row in Weighted.roll(MobRules.tierTable(mob.loot.table, lootTier), rng) do
		local item = itemDb.get(row.item)
		if item then
			local count = if item.value > 0 then math.min(row.count, math.floor(remaining / item.value)) else row.count
			if count > 0 then
				remaining -= count * item.value
				table.insert(out, { item = row.item, count = count })
			end
		end
	end
	return out
end

function MobRules.stealEligible(
	itemId: string,
	itemDb: any,
	equipped: string?,
	stealsSoFar: number,
	config: any
): boolean
	if equipped == itemId or stealsSoFar >= config.StealCapPerRaid then
		return false
	end
	local item = itemDb.get(itemId)
	return item ~= nil and item.category ~= "weapon" and (item.rarity == "common" or item.rarity == "uncommon")
end

-- Mob sound cap (docs/mobs.md sections 10 and 11): given the distance from each playing
-- sound's mob to the nearest player, returns the indices to mute so at most `max` play,
-- farthest first. A tie mutes the later (newer) sound.
function MobRules.soundsToMute(distances: { number }, max: number): { number }
	local over = #distances - math.max(0, math.floor(max))
	if over <= 0 then
		return {}
	end
	local order: { number } = {}
	for i = 1, #distances do
		order[i] = i
	end
	table.sort(order, function(a: number, b: number): boolean
		local da, db = distances[a], distances[b]
		if da ~= db then
			return da > db
		end
		return a > b
	end)
	local out: { number } = {}
	for i = 1, over do
		out[i] = order[i]
	end
	return out
end

function MobRules.alertAllowed(lastAlertAt: number?, now: number, config: any): boolean
	return lastAlertAt == nil or now - lastAlertAt >= config.AlertMinCooldown
end

-- OT-193/194 (enemy_levels.md section 4.2): what a level may do to a mob. The base rule (15 to
-- 90 health, hits at most 10, windup at least 0.4 s, cooldown at least 1.2 s) applies to the
-- level-5 data; a level keeps the mob "weak by rule": health at most 1.6 times the base (so at
-- most 144), every hit at most 15, windup never shorter and cooldown never under 1.2 s.
MobRules.LevelCaps = table.freeze({
	HealthMul = 1.6, -- Config.Enemy.Mob.health's max
	HealthMax = 144, -- 1.6 x the largest base health (90)
	Hit = 15, -- Config.Enemy.MobHitCap
	MinWindup = 0.4,
	MinCooldown = 1.2,
})

-- A levelled copy of a mob's data for `scale` (EnemyLevel.mobScale). Changes only:
--   * stats.health x health (whole points), at most HealthMul x the base and HealthMax;
--   * every attack's damage x damage, at most Hit (a base already above it is kept);
--   * every attack's cooldown x cooldown, never under MinCooldown (or its own base, if lower);
--   * senses.aggro, aggroLit and hearing x senses (leash never changes).
-- Speeds, windup, recovery, range, effects, packs and loot are untouched. With every factor at
-- 1 it returns the data itself, so a level-5 mob is exactly today's.
function MobRules.levelled(data: any, scale: { [string]: number }): any
	if scale.health == 1 and scale.damage == 1 and scale.senses == 1 and scale.cooldown == 1 then
		return data
	end
	local caps = MobRules.LevelCaps
	local out = table.clone(data)
	out.stats = table.clone(data.stats)
	local base = data.stats.health
	local health = math.floor(base * scale.health + 0.5)
	out.stats.health = math.max(1, math.min(health, math.floor(base * caps.HealthMul), caps.HealthMax))
	out.senses = table.clone(data.senses)
	out.senses.aggro = data.senses.aggro * scale.senses
	out.senses.aggroLit = data.senses.aggroLit * scale.senses
	out.senses.hearing = data.senses.hearing * scale.senses
	out.attacks = {}
	for i, a in data.attacks do
		local c = table.clone(a)
		if type(c.damage) == "number" then
			c.damage = if c.damage > caps.Hit then c.damage else math.min(caps.Hit, c.damage * scale.damage)
		end
		if type(c.cooldown) == "number" then
			c.cooldown = math.max(math.min(a.cooldown, caps.MinCooldown), a.cooldown * scale.cooldown)
		end
		out.attacks[i] = c
	end
	return out
end

return MobRules
