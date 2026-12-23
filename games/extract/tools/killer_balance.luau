--!strict
-- Killer balance report (OT-022). Run from the repo root:
--   lune run games/extract/tools/killer_balance.luau
-- Loads every archetype in shared/src/shared/Killers/ (listing the folder, like the tests
-- do) plus Weapons, Combat and Config, and prints one table of balance metrics per killer.
-- Deterministic and pure: no Roblox API, no randomness. The metrics are explained in
-- games/extract/docs/killer-balance.md, which also holds the target bands.
--
-- The tests load this file as a module: `luau.load(src)("module")` returns `Balance`
-- without printing anything.

local Balance = {}

Balance.SurvivorHealth = 100 -- survivors have 100 health (docs/killers.md)
Balance.SwipeStrikeSeconds = 0.15 -- KillerBrain: a swipe's attack phase lasts 0.15 s
Balance.WeaponOrder = { "crowbar", "nail_bat", "machete", "fire_axe", "ritual_dagger" }

export type Metrics = {
	id: string,
	runSpeed: number,
	escapeMargin: number, -- sprint speed minus runSpeed (studs/s)
	burstSpeed: number?, -- fastest ability speed override, as the runtime applies it
	burstClamped: boolean, -- the ability asks for more, but the runtime clamps it (no burstTurnRate)
	burstMargin: number?, -- sprint speed minus burstSpeed (negative: faster than a sprint)
	hasTurnRate: boolean,
	hitsToDown: number, -- main attack hits to take a full-health survivor to 0
	dps: number, -- main attack damage per second of a full attack cycle
	cycleSeconds: number,
	windup: number,
	counterplayWindow: number, -- windup + recovery: telegraph plus punish time
	sightDark: number,
	sightLit: number,
	hearing: number,
	stunRatio: number, -- stunThreshold / health
	swings: { [string]: number? }, -- weapon id -> hits to knock out one bar (stage 0), ignoring durability (nil: never)
	weaponsNeeded: { [string]: number? }, -- weapon id -> fresh weapons of that kind used up on the way
	minSwings: number, -- fewest hits to knock out one bar over all weapons
	finishSwings: { [string]: number? }, -- weapon id -> hits to finish a whole life (3 knockouts + the last bar)
	minFinishSwings: number?, -- fewest hits to finish over all weapons (nil: no weapon can)
	sprintDark: number?, -- seconds of sprint from triggerRange to sightDark (nil: cannot gain)
	sprintLit: number?,
	retreatSeconds: number, -- deprecated (D31): the archetype field is unused; advisory only
}

-- The fastest speed any ability of the killer asks for: a `speed` param (bursts) or any
-- `<name>Speed` param (lurches) above its runSpeed.
local function abilitySpeed(k: any): number?
	local best: number? = nil
	for _, a in k.abilities do
		for key, v in a do
			if type(v) == "number" and (key == "speed" or string.match(key, "Speed$") ~= nil) then
				if v > k.movement.runSpeed and (best == nil or v > best) then
					best = v
				end
			end
		end
	end
	return best
end

-- Hits of `weapon` needed to knock the killer out once from full (stage 0) health, swinging
-- as fast as allowed (swingTime, but not faster than Config.KillerHitInvulnerability) while
-- the killer regenerates. Durability is ignored here (D16: no single weapon lasts that
-- long; see `fitsDurability`). nil if regeneration outpaces the weapon (never knocked out).
Balance.MaxSwings = 500

function Balance.swingsToKnockout(toughness: any, weapon: any, Combat: any, Config: any): number?
	local interval = math.max(weapon.swingTime, Config.KillerHitInvulnerability or 0)
	local s = Combat.newState(toughness)
	local now = 0
	for hit = 1, Balance.MaxSwings do
		if hit > 1 then
			now += interval
			Combat.tick(s, toughness, interval, now)
		end
		local r = Combat.hit(s, toughness, weapon, now)
		if r.knockedOut or r.finished then
			return hit
		end
	end
	return nil
end
Balance.swingsToDriveOff = Balance.swingsToKnockout -- the old name (a bar used to be a drive-off)

-- Hits of `weapon` needed to finish a whole life (D31): three knockouts, each followed by
-- the 20 s down window (no swings) and a buffed revive, then the last bar. Counts swings
-- only; regeneration and the buffs apply. nil if the weapon never gets there.
function Balance.swingsToFinish(toughness: any, weapon: any, Combat: any, Config: any): number?
	local interval = math.max(weapon.swingTime, Config.KillerHitInvulnerability or 0)
	local s = Combat.newState(toughness)
	local now = 0
	for hit = 1, Balance.MaxSwings do
		if hit > 1 then
			now += interval
			Combat.tick(s, toughness, interval, now)
		end
		local r = Combat.hit(s, toughness, weapon, now)
		if r.finished then
			return hit
		end
		if r.knockedOut then
			now += Config.Knockout.KnockoutSeconds
			Combat.tick(s, toughness, Config.Knockout.KnockoutSeconds, now) -- the buffed revive
		end
	end
	return nil
end

function Balance.metrics(k: any, Weapons: any, Combat: any, Config: any): Metrics
	local sprint = Config.SprintSpeed
	local m = k.movement
	local atk = k.attacks[1]
	local hasTurnRate = m.burstTurnRate ~= nil
	local asked = abilitySpeed(k)
	local burst = asked
	local clamped = false
	if burst and burst >= sprint and not hasTurnRate then
		burst = sprint - 1 -- KillerAI clamps faster-than-sprint overrides without a turn rate
		clamped = true
	end
	local strike = if atk.kind == "lunge" then atk.lungeTime else Balance.SwipeStrikeSeconds
	-- KillerBrain: windup -> strike -> recover; the next windup waits for cooldown
	-- (counted from the end of the strike), so the cycle is windup + strike + max(...).
	local cycle = atk.windup + strike + math.max(atk.recovery, atk.cooldown)
	local margin = sprint - m.runSpeed
	local function sprintTo(sight: number): number?
		if margin <= 0 then
			return nil
		end
		return math.max(0, sight - atk.triggerRange) / margin
	end
	local swings: { [string]: number? } = {}
	local needed: { [string]: number? } = {}
	local minSwings = math.huge
	local finishSwings: { [string]: number? } = {}
	local minFinish: number? = nil
	for id, w in Weapons do
		local n = Balance.swingsToKnockout(k.toughness, w, Combat, Config)
		swings[id] = n
		needed[id] = if n then math.ceil(n / w.durability) else nil
		if n and n < minSwings then
			minSwings = n
		end
		local f = Balance.swingsToFinish(k.toughness, w, Combat, Config)
		finishSwings[id] = f
		if f and (minFinish == nil or f < minFinish) then
			minFinish = f
		end
	end
	return {
		id = k.id,
		runSpeed = m.runSpeed,
		escapeMargin = margin,
		burstSpeed = burst,
		burstClamped = clamped,
		burstMargin = if burst then sprint - burst else nil,
		hasTurnRate = hasTurnRate,
		hitsToDown = math.ceil(Balance.SurvivorHealth / atk.damage),
		dps = atk.damage / cycle,
		cycleSeconds = cycle,
		windup = atk.windup,
		counterplayWindow = atk.windup + atk.recovery,
		sightDark = k.senses.sightDark,
		sightLit = k.senses.sightLit,
		hearing = k.senses.hearing,
		stunRatio = k.toughness.stunThreshold / k.toughness.health,
		swings = swings,
		weaponsNeeded = needed,
		minSwings = minSwings,
		finishSwings = finishSwings,
		minFinishSwings = minFinish,
		sprintDark = sprintTo(k.senses.sightDark),
		sprintLit = sprintTo(k.senses.sightLit),
		retreatSeconds = k.toughness.retreatSeconds,
	}
end

local function fmt(v: number?, decimals: number): string
	if v == nil then
		return "-"
	end
	return string.format("%." .. decimals .. "f", v)
end

-- The report as text: one Markdown table (killers sorted by id).
function Balance.report(rows: { Metrics }, Config: any): string
	local out = {}
	local weaponCols = {}
	for _, w in Balance.WeaponOrder do
		table.insert(weaponCols, w)
	end
	local header = {
		"killer",
		"run",
		"escape",
		"burst",
		"burst margin",
		"hits to down",
		"dps",
		"windup",
		"window",
		"sight dark/lit",
		"hearing",
		"stun/hp",
	}
	for _, w in weaponCols do
		table.insert(header, w)
	end
	table.insert(header, "sprint s dark/lit")
	table.insert(header, "finish hits")
	table.insert(out, "| " .. table.concat(header, " | ") .. " |")
	local sep = {}
	for _ = 1, #header do
		table.insert(sep, "---")
	end
	table.insert(out, "| " .. table.concat(sep, " | ") .. " |")
	for _, r in rows do
		local burst = fmt(r.burstSpeed, 0)
		if r.burstClamped then
			burst ..= " (clamped)"
		elseif r.hasTurnRate and r.burstSpeed then
			burst ..= " (turn-limited)"
		end
		local cells = {
			r.id,
			fmt(r.runSpeed, 0),
			fmt(r.escapeMargin, 0),
			burst,
			fmt(r.burstMargin, 0),
			tostring(r.hitsToDown),
			fmt(r.dps, 1),
			fmt(r.windup, 2),
			fmt(r.counterplayWindow, 2),
			`{fmt(r.sightDark, 0)}/{fmt(r.sightLit, 0)}`,
			fmt(r.hearing, 2),
			fmt(r.stunRatio, 3),
		}
		for _, w in weaponCols do
			local n = r.swings[w]
			table.insert(cells, if n then `{n} ({r.weaponsNeeded[w]})` else "never")
		end
		table.insert(cells, `{fmt(r.sprintDark, 1)}/{fmt(r.sprintLit, 1)}`)
		table.insert(cells, fmt(r.minFinishSwings, 0))
		table.insert(out, "| " .. table.concat(cells, " | ") .. " |")
	end
	table.insert(
		out,
		`\nWeapon columns: hits to knock the killer out once (stage 0 bar) ignoring durability (fresh weapons of that kind it takes).\n`
			.. `Finish hits: fewest hits over all weapons to finish a whole life (3 knockouts, buffed revives, regen).\n`
			.. `Sprint speed {Config.SprintSpeed}, stamina {Config.StaminaMax} s of sprint, `
			.. `killer hit invulnerability {Config.KillerHitInvulnerability} s, survivor health {Balance.SurvivorHealth}.`
	)
	return table.concat(out, "\n")
end

-- Level scaling (OT-193; enemy_levels.md section 4.1). For every level from 1 to `maxLevel`,
-- the levelled archetype (KillerSchema.levelled) must keep every hit at or below the per-hit
-- cap, its run speed below the survivor's sprint, and every speed, windup, recovery and range
-- identical to the level-5 data. Returns the problems found (empty: OK) and one summary row
-- per sample level for the report.
Balance.LevelSamples = { 1, 5, 8, 25, 65 }

function Balance.levelCheck(k: any, schema: any, Config: any, maxLevel: number): ({ string }, { { any } })
	local problems: { string } = {}
	local samples: { { any } } = {}
	local cap = Config.Enemy.KillerHitCap
	for level = 1, maxLevel do
		local scale = schema.levelScale(k, level, Config.Enemy)
		local lk = schema.levelled(k, scale, cap)
		local maxHit = 0
		for i, a in lk.attacks do
			local base = k.attacks[i]
			maxHit = math.max(maxHit, a.damage or 0)
			if (a.damage or 0) > math.max(cap, base.damage or 0) then
				table.insert(problems, `{k.id} level {level}: {a.id} hits {a.damage} (cap {cap})`)
			end
			for _, field in { "windup", "recovery", "triggerRange", "hitRange", "lungeSpeed", "lungeTime" } do
				if a[field] ~= base[field] then
					table.insert(problems, `{k.id} level {level}: {a.id}.{field} changed`)
				end
			end
		end
		for field, v in lk.movement do
			if v ~= k.movement[field] then
				table.insert(problems, `{k.id} level {level}: movement.{field} changed`)
			end
		end
		if lk.movement.runSpeed >= Config.SprintSpeed then
			table.insert(problems, `{k.id} level {level}: runSpeed {lk.movement.runSpeed} >= sprint`)
		end
		for i, a in lk.abilities do
			for field, v in a do
				if field ~= "cooldown" and v ~= k.abilities[i][field] then
					table.insert(problems, `{k.id} level {level}: ability {a.id}.{field} changed`)
				end
			end
		end
		if lk.senses.close ~= k.senses.close or lk.senses.fov ~= k.senses.fov then
			table.insert(problems, `{k.id} level {level}: close or fov changed`)
		end
		if level == 5 and lk ~= k then
			table.insert(problems, `{k.id} level 5 is not the level-5 data`)
		end
		if table.find(Balance.LevelSamples, level) then
			local cooldown = if lk.abilities[1] then lk.abilities[1].cooldown else nil
			table.insert(samples, { level, lk.toughness.health, maxHit, lk.senses.sightLit, cooldown })
		end
	end
	return problems, samples
end

function Balance.levelReport(byKiller: { [string]: { { any } } }, ids: { string }): string
	local out =
		{ "| killer | level | health | max hit | sight lit | ability cd |", "| --- | --- | --- | --- | --- | --- |" }
	for _, id in ids do
		for _, r in byKiller[id] do
			table.insert(out, `| {id} | {r[1]} | {fmt(r[2], 0)} | {fmt(r[3], 1)} | {fmt(r[4], 1)} | {fmt(r[5], 2)} |`)
		end
	end
	return table.concat(out, "\n")
end

if (...) == "module" then
	return Balance
end

-- Script mode -----------------------------------------------------------------------------
local fs = require("@lune/fs")
local luau = require("@lune/luau")

local SHARED = "games/extract/shared/src/shared/"

local function loadModule(path: string, env: { [string]: any }?): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end

local Weapons = loadModule(SHARED .. "Weapons.luau")
local Config = loadModule(SHARED .. "Config.luau")
local KillerKnockout = loadModule(SHARED .. "KillerKnockout.luau", { math = math, table = table, type = type })
-- Combat requires Config and KillerKnockout through `script.Parent`.
local Combat = loadModule(SHARED .. "Combat.luau", {
	math = math,
	table = table,
	type = type,
	script = { Parent = { Config = "Config", KillerKnockout = "KillerKnockout" } },
	require = function(name: string)
		return if name == "Config" then Config else KillerKnockout
	end,
})

local names = fs.readDir(SHARED .. "Killers")
table.sort(names)
local rows: { Metrics } = {}
for _, name in names do
	if string.match(name, "%.luau$") then
		table.insert(rows, Balance.metrics(loadModule(SHARED .. "Killers/" .. name), Weapons, Combat, Config))
	end
end
table.sort(rows, function(a, b)
	return a.id < b.id
end)
print(Balance.report(rows, Config))

-- OT-193: the scaled maximums at every level from 1 to 65.
local Enemy = Config.Enemy
local KillerSchema = loadModule(SHARED .. "KillerSchema.luau", { math = math, table = table, type = type })
local problems: { string } = {}
local samples: { [string]: { { any } } } = {}
local ids: { string } = {}
for _, name in names do
	if string.match(name, "%.luau$") then
		local k = loadModule(SHARED .. "Killers/" .. name)
		local found, rowsAt = Balance.levelCheck(k, KillerSchema, Config, 65)
		for _, p in found do
			table.insert(problems, p)
		end
		samples[k.id] = rowsAt
		table.insert(ids, k.id)
	end
end
table.sort(ids)
print(`\nLevel scaling (enemy_levels.md 4.1; hit cap {Enemy.KillerHitCap}, sprint {Config.SprintSpeed}):`)
print(Balance.levelReport(samples, ids))
if #problems > 0 then
	error("level scaling problems:\n  " .. table.concat(problems, "\n  "))
end
print("level scaling OK: levels 1 to 65, every killer")
return nil
