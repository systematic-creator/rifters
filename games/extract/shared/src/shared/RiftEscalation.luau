--!strict
-- Rift Escalation (OT-287, Bible rev 39 D169 "Delve & Bank"): when the raid clock runs out the
-- raid no longer ends. The Rift escalates instead: one tier every TierSeconds past the timer, up
-- to MaxTier, and each tier makes enemies stronger and drops rarer, so staying is a greed versus
-- survival call. Death, disconnect and leaving still lose the unbanked haul; extracting still
-- banks it. CollapseSeconds past the timer the Rift collapses and anyone still inside is lost
-- (the old wipe, much later), so no server runs on forever.
--
-- Pure and deterministic (Lune tests it): RaidManager asks for the tier, EnemyLevelService adds
-- the tier's levels to every enemy that spawns (the level's scale is its health and damage;
-- speed, windup, recovery and the knockdown loop never change, EnemyLevel), and MobLoot shifts
-- each drop table toward rarer items without changing how often something drops.

local RiftEscalation = {}

RiftEscalation.TierSeconds = 120 -- a new tier every 2 minutes past the timer
RiftEscalation.MaxTier = 5 -- tier 5 from 8 minutes past the timer
RiftEscalation.CollapseSeconds = 900 -- 15 minutes past the timer: the Rift collapses
RiftEscalation.CollapseWarnSeconds = 60 -- everyone still inside is warned this long before
RiftEscalation.LevelsPerTier = 2 -- enemy levels added per tier (the health and damage steps)
RiftEscalation.RarityPerTier = 0.1 -- per tier and per rarity step above common, as a weight share

-- Rarity order (ItemDb.Rarities); an item of unknown rarity counts as common.
local ORDER = { common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5 }

local function finite(x: any): boolean
	return type(x) == "number" and x == x and x > -math.huge and x < math.huge
end

local function tierOf(tier: any): number
	if not finite(tier) then
		return 0
	end
	return math.clamp(math.floor(tier), 0, RiftEscalation.MaxTier)
end

-- The escalation tier `past` seconds after the raid timer ran out: 0 before it, 1 from 0:00,
-- one more every TierSeconds, at most MaxTier.
function RiftEscalation.tier(past: number): number
	if not finite(past) or past < 0 then
		return 0
	end
	return math.min(RiftEscalation.MaxTier, 1 + math.floor(past / RiftEscalation.TierSeconds))
end

-- Seconds past the timer until the next tier, or nil at the cap (and before the timer).
function RiftEscalation.nextIn(past: number): number?
	local t = RiftEscalation.tier(past)
	if t == 0 or t >= RiftEscalation.MaxTier then
		return nil
	end
	return t * RiftEscalation.TierSeconds - past
end

-- Whether the Rift has collapsed `past` seconds after the timer (everyone still inside is lost).
function RiftEscalation.collapsed(past: number): boolean
	return finite(past) and past >= RiftEscalation.CollapseSeconds
end

-- Enemy levels added at a tier (0 at tier 0). EnemyLevel turns levels into health and damage,
-- within its own caps (the 60 and 15 hit caps, the multiplier clamps).
function RiftEscalation.levelBonus(tier: number): number
	return tierOf(tier) * RiftEscalation.LevelsPerTier
end

-- The rarity bonus at a tier: each item's weight is multiplied by 1 + bonus * (rarity step),
-- where common is step 0, uncommon 1, ... legendary 4.
function RiftEscalation.rarityBonus(tier: number): number
	return tierOf(tier) * RiftEscalation.RarityPerTier
end

-- A loot table ({ rolls, entries = { { item?, weight, ... } } }) shifted toward rarer items at a
-- tier. Rarer items gain weight, then all item weights are scaled back to their old total, so
-- the chance of an item (against the empty entries) and the number of drops never change; only
-- which item drops does. Tier 0, or a table with no item weight, comes back as it is.
function RiftEscalation.lootTable(lootTable: any, tier: number, itemDb: any): any
	local bonus = RiftEscalation.rarityBonus(tier)
	if bonus <= 0 or type(lootTable) ~= "table" or type(lootTable.entries) ~= "table" then
		return lootTable
	end
	local items = (type(itemDb) == "table" and itemDb.ById) or {}
	local before, after = 0, 0
	local weights: { [number]: number } = {}
	for i, e in lootTable.entries do
		if e.item and finite(e.weight) and e.weight > 0 then
			local info = items[e.item]
			local step = (ORDER[if type(info) == "table" then info.rarity else nil] or 1) - 1
			local w = e.weight * (1 + bonus * step)
			weights[i] = w
			before += e.weight
			after += w
		end
	end
	if before <= 0 or after <= before then
		return lootTable -- nothing to shift (no items, or only commons)
	end
	local scale = before / after
	local out = table.clone(lootTable)
	out.entries = {}
	for i, e in lootTable.entries do
		local w = weights[i]
		if w then
			local c = table.clone(e)
			c.weight = w * scale
			table.insert(out.entries, c)
		else
			table.insert(out.entries, e)
		end
	end
	return out
end

-- The player-facing line when a tier starts (Rifters copy; shown through the Message remote).
function RiftEscalation.message(tier: number): string
	if tier <= 1 then
		return "The Rift is escalating! Enemies grow stronger and drops grow rarer. Extract to bank your haul."
	end
	return `Rift Escalation {tier}: enemies grow stronger and drops grow rarer.`
end

-- The warning before the collapse, `left` seconds ahead.
function RiftEscalation.collapseWarning(left: number): string
	return `The Rift collapses in {math.max(0, math.ceil(left))} s! Extract now or lose your haul.`
end

return RiftEscalation
