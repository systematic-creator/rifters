--!strict
-- Pure validation of registered mob data. See docs/mobs.md §3.
local MobSchema = {}

MobSchema.BehaviorTypes = table.freeze({ "pack_thief", "shambler", "ambusher", "drifter", "guard", "circler" })
MobSchema.Extras =
	table.freeze({ "ears", "hat", "lantern", "sack", "tail", "horns", "antlers", "leaves", "spikes", "pickaxe" })
local shapes = { biped = true, crawler = true, quadruped = true, orb = true }
local kinds = { bite = true, grab = true, slam = true, steal = true, drain = true }
local soundSlots = { idle = true, alert = true, attack = true, hurt = true, death = true, step = true }
-- An orb's light is a faint glow on its Core (OT-091): at most this bright and this wide.
MobSchema.OrbGlowMaxBrightness = 0.6
MobSchema.OrbGlowMaxRange = 8
local lightKeys = { color = true, brightness = true, range = true, kind = true }

-- The rig part a mob's light hangs on: the Core of an orb, else the `lantern` extra; nil when the
-- mob has neither (then it may not have a light).
function MobSchema.lightHolder(look: any): string?
	if type(look) ~= "table" then
		return nil
	end
	if look.shape == "orb" then
		return "Core"
	end
	if type(look.extras) == "table" and table.find(look.extras, "lantern") ~= nil then
		return "lantern"
	end
	return nil
end

local function num(v: any, lo: number, hi: number?): boolean
	return type(v) == "number" and v >= lo and v < math.huge and (hi == nil or v <= hi)
end

local function integer(v: any, lo: number, hi: number?): boolean
	return num(v, lo, hi) and v % 1 == 0
end

local function array(v: any, min: number): boolean
	if type(v) ~= "table" then
		return false
	end
	local count = 0
	for i in v do
		if not integer(i, 1, #v) then
			return false
		end
		count += 1
	end
	return count == #v and count >= min
end

local function rgb(v: any): boolean
	return array(v, 3) and #v == 3 and num(v[1], 0, 255) and num(v[2], 0, 255) and num(v[3], 0, 255)
end

local function id(v: any): boolean
	return type(v) == "string" and string.match(v, "^[a-z0-9_]+$") ~= nil
end

function MobSchema.validate(
	mob: any,
	itemDb: any,
	sounds: any,
	weapons: any,
	config: any,
	behaviorTypes: { string }
): (boolean, { string })
	local errs: { string } = {}
	if type(mob) ~= "table" then
		return false, { "mob must be a table" }
	end
	local function check(ok: boolean, field: string)
		if not ok then
			table.insert(errs, tostring(mob.id) .. "." .. field)
		end
	end
	local function field(v: any, name: string): boolean
		local ok = type(v) == "table"
		check(ok, name .. ": expected table")
		return ok
	end
	check(id(mob.id), "id: lowercase a-z0-9_")
	check(type(mob.name) == "string" and #mob.name >= 1 and #mob.name <= 30, "name: 1-30 bytes")
	check(
		type(mob.description) == "string" and #mob.description >= 1 and #mob.description <= 160,
		"description: 1-160 bytes"
	)
	local look = mob.look
	if field(look, "look") then
		check(shapes[look.shape] == true, "look.shape")
		check(num(look.height, 1, 8), "look.height: 1-8")
		check(rgb(look.body), "look.body: RGB")
		check(rgb(look.accent), "look.accent: RGB")
		check(look.eyes == nil or rgb(look.eyes), "look.eyes: RGB")
		if look.extras ~= nil then
			check(array(look.extras, 0), "look.extras: expected list")
			if array(look.extras, 0) then
				local seen: { [string]: boolean } = {}
				for _, extra in look.extras do
					check(
						type(extra) == "string" and table.find(MobSchema.Extras, extra) ~= nil and not seen[extra],
						"look.extras: unknown or repeated part"
					)
					if type(extra) == "string" then
						seen[extra] = true
					end
				end
			end
		end
		-- OT-091: one optional shadowless PointLight on the lantern or the orb's Core.
		local light = look.light
		if light ~= nil then
			if field(light, "look.light") then
				local maxBrightness = config.Mobs.MaxLightBrightness
				local maxRange = config.Mobs.MaxLightRange
				if look.shape == "orb" then
					maxBrightness = math.min(maxBrightness, MobSchema.OrbGlowMaxBrightness)
					maxRange = math.min(maxRange, MobSchema.OrbGlowMaxRange)
				end
				check(rgb(light.color), "look.light.color: RGB")
				check(
					light.brightness == nil or num(light.brightness, 0, maxBrightness),
					`look.light.brightness: 0-{maxBrightness}`
				)
				check(light.range == nil or num(light.range, 1, maxRange), `look.light.range: 1-{maxRange}`)
				check(light.kind == nil or light.kind == "point", "look.light.kind: only a PointLight")
				for key in light do
					check(lightKeys[key] == true, "look.light: unknown key " .. tostring(key))
				end
				check(MobSchema.lightHolder(look) ~= nil, "look.light: no lantern or Core part to hold it")
			end
		end
	end
	local stats = mob.stats
	if field(stats, "stats") then
		check(
			num(stats.health, 15, math.min(90, 5 * weapons.crowbar.damage)),
			"stats.health: 15-90 and at most five crowbar hits"
		)
		for _, key in { "walkSpeed", "chaseSpeed", "fleeSpeed" } do
			local speed = stats[key]
			check(
				num(speed, 0, 17) and speed < config.SprintSpeed,
				"stats." .. key .. ": at most 17 and below sprint speed"
			)
		end
		if num(stats.health, 60) then
			check(num(stats.chaseSpeed, 0, 9), "stats.chaseSpeed: at most 9 at 60+ health")
		end
	end
	local senses = mob.senses
	if field(senses, "senses") then
		for _, key in { "aggro", "aggroLit", "hearing", "leash" } do
			check(num(senses[key], 0), "senses." .. key)
		end
	end
	-- OT-280: an optional chase limit, in Config.ChaseLimit's ranges (zero or negative rejected)
	local cl = mob.chaseLimit
	if cl ~= nil and field(cl, "chaseLimit") then
		local r = config.ChaseLimit
		check(cl.distance ~= nil or cl.seconds ~= nil, "chaseLimit: distance or seconds")
		check(
			cl.distance == nil or num(cl.distance, r.Distance[1], r.Distance[2]),
			`chaseLimit.distance: {r.Distance[1]}-{r.Distance[2]} studs`
		)
		check(
			cl.seconds == nil or num(cl.seconds, r.Seconds[1], r.Seconds[2]),
			`chaseLimit.seconds: {r.Seconds[1]}-{r.Seconds[2]}`
		)
		check(
			cl.cooldown == nil or num(cl.cooldown, r.CooldownRange[1], r.CooldownRange[2]),
			`chaseLimit.cooldown: {r.CooldownRange[1]}-{r.CooldownRange[2]}`
		)
		for key in cl do
			check(
				key == "distance" or key == "seconds" or key == "cooldown",
				"chaseLimit: unknown key " .. tostring(key)
			)
		end
	end
	local behavior = mob.behavior
	if field(behavior, "behavior") then
		check(
			type(behavior.type) == "string" and table.find(behaviorTypes, behavior.type) ~= nil,
			"behavior.type: unknown"
		)
		field(behavior.params, "behavior.params")
	end
	local attacks = mob.attacks
	check(array(attacks, 1), "attacks: expected nonempty list")
	if array(attacks, 1) then
		local seen: { [string]: boolean } = {}
		for i, attack in attacks do
			local a = "attacks[" .. tostring(i) .. "]"
			if not field(attack, a) then
				continue
			end
			check(id(attack.id) and not seen[attack.id], a .. ".id: invalid or duplicate")
			if id(attack.id) then
				seen[attack.id] = true
			end
			check(kinds[attack.kind] == true, a .. ".kind")
			check(num(attack.damage, 0, 10), a .. ".damage: 0-10")
			check(num(attack.range, 0) and attack.range > 0, a .. ".range: positive")
			check(num(attack.windup, 0.4), a .. ".windup: minimum 0.4")
			check(num(attack.recovery, 0), a .. ".recovery")
			check(num(attack.cooldown, 1.2), a .. ".cooldown: minimum 1.2")
			local e = attack.effect
			if e ~= nil and field(e, a .. ".effect") then
				if e.kind == "slow" then
					check(
						num(e.factor, 0.3, 0.8) and num(e.seconds, 0, 2) and e.seconds > 0,
						a .. ".effect: slow factor 0.3-0.8, up to 2s"
					)
				elseif e.kind == "knockback" then
					check(num(e.studs, 0, 14), a .. ".effect.studs: knockback at most 14")
				elseif e.kind == "drain_battery" then
					check(num(e.seconds, 0, 30), a .. ".effect.seconds: drain at most 30")
				else
					check(e.kind == "steal", a .. ".effect.kind")
				end
			end
		end
	end
	local pack = mob.pack
	if pack ~= nil and field(pack, "pack") then
		check(
			integer(pack.min, 1, config.Mobs.MaxAlive) and integer(pack.max, pack.min, config.Mobs.MaxAlive),
			"pack: ordered min/max within alive cap"
		)
		check(num(pack.tether, 0) and pack.tether > 0, "pack.tether: positive")
	end
	local spawn = mob.spawn
	if field(spawn, "spawn") then
		check(num(spawn.weight, 0), "spawn.weight")
		local respawn = spawn.respawn
		check(
			array(respawn, 2) and #respawn == 2 and num(respawn[1], 0) and num(respawn[2], respawn[1]),
			"spawn.respawn: ordered pair"
		)
		check(integer(spawn.perMarkerMax, 1), "spawn.perMarkerMax")
	end
	local loot = mob.loot
	if field(loot, "loot") then
		check(num(loot.chance, 0, 1), "loot.chance: 0-1")
		local lt = loot.table
		if field(lt, "loot.table") then
			local rolls = if lt.rolls == nil then 1 else lt.rolls
			check(integer(rolls, 1), "loot.table.rolls: positive integer")
			check(array(lt.entries, 1), "loot.table.entries: expected nonempty list")
			if array(lt.entries, 1) then
				local total, rare, rareWeight, weightedValue = 0, 0, 0, 0
				local tierOne = 0 -- rows rolled at loot tier 1
				for i, row in lt.entries do
					local label = "loot.table.entries[" .. tostring(i) .. "]"
					if not field(row, label) then
						continue
					end
					local item = if type(row.item) == "string" then itemDb.get(row.item) else nil
					local lo = if row.min == nil then 1 else row.min
					local hi = if row.max == nil then lo else row.max
					check(item ~= nil, label .. ".item: unknown item")
					check(num(row.weight, 0) and row.weight > 0, label .. ".weight: positive")
					check(integer(lo, 1) and integer(hi, lo), label .. ": ordered positive integer counts")
					-- OT-181 amendment: an optional loot tier from which the row is rolled (1 to 6)
					check(
						row.minTier == nil or (integer(row.minTier, 1) and row.minTier <= 6),
						label .. ".minTier: an integer from 1 to 6"
					)
					if row.minTier == nil or row.minTier == 1 then
						tierOne += 1
					end
					if not num(row.weight, 0) or not (row.weight > 0) then
						continue
					end
					total += row.weight
					if item then
						local rarity = item.rarity
						check(
							rarity == "common" or rarity == "uncommon" or rarity == "rare",
							label .. ".item: rarity exceeds rare"
						)
						if rarity == "rare" then
							rare += 1
							rareWeight += row.weight
						end
						if integer(lo, 1) and integer(hi, lo) then
							weightedValue += row.weight * item.value * (lo + hi) / 2
						end
					end
				end
				check(tierOne > 0, "loot.table: at least one row rolls at loot tier 1")
				check(
					rare <= 1 and (rare == 0 or rareWeight / total <= 0.02),
					"loot.table: at most one rare entry and at most 2% weight"
				)
				if integer(rolls, 1) and total > 0 then
					check(
						num(weightedValue / total * rolls, 0, config.Mobs.MaxExpectedDropValue),
						"loot.table: expected value per drop exceeds limit"
					)
				end
			end
		end
	end
	local noise = mob.noise
	if noise ~= nil and field(noise, "noise") then
		if field(noise.alert, "noise.alert") then
			check(num(noise.alert.radius, 0, config.Mobs.AlertMaxRadius), "noise.alert.radius exceeds Config.Mobs")
			check(num(noise.alert.cooldown, config.Mobs.AlertMinCooldown), "noise.alert.cooldown below Config.Mobs")
		end
	end
	if field(mob.sounds, "sounds") then
		for slot, name in mob.sounds do
			check(
				soundSlots[slot] == true and type(name) == "string" and sounds[name] ~= nil,
				"sounds." .. tostring(slot) .. ": unknown slot or sound"
			)
		end
	end
	return #errs == 0, errs
end

return MobSchema
