--!strict
-- Random stat affixes for equippable gear (OT-288, Bible rev 39 D169 and rev 40 D170). Pure:
-- no Roblox APIs; the server rolls with a seed it chose, so the same seed always gives the
-- same gear. The client never sends a seed or a value.
--
-- Every affix value is small and capped on its own, and `totals` clamps the sum over all
-- equipped gear to the combined caps (Bible 3.15), so no gear set can pass them. The stealth
-- affixes (D170: -Noise, +Ambush Damage, +Crouch Speed) roll here too; applying any affix in
-- play is follow-up work (OT-285, OT-293).
local GearAffixes = {}

export type Affix = {
	id: string,
	name: string, -- player-facing, "{v}" is the value
	slots: { string },
	min: number, -- value range at item level 1, before the rarity scale
	max: number,
	cap: number, -- the most one affix can give
	stat: string, -- the combined-cap key it adds to
	stealth: boolean?,
}
export type Rolled = { id: string, value: number }

local function affix(def: Affix): Affix
	return table.freeze(def)
end

local ALL = { "weapon", "armor", "relic" }

-- Values are percents except life (health points per hit) and health (max health points).
GearAffixes.Pool = table.freeze({
	affix({ id = "crit", name = "+{v}% Crit", slots = { "weapon", "relic" }, min = 1, max = 2, cap = 5, stat = "crit" }),
	affix({
		id = "haste",
		name = "+{v}% Haste",
		slots = { "weapon", "relic" },
		min = 1,
		max = 2,
		cap = 5,
		stat = "haste",
	}),
	affix({
		id = "life_on_hit",
		name = "+{v} Life on Hit",
		slots = { "weapon" },
		min = 1,
		max = 1,
		cap = 3,
		stat = "life_on_hit",
	}),
	affix({
		id = "realm_damage",
		name = "+{v}% Realm Damage",
		slots = { "weapon", "relic" },
		min = 1,
		max = 2,
		cap = 5,
		stat = "damage",
	}),
	affix({
		id = "vitality",
		name = "+{v} Max Health",
		slots = { "armor", "relic" },
		min = 1,
		max = 2,
		cap = 5,
		stat = "health",
	}),
	affix({ id = "guard", name = "-{v}% Damage Taken", slots = { "armor" }, min = 1, max = 1, cap = 4, stat = "guard" }),
	affix({
		id = "endurance",
		name = "+{v}% Stamina",
		slots = { "armor", "relic" },
		min = 1,
		max = 3,
		cap = 8,
		stat = "stamina",
	}),
	affix({
		id = "scavenger",
		name = "-{v}% Search Time",
		slots = { "armor", "relic" },
		min = 1,
		max = 3,
		cap = 8,
		stat = "search",
	}),
	-- D170 stealth affixes, on every slot
	affix({
		id = "quiet",
		name = "-{v}% Noise",
		slots = ALL,
		min = 2,
		max = 4,
		cap = 10,
		stat = "noise",
		stealth = true,
	}),
	affix({
		id = "ambush",
		name = "+{v}% Ambush Damage",
		slots = ALL,
		min = 2,
		max = 4,
		cap = 10,
		stat = "ambush",
		stealth = true,
	}),
	affix({
		id = "prowl",
		name = "+{v}% Crouch Speed",
		slots = ALL,
		min = 2,
		max = 4,
		cap = 10,
		stat = "crouch_speed",
		stealth = true,
	}),
})

-- The combined caps (Bible 3.15, progression.md 3.2) over every equipped piece. Stats the
-- Bible caps elsewhere are mapped onto them: damage +15 %, damage taken -10 %, max health
-- +15, stamina +25 %, search time -25 %. The others get a cap of their own (draft, flag for
-- the lead): crit, haste, life on hit, noise, ambush and crouch speed.
GearAffixes.Caps = table.freeze({
	damage = 15,
	guard = 10,
	health = 15,
	stamina = 25,
	search = 25,
	crit = 10,
	haste = 10,
	life_on_hit = 5,
	noise = 25,
	ambush = 25,
	crouch_speed = 20,
})

-- Affixes per rarity, and how far up its range a rarity rolls.
GearAffixes.Count = table.freeze({ common = 0, uncommon = 1, rare = 2, epic = 3, legendary = 4 })
GearAffixes.RarityScale = table.freeze({ common = 1, uncommon = 1, rare = 1.25, epic = 1.5, legendary = 2 })
GearAffixes.MaxItemLevel = 50

local byId: { [string]: Affix } = {}
for _, a in GearAffixes.Pool do
	byId[a.id] = a
end

function GearAffixes.get(id: any): Affix?
	return if type(id) == "string" then byId[id] else nil
end

-- A small deterministic generator (an LCG on 2^31), so a seed gives the same gear on every
-- server and in tests. Returns a function giving numbers in [0, 1).
function GearAffixes.rng(seed: number): () -> number
	local state = math.floor(math.abs(seed)) % 2147483647
	if state == 0 then
		state = 1
	end
	return function(): number
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
end

-- The affixes a slot can roll.
function GearAffixes.forSlot(slot: string): { Affix }
	local out: { Affix } = {}
	for _, a in GearAffixes.Pool do
		if table.find(a.slots, slot) then
			table.insert(out, a)
		end
	end
	return out
end

-- The value range of an affix at a rarity and item level: grows with the item level (up to
-- double at the max level) and the rarity scale, never past the affix cap.
function GearAffixes.range(a: Affix, rarity: string, itemLevel: number): (number, number)
	local level = math.clamp(math.floor(if itemLevel == itemLevel then itemLevel else 1), 1, GearAffixes.MaxItemLevel)
	local growth = 1 + (level - 1) / (GearAffixes.MaxItemLevel - 1)
	local scale = (GearAffixes.RarityScale[rarity] or 1) * growth
	return math.min(a.cap, math.max(1, math.floor(a.min * scale))),
		math.min(a.cap, math.max(1, math.floor(a.max * scale)))
end

-- Rolls the affixes for a piece: Count[rarity] distinct affixes the slot allows, each a
-- whole number inside its range. `rand` comes from GearAffixes.rng(seed).
function GearAffixes.roll(slot: string, rarity: string, itemLevel: number, rand: () -> number): { Rolled }
	local pool = GearAffixes.forSlot(slot)
	local n = math.min(GearAffixes.Count[rarity] or 0, #pool)
	local out: { Rolled } = {}
	for _ = 1, n do
		local i = math.floor(rand() * #pool) + 1
		local a = table.remove(pool, math.min(i, #pool)) :: Affix
		local lo, hi = GearAffixes.range(a, rarity, itemLevel)
		table.insert(out, { id = a.id, value = lo + math.floor(rand() * (hi - lo + 1)) })
	end
	table.sort(out, function(x: Rolled, y: Rolled): boolean
		return x.id < y.id
	end)
	return out
end

-- The summed stats of a set of affix lists (one per equipped piece), each clamped to its
-- combined cap. Unknown affixes and bad values count as nothing.
function GearAffixes.totals(lists: { { Rolled } }): { [string]: number }
	local sums: { [string]: number } = {}
	for _, list in lists do
		for _, r in list do
			local a = byId[r.id]
			local v = r.value
			if a and type(v) == "number" and v == v and v > 0 then
				sums[a.stat] = (sums[a.stat] or 0) + math.min(v, a.cap)
			end
		end
	end
	for stat, v in sums do
		sums[stat] = math.min(v, GearAffixes.Caps[stat] or 0)
	end
	return sums
end

-- "+3% Crit" style text.
function GearAffixes.text(r: Rolled): string
	local a = byId[r.id]
	if not a then
		return ""
	end
	return (string.gsub(a.name, "{v}", tostring(r.value)))
end

return table.freeze(GearAffixes)
