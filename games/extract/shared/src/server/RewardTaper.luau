--!strict
-- The reward taper above a region's band (OT-196, docs/enemy_levels.md section 6.2). A player
-- more than 2 levels above the band's max of the region they earn in gets
-- taper(d) = clamp(1 - 0.06 * (d - 2), 0.25, 1) of the rewards: about half at 10 levels above,
-- a quarter from 15. It is per player: each player has their own d, so a high-level squad mate
-- never changes anyone else's rewards.
--
-- What it multiplies (all server-side):
--   * XP from extracted value (RaidManager, at extraction, by the extraction region's band);
--   * loot rolls the player searches, and mob drops and killer finish loot credited to them:
--     the roll's empty weight is raised so the expected value is taper of normal; the number
--     of rolls never changes and nothing is ever added (lootTable, keep);
--   * contract coins, CP and components, by the contract's band (contract); gear and
--     blueprint contracts are not offered more than 14 levels above it (offerAllowed).
-- Never tapered: item values, salvage yields, faction CP thresholds, costs.
--
-- The rules are pure (Lune tests load this file bare); forPlayer reads the player's profile and
-- the running raid's manifest and is only called in the game.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local EnemyLevel = require(Shared:WaitForChild("EnemyLevel"))
local LevelBands = require(Shared:WaitForChild("LevelBands"))
local ManifestSchema = require(Shared:WaitForChild("ManifestSchema"))

local RewardTaper = {}

export type Band = LevelBands.Band

RewardTaper.GearOfferGap = 14 -- gear and blueprint contracts: not offered past d = 14

local function validLevel(level: any): boolean
	return type(level) == "number" and level == level and level >= 1 and level < math.huge
end

-- The taper for a player at `level` in `band` (1 for no level or no band).
function RewardTaper.factor(level: number?, band: Band?): number
	if not validLevel(level) or band == nil then
		return 1
	end
	return EnemyLevel.taper(math.floor(level :: number) - band.max)
end

-- The taper as a whole percent, for analytics (25 to 100).
function RewardTaper.percent(t: number): number
	return math.clamp(math.floor(t * 100 + 0.5), 25, 100)
end

-- The band of a region of a map (the map's default region when `regionId` is nil or unknown);
-- a region without a tier or band is a starter region (tier 1), as in EnemyLevelService.
function RewardTaper.regionBand(manifest: any, regionId: string?): Band
	local list = ManifestSchema.regions(manifest)
	local id = regionId or ManifestSchema.resolveRegion(manifest, nil)
	local region = list[1]
	for _, r in list do
		if r.id == id then
			region = r
			break
		end
	end
	return LevelBands.regionBand(region) or (LevelBands.bandFor(1) :: Band)
end

-- The band of the region whose footprint holds the point (x, z), else the default region's.
function RewardTaper.bandAt(manifest: any, x: number, z: number): Band
	for _, r in ManifestSchema.regions(manifest) do
		local o, s = r.origin, r.size
		if type(o) == "table" and type(s) == "table" then
			if math.abs(x - o[1]) <= s[1] / 2 and math.abs(z - o[3]) <= s[2] / 2 then
				return RewardTaper.regionBand(manifest, r.id)
			end
		end
	end
	return RewardTaper.regionBand(manifest, nil)
end

-- A loot table whose expected value is `t` of the original: the empty ("nothing") weight is
-- raised (an empty entry is added if there is none) so the chance of any item becomes t times
-- what it was. Counts, items and the number of rolls never change. t >= 1 returns the table.
function RewardTaper.lootTable(lootTable: any, t: number): any
	if t >= 1 or type(lootTable) ~= "table" or type(lootTable.entries) ~= "table" then
		return lootTable
	end
	local items, empty = 0, 0
	for _, e in lootTable.entries do
		if e.weight > 0 then
			if e.item then
				items += e.weight
			else
				empty += e.weight
			end
		end
	end
	if items <= 0 then
		return lootTable
	end
	-- items / (items + E') = t * items / (items + empty)  =>  E' = (items + empty) / t - items
	local newEmpty = (items + empty) / math.max(t, 0.01) - items
	local out = table.clone(lootTable)
	out.entries = {}
	local placed = false
	for _, e in lootTable.entries do
		if not e.item and not placed then
			local c = table.clone(e)
			c.weight = newEmpty
			table.insert(out.entries, c)
			placed = true
		elseif e.item then
			table.insert(out.entries, e)
		end
	end
	if not placed then
		table.insert(out.entries, { weight = newEmpty })
	end
	return out
end

-- A single-item grant (killer finish loot) kept with chance t: its empty weight raised the same
-- way. `rng` returns [0, 1).
function RewardTaper.keep(t: number, rng: () -> number): boolean
	return t >= 1 or rng() < t
end

-- XP from extracted value at taper t (whole points, never negative).
function RewardTaper.xp(value: number, t: number): number
	if t >= 1 then
		return value
	end
	return math.max(0, math.floor(value * t + 0.5))
end

local function isGear(item: any): boolean
	return item ~= nil and (item.category == "weapon" or item.category == "blueprint")
end

-- The band a contract pays by: its own `levelBand` ({ min, max }) when it has one, else the
-- band of the highest-tier map it can be done on (a contract scoped by genre counts every map
-- of that genre). `mapList` is MapList (an array of map entries).
function RewardTaper.contractBand(c: any, mapList: any): Band
	local own = c.levelBand
	if type(own) == "table" and type(own[1]) == "number" and type(own[2]) == "number" then
		return { min = own[1], max = own[2] }
	end
	local tier = 1
	local scope = c.scope or {}
	for _, m in mapList do
		local inScope = if scope.maps then table.find(scope.maps, m.id) ~= nil else m.genre == scope.genre
		if inScope and type(m.tier) == "number" then
			tier = math.max(tier, m.tier)
		end
	end
	return LevelBands.bandFor(tier) or (LevelBands.bandFor(1) :: Band)
end

-- A copy of contract `c` paying `t` of its coins, CP and components (whole numbers, rounded).
-- Gear, blueprints and other items are paid in full. t >= 1 returns the contract itself.
function RewardTaper.contract(c: any, t: number, itemDb: any): any
	if t >= 1 then
		return c
	end
	local r = c.reward or {}
	local reward = table.clone(r)
	local function scale(n: number?): number?
		return if type(n) == "number" then math.floor(n * t + 0.5) else n
	end
	reward.coins = scale(r.coins)
	reward.cp = scale(r.cp)
	if r.items then
		local items = {}
		for _, it in r.items do
			local item = itemDb.get(it.id)
			if item and item.category == "component" then
				local n = math.floor(it.count * t + 0.5)
				if n > 0 then
					table.insert(items, { id = it.id, count = n })
				end
			else
				table.insert(items, it)
			end
		end
		reward.items = items
	end
	local out = table.clone(c)
	out.reward = reward
	return out
end

-- Is a contract offered to a player at `level`? A contract paying gear or a blueprint is not
-- offered more than GearOfferGap levels above its band.
function RewardTaper.offerAllowed(c: any, level: number?, band: Band, itemDb: any): boolean
	if not validLevel(level) or (level :: number) - band.max <= RewardTaper.GearOfferGap then
		return true
	end
	for _, it in (c.reward and c.reward.items or {}) :: { any } do
		if isGear(itemDb.get(it.id)) then
			return false
		end
	end
	return true
end

-- In the game: the taper for `player` earning at `position` in the running raid (the region
-- under that point), or at the raid's default region when `position` is nil. 1 when there is
-- no raid or no profile.
function RewardTaper.forPlayer(player: Player, position: Vector3?): number
	local server = script.Parent
	local ok, levels = pcall(require, server:FindFirstChild("EnemyLevelService") :: any)
	local raid = ok and levels and levels.current()
	if not raid then
		return 1
	end
	local ProfileStore = require(server:WaitForChild("ProfileStore")) :: any
	local Stash = require(Shared:WaitForChild("Stash")) :: any
	local profile = ProfileStore.get(player)
	if not profile then
		return 1
	end
	local band = if position
		then RewardTaper.bandAt(raid.manifest, position.X, position.Z)
		else RewardTaper.regionBand(raid.manifest, nil)
	return RewardTaper.factor(Stash.level(profile.xp), band)
end

return RewardTaper
