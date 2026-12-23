--!strict
-- Server-side knockout payouts and final-death loot. Books are raid-scoped and never saved;
-- only pending knockout coins/CP are copied into the profile's checkpoint record.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local KillerKnockout = require(Shared:WaitForChild("KillerKnockout"))
local LootTables = require(Shared:WaitForChild("LootTables"))
local LootSpawner = require(script.Parent.LootSpawner)
local AntiCheat = require(script.Parent.AntiCheat)

local KillerLoot = {}

-- OT-196: the reward taper (RewardTaper), looked up by name; nil where there is none (the
-- offline test harnesses give this module no such sibling), and then nothing is tapered.
local requireByName: (any) -> any = require :: any
local function rewardTaper(): any?
	local ok, module = pcall(function()
		return (script.Parent :: any).RewardTaper
	end)
	return if ok and module then requireByName(module) else nil
end
local book = KillerKnockout.newBook()
local rng = Random.new()

local function eligible(ctx: any): { [number]: boolean }
	local out = {}
	for _, player in ctx.players() do
		local r = ctx.raider(player)
		if r and r.state == "alive" then
			out[player.UserId] = true
		end
	end
	return out
end

local function genreFor(mapId: string): string
	return if mapId == "dust_creek" then "western" else "horror"
end

local function lootTableFor(mapId: string): any
	return LootTables[if mapId == "dust_creek" then "killer_dust_creek" else `killer_{mapId}`]
end

function KillerLoot.beginRaid()
	book = KillerKnockout.newBook()
end

function KillerLoot.onLifeEvent(event: any, ctx: any)
	if event.kind == "knockout" then
		if event.camped then
			return
		end
		local canPay = {}
		for _, player in ctx.players() do
			local r = ctx.raider(player)
			if
				r
				and r.state == "alive"
				and KillerKnockout.mayPayKnockout(book, event, player.UserId, Config.Knockout)
			then
				canPay[player.UserId] = true
			end
		end
		local shares = KillerKnockout.splitPot(
			event.damageByUserId,
			canPay,
			Config.Knockout.KnockoutCoins,
			Config.Knockout.KnockoutCp,
			nil,
			Config.Knockout
		)
		for userId, share in shares do
			local player = ctx.playerByUserId(userId)
			local r = player and ctx.raider(player)
			local profile = player and ctx.profile(player)
			if player and r and profile then
				r.pendingCoins = (r.pendingCoins or 0) + share.coins
				r.pendingCp = (r.pendingCp or 0) + share.cp
				r.pendingFaction = genreFor(ctx.mapId)
				if profile.raid then
					profile.raid.pendingCoins = r.pendingCoins
					profile.raid.pendingCp = r.pendingCp
					profile.raid.pendingFaction = r.pendingFaction
				end
				KillerKnockout.notePayout(book, event, userId, share.coins, share.cp, Config.Knockout)
				ctx.message(player, `Knockout reward: +{share.coins} Credits and +{share.cp} CP on extract.`)
			end
		end
		return
	end
	if event.kind ~= "finished" or event.camped then
		return
	end
	local eligiblePlayers = eligible(ctx)
	local tableForMap = lootTableFor(ctx.mapId)
	if not tableForMap then
		return
	end
	local top = KillerKnockout.topDamager(event.totalDamageByUserId, eligiblePlayers)
	for userId in pairs(eligiblePlayers) do
		if KillerKnockout.mayGrantFinalLoot(book, event, userId, Config.Knockout) then
			local itemId = KillerKnockout.rollFinalLoot(tableForMap, userId == top, function()
				return rng:NextNumber()
			end, Config.Knockout)
			local player = if itemId then ctx.playerByUserId(userId) else nil
			local taper = if player then rewardTaper() else nil
			if
				taper
				and not taper.keep(taper.forPlayer(player, event.position), function()
					return rng:NextNumber()
				end)
			then
				-- OT-196: an outgrown player's finish loot is kept with chance taper (enemy_levels.md
				-- 6.2); the grant is still booked so it is never rolled twice
				KillerKnockout.noteFinalLoot(book, event, userId)
				player = nil
			end
			if itemId then
				if player then
					local options = { ownerUserId = userId, lifetime = Config.Knockout.PickupLifetime }
					if LootSpawner.isWeapon(itemId) then
						-- a weapon (the Ritual Dagger) is a "killer" instance roll: level
						-- lootLevel + 10 .. + 20 and the killer rarity upgrades (OT-069), not a
						-- plain level-1 catalog weapon
						LootSpawner.dropRolledWeapon(
							itemId,
							"killer",
							ctx.mapId,
							ctx.lootLevel,
							event.position,
							ctx.onPickup,
							options
						)
					else
						LootSpawner.createPickup(itemId, 1, event.position, ctx.onPickup, options)
					end
					KillerKnockout.noteFinalLoot(book, event, userId)
				end
			end
		end
	end
	if event.lastHit and KillerKnockout.shouldFlagFarm(book, event.lastHit.UserId, Config.Knockout) then
		AntiCheat.flag(event.lastHit, "killer_farm", ctx.mapId)
	end
end

return KillerLoot
