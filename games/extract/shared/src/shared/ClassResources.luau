--!strict
-- Class resource pools (OT-294, Bible rev 41 D171). Each base class has one primary class
-- resource bar that its skills spend, beside Stamina (sprint and dodge) and the skill
-- cooldowns. Three families, each with class-flavored display names (internal ids never
-- change):
--   * steady_regen: starts full and refills over time (Mana, Lumens, Verdance, Volt).
--   * build_spend: starts low, builds from skill hits, dodges and parries, and decays
--     slowly out of combat back to that low resting level (Valor, Resolve, Torque, Grit).
--   * charges: 3 pips (up to 5 with gear) that recover one at a time, faster on a crit or
--     from stealth (Focus, Charges, Cells, Gags, Pulse).
-- Gear affixes, consumables and cross-genre items touch one shared Resource stat
-- (`maxResourceBonus`, `resourceRegenMult`, `resourceGainMult`), clamped by `Caps`.
--
-- Pure: no Roblox APIs. Every time is passed in (`now`, seconds), so the server owns the
-- clock and the tests drive it.
local ClassResources = {}

export type Family = {
	id: string,
	name: string, -- player-facing family name (help text only; the bar shows the class name)
	max: number, -- the base pool size (pips for charges)
	start: number, -- the share of the pool a raid starts with (build_spend also rests there)
	regen: number, -- per second (steady_regen)
	gainHit: number, -- per skill hit (build_spend)
	gainBasic: number, -- per basic hit (build_spend, OT-485)
	basicPerPip: number, -- basic hits per pip (charges, OT-485)
	gainDodge: number,
	gainParry: number,
	decay: number, -- per second once out of combat (build_spend)
	decayAfter: number, -- seconds without a gain or a spend before the decay starts
	pipSeconds: number, -- seconds to recover one pip (charges)
	pips: boolean,
}

ClassResources.Families = table.freeze({
	steady_regen = table.freeze({
		id = "steady_regen",
		name = "Steady Regen",
		max = 100,
		start = 1,
		regen = 4,
		gainHit = 0,
		gainBasic = 0,
		basicPerPip = 0,
		gainDodge = 0,
		gainParry = 0,
		decay = 0,
		decayAfter = 0,
		pipSeconds = 0,
		pips = false,
	} :: Family),
	build_spend = table.freeze({
		id = "build_spend",
		name = "Build & Spend",
		max = 100,
		start = 0.3,
		regen = 0,
		gainHit = 12,
		gainBasic = 4, -- a third of a skill hit (spec 04 section 8, D318)
		basicPerPip = 0,
		gainDodge = 10,
		gainParry = 15,
		decay = 4,
		decayAfter = 6,
		pipSeconds = 0,
		pips = false,
	} :: Family),
	charges = table.freeze({
		id = "charges",
		name = "Charges",
		max = 3,
		start = 1,
		regen = 0,
		gainHit = 0,
		gainBasic = 0,
		basicPerPip = 3, -- 3 basic hits restore a pip (spec 04 section 8, D318)
		gainDodge = 0,
		gainParry = 0,
		decay = 0,
		decayAfter = 0,
		pipSeconds = 12,
		pips = true,
	} :: Family),
})
ClassResources.FamilyOrder = table.freeze({ "steady_regen", "build_spend", "charges" })
ClassResources.MaxPips = 5

-- The 13 class mappings (D171), keyed by class id. Ids for classes that have no kit yet
-- (herbwarden, circuit_adept, gizmo_tinker, prankster, void_salvager) follow the kit id
-- style: lowercase with underscores.
ClassResources.Classes = table.freeze({
	runecaller = table.freeze({ family = "steady_regen", name = "Mana" }),
	lamplighter = table.freeze({ family = "steady_regen", name = "Lumens" }),
	herbwarden = table.freeze({ family = "steady_regen", name = "Verdance" }),
	circuit_adept = table.freeze({ family = "steady_regen", name = "Volt" }),
	knight = table.freeze({ family = "build_spend", name = "Valor" }),
	sexton = table.freeze({ family = "build_spend", name = "Resolve" }),
	scrapper = table.freeze({ family = "build_spend", name = "Torque" }),
	drover = table.freeze({ family = "build_spend", name = "Grit" }),
	wayfarer = table.freeze({ family = "charges", name = "Focus" }),
	prospector = table.freeze({ family = "charges", name = "Charges" }),
	gizmo_tinker = table.freeze({ family = "charges", name = "Cells" }),
	prankster = table.freeze({ family = "charges", name = "Gags" }),
	void_salvager = table.freeze({ family = "charges", name = "Pulse" }),
})
-- A Rifter without a class (before the class pick) spends Energy, a steady pool, so the
-- Default kit never locks up.
ClassResources.Default = table.freeze({ family = "steady_regen", name = "Energy" })

-- The shared Resource stat (D171) from gear and consumables, clamped so no set of gear goes
-- past these (Bible 3.15 style combined caps: a drafted cap for a new stat).
ClassResources.Caps = table.freeze({
	maxResourceBonus = 25, -- % more pool (charges: +1 pip per 12.5 %, so 3 becomes 5 at most)
	resourceRegenMult = 25, -- % faster regen or pip recovery
	resourceGainMult = 25, -- % more gain from hits, dodges and parries
})

export type Mods = { maxResourceBonus: number?, resourceRegenMult: number?, resourceGainMult: number? }
export type Pool = {
	classId: string,
	family: string,
	name: string,
	max: number,
	value: number,
	activeAt: number, -- the last gain or spend (build_spend decay waits for this)
	pipClock: number, -- seconds banked toward the next pip (charges)
	regenMult: number, -- 1 to 1.25
	gainMult: number, -- 1 to 1.25
}

local function num(v: any): number
	return if type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge then v else 0
end

-- The class's family id and display name.
function ClassResources.forClass(classId: any): (string, string)
	local c = if type(classId) == "string" then ClassResources.Classes[classId] else nil
	local m = c or ClassResources.Default
	return m.family, m.name
end

function ClassResources.family(id: string): Family
	return ClassResources.Families[id] or ClassResources.Families.steady_regen
end

-- Gear and consumable modifiers, summed and clamped to Caps. Each entry is a Mods table.
function ClassResources.modifiers(list: { Mods }?): Mods
	local out: { [string]: number } = { maxResourceBonus = 0, resourceRegenMult = 0, resourceGainMult = 0 }
	local entries: { any } = list or {}
	for _, m in entries do
		if type(m) == "table" then
			for key in out do
				out[key] += math.max(0, num(m[key]))
			end
		end
	end
	for key, cap in ClassResources.Caps :: { [string]: number } do
		out[key] = math.min(out[key], cap)
	end
	return out :: any
end

-- The pool size with modifiers: whole points, or whole pips (3 to MaxPips) for charges.
function ClassResources.maxOf(familyId: string, mods: Mods?): number
	local f = ClassResources.family(familyId)
	local bonus = ClassResources.modifiers({ mods or {} }).maxResourceBonus :: number
	if f.pips then
		return math.min(ClassResources.MaxPips, f.max + math.floor(bonus / 12.5))
	end
	return math.floor(f.max * (1 + bonus / 100))
end

-- A fresh pool at the start of a raid.
function ClassResources.new(classId: any, mods: Mods?, now: number): Pool
	local familyId, name = ClassResources.forClass(classId)
	local f = ClassResources.family(familyId)
	local m = ClassResources.modifiers({ mods or {} })
	local max = ClassResources.maxOf(familyId, m)
	return {
		classId = if type(classId) == "string" then classId else "default",
		family = familyId,
		name = name,
		max = max,
		value = if f.pips then max else math.floor(max * f.start),
		activeAt = now,
		pipClock = 0,
		regenMult = 1 + (m.resourceRegenMult :: number) / 100,
		gainMult = 1 + (m.resourceGainMult :: number) / 100,
	}
end

-- What a skill costs in this family. Costs follow the skill's cooldown, so a big skill costs
-- more: steady 15 to 50 points, build & spend 15 to 50 points, charges 1 or 2 pips.
function ClassResources.costOf(familyId: string, skill: { cooldown: number }): number
	local cd = math.clamp(num(skill.cooldown), 0, 60)
	local f = ClassResources.family(familyId)
	if f.pips then
		return if cd >= 30 then 2 else 1
	end
	return math.clamp(math.floor(cd * 1.25 + 0.5), 15, 50)
end

-- Advances the pool to `now` (regen, decay, pip recovery). Returns true when the shown
-- value changed. `last` is the time of the previous tick.
function ClassResources.tick(pool: Pool, last: number, now: number): boolean
	local dt = math.clamp(now - last, 0, 5) -- a long hitch never fills a pool at once
	local before = ClassResources.shown(pool)
	local f = ClassResources.family(pool.family)
	if f.pips then
		if pool.value < pool.max then
			pool.pipClock += dt * pool.regenMult
			while pool.pipClock >= f.pipSeconds and pool.value < pool.max do
				pool.pipClock -= f.pipSeconds
				pool.value += 1
			end
		end
		if pool.value >= pool.max then
			pool.pipClock = 0
		end
	elseif f.regen > 0 then
		pool.value = math.min(pool.max, pool.value + f.regen * pool.regenMult * dt)
	elseif f.decay > 0 and now - pool.activeAt >= f.decayAfter then
		local rest = math.floor(pool.max * f.start)
		if pool.value > rest then
			pool.value = math.max(rest, pool.value - f.decay * dt)
		end
	end
	return ClassResources.shown(pool) ~= before
end

-- The value a client sees: whole points or whole pips.
function ClassResources.shown(pool: Pool): number
	return math.floor(pool.value + 1e-6)
end

function ClassResources.canSpend(pool: Pool, cost: number): boolean
	return cost >= 0 and pool.value + 1e-6 >= cost
end

-- Spends `cost` once, or nothing when there is not enough. Returns whether it spent.
function ClassResources.spend(pool: Pool, cost: number, now: number): boolean
	if not ClassResources.canSpend(pool, cost) then
		return false
	end
	pool.value = math.max(0, pool.value - cost)
	pool.activeAt = now
	return true
end

-- Combat gains: "hit" (a skill hit, per mob), "basic" (a basic hit), "dodge", "parry" build
-- Build & Spend pools; "crit" and "stealth" bank half a pip's time, and "basic" a third of
-- a pip's time (scaled by the gain modifier), for Charges pools. Steady pools ignore them.
function ClassResources.gain(pool: Pool, kind: string, now: number): number
	local f = ClassResources.family(pool.family)
	local before = pool.value
	if f.pips then
		local bank = if kind == "crit" or kind == "stealth"
			then f.pipSeconds / 2
			elseif kind == "basic" and f.basicPerPip > 0 then f.pipSeconds / f.basicPerPip * pool.gainMult
			else 0
		if bank > 0 and pool.value < pool.max then
			pool.pipClock += bank
			while pool.pipClock >= f.pipSeconds and pool.value < pool.max do
				pool.pipClock -= f.pipSeconds
				pool.value += 1
			end
		end
	elseif f.gainHit > 0 then
		local base = if kind == "hit"
			then f.gainHit
			elseif kind == "basic" then f.gainBasic
			elseif kind == "dodge" then f.gainDodge
			elseif kind == "parry" then f.gainParry
			else 0
		if base > 0 then
			pool.value = math.min(pool.max, pool.value + base * pool.gainMult)
			pool.activeAt = now
		end
	end
	return pool.value - before
end

-- OT-485 (spec 04 section 8, D318): whether a basic hit builds class resource. Only a hit
-- that damaged an enemy (a mob or a killer) that was alive when it landed counts; a swing
-- at nothing, at an ally or at an already dead enemy, or a hit the target ignored, gives
-- nothing. `info` = { landed, target = "mob" | "killer" | other, wasAlive }.
function ClassResources.basicHitCounts(info: any): boolean
	if type(info) ~= "table" or info.landed ~= true or info.wasAlive ~= true then
		return false
	end
	return info.target == "mob" or info.target == "killer"
end

return table.freeze(ClassResources)
