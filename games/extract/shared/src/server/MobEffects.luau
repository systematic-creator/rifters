--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Inventory = require(Shared:WaitForChild("Inventory"))
local ItemDb = require(Shared:WaitForChild("ItemDb"))
local MobRules = require(Shared:WaitForChild("MobRules"))

local AntiCheat = require(script.Parent.AntiCheat)
local Flashlight = require(script.Parent.Flashlight)
local Movement = require(script.Parent.Movement)
local Zones = require(script.Parent.Zones)

local MobEffects = {}
-- When each player's latest mob slow ends (os.clock). Movement owns WalkSpeed and rewrites it
-- every 0.1 s, so a slow goes through Movement.slow like trap and killer slows: the factor
-- drops on expiry and the base walk or sprint speed comes back exactly. Movement.reset (death,
-- extract) also lifts it.
local slows: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any

function MobEffects.slow(player: Player, factor: number, seconds: number)
	local humanoid = Zones.humanoidOf(player)
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	local safeSeconds = math.clamp(seconds, 0, 2)
	Movement.slow(player, math.clamp(factor, 0.3, 0.8), safeSeconds)
	slows[player] = math.max(slows[player] or -math.huge, os.clock() + safeSeconds)
end

function MobEffects.slowedUntil(player: Player): number?
	return slows[player]
end

-- Forgets a player's mob effects (death, extraction, raid end); MobRuntime calls it.
function MobEffects.clear(player: Player)
	slows[player] = nil
end

function MobEffects.knockback(player: Player, direction: Vector3, studs: number)
	local character = player.Character
	local root = Zones.rootOf(player)
	if not character or not root or direction.Magnitude <= 0.01 then
		return
	end
	local flat = Vector3.new(direction.X, 0, direction.Z)
	if flat.Magnitude <= 0.01 then
		return
	end
	AntiCheat.allowTeleport(player)
	character:PivotTo(character:GetPivot() + flat.Unit * math.clamp(studs, 0, 14))
end

function MobEffects.drainBattery(player: Player, seconds: number)
	Flashlight.drain(player, math.clamp(seconds, 0, 30))
end

function MobEffects.steal(player: Player, mob: any, ctx: any): string?
	if not ctx or not ctx.inv or (ctx.stealsSoFar or 0) >= Config.Mobs.StealCapPerRaid then
		return nil
	end
	local equipped = if ctx.equipped then ctx.equipped(player) else nil
	local ids: { string } = {}
	for id, count in ctx.inv.items do
		if count > 0 and MobRules.stealEligible(id, ItemDb, equipped, ctx.stealsSoFar or 0, Config.Mobs) then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	local itemId = ids[1]
	if not itemId or not Inventory.remove(ctx.inv, itemId, 1) then
		return nil
	end
	ctx.stealsSoFar = (ctx.stealsSoFar or 0) + 1
	mob.carriedItem = itemId
	if ctx.sendInventory then
		ctx.sendInventory(player)
	end
	return itemId
end

return MobEffects
