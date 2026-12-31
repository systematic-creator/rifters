--!strict
-- Equippable gear (OT-288, Bible rev 39 D169): the Weapon, Armor and Relic slots, the shape
-- of a gear piece, how the server rolls one, the equip rules and a gear power score. Pure:
-- no Roblox APIs. Existing weapon instances (Stash Gear, WeaponAffix) are untouched; saving
-- equipped gear in the profile is follow-up work once OT-285 lands.
local GearAffixes = require(script.Parent.GearAffixes)

local GearSlots = {}

GearSlots.Slots = table.freeze({ "weapon", "armor", "relic" })
GearSlots.SlotNames = table.freeze({ weapon = "Weapon", armor = "Armor", relic = "Relic" })
GearSlots.Rarities = table.freeze({ "common", "uncommon", "rare", "epic", "legendary" })
GearSlots.RarityNames =
	table.freeze({ common = "Common", uncommon = "Uncommon", rare = "Rare", epic = "Epic", legendary = "Legendary" })

-- Gear drops in raids. Off until a Rifter can keep what they pick up (the profile's gear
-- slots, OT-285): until then a gear pickup could not be taken. The rolls and the spawn path
-- are complete and tested; turning this on is a one-line change (lead's call).
GearSlots.DropsLive = false

-- The rarity a gear drop rolls (weights out of 100): Legendary stays very rare.
GearSlots.RarityWeights = table.freeze({ common = 55, uncommon = 28, rare = 12, epic = 4, legendary = 1 })

-- Base pieces per slot (player-facing names; the id is what follow-up code keys on).
GearSlots.Bases = table.freeze({
	weapon = table.freeze({
		{ id = "rift_edge", name = "Rift Edge" },
		{ id = "ironbound_club", name = "Ironbound Club" },
		{ id = "lantern_hook", name = "Lantern Hook" },
	}),
	armor = table.freeze({
		{ id = "padded_coat", name = "Padded Coat" },
		{ id = "scrap_plate", name = "Scrap Plate" },
		{ id = "warden_mail", name = "Warden Mail" },
	}),
	relic = table.freeze({
		{ id = "rift_charm", name = "Rift Charm" },
		{ id = "old_compass", name = "Old Compass" },
		{ id = "rune_stone", name = "Rune Stone" },
	}),
})

-- OT-489 (spec 05 section 2, D224, D328): one gear system. The 12 catalog weapons are
-- Weapon-slot bases too, beside the rolled ones above. Their ids are the ItemDb ids and never
-- change (D15). They are valid bases for a Weapon piece; drops still roll only `Bases`.
GearSlots.CatalogWeaponBases = table.freeze({
	table.freeze({ id = "crowbar", name = "Crowbar" }),
	table.freeze({ id = "nail_bat", name = "Bat with Nails" }),
	table.freeze({ id = "machete", name = "Machete" }),
	table.freeze({ id = "fire_axe", name = "Fire Axe" }),
	table.freeze({ id = "sexton_spade", name = "Sexton's Spade" }),
	table.freeze({ id = "oath_blade", name = "Oath Blade" }),
	table.freeze({ id = "arc_cutter", name = "Arc Cutter" }),
	table.freeze({ id = "squeak_mallet", name = "Squeak Mallet" }),
	table.freeze({ id = "road_hook", name = "Road Hook" }),
	table.freeze({ id = "prospectors_pick", name = "Prospector's Pick" }),
	table.freeze({ id = "neon_baton", name = "Neon Baton" }),
	table.freeze({ id = "ritual_dagger", name = "Ritual Dagger" }),
})

-- Catalog weapon prefixes (WeaponAffix, docs/weapon-scaling.md section 2) stay a legacy
-- prefix list with their own values (D328 step 3): they are never rewritten as GearAffixes.
GearSlots.LegacyPrefixes = table.freeze({
	"keen",
	"heavy",
	"sturdy",
	"searing",
	"silent",
	"luminous",
	"swift",
	"hexed",
	"warding",
	"notched",
	"assay",
	"gilded",
})

function GearSlots.isCatalogWeapon(id: any): boolean
	for _, b in GearSlots.CatalogWeaponBases do
		if b.id == id then
			return true
		end
	end
	return false
end

function GearSlots.isLegacyPrefix(id: any): boolean
	return type(id) == "string" and table.find(GearSlots.LegacyPrefixes, id) ~= nil
end

export type Gear = {
	slot: string,
	base: string,
	rarity: string,
	itemLevel: number,
	affixes: { GearAffixes.Rolled },
	seed: number,
}
export type Loadout = { weapon: Gear?, armor: Gear?, relic: Gear? }

function GearSlots.isSlot(slot: any): boolean
	return type(slot) == "string" and GearSlots.SlotNames[slot] ~= nil
end

local function isRarity(r: any): boolean
	return type(r) == "string" and GearAffixes.Count[r] ~= nil
end

local function baseOf(slot: string, id: any): { id: string, name: string }?
	for _, b in GearSlots.Bases[slot] or {} do
		if b.id == id then
			return b
		end
	end
	if slot == "weapon" then
		for _, b in GearSlots.CatalogWeaponBases do
			if b.id == id then
				return b
			end
		end
	end
	return nil
end

-- The base a piece names ({ id, name }), rolled or catalog, or nil when the slot has none.
function GearSlots.baseOf(slot: any, id: any): { id: string, name: string }?
	if not GearSlots.isSlot(slot) then
		return nil
	end
	return baseOf(slot, id)
end

local function pickRarity(rand: () -> number): string
	local total = 0
	for _, r in GearSlots.Rarities do
		total += GearSlots.RarityWeights[r]
	end
	local x = rand() * total
	for _, r in GearSlots.Rarities do
		x -= GearSlots.RarityWeights[r]
		if x < 0 then
			return r
		end
	end
	return "common"
end

-- Rolls one gear piece from a seed: slot (if not given), base, rarity (if not given) and
-- affixes. The item level is the drop's loot level (1..MaxItemLevel).
function GearSlots.roll(seed: number, itemLevel: number, slot: string?, rarity: string?): Gear
	local rand = GearAffixes.rng(seed)
	local s = if slot and GearSlots.isSlot(slot)
		then slot
		else GearSlots.Slots[math.floor(rand() * #GearSlots.Slots) + 1]
	local bases = GearSlots.Bases[s]
	local base = bases[math.floor(rand() * #bases) + 1]
	local r = if rarity and isRarity(rarity) then rarity else pickRarity(rand)
	local level = math.clamp(math.floor(if itemLevel == itemLevel then itemLevel else 1), 1, GearAffixes.MaxItemLevel)
	return {
		slot = s,
		base = base.id,
		rarity = r,
		itemLevel = level,
		affixes = GearAffixes.roll(s, r, level, rand),
		seed = seed,
	}
end

-- Whether a gear piece is well formed: a known slot, base and rarity, an item level in range
-- and affixes the slot allows, inside their ranges, as many as the rarity gives.
function GearSlots.valid(g: any): boolean
	if type(g) ~= "table" or not GearSlots.isSlot(g.slot) or not baseOf(g.slot, g.base) or not isRarity(g.rarity) then
		return false
	end
	local level = g.itemLevel
	if type(level) ~= "number" or level ~= math.floor(level) or level < 1 or level > GearAffixes.MaxItemLevel then
		return false
	end
	if type(g.affixes) ~= "table" or #g.affixes > GearAffixes.Count[g.rarity] then
		return false
	end
	local seen = {}
	for _, r in g.affixes do
		local a = type(r) == "table" and GearAffixes.get(r.id) or nil
		if not a or seen[a.id] or not table.find(a.slots, g.slot) then
			return false
		end
		seen[a.id] = true
		local lo, hi = GearAffixes.range(a, g.rarity, level)
		if type(r.value) ~= "number" or r.value < lo or r.value > hi then
			return false
		end
	end
	return true
end

-- The level a Rifter needs to equip a piece: its item level, minus a little slack.
function GearSlots.requiredLevel(g: Gear): number
	return math.max(1, g.itemLevel - 2)
end

-- Equip rules: the piece is valid and the Rifter's level is high enough. Returns ok and why.
function GearSlots.canEquip(g: any, characterLevel: number): (boolean, string?)
	if not GearSlots.valid(g) then
		return false, "invalid"
	end
	if type(characterLevel) ~= "number" or characterLevel < GearSlots.requiredLevel(g) then
		return false, "level"
	end
	return true, nil
end

-- Puts a piece in its slot. Returns the new loadout (the old one is not changed) and the
-- piece it replaced, or nil and the reason when it cannot be equipped.
function GearSlots.equip(loadout: Loadout, g: Gear, characterLevel: number): (Loadout?, Gear?, string?)
	local ok, why = GearSlots.canEquip(g, characterLevel)
	if not ok then
		return nil, nil, why
	end
	local out: Loadout = table.clone(loadout)
	local previous = (out :: any)[g.slot];
	(out :: any)[g.slot] = g
	return out, previous, nil
end

-- A gear power score for the UI and matchmaking hints: item level, scaled by rarity, plus
-- the affix values. Display only; it never changes damage or health.
GearSlots.RarityPower = table.freeze({ common = 1, uncommon = 1.1, rare = 1.25, epic = 1.4, legendary = 1.6 })
function GearSlots.power(g: Gear): number
	local sum = 0
	for _, r in g.affixes do
		sum += r.value
	end
	return math.floor(g.itemLevel * 10 * (GearSlots.RarityPower[g.rarity] or 1) + sum * 2 + 0.5)
end

-- The power of a whole loadout.
function GearSlots.loadoutPower(loadout: Loadout): number
	local total = 0
	for _, slot in GearSlots.Slots do
		local g = (loadout :: any)[slot]
		if g then
			total += GearSlots.power(g)
		end
	end
	return total
end

-- "Rare Scrap Plate (Lv 12)" style name.
function GearSlots.displayName(g: Gear): string
	local base = baseOf(g.slot, g.base)
	return `{GearSlots.RarityNames[g.rarity] or g.rarity} {if base then base.name else g.base} (Lv {g.itemLevel})`
end

return table.freeze(GearSlots)
