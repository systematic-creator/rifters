--!strict
-- The Hub Blacksmith's rules (OT-289; Bible rev 39 D169, D174): salvage, craft and upgrade the
-- equippable Weapon, Armor and Relic pieces of OT-288 (GearSlots / GearAffixes), saved as the
-- profile's `ownedGear` (OT-297). Pure: no Instances, never mutates its input. The server
-- (Blacksmith) checks the request, asks these rules, charges and saves once.
--
--   * Salvage breaks a piece you own (not equipped) into components by rarity. Its worth is
--     always at most 60 % of the piece's value (the Salvage rule) and below what crafting it
--     costs, so nothing bought or crafted can be salvaged for profit. Salvaging skill adds its
--     small bonus (SkillLevels.salvageBonus, at most 20 %) inside that limit.
--   * Craft makes a new piece of a slot and rarity at your character level for Credits and
--     components. Smithing gates the rarity (D174: Common 1, Uncommon 15, Rare 35, Epic 60,
--     Legendary 85).
--   * Upgrade raises a piece's item level by one (affixes keep their values, raised to the new
--     minimum if needed), never past your level plus your Smithing upgrade cap, or reroll one
--     affix's value inside its range. Costs rise with the level and the rarity. Smithing must
--     allow the piece's rarity.
-- Slow progression; no Robux.
local GearAffixes = require(script.Parent.GearAffixes)
local GearSlots = require(script.Parent.GearSlots)
local SkillLevels = require(script.Parent.SkillLevels)

local BlacksmithRules = {}

export type Cost = { coins: number, items: { [string]: number } }
export type Piece = {
	uid: string,
	slot: string,
	base: string,
	rarity: string,
	itemLevel: number,
	seed: number,
	durability: number,
	affixes: { GearAffixes.Rolled },
}

BlacksmithRules.Actions = table.freeze({ salvage = true, craft = true, upgrade = true, reroll = true })
BlacksmithRules.NewDurability = 100 -- a crafted piece starts whole
BlacksmithRules.MaxShareOfValue = 0.6 -- the Salvage rule: never worth more than 60 % of the value

-- A piece's reference value in Credits (what the trader-value rules compare against): grows with
-- the rarity and, up to double, with the item level.
BlacksmithRules.ValueBase = table.freeze({ common = 60, uncommon = 140, rare = 320, epic = 700, legendary = 1500 })

-- Components a piece breaks into, by rarity (before the Salvaging bonus).
BlacksmithRules.Yield = table.freeze({
	common = table.freeze({ scrap_metal = 2, cloth = 1 }),
	uncommon = table.freeze({ scrap_metal = 3, mech_parts = 2, wire = 2 }),
	rare = table.freeze({ scrap_metal = 4, mech_parts = 4, electronics = 2 }),
	epic = table.freeze({ mech_parts = 6, electronics = 4, precious_metal = 3 }),
	legendary = table.freeze({ electronics = 8, precious_metal = 6, essence_rune_dust = 2 }),
})

-- Crafting a piece: Credits (times the level factor) and components, by rarity.
BlacksmithRules.CraftCoins =
	table.freeze({ common = 600, uncommon = 1500, rare = 4000, epic = 10000, legendary = 25000 })
BlacksmithRules.CraftItems = table.freeze({
	common = table.freeze({ scrap_metal = 6, cloth = 4 }),
	uncommon = table.freeze({ scrap_metal = 10, mech_parts = 4, wire = 4 }),
	rare = table.freeze({ scrap_metal = 14, mech_parts = 8, electronics = 3 }),
	epic = table.freeze({ mech_parts = 12, electronics = 6, precious_metal = 4 }),
	legendary = table.freeze({ electronics = 10, precious_metal = 8, essence_rune_dust = 3 }),
})

-- Upgrading one item level: Credits per new level and a few components, by rarity.
BlacksmithRules.UpgradeCoins = table.freeze({ common = 40, uncommon = 80, rare = 160, epic = 320, legendary = 640 })
-- Rerolling one affix (common pieces have none): Credits times the level factor.
BlacksmithRules.RerollCoins = table.freeze({ uncommon = 400, rare = 900, epic = 2000, legendary = 4500 })
BlacksmithRules.RerollItems = table.freeze({ mech_parts = 3, electronics = 1 })

local function levelFactor(itemLevel: number): number
	return 1 + (math.clamp(itemLevel, 1, GearAffixes.MaxItemLevel) - 1) / (GearAffixes.MaxItemLevel - 1)
end

local function isRarity(r: any): boolean
	return type(r) == "string" and BlacksmithRules.ValueBase[r] ~= nil
end

local function copy(p: Piece): Piece
	local affixes: { GearAffixes.Rolled } = {}
	for i, r in p.affixes do
		affixes[i] = { id = r.id, value = r.value }
	end
	return {
		uid = p.uid,
		slot = p.slot,
		base = p.base,
		rarity = p.rarity,
		itemLevel = p.itemLevel,
		seed = p.seed,
		durability = p.durability,
		affixes = affixes,
	}
end

-- A piece's reference value in Credits.
function BlacksmithRules.value(p: Piece): number
	return math.floor((BlacksmithRules.ValueBase[p.rarity] or 0) * levelFactor(p.itemLevel))
end

-- What salvaging a piece gives (with the Salvaging bonus, 0 to SkillLevels.MaxSalvageBonus).
function BlacksmithRules.salvageYield(p: Piece, bonus: number?): { [string]: number }
	local b =
		math.clamp(if type(bonus) == "number" and bonus == bonus then bonus else 0, 0, SkillLevels.MaxSalvageBonus)
	local out: { [string]: number } = {}
	for id, n in BlacksmithRules.Yield[p.rarity] or {} do
		out[id] = math.floor(n * (1 + b))
	end
	return out
end

-- The cost to craft a piece of a rarity at an item level.
function BlacksmithRules.craftCost(rarity: string, itemLevel: number): Cost
	return {
		coins = math.floor((BlacksmithRules.CraftCoins[rarity] or 0) * levelFactor(itemLevel)),
		items = table.clone(BlacksmithRules.CraftItems[rarity] or {}),
	}
end

-- The cost to raise a piece to its next item level.
function BlacksmithRules.upgradeCost(p: Piece): Cost
	local nextLevel = p.itemLevel + 1
	local items: { [string]: number } = { scrap_metal = 2 + math.floor(nextLevel / 10) }
	if p.rarity ~= "common" and p.rarity ~= "uncommon" then
		items.mech_parts = 1 + math.floor(nextLevel / 15)
	end
	return { coins = (BlacksmithRules.UpgradeCoins[p.rarity] or 0) * nextLevel, items = items }
end

-- The cost to reroll one affix of a piece.
function BlacksmithRules.rerollCost(p: Piece): Cost
	return {
		coins = math.floor((BlacksmithRules.RerollCoins[p.rarity] or 0) * levelFactor(p.itemLevel)),
		items = table.clone(BlacksmithRules.RerollItems),
	}
end

-- The highest item level a Rifter can upgrade a piece to.
function BlacksmithRules.levelCap(characterLevel: number, smithingXp: number): number
	return math.clamp(math.floor(characterLevel) + SkillLevels.upgradeCap(smithingXp), 1, GearAffixes.MaxItemLevel)
end

-- Whether a wallet covers a cost.
function BlacksmithRules.affordable(cost: Cost, coins: number, stash: { [string]: number }): boolean
	if coins < cost.coins then
		return false
	end
	for id, n in cost.items do
		if (stash[id] or 0) < n then
			return false
		end
	end
	return true
end

-- Crafts a piece: the new piece and its cost, or nil and a player-facing reason. `seed` comes
-- from the server; `uid` is the profile's next gear uid.
function BlacksmithRules.craft(
	slot: string,
	rarity: string,
	characterLevel: number,
	smithingXp: number,
	seed: number,
	uid: string
): (Piece?, Cost | string)
	if not GearSlots.isSlot(slot) then
		return nil, "Pick Weapon, Armor or Relic."
	elseif not isRarity(rarity) then
		return nil, "Pick a rarity."
	elseif not SkillLevels.allows("smithing", smithingXp, rarity) then
		return nil, `Your Smithing is too low for {GearSlots.RarityNames[rarity]} gear.`
	end
	local level = math.clamp(math.floor(characterLevel), 1, GearAffixes.MaxItemLevel)
	local g = GearSlots.roll(seed, level, slot, rarity)
	local piece: Piece = {
		uid = uid,
		slot = g.slot,
		base = g.base,
		rarity = g.rarity,
		itemLevel = g.itemLevel,
		seed = g.seed,
		durability = BlacksmithRules.NewDurability,
		affixes = g.affixes,
	}
	return piece, BlacksmithRules.craftCost(rarity, level)
end

-- Raises a piece one item level: the new piece and the cost, or nil and a reason.
function BlacksmithRules.upgrade(p: Piece, characterLevel: number, smithingXp: number): (Piece?, Cost | string)
	if not SkillLevels.allows("smithing", smithingXp, p.rarity) then
		return nil, `Your Smithing is too low to work {GearSlots.RarityNames[p.rarity] or p.rarity} gear.`
	end
	if p.itemLevel >= BlacksmithRules.levelCap(characterLevel, smithingXp) then
		return nil, "This piece is at the highest level you can forge."
	end
	local cost = BlacksmithRules.upgradeCost(p)
	local out = copy(p)
	out.itemLevel = p.itemLevel + 1
	for _, r in out.affixes do
		local a = GearAffixes.get(r.id)
		if a then
			local lo, hi = GearAffixes.range(a, out.rarity, out.itemLevel)
			r.value = math.clamp(r.value, lo, hi)
		end
	end
	return out, cost
end

-- Rerolls the value of affix `index` inside its range: the new piece and the cost, or nil and a
-- reason. `rand` gives numbers in [0, 1) (GearAffixes.rng from a server seed).
function BlacksmithRules.reroll(
	p: Piece,
	index: number,
	smithingXp: number,
	rand: () -> number
): (Piece?, Cost | string)
	if #p.affixes == 0 then
		return nil, "Common gear has no affixes to reroll."
	elseif not SkillLevels.allows("smithing", smithingXp, p.rarity) then
		return nil, `Your Smithing is too low to work {GearSlots.RarityNames[p.rarity] or p.rarity} gear.`
	end
	local r = p.affixes[index]
	local a = r and GearAffixes.get(r.id)
	if not a then
		return nil, "Pick an affix to reroll."
	end
	local out = copy(p)
	local lo, hi = GearAffixes.range(a, out.rarity, out.itemLevel)
	out.affixes[index].value = lo + math.floor(rand() * (hi - lo + 1))
	return out, BlacksmithRules.rerollCost(p)
end

-- What the panel shows (display only; the server decides): every owned piece with its name,
-- affix text, whether it is equipped, its salvage yield and its upgrade and reroll costs, plus
-- the craft options with their costs and whether Smithing allows them.
function BlacksmithRules.view(
	owned: { Piece },
	equipped: { [string]: string },
	coins: number,
	stash: { [string]: number },
	characterLevel: number,
	skills: { [string]: number }
): any
	local smithing = skills.smithing or 0
	local bonus = SkillLevels.salvageBonus(skills.salvaging or 0)
	local cap = BlacksmithRules.levelCap(characterLevel, smithing)
	local pieces = {}
	for _, p in owned do
		local affixes = {}
		for _, r in p.affixes do
			table.insert(affixes, GearAffixes.text(r))
		end
		local smithable = SkillLevels.allows("smithing", smithing, p.rarity)
		table.insert(pieces, {
			uid = p.uid,
			slot = p.slot,
			rarity = p.rarity,
			itemLevel = p.itemLevel,
			name = GearSlots.displayName(p),
			affixes = affixes,
			equipped = equipped[p.slot] == p.uid,
			salvage = BlacksmithRules.salvageYield(p, bonus),
			upgrade = if smithable and p.itemLevel < cap then BlacksmithRules.upgradeCost(p) else nil,
			reroll = if smithable and #p.affixes > 0 then BlacksmithRules.rerollCost(p) else nil,
		})
	end
	table.sort(pieces, function(a, b)
		if a.slot ~= b.slot then
			return a.slot < b.slot
		end
		return a.uid < b.uid
	end)
	local level = math.clamp(math.floor(characterLevel), 1, GearAffixes.MaxItemLevel)
	local craft = {}
	for _, slot in GearSlots.Slots do
		for _, rarity in GearSlots.Rarities do
			table.insert(craft, {
				slot = slot,
				rarity = rarity,
				allowed = SkillLevels.allows("smithing", smithing, rarity),
				cost = BlacksmithRules.craftCost(rarity, level),
			})
		end
	end
	return {
		coins = coins,
		components = table.clone(stash),
		pieces = pieces,
		craft = craft,
		level = level,
		levelCap = cap,
		smithing = SkillLevels.level(smithing),
	}
end

return BlacksmithRules
