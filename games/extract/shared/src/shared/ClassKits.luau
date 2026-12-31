--!strict
-- Active class combat kits (OT-286, Bible rev 39 D169, sections 3.2 and 3.9). Pure data and
-- lookups: for each of the 8 launch classes, the basic attack (the equipped melee swing) plus
-- 2 to 3 short-cooldown signature skills. The server (ClassSkills) applies the effects; the
-- client (ClassKitClient) only shows names, cooldowns and buttons.
--
-- Effect kinds (all server-side, with fixed numbers; clients never send values):
--   strike  - hits living Realm creatures (mobs) around the Rifter: damage and a short stun.
--             Never killers or bosses: bosses stay dangerous at every level (3.15), and magic
--             stays utility (classes.md section 4).
--   heal    - restores `amount` health over `seconds` (never above max health).
--   stamina - refills the sprint bar.
--   decoy   - a noise `distance` studs ahead that mobs and killers go to investigate.
-- No kit changes sprint speed (cap +0), damage taken or other combined caps (3.15).
local ClassKits = {}

-- All four active slots are open from character level 1 (D175, which supersedes D62's levels
-- 1, 5, 15 and 25): slots 1 to 3 start filled with the class's kit skills and the fourth is
-- the Movement slot. Passive slots are separate and unchanged.
ClassKits.SlotLevels = table.freeze({ 1, 1, 1, 1 })
ClassKits.MaxSkills = 3
ClassKits.MinCooldown = 10
ClassKits.MaxCooldown = 40
ClassKits.MaxStrikeDamage = 20 -- below the weakest weapon swing (22)
ClassKits.MaxStrikeRadius = 10
ClassKits.MaxStun = 1.5
ClassKits.MaxHeal = 15 -- per cast
ClassKits.Basic = "swing" -- the basic attack: the equipped weapon (Melee)

export type Effect = {
	kind: string,
	damage: number?,
	radius: number?,
	stun: number?,
	noise: number?,
	amount: number?,
	seconds: number?,
	distance: number?,
}
export type Skill = { id: string, name: string, description: string, cooldown: number, effect: Effect }
export type Kit = { id: string, name: string, genre: string, basic: string, skills: { Skill } }

local function skill(id: string, name: string, description: string, cooldown: number, effect: Effect): Skill
	return table.freeze({
		id = id,
		name = name,
		description = description,
		cooldown = cooldown,
		effect = table.freeze(effect),
	})
end

local function strike(damage: number, radius: number, stun: number): Effect
	return { kind = "strike", damage = damage, radius = radius, stun = stun, noise = 30 }
end
local function heal(amount: number, seconds: number): Effect
	return { kind = "heal", amount = amount, seconds = seconds }
end
local function stamina(): Effect
	return { kind = "stamina" }
end
local function decoy(distance: number, noise: number): Effect
	return { kind = "decoy", distance = distance, noise = noise }
end

local function kit(id: string, name: string, genre: string, skills: { Skill }): Kit
	return table.freeze({ id = id, name = name, genre = genre, basic = ClassKits.Basic, skills = table.freeze(skills) })
end

-- The 8 launch classes (classes.md section 1, D65 and D129), in roster order.
ClassKits.Ids = table.freeze({
	"lamplighter",
	"sexton",
	"drover",
	"prospector",
	"scrapper",
	"wayfarer",
	"knight",
	"runecaller",
})

ClassKits.Kits = table.freeze({
	lamplighter = kit("lamplighter", "Lamplighter", "horror", {
		skill(
			"searing_sweep",
			"Searing Sweep",
			"Swing your lantern in a hot arc: hurts and staggers nearby creatures.",
			14,
			strike(12, 7, 0.6)
		),
		skill(
			"lantern_lure",
			"Lantern Lure",
			"Toss a flicker of light ahead. Creatures and bosses go to look.",
			20,
			decoy(18, 40)
		),
		skill("kindle", "Kindle", "Warm your hands at the flame: heal 12 over 4 seconds.", 25, heal(12, 4)),
	}),
	sexton = kit("sexton", "Sexton", "horror", {
		skill(
			"grave_sweep",
			"Grave Sweep",
			"A wide spade sweep that hurts creatures around you.",
			16,
			strike(16, 8, 0.4)
		),
		skill(
			"toll_the_bell",
			"Toll the Bell",
			"Ring a hand bell ahead of you to draw the hunt away.",
			22,
			decoy(20, 45)
		),
		skill("last_rites", "Last Rites", "Steady your breath: heal 15 over 5 seconds.", 30, heal(15, 5)),
	}),
	drover = kit("drover", "Drover", "western", {
		skill(
			"stampede_shove",
			"Stampede Shove",
			"Shoulder through: knocks nearby creatures off balance.",
			15,
			strike(10, 6, 1.0)
		),
		skill("trail_grit", "Trail Grit", "Dig in and catch your wind: refill your stamina.", 25, stamina()),
		skill(
			"drovers_whistle",
			"Drover's Whistle",
			"A sharp whistle ahead pulls attention your way, not to you.",
			20,
			decoy(18, 40)
		),
	}),
	prospector = kit("prospector", "Prospector", "western", {
		skill(
			"blasting_cap",
			"Blasting Cap",
			"A small charge that hurts creatures around you. Loud.",
			20,
			strike(18, 9, 0.3)
		),
		skill("rattle_pan", "Rattle Pan", "Rattle a pan ahead to send creatures the wrong way.", 18, decoy(16, 40)),
		skill("camp_coffee", "Trail Rest", "A quick breather: heal 10 over 4 seconds.", 25, heal(10, 4)),
	}),
	scrapper = kit("scrapper", "Scrapper", "postapoc", {
		skill(
			"scrap_slam",
			"Scrap Slam",
			"Slam a scrap plate down: hurts creatures close to you.",
			14,
			strike(18, 6, 0.4)
		),
		skill("jury_rig", "Jury-Rig", "Patch yourself up: heal 12 over 4 seconds.", 28, heal(12, 4)),
		skill("second_wind", "Second Wind", "Push through: refill your stamina.", 25, stamina()),
	}),
	wayfarer = kit("wayfarer", "Wayfarer", "postapoc", {
		skill(
			"low_kick",
			"Low Kick",
			"A sweeping kick that stuns nearby creatures for a moment.",
			14,
			strike(10, 5, 1.2)
		),
		skill("road_dust", "Road Dust", "Kick a stone ahead. Creatures and bosses turn to look.", 16, decoy(16, 35)),
		skill("long_road", "Long Road", "Find your pace: refill your stamina.", 20, stamina()),
	}),
	knight = kit("knight", "Knight", "fantasy", {
		skill(
			"shield_bash",
			"Shield Bash",
			"Bash with your shield: stuns and hurts nearby creatures.",
			14,
			strike(14, 6, 0.8)
		),
		skill("rally", "Rally", "Raise your banner and breathe: heal 15 over 5 seconds.", 30, heal(15, 5)),
		skill("steadfast", "Steadfast", "Stand firm and recover: refill your stamina.", 25, stamina()),
	}),
	runecaller = kit("runecaller", "Runecaller", "fantasy", {
		skill("rune_pulse", "Rune Pulse", "A pulse of runelight that stuns nearby creatures.", 16, strike(8, 8, 1.0)),
		skill("echo_rune", "Echo Rune", "Plant an echo ahead. Creatures and bosses hear you there.", 18, decoy(20, 45)),
		skill("mending_rune", "Mending Rune", "A soft rune of mending: heal 12 over 4 seconds.", 25, heal(12, 4)),
	}),
})

-- Rifters without a class (the class pick is not built yet) get this kit.
ClassKits.Default = kit("default", "Rifter", "none", {
	skill("second_wind_basic", "Second Wind", "Push through: refill your stamina.", 25, stamina()),
	skill("field_dressing", "Field Dressing", "Patch a wound: heal 10 over 5 seconds.", 30, heal(10, 5)),
})

-- The kit for a class id (the Default kit for nil, unknown or locked classes).
function ClassKits.forClass(classId: any): Kit
	if type(classId) == "string" then
		local found = ClassKits.Kits[classId]
		if found then
			return found
		end
	end
	return ClassKits.Default
end

-- How many active slots are open at a character level.
function ClassKits.slotsOpen(level: number): number
	if type(level) ~= "number" or level ~= level then
		return 1
	end
	local n = 0
	for _, at in ClassKits.SlotLevels do
		if level >= at then
			n += 1
		end
	end
	return math.max(1, n)
end

-- The skill in `slot` (1-based) if that slot is open at `level` and the kit fills it.
function ClassKits.skillAt(k: Kit, slot: number, level: number): Skill?
	if type(slot) ~= "number" or slot ~= math.floor(slot) or slot < 1 or slot > ClassKits.slotsOpen(level) then
		return nil
	end
	return k.skills[slot]
end

-- OT-486 (spec 04 section 10, D243, D319): Vanish is a replaceable skill that takes an
-- active slot instead of a separate control. It can sit in slots 1 to 3 in place of a
-- signature skill (it is not a Movement skill, so never slot 4), and it starts in slot 3,
-- replacing the third signature skill; slot 0 swaps it back out. Its cooldown and stealth
-- rules stay StealthRules' (VanishCooldown 30 s, VanishSeconds 2.5 s), applied by Stealth.
ClassKits.Vanish = skill(
	"vanish",
	"Vanish",
	"Smoke-step: unseen by creatures for a moment, and a boss loses you briefly.",
	30, -- StealthRules.VanishCooldown
	{ kind = "vanish" }
)
ClassKits.VanishSlots = table.freeze({ 1, 2, 3 })
ClassKits.DefaultVanishSlot = 3
ClassKits.NoVanish = 0

-- A placement for Vanish: 1 to 3, 0 for swapped out, or the default for anything else.
function ClassKits.vanishSlot(v: any): number
	if v == ClassKits.NoVanish or (type(v) == "number" and table.find(ClassKits.VanishSlots, v) ~= nil) then
		return v
	end
	return ClassKits.DefaultVanishSlot
end

-- The swap control's next placement: slot 3, then 2, then 1, then swapped out (0), then 3
-- again, so one button walks every choice and always comes back to the default.
function ClassKits.nextVanishSlot(current: any): number
	local at = ClassKits.vanishSlot(current)
	if at == ClassKits.NoVanish then
		return ClassKits.DefaultVanishSlot
	end
	return at - 1
end

-- The skill a slot casts with Vanish placed at `vanishSlot` (default slot 3): Vanish in its
-- slot when that slot is open, otherwise the kit's signature skill (ClassKits.skillAt).
function ClassKits.slotSkill(k: Kit, slot: number, level: number, vanishSlot: any): Skill?
	local signature = ClassKits.skillAt(k, slot, level)
	local at = ClassKits.vanishSlot(vanishSlot)
	if at ~= ClassKits.NoVanish and slot == at and slot <= ClassKits.slotsOpen(level) then
		return ClassKits.Vanish
	end
	return signature
end

-- Seconds until a skill is ready again (0 when ready).
function ClassKits.cooldownLeft(s: Skill, now: number, lastAt: number?): number
	if not lastAt then
		return 0
	end
	return math.max(0, s.cooldown - (now - lastAt))
end

return table.freeze(ClassKits)
