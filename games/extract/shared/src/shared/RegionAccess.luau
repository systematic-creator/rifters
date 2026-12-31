--!strict
-- Squad region access for Rifters (spec 08 section 4.1, D291, D215, D301, D167, D217, D383).
-- Pure: no Roblox services, no requires and no side effects, so offline tests drive it and a
-- later server caller can wire it at launch and at border crossings. Nothing requires it yet.
--
-- The caller supplies each member's own unlock state for the region. That state counts only
-- when the member claimed the finale of their own main questline for it (D217); a visit never
-- grants an unlock by itself, and there is no grandfathered or existing-player access: when
-- the region locks turn on they apply to everyone the same way (D383), so a member whose own
-- finale is unclaimed is locked even in Forest Cabin or Rust Junction.
--
-- Rules:
--   * The first region of a released Realm is always allowed (D167).
--   * Before parties ship, every squad member needs access (D291).
--   * Once parties ship, only the squad leader needs access (D215). A member without access
--     who enters under the leader is carried: they earn quest progress but no region unlock
--     (D301), and if the leader leaves they may finish the raid, with no kick.
local RegionAccess = {}

export type Result = {
	allowed: boolean,
	-- "allowed", "no_squad", "leader_not_in_squad", "leader_missing_access" or
	-- "members_missing_access"
	reason: string,
	leaderHasAccess: boolean,
	-- Every member without access for the region, in squad order (empty when allowed
	-- through the first-region rule, which grants access to everyone).
	missing: { number },
	-- Members without access who may enter under the leader once parties ship, in squad
	-- order. Empty before parties, and empty when the squad may not enter.
	carried: { number },
	-- True when at least one member is carried. A carried member never gains an unlock
	-- from the visit (see visitGrantsUnlock).
	carriesMembers: boolean,
	-- When true, carried members may finish the raid if the leader leaves (no kick).
	carriedMayFinishIfLeaderLeaves: boolean,
}

export type LeaderLeft = {
	-- Whether the remaining members may finish the raid (true when the squad was allowed).
	mayFinish: boolean,
	-- Members removed because the leader left. Always empty: nobody is kicked.
	kicked: { number },
	carriedMayFinish: boolean,
}

local function hasAccess(unlocked: { [number]: boolean }, memberId: number, isFirstReleasedRegion: boolean): boolean
	if isFirstReleasedRegion then
		return true
	end
	return unlocked[memberId] == true
end

-- May this squad enter the region, and which members lack access?
-- `members` is the squad in order, `unlocked` maps member id to their own unlock state for
-- the region, `leaderId` is the squad leader, `partiesEnabled` says whether parties have
-- shipped, and `isFirstReleasedRegion` is true only for the first region of a released Realm.
function RegionAccess.check(
	members: { number },
	unlocked: { [number]: boolean },
	leaderId: number,
	partiesEnabled: boolean,
	isFirstReleasedRegion: boolean
): Result
	local missing: { number } = {}
	local seen: { [number]: boolean } = {}
	local leaderInSquad = false
	for _, memberId in members do
		if memberId == leaderId then
			leaderInSquad = true
		end
		if not seen[memberId] then
			seen[memberId] = true
			if not hasAccess(unlocked, memberId, isFirstReleasedRegion) then
				table.insert(missing, memberId)
			end
		end
	end
	local leaderHasAccess = leaderInSquad and hasAccess(unlocked, leaderId, isFirstReleasedRegion)

	if #members == 0 then
		return {
			allowed = false,
			reason = "no_squad",
			leaderHasAccess = false,
			missing = missing,
			carried = {},
			carriesMembers = false,
			carriedMayFinishIfLeaderLeaves = false,
		}
	end
	if not leaderInSquad then
		return {
			allowed = false,
			reason = "leader_not_in_squad",
			leaderHasAccess = false,
			missing = missing,
			carried = {},
			carriesMembers = false,
			carriedMayFinishIfLeaderLeaves = false,
		}
	end

	if not partiesEnabled then
		if #missing > 0 then
			return {
				allowed = false,
				reason = "members_missing_access",
				leaderHasAccess = leaderHasAccess,
				missing = missing,
				carried = {},
				carriesMembers = false,
				carriedMayFinishIfLeaderLeaves = false,
			}
		end
		return {
			allowed = true,
			reason = "allowed",
			leaderHasAccess = leaderHasAccess,
			missing = missing,
			carried = {},
			carriesMembers = false,
			carriedMayFinishIfLeaderLeaves = false,
		}
	end

	if not leaderHasAccess then
		return {
			allowed = false,
			reason = "leader_missing_access",
			leaderHasAccess = false,
			missing = missing,
			carried = {},
			carriesMembers = false,
			carriedMayFinishIfLeaderLeaves = false,
		}
	end

	local carried: { number } = {}
	for _, memberId in missing do
		if memberId ~= leaderId then
			table.insert(carried, memberId)
		end
	end
	return {
		allowed = true,
		reason = "allowed",
		leaderHasAccess = true,
		missing = missing,
		carried = carried,
		carriesMembers = #carried > 0,
		carriedMayFinishIfLeaderLeaves = #carried > 0,
	}
end

-- Is this member being carried into the region under the leader's access?
function RegionAccess.isCarried(result: Result, memberId: number): boolean
	return table.find(result.carried, memberId) ~= nil
end

-- Does entering the region this way grant this member a region unlock? Never: a carried
-- member earns quest progress but no unlock (D301), and even a member with their own access
-- gains nothing new from the visit. A region opens only when that player claims the finale
-- of their own main questline (D217).
function RegionAccess.visitGrantsUnlock(result: Result, memberId: number): boolean
	if RegionAccess.isCarried(result, memberId) then
		return false
	end
	return false
end

-- The leader left mid-raid. Carried members may finish the raid and nobody is kicked (D301);
-- members with their own access finish as normal.
function RegionAccess.leaderLeft(result: Result): LeaderLeft
	return {
		mayFinish = result.allowed,
		kicked = {},
		carriedMayFinish = result.allowed and result.carriedMayFinishIfLeaderLeaves,
	}
end

return table.freeze(RegionAccess)
