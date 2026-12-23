--!strict
-- Server side of mob loot (OT-050, docs/mobs.md "Drops" and "Anti-farm rules"). Every decision
-- is a pure function in MobCredit/MobRules (tested in Lune); this module only keeps the
-- per-raid books, creates pickups and sends messages. Nothing here is saved.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local ItemDb = require(Shared:WaitForChild("ItemDb"))
local MobCredit = require(Shared:WaitForChild("MobCredit"))

local AntiCheat = require(script.Parent.AntiCheat)
local LootSpawner = require(script.Parent.LootSpawner)
local Remotes = require(script.Parent.Remotes)

local MobLoot = {}

-- OT-196: the reward taper (RewardTaper), looked up by name; nil where there is none (the
-- offline test harnesses give this module no such sibling), and then nothing is tapered.
local requireByName: (any) -> any = require :: any
local function rewardTaper(): any?
	local ok, module = pcall(function()
		return (script.Parent :: any).RewardTaper
	end)
	return if ok and module then requireByName(module) else nil
end

-- OT-296: SkillXp (the skill XP hook), looked up on first use and started once; nil where a
-- harness gives this module no such sibling, and then no skill XP is awarded.
local skillXpModule: any = nil
local function skillXp(): any?
	if skillXpModule == nil then
		local ok, module = pcall(function()
			local m = requireByName((script.Parent :: any).SkillXp)
			m.start()
			return m
		end)
		skillXpModule = if ok and type(module) == "table" then module else false
	end
	return skillXpModule or nil
end

-- OT-195: EnemyLevel (the loot tier) and LootLayers (the tier pool), looked up when a mob dies;
-- nil where a harness gives this module neither, and then every mob drops its tier-1 pool.
local function levelModules(): (any?, any?)
	local ok, a, b = pcall(function()
		return requireByName(Shared:WaitForChild("EnemyLevel")), requireByName(Shared:WaitForChild("LootLayers"))
	end)
	if ok then
		return a, b
	end
	return nil, nil
end

-- OT-287: RiftEscalation (the rarity bonus), looked up when a mob dies; nil where a harness
-- gives this module none, and then no table is shifted.
local function escalationModule(): any?
	local ok, module = pcall(function()
		return requireByName(Shared:WaitForChild("RiftEscalation"))
	end)
	return if ok then module else nil
end

export type Env = {
	players: () -> { Player }, -- players still in the raid (a kill is credited only to one of them)
	onPickup: (Player, BasePart) -> (), -- RaidManager's pickup handler
	onSteal: (Player, any) -> (), -- RaidManager logs the `mob_steal` analytics event
}

local env: Env? = nil
local rng = Random.new()
local books: { [Player]: MobCredit.Book } = setmetatable({}, { __mode = "k" }) :: any
local carried: { [number]: { drop: MobCredit.Drop, victim: Player } } = {} -- by mob uid
local escalationTier = 0 -- OT-287: the raid's Rift Escalation tier (0 before the timer runs out)

function MobLoot.start(newEnv: Env)
	env = newEnv
	books = setmetatable({}, { __mode = "k" }) :: any
	carried = {}
	escalationTier = 0
end

function MobLoot.stop()
	env = nil
	books = setmetatable({}, { __mode = "k" }) :: any
	carried = {}
	escalationTier = 0
end

-- OT-287: the Rift Escalation tier (RaidManager sets it as each tier starts). From then on every
-- mob drop table is shifted toward rarer items (RiftEscalation.lootTable): how often a mob drops
-- something, the drop chance, MobCredit's per-raid caps and the reward taper are unchanged.
function MobLoot.setEscalation(tier: number)
	escalationTier = if type(tier) == "number" and tier == tier then math.max(0, math.floor(tier)) else 0
end

-- A player's books start empty with their raid (nothing carries between raids).
function MobLoot.beginRaid(player: Player)
	books[player] = MobCredit.newBook()
end

local function book(player: Player): MobCredit.Book
	local b = books[player]
	if not b then
		b = MobCredit.newBook()
		books[player] = b
	end
	return b
end

-- A thief mob took `itemId` from `victim`. Returns false when the victim has already been
-- robbed StealCapPerRaid times (the behavior must then take nothing). The item is dropped
-- when the thief dies; an escaped thief keeps it (it is gone with the despawn).
function MobLoot.noteSteal(mob: any, victim: Player, itemId: string, count: number): boolean
	if not env or not MobCredit.recordSteal(book(victim), Config.Mobs) then
		return false
	end
	carried[mob.uid] = { drop = { item = itemId, count = count }, victim = victim }
	env.onSteal(victim, mob)
	return true
end

-- Items mobs have stolen from `player` this raid (MobEffects.steal checks the per-raid cap).
function MobLoot.stealsSoFar(player: Player): number
	local b = books[player]
	return if b then b.steals else 0
end

local function drop(items: { MobCredit.Drop }, at: Vector3, ownerUserId: number?, first: number)
	local e = env :: Env
	for i, d in items do
		local offset = Vector3.new((first + i - 2) * 1.6, 0.6, 0)
		LootSpawner.createPickup(
			d.item,
			d.count,
			at + offset,
			e.onPickup,
			{ ownerUserId = ownerUserId, lifetime = Config.Mobs.PickupLifetime }
		)
	end
end

-- Called once when a player's hit kills a mob. Returns the player credited (the top damage
-- dealer still in the raid), or nil when nobody is.
function MobLoot.onKill(mob: any): Player?
	local e = env
	if not e then
		return nil
	end
	local present: { [number]: Player } = {}
	local eligible: { [number]: boolean } = {}
	for _, player in e.players() do
		present[player.UserId] = player
		eligible[player.UserId] = true
	end
	local owner = present[MobCredit.topDamager(mob.damageByUserId, eligible) or 0]
	local thief = MobCredit.takeCarried(carried, mob.uid) -- the item comes back exactly once
	local at = mob.root.Position
	local count = 0
	if thief then
		-- the victim has the first claim on their own item
		drop({ thief.drop }, at, thief.victim.UserId, 1)
		count = 1
	end
	if not owner then
		return nil
	end
	local data = mob.data
	-- OT-195 (enemy_levels.md section 5): the mob's loot tier from its level picks the tier rows
	-- and scales the pool's value by 1 + 0.08 * (t - 1) in components and general items. An
	-- unlevelled mob (no raid roll) and loot tier 1 drop exactly the tier-1 pool.
	local level = if mob.model then mob.model:GetAttribute("ex_level") else nil
	local EnemyLevel, LootLayers = levelModules()
	if EnemyLevel and LootLayers and type(data.loot) == "table" and type(data.loot.table) == "table" then
		local tier = if type(level) == "number" then EnemyLevel.lootTier(level) else 1
		local pool = LootLayers.levelTable(data.loot.table, tier)
		if pool ~= data.loot.table then
			data = table.clone(data)
			data.loot = table.clone(data.loot)
			data.loot.table = pool
		end
	end
	local escalation = if escalationTier > 0 then escalationModule() else nil
	if escalation and type(data.loot) == "table" and type(data.loot.table) == "table" then
		local shifted = escalation.lootTable(data.loot.table, escalationTier, ItemDb)
		if shifted ~= data.loot.table then
			data = table.clone(data)
			data.loot = table.clone(data.loot)
			data.loot.table = shifted
		end
	end
	local taper = rewardTaper()
	if taper and type(data.loot) == "table" then
		-- OT-196: the credited player's taper; the drop chance and caps are unchanged, the table's
		-- empty weight rises so the expected drop is taper of normal (enemy_levels.md 6.2)
		local t = taper.forPlayer(owner, at)
		if t < 1 then
			data = table.clone(data)
			data.loot = table.clone(data.loot)
			data.loot.table = taper.lootTable(data.loot.table, t)
		end
	end
	local outcome = MobCredit.resolveKill(book(owner), data, os.clock() - mob.spawnedAt, ItemDb, function()
		return rng:NextNumber()
	end, Config.Mobs)
	if outcome.farmFlag then
		AntiCheat.flag(owner, "mob_farm", `{book(owner).kills} mob kills in one raid`)
	else
		-- OT-296: a credited kill raises Combat (never for a kill the farm check flags)
		local xp = skillXp()
		if xp then
			xp.award(owner, "combat", xp.awards().kill, "kill")
		end
	end
	if #outcome.drops > 0 then
		drop(outcome.drops, at, owner.UserId, count + 1)
	elseif outcome.capped then
		Remotes.fire("Message", owner, MobCredit.CAPPED_MESSAGE)
	end
	return owner
end

return MobLoot
