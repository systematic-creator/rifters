--!strict
-- Pure per-player, per-raid mob loot bookkeeping (OT-050; docs/mobs.md, "Anti-farm rules").
-- The server module MobLoot owns the Roblox side (pickups, messages, analytics); every
-- decision lives here so Lune can test it. Nothing in a book is saved in the profile.
local MobRules = require(script.Parent.MobRules)

local MobCredit = {}

export type Book = {
	lootKills: number, -- kills that dropped something (the anti-farm "n")
	value: number, -- trader value of everything dropped for this player this raid
	steals: number, -- items a mob has stolen from this player this raid
	kills: number, -- every mob kill credited to this player this raid
	flagged: boolean, -- the log-only `mob_farm` flag has been raised
}
export type Drop = MobRules.Drop
export type Outcome = {
	drops: { Drop }, -- the rolled drop (empty when capped, too young, or the roll missed)
	capped: boolean, -- a cap stopped the drop: show "It has nothing left on it."
	farmFlag: boolean, -- raise the soft `mob_farm` flag now (once per raid)
}

MobCredit.CAPPED_MESSAGE = "It has nothing left on it."

function MobCredit.newBook(): Book
	return { lootKills = 0, value = 0, steals = 0, kills = 0, flagged = false }
end

-- The player who dealt the most damage owns the kill. Ties go to the lowest user id so the
-- result never depends on table order. `eligible` (optional) limits it to players still in
-- the raid. Returns nil when nobody qualifies.
function MobCredit.topDamager(damageByUserId: { [number]: number }, eligible: { [number]: boolean }?): number?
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

local function dropValue(drops: { Drop }, itemDb: any): number
	local total = 0
	for _, d in drops do
		local item = itemDb.get(d.item)
		total += (if item then item.value else 0) * d.count
	end
	return total
end
MobCredit.dropValue = dropValue

-- Resolves one mob kill for its owner and updates the book. A kill only counts towards the
-- decay and the cap when it actually dropped loot.
function MobCredit.resolveKill(
	book: Book,
	mob: any,
	ageSeconds: number,
	itemDb: any,
	rng: () -> number,
	config: any
): Outcome
	book.kills += 1
	local farmFlag = false
	if book.kills > config.FarmFlagKills and not book.flagged then
		book.flagged = true
		farmFlag = true
	end
	local capped = book.lootKills >= config.LootKillCap or book.value >= config.LootValueCap
	local drops = MobRules.dropRoll(mob, book.lootKills, book.value, ageSeconds, itemDb, rng, config)
	if #drops > 0 then
		book.lootKills += 1
		book.value += dropValue(drops, itemDb)
	end
	return { drops = drops, capped = capped, farmFlag = farmFlag }
end

-- An item a thief mob is carrying, by mob uid. Taking it removes it, so a dying thief drops
-- it exactly once and an escaped thief (despawned, never killed) drops nothing.
function MobCredit.takeCarried<T>(store: { [number]: T }, mobUid: number): T?
	local entry = store[mobUid]
	store[mobUid] = nil
	return entry
end

-- Mob pickups belong to the top damage dealer for OwnerReserveSeconds, then to anyone.
-- `ownerUserId` nil means an ordinary pickup. A refusal is silent: it is not a flag.
function MobCredit.mayTake(
	ownerUserId: number?,
	takerUserId: number,
	createdAt: number?,
	now: number,
	config: any
): boolean
	if ownerUserId == nil or ownerUserId == takerUserId then
		return true
	end
	return type(createdAt) == "number" and now - createdAt >= config.OwnerReserveSeconds
end

function MobCredit.expired(expiresAt: number?, now: number): boolean
	return type(expiresAt) == "number" and now >= expiresAt
end

-- Records a steal for the victim; false when they are already at the per-raid cap.
function MobCredit.recordSteal(book: Book, config: any): boolean
	if book.steals >= config.StealCapPerRaid then
		return false
	end
	book.steals += 1
	return true
end

return MobCredit
