--!strict
-- Pure boss tier rules (spec 06 section 8; bosses.md sections 2, 3, 4 and 6).
-- Spec 06 section 8 and the task listing agree on every number below, so there
-- is no difference to note. No Roblox API and nothing live calls this yet.
--
-- Unknown boss ids return nil from `tierOf`. Unknown tier strings return nil
-- from `knockdownsToFinish` and `revivals`, nil from `respawnSeconds`, and
-- the safe default 1 from `squadHealthMultiplier`, so a caller that ignores
-- a nil can keep its current behaviour. Internal ids never change: a quest
-- boss is a variant flag on an existing id, never a new id.

local BossTiers = {}

export type Tier = "elite" | "boss" | "quest_boss" | "region_boss" | "mob"

BossTiers.EliteHealthThreshold = 750
BossTiers.EliteRespawnSeconds = 300
BossTiers.SquadHealthPerExtra = 0.10
BossTiers.MinSquadSize = 1
BossTiers.MaxSquadSize = 4

-- Tier of each boss id (bosses.md section 2). A quest boss is not listed
-- here: it is a variant of one of these ids, selected by the flag in
-- `tierOf`, and it does not change the id.
local TierById: { [string]: Tier } = {
	killer_doll = "elite",
	carnival_clown = "elite",
	butcher = "elite",
	phantom_bride = "elite",
	shade = "elite",
	jack_in_the_box = "elite",
	husk_foreman = "elite",
	oathbound_guardian = "elite",
	runebound_sorcerer = "boss",
	hound_handler = "boss",
	windup_mayor = "boss",
	masked_slasher = "region_boss",
	thornmother = "region_boss",
	trapper = "region_boss",
	hollow_knight = "region_boss",
	wyvern = "region_boss",
	warden = "region_boss",
}

BossTiers.TierById = table.freeze(TierById)

-- The tier for a boss id, or the quest-boss tier when `isQuestBoss` is true.
-- The id itself is never changed. Unknown ids return nil, quest flag included.
function BossTiers.tierOf(id: string, isQuestBoss: boolean?): Tier?
	local base: Tier? = TierById[id]
	if base == nil then
		return nil
	end
	if isQuestBoss == true then
		return "quest_boss"
	end
	return base
end

-- Knockdowns needed to finish a boss of this tier. Elites fall on the 1st
-- knockdown at 750 base health or less and on the 2nd at 751 or more, using
-- base health, not levelled health. Mobs fall on the 1st. Unknown tiers
-- return nil.
function BossTiers.knockdownsToFinish(tier: Tier, baseHealth: number): number?
	if tier == "elite" then
		return if baseHealth <= BossTiers.EliteHealthThreshold then 1 else 2
	elseif tier == "boss" then
		return 2
	elseif tier == "quest_boss" then
		return 3
	elseif tier == "region_boss" then
		return 4
	elseif tier == "mob" then
		return 1
	end
	return nil
end

-- Revivals after a knockdown: one fewer than the knockdowns to finish for
-- the boss tiers, and none for elites or mobs. Unknown tiers return nil.
function BossTiers.revivals(tier: Tier): number?
	if tier == "elite" or tier == "mob" then
		return 0
	elseif tier == "boss" then
		return 1
	elseif tier == "quest_boss" then
		return 2
	elseif tier == "region_boss" then
		return 3
	end
	return nil
end

-- Seconds until respawn after the final death, or nil when the boss stays
-- dead for the rest of the raid. Only elites respawn, after 5 minutes.
function BossTiers.respawnSeconds(tier: Tier): number?
	if tier == "elite" then
		return BossTiers.EliteRespawnSeconds
	end
	return nil
end

-- Health multiplier for the squad size. Elites, mobs and unknown tiers get
-- 1. The other tiers get +10% per extra squad member (D381). Squad size is
-- clamped to 1 to 4, so out-of-range sizes use the nearest end.
function BossTiers.squadHealthMultiplier(tier: Tier, squadSize: number): number
	if tier ~= "boss" and tier ~= "quest_boss" and tier ~= "region_boss" then
		return 1
	end
	if squadSize ~= squadSize then
		return 1
	end
	local clamped = math.clamp(squadSize, BossTiers.MinSquadSize, BossTiers.MaxSquadSize)
	return 1 + BossTiers.SquadHealthPerExtra * (clamped - 1)
end

return table.freeze(BossTiers)
