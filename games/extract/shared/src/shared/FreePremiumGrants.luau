--!strict
-- Free weekly boosters and the free monthly cosmetic (spec 11 section 6, D240, D369, D388).
-- Pure claim state and eligibility rules: no profile, UI, MarketplaceService or DataStore.
-- Nothing live calls this module yet; the hub Free Rewards tab wires it later.
--
-- Every player may claim by hand:
--   * 1 free Tier I XP booster per UTC week (Monday 00:00 UTC reset),
--   * 1 free Tier I resource booster (bound Cloth) per UTC week,
--   * 1 free cosmetic per UTC calendar month, the next unowned item of a curated free rotation.
-- An unclaimed reward expires at the next reset: missed weeks or months never stack.
-- Every grant is bound to its owner and never pays FP or Credits.
local FreePremiumGrants = {}

-- "xp_booster" | "resource_booster" | "cosmetic"
export type Kind = string

-- The period each reward was last claimed in, or -1 for never. A reward can be claimed
-- when its last claim is not the current period, so at most one claim a period is possible
-- and nothing carries over from a missed period.
export type State = {
	xpWeek: number,
	resourceWeek: number,
	cosmeticMonth: number,
}

export type Grant = {
	kind: Kind,
	key: string, -- a PremiumCatalog key for boosters, a cosmetic id for the cosmetic
	bound: boolean,
	fp: number,
	credits: number,
	period: number,
}

-- "available" | "claimed" | "all_owned" | "no_rotation"
export type CosmeticStatus = string

local KINDS: { Kind } = { "xp_booster", "resource_booster", "cosmetic" }
FreePremiumGrants.Kinds = table.freeze(KINDS)

-- The Tier I catalog keys (PremiumCatalog). The bound Cloth amount of the resource booster
-- belongs to that booster's definition, which ships later; this module only grants the key.
FreePremiumGrants.BoosterKeys = table.freeze({
	xp_booster = "xp_booster_1",
	resource_booster = "resource_booster_1",
})

-- The curated free cosmetic rotation, in grant order. Empty until the owner curates it; the
-- hub passes the approved list. It never draws from paid items at random.
FreePremiumGrants.Rotation = table.freeze({} :: { string })

local DAY = 86400
local WEEK = 7 * DAY
-- 1970-01-01 was a Thursday, so Monday 1970-01-05 00:00 UTC starts week 0.
local MONDAY_OFFSET = 4 * DAY

local function whole(value: any): boolean
	return type(value) == "number" and value == value and value % 1 == 0 and math.abs(value) < 2 ^ 52
end

-- The UTC week (Monday 00:00 UTC start) holding `now`.
function FreePremiumGrants.weekOf(now: number): number
	return math.floor((math.floor(now) - MONDAY_OFFSET) / WEEK)
end

-- The time the week after `week` starts (the next Monday 00:00 UTC).
function FreePremiumGrants.weekEnd(week: number): number
	return (week + 1) * WEEK + MONDAY_OFFSET
end

-- The UTC calendar month holding `now`, as year * 12 + (month - 1).
function FreePremiumGrants.monthOf(now: number): number
	local t = os.date("!*t", math.floor(now)) :: any
	return t.year * 12 + (t.month - 1)
end

-- The time the month after `month` starts (the 1st, 00:00 UTC).
function FreePremiumGrants.monthEnd(month: number): number
	local nextMonth = month + 1
	local year, m = nextMonth // 12, nextMonth % 12 + 1
	-- days from 1970-01-01 to the 1st of that month (proleptic Gregorian calendar)
	local y = if m <= 2 then year - 1 else year
	local era = y // 400
	local yoe = y - era * 400
	local mp = (m + 9) % 12
	local doy = (153 * mp + 2) // 5
	local doe = yoe * 365 + yoe // 4 - yoe // 100 + doy
	return (era * 146097 + doe - 719468) * DAY
end

function FreePremiumGrants.default(): State
	return { xpWeek = -1, resourceWeek = -1, cosmeticMonth = -1 }
end

-- A clean state from saved data. Anything missing or malformed reads as never claimed.
function FreePremiumGrants.sanitize(raw: any): State
	local state = FreePremiumGrants.default()
	if type(raw) ~= "table" then
		return state
	end
	for _, field in { "xpWeek", "resourceWeek", "cosmeticMonth" } do
		local value = raw[field]
		if whole(value) and value >= -1 then
			(state :: any)[field] = value
		end
	end
	return state
end

-- Whether `id` is owned. `owned` may be a set ({ [id] = true }) or a list of ids.
local function isOwned(owned: any, id: string): boolean
	if type(owned) ~= "table" then
		return false
	end
	if owned[id] == true then
		return true
	end
	for _, value in ipairs(owned) do
		if value == id then
			return true
		end
	end
	return false
end

-- The next unowned cosmetic of the rotation in order, or nil. Non-string and empty entries
-- are skipped. Returns the status too: "available", "all_owned" or "no_rotation".
function FreePremiumGrants.nextCosmetic(owned: any, rotation: { string }?): (string?, CosmeticStatus)
	local list = rotation or FreePremiumGrants.Rotation
	local any = false
	for _, id in ipairs(list) do
		if type(id) == "string" and id ~= "" then
			any = true
			if not isOwned(owned, id) then
				return id, "available"
			end
		end
	end
	return nil, if any then "all_owned" else "no_rotation"
end

local function periodOf(kind: Kind, now: number): number
	return if kind == "cosmetic" then FreePremiumGrants.monthOf(now) else FreePremiumGrants.weekOf(now)
end

local function lastClaim(state: State, kind: Kind): number
	if kind == "xp_booster" then
		return state.xpWeek
	elseif kind == "resource_booster" then
		return state.resourceWeek
	end
	return state.cosmeticMonth
end

local function resetsAt(kind: Kind, now: number): number
	return if kind == "cosmetic"
		then FreePremiumGrants.monthEnd(FreePremiumGrants.monthOf(now))
		else FreePremiumGrants.weekEnd(FreePremiumGrants.weekOf(now))
end

local function validKind(kind: any): boolean
	return kind == "xp_booster" or kind == "resource_booster" or kind == "cosmetic"
end

-- Whether a reward is claimed for the current period.
function FreePremiumGrants.claimed(state: State, kind: Kind, now: number): boolean
	return lastClaim(state, kind) == periodOf(kind, now)
end

export type Entry = {
	kind: Kind,
	available: boolean,
	claimed: boolean,
	key: string?,
	status: CosmeticStatus?,
	resetsAt: number,
}

-- What the Free Rewards tab shows at `now`: one entry per reward in Kinds order. The
-- cosmetic entry carries its status and, when one is left, the id it would grant.
function FreePremiumGrants.view(state: State, now: number, owned: any, rotation: { string }?): { Entry }
	local out: { Entry } = {}
	for _, kind in KINDS do
		local done = FreePremiumGrants.claimed(state, kind, now)
		local entry: Entry = {
			kind = kind,
			available = not done,
			claimed = done,
			key = (FreePremiumGrants.BoosterKeys :: any)[kind],
			resetsAt = resetsAt(kind, now),
		}
		if kind == "cosmetic" then
			local id, status = FreePremiumGrants.nextCosmetic(owned, rotation)
			entry.key = if done then nil else id
			entry.status = if done then "claimed" else status
			entry.available = not done and id ~= nil
		end
		table.insert(out, entry)
	end
	return out
end

-- Claims one reward at `now`. Returns ok, then the grant (or the reason it was refused), and
-- the new state; the given state is never changed. Reasons: "unknown_kind", "claimed",
-- "all_owned", "no_rotation".
function FreePremiumGrants.claim(
	state: State,
	kind: any,
	now: number,
	owned: any?,
	rotation: { string }?
): (boolean, any, State)
	local clean = FreePremiumGrants.sanitize(state)
	if not validKind(kind) then
		return false, "unknown_kind", clean
	end
	local k = kind :: Kind
	local period = periodOf(k, now)
	if lastClaim(clean, k) == period then
		return false, "claimed", clean
	end
	local key: string
	if k == "cosmetic" then
		local id, status = FreePremiumGrants.nextCosmetic(owned, rotation)
		if id == nil then
			return false, status, clean
		end
		key = id
	else
		key = (FreePremiumGrants.BoosterKeys :: any)[k]
	end
	local nextState = table.clone(clean)
	if k == "xp_booster" then
		nextState.xpWeek = period
	elseif k == "resource_booster" then
		nextState.resourceWeek = period
	else
		nextState.cosmeticMonth = period
	end
	local grant: Grant = { kind = k, key = key, bound = true, fp = 0, credits = 0, period = period }
	return true, table.freeze(grant), nextState
end

return table.freeze(FreePremiumGrants)
