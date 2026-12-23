--!strict
-- Validates a killer archetype (pure). Used at server start and by the Lune tests.
-- `abilityIds` lists the ability modules that exist (shared/src/server/KillerAbilities).
local KillerSchema = {}

KillerSchema.MovementModes = { "walk", "crawl", "blink" }
KillerSchema.AttackKinds = { "lunge", "swipe" }
-- Survivor sprint speed (Config.SprintSpeed; a test keeps them equal). Killers may only go
-- faster than this during an ability burst AND only with movement.burstTurnRate set, so
-- survivors can juke a burst with a sharp turn.
KillerSchema.SprintSpeed = 20
KillerSchema.MaxBurstTurnRate = 180 -- degrees per second

-- The per-level rates a killer's `levelScale` may set (OT-193): health, damage and senses
-- grow or stay flat with level, ability cooldowns shrink or stay flat.
KillerSchema.LevelRateRange = table.freeze({
	health = { 0, 0.05 },
	damage = { 0, 0.02 },
	senses = { 0, 0.01 },
	cooldown = { -0.01, 0 },
})

-- OT-280: the optional `chaseLimit` ranges (Config.ChaseLimit mirrors them; a test keeps them
-- equal). Zero or negative limits are rejected: a limit is a real chase, never a few studs.
KillerSchema.ChaseLimitRange = table.freeze({
	distance = { 20, 1000 },
	seconds = { 3, 300 },
	cooldown = { 1, 60 },
})

local function contains(list: { string }, v: any): boolean
	for _, x in list do
		if x == v then
			return true
		end
	end
	return false
end

local function num(v: any, lo: number, hi: number): boolean
	return type(v) == "number" and v == v and v >= lo and v <= hi
end

local function rgb(v: any): boolean
	return type(v) == "table" and num(v[1], 0, 255) and num(v[2], 0, 255) and num(v[3], 0, 255)
end

function KillerSchema.validate(k: any, abilityIds: { string }, soundNames: { [string]: any }?): (boolean, { string })
	local errs: { string } = {}
	local function check(cond: boolean, msg: string)
		if not cond then
			table.insert(errs, msg)
		end
	end
	if type(k) ~= "table" then
		return false, { "archetype must be a table" }
	end
	local id = tostring(k.id)
	check(type(k.id) == "string" and string.match(k.id, "^[a-z][a-z0-9_]*$") ~= nil, "id: lowercase a-z0-9_")
	check(type(k.name) == "string" and #k.name > 0 and #k.name <= 40, id .. ".name: 1-40 chars")
	check(type(k.description) == "string", id .. ".description")

	local look = k.look
	check(type(look) == "table", id .. ".look")
	if type(look) == "table" then
		check(num(look.height, 2, 14), id .. ".look.height: 2-14")
		check(rgb(look.body), id .. ".look.body: {r,g,b}")
		check(look.mask == nil or rgb(look.mask), id .. ".look.mask: {r,g,b}")
		check(look.eyes == nil or rgb(look.eyes), id .. ".look.eyes: {r,g,b}")
	end

	local m = k.movement
	check(type(m) == "table", id .. ".movement")
	if type(m) == "table" then
		check(contains(KillerSchema.MovementModes, m.mode), id .. ".movement.mode")
		for _, f in { "walkSpeed", "investigateSpeed", "stalkSpeed", "runSpeed", "windupSpeed", "recoverSpeed" } do
			check(num(m[f], 0, 40), `{id}.movement.{f}: 0-40`)
		end
		-- Below survivor sprint speed (Config.SprintSpeed = 20): killers catch up with
		-- abilities and survivor stamina, not raw speed.
		check(
			type(m.runSpeed) ~= "number" or m.runSpeed < KillerSchema.SprintSpeed,
			id .. ".movement.runSpeed: below 20 (sprint)"
		)
		check(
			m.burstTurnRate == nil or num(m.burstTurnRate, 30, KillerSchema.MaxBurstTurnRate),
			id .. ".movement.burstTurnRate: 30-180 degrees per second"
		)
		-- Ability speeds (bursts): 0-40; above sprint speed only with a turn-rate limit.
		if type(k.abilities) == "table" then
			for _, a in k.abilities do
				if type(a) == "table" and a.speed ~= nil then
					check(num(a.speed, 0, 40), `{id}.abilities.{a.id}.speed: 0-40`)
					if type(a.speed) == "number" and a.speed >= KillerSchema.SprintSpeed then
						check(
							num(m.burstTurnRate, 30, KillerSchema.MaxBurstTurnRate),
							`{id}.abilities.{a.id}.speed: at or above sprint speed needs movement.burstTurnRate`
						)
					end
				end
			end
		end
		if m.mode == "blink" then
			local has = false
			for _, a in k.abilities or {} do
				has = has or a.id == "blink"
			end
			check(has, id .. ": movement.mode 'blink' needs the 'blink' ability")
		end
	end

	local s = k.senses
	check(type(s) == "table", id .. ".senses")
	if type(s) == "table" then
		check(num(s.sightDark, 0, 300), id .. ".senses.sightDark")
		check(num(s.sightLit, 0, 300), id .. ".senses.sightLit")
		check(num(s.close, 0, 30), id .. ".senses.close")
		check(num(s.fov, 10, 360), id .. ".senses.fov")
		check(num(s.hearing, 0, 3), id .. ".senses.hearing")
	end

	check(type(k.attacks) == "table" and #k.attacks >= 1, id .. ".attacks: at least one")
	for i, a in (if type(k.attacks) == "table" then k.attacks else {}) do
		local p = `{id}.attacks[{i}]`
		check(type(a.id) == "string", p .. ".id")
		check(contains(KillerSchema.AttackKinds, a.kind), p .. ".kind: lunge | swipe")
		check(num(a.damage, 1, 60), p .. ".damage: 1-60 (no one-hit kills)")
		check(num(a.triggerRange, 1, 30), p .. ".triggerRange")
		check(num(a.hitRange, 1, 20), p .. ".hitRange")
		check(num(a.windup, 0.1, 3), p .. ".windup: 0.1-3 (attacks must be telegraphed)")
		check(num(a.recovery, 0, 5), p .. ".recovery")
		check(num(a.cooldown, 0.5, 30), p .. ".cooldown")
		if a.kind == "lunge" then
			check(num(a.lungeSpeed, 1, 80) and num(a.lungeTime, 0.05, 2), p .. ": lunge needs lungeSpeed and lungeTime")
		end
	end

	check(type(k.abilities) == "table", id .. ".abilities: table (may be empty)")
	for i, a in (if type(k.abilities) == "table" then k.abilities else {}) do
		check(type(a) == "table" and contains(abilityIds, a.id), `{id}.abilities[{i}]: unknown ability {a and a.id}`)
	end

	local b = k.behavior
	check(type(b) == "table", id .. ".behavior")
	if type(b) == "table" then
		check(num(b.loseTargetAfter, 1, 60), id .. ".behavior.loseTargetAfter")
		check(num(b.investigateLinger, 0, 30), id .. ".behavior.investigateLinger")
		local st = b.stalk
		if st ~= nil and st.enabled then
			check(num(st.minDistance, 0, 200) and num(st.maxDistance, 0, 200), id .. ".behavior.stalk distances")
			check(st.minDistance <= st.maxDistance, id .. ".behavior.stalk: minDistance <= maxDistance")
			check(num(st.minSeconds, 0, 60) and num(st.maxSeconds, 0, 60), id .. ".behavior.stalk seconds")
			check(num(st.breakDistance, 0, 200), id .. ".behavior.stalk.breakDistance")
		end
	end

	local t = k.territory
	check(type(t) == "table" and num(t.radius, 10, 2000) and num(t.leash, 1, 10), id .. ".territory: radius, leash")

	local cl = k.chaseLimit
	if cl ~= nil then
		check(type(cl) == "table", id .. ".chaseLimit: a table")
		if type(cl) == "table" then
			local r = KillerSchema.ChaseLimitRange
			check(cl.distance ~= nil or cl.seconds ~= nil, id .. ".chaseLimit: distance or seconds")
			check(
				cl.distance == nil or num(cl.distance, r.distance[1], r.distance[2]),
				`{id}.chaseLimit.distance: {r.distance[1]}-{r.distance[2]} studs`
			)
			check(
				cl.seconds == nil or num(cl.seconds, r.seconds[1], r.seconds[2]),
				`{id}.chaseLimit.seconds: {r.seconds[1]}-{r.seconds[2]}`
			)
			check(
				cl.cooldown == nil or num(cl.cooldown, r.cooldown[1], r.cooldown[2]),
				`{id}.chaseLimit.cooldown: {r.cooldown[1]}-{r.cooldown[2]}`
			)
			for key in cl do
				check(key == "distance" or key == "seconds" or key == "cooldown", `{id}.chaseLimit: unknown key {key}`)
			end
		end
	end

	local tg = k.toughness
	check(type(tg) == "table", id .. ".toughness")
	if type(tg) == "table" then
		check(num(tg.health, 100, 100000), id .. ".toughness.health: >= 100 (killers are tough)")
		for _, f in
			{
				"regenPerSecond",
				"stunThreshold",
				"stunSeconds",
				"stunImmunitySeconds",
				"stunDecayPerSecond",
				"retreatSeconds",
			}
		do
			check(num(tg[f], 0, 100000), `{id}.toughness.{f}`)
		end
		check(num(tg.stunSeconds, 0, 6), id .. ".toughness.stunSeconds: at most 6")
		-- Stun uptime is capped at 50%: weapons must never chain-stun a killer.
		check(
			type(tg.stunSeconds) == "number"
				and type(tg.stunImmunitySeconds) == "number"
				and tg.stunImmunitySeconds >= tg.stunSeconds,
			id .. ".toughness.stunImmunitySeconds: at least stunSeconds"
		)
		check(num(tg.retreatSeconds, 20, 600), id .. ".toughness.retreatSeconds: 20-600")
	end

	-- OT-193: an optional per-killer override of the per-level rates (enemy_levels.md section
	-- 4.1, killers.md); the resulting factors still stay inside Config.Enemy.Killer's ranges.
	if k.levelScale ~= nil then
		local ls = k.levelScale
		check(type(ls) == "table", id .. ".levelScale: a table of per-level rates")
		if type(ls) == "table" then
			for key, rate in ls do
				local range = KillerSchema.LevelRateRange[key]
				check(range ~= nil, `{id}.levelScale.{tostring(key)}: health, damage, senses or cooldown`)
				if range then
					check(num(rate, range[1], range[2]), `{id}.levelScale.{key}: {range[1]} to {range[2]} per level`)
				end
			end
		end
	end

	if soundNames and type(k.sounds) == "table" then
		for key, name in k.sounds do
			check(soundNames[name] ~= nil, `{id}.sounds.{key}: unknown sound {name}`)
		end
	end
	return #errs == 0, errs
end

-- OT-193 (enemy_levels.md section 4.1): a killer's multipliers at `level`, relative to its
-- level-5 data: clamp(1 + rate * (level - L0), min, max) per stat, with `enemy` = Config.Enemy.
-- The rates are Config.Enemy.Killer's unless the archetype's `levelScale` overrides one; the
-- ranges always come from Config. Speeds, windup, recovery and ranges are exactly 1. A
-- missing or non-numeric level is level L0 (every factor 1).
function KillerSchema.levelScale(k: any, level: any, enemy: any): { [string]: number }
	local lv = if type(level) == "number" and level == level and math.abs(level) ~= math.huge then level else enemy.L0
	local over = if type(k) == "table" and type(k.levelScale) == "table" then k.levelScale else {}
	local out: { [string]: number } = { speed = 1, windup = 1, recovery = 1, range = 1 }
	for stat, row in enemy.Killer :: { [string]: { number } } do
		local rate = if type(over[stat]) == "number" then over[stat] else row[1]
		out[stat] = math.clamp(1 + rate * (lv - enemy.L0), row[2], row[3])
	end
	return out
end

-- A levelled copy of an archetype for a scale from levelScale (OT-193). Changes only:
--   * toughness.health x health (regen, stun and the knockout loop are unchanged);
--   * every attack's damage x damage, never above `hitCap` (60) unless the level-5 value
--     already was (a level never raises a hit past the cap); ability damage (the trapper's
--     traps, capped at 20 per trap) does not scale;
--   * senses.sightDark, sightLit and hearing x senses (close and fov never change);
--   * every ability's cooldown x cooldown.
-- Movement, windup, recovery, lunge speeds and ranges are untouched. With every factor at 1 it
-- returns the archetype itself, so a level-5 killer is exactly today's.
function KillerSchema.levelled(k: any, scale: { [string]: number }, hitCap: number): any
	if scale.health == 1 and scale.damage == 1 and scale.senses == 1 and scale.cooldown == 1 then
		return k
	end
	local function hit(value: number): number
		return if value > hitCap then value else math.min(hitCap, value * scale.damage)
	end
	local out = table.clone(k)
	out.toughness = table.clone(k.toughness)
	out.toughness.health = k.toughness.health * scale.health
	out.senses = table.clone(k.senses)
	out.senses.sightDark = k.senses.sightDark * scale.senses
	out.senses.sightLit = k.senses.sightLit * scale.senses
	out.senses.hearing = k.senses.hearing * scale.senses
	out.attacks = {}
	for i, a in k.attacks do
		local c = table.clone(a)
		if type(c.damage) == "number" then
			c.damage = hit(c.damage)
		end
		out.attacks[i] = c
	end
	out.abilities = {}
	for i, a in k.abilities or {} do
		local c = table.clone(a)
		if type(c.cooldown) == "number" then
			c.cooldown = c.cooldown * scale.cooldown
		end
		out.abilities[i] = c
	end
	return out
end

return KillerSchema
