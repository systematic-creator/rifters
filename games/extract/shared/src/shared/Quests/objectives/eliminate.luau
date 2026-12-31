--!strict
-- ELIMINATE OBJECTIVE (OT-139; docs/quests.md section 2.1). Kill N of a mob family, N of
-- any mob, or knock out a named killer once. It reuses the existing kill and knockout results
-- (MobDirector retires a killed mob, KillerAI emits a knockout life event); there is no new
-- combat code. The server module Server/QuestObjectives/Eliminate turns those results into
-- events with the functions here and hands them to QuestService.report, which shares the
-- progress with every squad member who holds the contract. Progress is only committed at
-- extraction on a map the contract's scope names (Quests.commitRaid), so kills elsewhere, or in
-- a raid the squad does not survive, never count.
--
-- Events:
--   { kind = "mob_kill", family = <mob id>, uid = <mob uid> }
--   { kind = "killer_knockout", killer = <archetype id>, uid = <killer uid>, bar = <bar index> }
local Eliminate = {}

Eliminate.Kind = "eliminate"
Eliminate.Variants = table.freeze({ "mob_family", "mob_any", "killer_knockout" })
Eliminate.MinKills = 4 -- a 10 to 12 minute raid (quests.md section 2.1)
Eliminate.MaxKills = 8
Eliminate.MaxWeeklyKills = 24 -- a weekly contract may span raids
Eliminate.MaxKnockouts = 3

-- Is the contract's target well formed for its variant? mobIds and killerIds list the ids that
-- exist (Shared/Mobs and Shared/Killers). Returns ok and the problems.
function Eliminate.validTarget(c: any, mobIds: { string }, killerIds: { string }): (boolean, { string })
	local errs: { string } = {}
	local t = if type(c) == "table" then c.target else nil
	if type(c) ~= "table" or c.kind ~= Eliminate.Kind then
		return false, { "not an eliminate contract" }
	end
	if not table.find(Eliminate.Variants, c.variant) then
		table.insert(errs, `{c.id}: variant must be mob_family, mob_any or killer_knockout`)
	end
	if type(t) ~= "table" or type(t.count) ~= "number" then
		table.insert(errs, `{c.id}: target.count is required`)
		return false, errs
	end
	if c.variant == "killer_knockout" then
		if not table.find(killerIds, t.killer) then
			table.insert(errs, `{c.id}: unknown killer {tostring(t.killer)}`)
		end
		if t.count > Eliminate.MaxKnockouts then
			table.insert(errs, `{c.id}: at most {Eliminate.MaxKnockouts} knockouts`)
		end
	else
		if c.variant == "mob_family" and not table.find(mobIds, t.family) then
			table.insert(errs, `{c.id}: unknown mob family {tostring(t.family)}`)
		end
		if c.variant == "mob_any" and t.family ~= nil then
			table.insert(errs, `{c.id}: mob_any names no family`)
		end
		local most = if c.tier == "weekly" then Eliminate.MaxWeeklyKills else Eliminate.MaxKills
		if t.count < Eliminate.MinKills or t.count > most then
			table.insert(errs, `{c.id}: kill count must be {Eliminate.MinKills} to {most}`)
		end
	end
	if c.variant ~= "killer_knockout" and t.killer ~= nil then
		table.insert(errs, `{c.id}: only killer_knockout names a killer`)
	end
	return #errs == 0, errs
end

-- D284 begins with the quest rework. Leave legacy contracts and boss bars alone.
Eliminate.TaggedMobKillsEnabled = false

-- Build once, only when a tagged objective needs it. Include the mob catalog so
-- derived tier and genre tags work alongside authored creature tags.
local registry: any = nil
local function matchesTag(family: any, tag: any): boolean
	if not Eliminate.TaggedMobKillsEnabled or type(tag) ~= "string" or type(family) ~= "string" then
		return false
	end
	if not registry then
		local shared = script.Parent.Parent.Parent
		local TagRegistry = require(shared.TagRegistry)
		local mobs: { { id: string, genres: { string } } } = {
			require(shared.Mobs.clockwork_chick),
			require(shared.Mobs.dust_coyote),
			require(shared.Mobs.glimmer),
			require(shared.Mobs.gremlin),
			require(shared.Mobs.hollowed),
			require(shared.Mobs.jelly_heckler),
			require(shared.Mobs.prospector_husk),
			require(shared.Mobs.thornling),
			require(shared.Mobs.training_dummy),
		}
		local enemies = {}
		for _, mob in mobs do
			enemies[mob.id] = { id = mob.id, genres = mob.genres, mob = true }
		end
		registry = TagRegistry.build(require(shared.TagData), { enemy = enemies })
	end
	return registry.has("enemy", family, tag)
end

-- The objective function QuestService registers for "eliminate": progress one event adds.
function Eliminate.progress(c: any, event: any): number
	if type(c) ~= "table" or type(event) ~= "table" or c.kind ~= Eliminate.Kind then
		return 0
	end
	local t = c.target or {}
	if c.variant == "killer_knockout" then
		return if event.kind == "killer_knockout" and event.killer == t.killer then 1 else 0
	end
	if event.kind ~= "mob_kill" then
		return 0
	end
	if c.variant == "mob_any" or (c.variant == "mob_family" and event.family == t.family) then
		return if t.tag == nil or matchesTag(event.family, t.tag) then 1 else 0
	end
	return 0
end

-- Who gets the event: the top damage dealer among the players still in the raid (ties to the
-- lowest user id), or nil when nobody present damaged it. One report per kill is enough: the
-- report shares progress with every squad member who holds the contract.
function Eliminate.creditedUserId(damageByUserId: any, present: { [number]: boolean }): number?
	if type(damageByUserId) ~= "table" then
		return nil
	end
	local best: number?, most = nil, 0
	for userId, damage in damageByUserId do
		if
			type(userId) == "number"
			and present[userId]
			and type(damage) == "number"
			and damage > 0
			and (damage > most or (damage == most and best ~= nil and userId < best))
		then
			best, most = userId, damage
		end
	end
	return best
end

-- Each kill and each knockout counts once per raid, whatever fires twice: a ledger of keys.
function Eliminate.newLedger(): { [string]: boolean }
	return {}
end

function Eliminate.firstTime(ledger: { [string]: boolean }, key: string): boolean
	if ledger[key] then
		return false
	end
	ledger[key] = true
	return true
end

-- A killed mob as an event, the ledger key and the credited user (nil: nothing to report).
-- A respawned mob is a new mob with a new uid, so it counts again only when killed again.
function Eliminate.mobKill(mob: any, present: { [number]: boolean }): (any, string?, number?)
	if type(mob) ~= "table" or type(mob.uid) ~= "number" or type(mob.data) ~= "table" then
		return nil, nil, nil
	end
	local who = Eliminate.creditedUserId(mob.damageByUserId, present)
	if not who then
		return nil, nil, nil
	end
	return { kind = "mob_kill", family = mob.data.id, uid = mob.uid }, `mob:{mob.uid}`, who
end

-- A KillerAI life event as a knockout event (only "knockout" and "finished" bars, never a
-- spawn-camped one), the ledger key (one per killer bar) and the credited user.
function Eliminate.knockout(life: any, present: { [number]: boolean }): (any, string?, number?)
	if
		type(life) ~= "table"
		or (life.kind ~= "knockout" and life.kind ~= "finished")
		or life.camped == true
		or type(life.killerUid) ~= "number"
		or type(life.barIndex) ~= "number"
	then
		return nil, nil, nil
	end
	local who = Eliminate.creditedUserId(life.damageByUserId, present)
	if not who then
		return nil, nil, nil
	end
	local key = `ko:{life.killerUid}:{life.barIndex}`
	return { kind = "killer_knockout", killer = life.killerId, uid = life.killerUid, bar = life.barIndex }, key, who
end

return Eliminate
