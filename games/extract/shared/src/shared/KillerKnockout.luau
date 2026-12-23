--!strict
-- Pure killer knockout rules (OT-056; docs/killer-knockout.md, D31).
-- No Roblox API and no clock of its own: every function takes `now`, `rng`, or `config`.
-- `config` is Config.Knockout. The server state machine lives in OT-057.

local KillerKnockout = {}

export type Receipts = {
	payouts: { [number]: number },
	coins: { [number]: number },
	cp: { [number]: number },
	lootGrants: { [number]: number },
	finishes: { [number]: number },
	flagged: { [number]: boolean },
	payoutReceipts: { [string]: boolean },
	lootReceipts: { [string]: boolean },
}

export type Life = {
	stage: number,
	knockouts: number,
	knockoutUntil: number,
	deadUntil: number,
	health: number,
	maxHealth: number,
	stun: number,
	spawnedAt: number,
	killerUid: number,
	barIndex: number,
	enteredChaseThisLife: boolean,
	farthestBarDamage: number?,
	damageByUserId: { [number]: number },
	totalDamageByUserId: { [number]: number },
	baseToughness: any,
	baseMovement: any,
	baseAttacks: any,
	baseAbilities: any,
	toughness: any,
	movement: any,
	attacks: any,
	abilities: any?,
}

export type Share = { coins: number, cp: number }
export type Buffed = { toughness: any, movement: any, attacks: any, abilities: any, maxHealth: number }

local MOVEMENT_SPEEDS = { "walkSpeed", "investigateSpeed", "stalkSpeed", "runSpeed", "windupSpeed", "recoverSpeed" }

local function copyTable(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in value do
		out[k] = if type(v) == "table" then copyTable(v) else v
	end
	return out
end

local function axis(point: any, upper: string, lower: string, index: number): number
	if type(point) ~= "table" then
		return 0
	end
	if type(point[upper]) == "number" then
		return point[upper]
	end
	if type(point[lower]) == "number" then
		return point[lower]
	end
	if type(point[index]) == "number" then
		return point[index]
	end
	return 0
end

local function distance(a: any, b: any): number
	local dx = axis(a, "X", "x", 1) - axis(b, "X", "x", 1)
	local dy = axis(a, "Y", "y", 2) - axis(b, "Y", "y", 2)
	local dz = axis(a, "Z", "z", 3) - axis(b, "Z", "z", 3)
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- Same authorship rule as MobCredit.topDamager: most damage wins, ties go to the lowest user id.
local function topDamager(damageByUserId: { [number]: number }, eligible: { [number]: boolean }?): number?
	local best: number?, bestDamage = nil, 0
	for userId, damage in damageByUserId do
		if
			type(userId) == "number"
			and type(damage) == "number"
			and damage > 0
			and (eligible == nil or eligible[userId] == true)
			and (damage > bestDamage or (damage == bestDamage and best ~= nil and userId < best))
		then
			best, bestDamage = userId, damage
		end
	end
	return best
end

local function scaleDamage(value: number, stage: number, config: any): number
	local scaled = math.round(value * (1 + stage * config.DamageBonusPerStage))
	return math.min(scaled, config.MaxBuffedDamage)
end

local function scaleDamageFields(list: any, stage: number, config: any): any
	local out = copyTable(list) or {}
	if type(out) ~= "table" then
		return out
	end
	for _, entry in out do
		if type(entry) == "table" and type(entry.damage) == "number" then
			entry.damage = scaleDamage(entry.damage, stage, config)
		end
		-- Burst / ability speed overrides scale with the movement bonus and are not
		-- capped at MaxRunSpeed (D17 still applies at runtime in OT-057).
		if type(entry) == "table" and type(entry.speed) == "number" then
			entry.speed = entry.speed * (1 + stage * config.SpeedBonusPerStage)
		end
	end
	return out
end

local function receiptKey(life: Life, userId: number): string
	return `{life.killerUid}:{life.barIndex}:{userId}`
end

local function applyStage(life: Life, stage: number, config: any)
	local buffed = KillerKnockout.buffedStats({
		toughness = life.baseToughness,
		movement = life.baseMovement,
		attacks = life.baseAttacks,
		abilities = life.baseAbilities,
	}, stage, config)
	life.stage = stage
	life.toughness = buffed.toughness
	life.movement = buffed.movement
	life.attacks = buffed.attacks
	life.abilities = buffed.abilities
	life.maxHealth = buffed.maxHealth
end

local function clearBarBook(life: Life)
	life.damageByUserId = {}
	life.farthestBarDamage = nil
end

local function resetLifeBooks(life: Life)
	clearBarBook(life)
	life.totalDamageByUserId = {}
	life.enteredChaseThisLife = false
end

function KillerKnockout.buffedStats(base: any, stage: number, config: any): Buffed
	local healthMul = 1 + stage * config.HealthBonusPerStage
	local speedMul = 1 + stage * config.SpeedBonusPerStage
	local toughness = copyTable(base.toughness) or {}
	if type(toughness.health) == "number" then
		toughness.health = toughness.health * healthMul
	end
	if type(toughness.regenPerSecond) == "number" then
		toughness.regenPerSecond = toughness.regenPerSecond * healthMul
	end
	local movement = copyTable(base.movement) or {}
	for _, field in MOVEMENT_SPEEDS do
		if type(movement[field]) == "number" then
			movement[field] = movement[field] * speedMul
		end
	end
	if type(movement.runSpeed) == "number" then
		movement.runSpeed = math.min(movement.runSpeed, config.MaxRunSpeed)
	end
	local attacks = scaleDamageFields(base.attacks, stage, config)
	local abilities = scaleDamageFields(base.abilities, stage, config)
	return {
		toughness = toughness,
		movement = movement,
		attacks = attacks,
		abilities = abilities,
		maxHealth = toughness.health or 0,
	}
end

function KillerKnockout.newLife(
	baseToughness: any,
	baseMovement: any,
	baseAttacks: any,
	config: any,
	now: number?
): Life
	local life: Life = {
		stage = 0,
		knockouts = 0,
		knockoutUntil = 0,
		deadUntil = 0,
		health = 0,
		maxHealth = 0,
		stun = 0,
		spawnedAt = now or 0,
		killerUid = 0,
		barIndex = 1,
		enteredChaseThisLife = false,
		farthestBarDamage = nil,
		damageByUserId = {},
		totalDamageByUserId = {},
		baseToughness = copyTable(baseToughness) or {},
		baseMovement = copyTable(baseMovement) or {},
		baseAttacks = copyTable(baseAttacks) or {},
		baseAbilities = nil,
		toughness = {},
		movement = {},
		attacks = {},
		abilities = nil,
	}
	applyStage(life, 0, config)
	life.health = life.maxHealth
	life.stun = 0
	return life
end

function KillerKnockout.isKnockedOut(life: Life, now: number): boolean
	return life.knockoutUntil > 0 and now < life.knockoutUntil
end

function KillerKnockout.isDead(life: Life, now: number): boolean
	return life.deadUntil > 0 and now < life.deadUntil
end

function KillerKnockout.isHarmless(life: Life, now: number): boolean
	return KillerKnockout.isKnockedOut(life, now) or KillerKnockout.isDead(life, now)
end

function KillerKnockout.onBarEmpty(life: Life, now: number, config: any): string
	if KillerKnockout.isHarmless(life, now) then
		return if KillerKnockout.isDead(life, now) then "dead" else "knockout"
	end
	life.health = 0
	life.stun = 0
	if life.knockouts < config.KnockoutsBeforeDeath then
		life.knockouts += 1
		life.stage = life.knockouts
		life.knockoutUntil = now + config.KnockoutSeconds
		life.deadUntil = 0
		return "knockout"
	end
	life.knockoutUntil = 0
	life.deadUntil = now + config.RespawnSeconds
	return "dead"
end

function KillerKnockout.tick(life: Life, dt: number, now: number, config: any): string?
	if life.knockoutUntil > 0 and now >= life.knockoutUntil then
		life.knockoutUntil = 0
		applyStage(life, life.knockouts, config)
		life.health = life.maxHealth
		life.stun = 0
		clearBarBook(life)
		life.barIndex += 1
		return "revived"
	end
	if life.deadUntil > 0 and now >= life.deadUntil then
		life.deadUntil = 0
		life.knockoutUntil = 0
		life.knockouts = 0
		life.spawnedAt = now
		resetLifeBooks(life)
		-- Keep barIndex monotonic across respawns so (killerUid, barIndex, userId)
		-- receipts from an earlier life cannot collide with this one.
		life.barIndex += 1
		applyStage(life, 0, config)
		life.health = life.maxHealth
		life.stun = 0
		return "respawned"
	end
	if KillerKnockout.isHarmless(life, now) then
		return nil
	end
	local toughness = life.toughness
	if type(toughness) == "table" then
		if type(toughness.regenPerSecond) == "number" then
			life.health = math.min(life.maxHealth, life.health + toughness.regenPerSecond * dt)
		end
		if type(toughness.stunDecayPerSecond) == "number" then
			life.stun = math.max(0, life.stun - toughness.stunDecayPerSecond * dt)
		end
	end
	return nil
end

function KillerKnockout.recordDamage(
	life: Life,
	userId: number,
	amount: number,
	position: any,
	home: any,
	inChaseOrAttack: boolean
)
	if type(userId) ~= "number" or type(amount) ~= "number" or amount <= 0 then
		return
	end
	life.damageByUserId[userId] = (life.damageByUserId[userId] or 0) + amount
	life.totalDamageByUserId[userId] = (life.totalDamageByUserId[userId] or 0) + amount
	if inChaseOrAttack then
		life.enteredChaseThisLife = true
	end
	-- Missing positions cannot prove the hit was near home, so they count as far.
	local dist = if position == nil or home == nil then math.huge else distance(position, home)
	if life.farthestBarDamage == nil or dist > life.farthestBarDamage then
		life.farthestBarDamage = dist
	end
end

function KillerKnockout.isSpawnCamped(life: Life, _home: any, now: number, config: any): boolean
	if now - life.spawnedAt < config.SpawnCampSeconds then
		return true
	end
	-- Rule 2: every point of damage on this bar was within SpawnCampRadius of home,
	-- and the killer has not entered chase or attack since this spawn/respawn.
	-- No recorded damage is vacuously "all near".
	local farthest = life.farthestBarDamage
	local allNear = farthest == nil or farthest <= config.SpawnCampRadius
	return allNear and not life.enteredChaseThisLife
end

function KillerKnockout.splitPot(
	damageByUserId: { [number]: number },
	eligible: { [number]: boolean },
	coinsPot: number,
	cpPot: number,
	capsByUserId: { [number]: boolean }?,
	_config: any
): { [number]: Share }
	local pool: { [number]: number } = {}
	local total = 0
	for userId, damage in damageByUserId do
		if
			type(userId) == "number"
			and type(damage) == "number"
			and damage > 0
			and (eligible == nil or eligible[userId] == true)
			and not (capsByUserId and capsByUserId[userId])
		then
			pool[userId] = damage
			total += damage
		end
	end
	if total <= 0 then
		return {}
	end
	local shares: { [number]: Share } = {}
	local coinsUsed, cpUsed = 0, 0
	for userId, damage in pool do
		local coins = math.floor(coinsPot * damage / total)
		local cp = math.floor(cpPot * damage / total)
		shares[userId] = { coins = coins, cp = cp }
		coinsUsed += coins
		cpUsed += cp
	end
	local top = topDamager(pool)
	if top ~= nil then
		shares[top].coins += coinsPot - coinsUsed
		shares[top].cp += cpPot - cpUsed
	end
	return shares
end

local function pick(list: { any }, rng: () -> number): any
	local n = #list
	if n == 0 then
		return nil
	end
	local r = rng()
	if type(r) ~= "number" or r < 0 then
		r = 0
	elseif r >= 1 then
		r = 0.999999999
	end
	return list[1 + math.floor(r * n)]
end

function KillerKnockout.rollFinalLoot(lootTable: any, isTop: boolean, rng: () -> number, config: any): string?
	if isTop then
		if rng() < config.LegendaryChanceTop then
			return pick(lootTable.legendary or {}, rng) or pick(lootTable.epic or {}, rng)
		end
		return pick(lootTable.epic or {}, rng)
	end
	if rng() < config.EpicChanceOther then
		return pick(lootTable.epic or {}, rng) or pick(lootTable.lesser or {}, rng)
	end
	return pick(lootTable.lesser or {}, rng)
end

function KillerKnockout.newBook(): Receipts
	return {
		payouts = {},
		coins = {},
		cp = {},
		lootGrants = {},
		finishes = {},
		flagged = {},
		payoutReceipts = {},
		lootReceipts = {},
	}
end

function KillerKnockout.mayPayKnockout(book: Receipts, life: Life, userId: number, config: any): boolean
	if book.payoutReceipts[receiptKey(life, userId)] then
		return false
	end
	if (book.payouts[userId] or 0) >= config.PayoutCapPerPlayer then
		return false
	end
	if (book.coins[userId] or 0) >= config.CoinCapPerPlayer then
		return false
	end
	if (book.cp[userId] or 0) >= config.CpCapPerPlayer then
		return false
	end
	return true
end

function KillerKnockout.notePayout(book: Receipts, life: Life, userId: number, coins: number, cp: number, _config: any)
	book.payoutReceipts[receiptKey(life, userId)] = true
	book.payouts[userId] = (book.payouts[userId] or 0) + 1
	book.coins[userId] = (book.coins[userId] or 0) + coins
	book.cp[userId] = (book.cp[userId] or 0) + cp
end

function KillerKnockout.mayGrantFinalLoot(book: Receipts, life: Life, userId: number, config: any): boolean
	if book.lootReceipts[receiptKey(life, userId)] then
		return false
	end
	return (book.lootGrants[userId] or 0) < config.FinalLootCapPerPlayer
end

function KillerKnockout.noteFinalLoot(book: Receipts, life: Life, userId: number)
	book.lootReceipts[receiptKey(life, userId)] = true
	book.lootGrants[userId] = (book.lootGrants[userId] or 0) + 1
end

-- Records a valid last-hit finish for this player and returns whether the log-only
-- `killer_farm` flag should be raised now (once per raid, after FarmFlagFinishes).
function KillerKnockout.shouldFlagFarm(book: Receipts, userId: number, config: any): boolean
	book.finishes[userId] = (book.finishes[userId] or 0) + 1
	if book.finishes[userId] >= config.FarmFlagFinishes and not book.flagged[userId] then
		book.flagged[userId] = true
		return true
	end
	return false
end

KillerKnockout.topDamager = topDamager

return KillerKnockout
