--!strict
-- OT-266 (D166): time-stage gameplay, starter pack. Pure: no Roblox services.
--
-- 1. The raid's current stage (dawn, day, dusk, night): the horror day cycle's phase where the
--    map's genre has one (DayCycle, OT-222), else the raid's EX_TimeOfDay pick (OT-213, with the
--    OT-265 quest override). Unknown or missing values give nil, which means no modifier.
-- 2. Small, capped modifiers on existing mobs by stage (one data table, `Mobs`). Day is the
--    baseline and changes nothing. Bosses are left as they are in this job (`Bosses` stays the
--    identity), so boss speed, damage and telegraphs never change with the time of day.
-- 3. One time-window bonus cache: an existing container type on an existing loot spot, rolled
--    once per raid on the server, searchable only in its window.
--
-- Guardrail (D166): nothing here gates a required objective, quest or progression boss.
local DayCycle = require(script.Parent.DayCycle)

local TimeStageRules = {}

TimeStageRules.Stages = { "dawn", "day", "dusk", "night" }

export type MobMods = {
	aggro: number, -- x senses.aggro and senses.aggroLit (noticed from further away)
	ambushTrigger: number, -- x ambusher triggerRange (waits for you to come closer)
	ambushRearm: number, -- x ambusher rearmSeconds (waits longer before the next strike)
}

local IDENTITY: MobMods = table.freeze({ aggro = 1, ambushTrigger = 1, ambushRearm = 1 })

-- The tunable table. Every value stays inside `Caps`.
TimeStageRules.Mobs = table.freeze({
	dawn = IDENTITY,
	day = IDENTITY,
	dusk = table.freeze({ aggro = 1.15, ambushTrigger = 0.85, ambushRearm = 1.25 }),
	night = table.freeze({ aggro = 1.25, ambushTrigger = 0.75, ambushRearm = 1.5 }),
}) :: { [string]: MobMods }

-- Hard limits the tests hold for every stage.
TimeStageRules.Caps = table.freeze({
	aggro = { 1, 1.25 },
	ambushTrigger = { 0.75, 1 },
	ambushRearm = { 1, 1.5 },
})

-- Bosses: unchanged at every stage in this job (no speed, damage or windup change, ever).
TimeStageRules.Bosses = table.freeze({ dawn = 1, day = 1, dusk = 1, night = 1 }) :: { [string]: number }

-- The time-window bonus cache.
TimeStageRules.Cache = table.freeze({
	window = table.freeze({ "dusk", "night" }),
	chance = 0.35, -- per eligible raid
	containerType = "safe", -- an existing ContainerTypes id (genres "all")
	lootTable = "valuables", -- an existing LootTables table
	salt = 0x0C0C4E11, -- keeps this roll independent of the time-of-day pick
})

local function valid(stage: any): boolean
	return type(stage) == "string" and table.find(TimeStageRules.Stages, stage) ~= nil
end

-- The raid's current stage: the genre's cycle phase at `clockTime` if it has a cycle, else the
-- picked time of day (the EX_TimeOfDay attribute). Nil when neither is a known stage.
function TimeStageRules.stageOf(timeOfDay: any, genre: string?, clockTime: number?): string?
	if genre and type(clockTime) == "number" and DayCycle.cycle(genre) then
		local phase = DayCycle.phaseAt(genre, clockTime)
		return if valid(phase) then phase else nil
	end
	return if valid(timeOfDay) then timeOfDay else nil
end

-- The modifiers for a stage (the identity for nil or an unknown stage).
function TimeStageRules.mobMods(stage: string?): MobMods
	return (stage and TimeStageRules.Mobs[stage]) or IDENTITY
end

-- A mob's data as it spawns at `stage`: the same table when nothing changes, else a copy with
-- new `senses` and (for an ambusher) `behavior.params`. Aggro never exceeds the leash.
function TimeStageRules.mobData(data: any, stage: string?): any
	local m = TimeStageRules.mobMods(stage)
	if m.aggro == 1 and m.ambushTrigger == 1 and m.ambushRearm == 1 then
		return data
	end
	local out = table.clone(data)
	local senses: { [string]: any } = table.clone(data.senses)
	local leash: number = if type(senses.leash) == "number" and senses.leash > 0 then senses.leash else math.huge
	local aggro: number = senses.aggro
	local aggroLit: number = senses.aggroLit
	senses.aggro = math.min(aggro * m.aggro, math.max(aggro, leash))
	senses.aggroLit = math.min(aggroLit * m.aggro, math.max(aggroLit, leash))
	out.senses = senses
	local behavior = data.behavior
	if behavior and behavior.type == "ambusher" and type(behavior.params) == "table" then
		local params = table.clone(behavior.params)
		params.triggerRange = (params.triggerRange or 8) * m.ambushTrigger
		params.rearmSeconds = (params.rearmSeconds or 6) * m.ambushRearm
		out.behavior = table.clone(behavior)
		out.behavior.params = params
	end
	return out
end

-- Whether the bonus cache may be searched at `stage`.
function TimeStageRules.inWindow(stage: string?): boolean
	return stage ~= nil and table.find(TimeStageRules.Cache.window, stage) ~= nil
end

local TWO32 = 4294967296

-- A number in [0, 1) from an integer seed (xorshift32 after a mix, as TimeOfDay.unit).
local function unit(seed: number): number
	local x = bit32.bxor(math.floor(math.abs(seed)) % TWO32, 0x9E3779B9)
	if x == 0 then
		x = 0x6D2B79F5
	end
	for _ = 1, 6 do
		x = bit32.bxor(x, bit32.lshift(x, 13))
		x = bit32.bxor(x, bit32.rshift(x, 17))
		x = bit32.bxor(x, bit32.lshift(x, 5))
	end
	return x / TWO32
end

export type CachePlan = { containerType: string, lootTable: string, spotUnit: number }

-- The raid's bonus cache, rolled once on the server: nil, or the container type, its loot table
-- and a [0, 1) pick for the spot. Eligible when the raid starts in the window, or when the map's
-- genre has a day cycle (the window comes round during the raid). `types` and `tables` are
-- ContainerTypes.Types and the map's loot tables, so a missing id never places a cache.
function TimeStageRules.planCache(
	seed: number,
	startStage: string?,
	genre: string?,
	types: { [string]: any },
	tables: { [string]: any }
): CachePlan?
	local c = TimeStageRules.Cache
	local cycles = genre ~= nil and DayCycle.cycle(genre) ~= nil
	if not cycles and not TimeStageRules.inWindow(startStage) then
		return nil
	end
	if types[c.containerType] == nil or tables[c.lootTable] == nil then
		return nil
	end
	local salted = bit32.bxor(math.floor(math.abs(seed)) % TWO32, c.salt)
	if unit(salted) >= c.chance then
		return nil
	end
	return { containerType = c.containerType, lootTable = c.lootTable, spotUnit = unit(salted + 1) }
end

return TimeStageRules
