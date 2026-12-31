--!strict
-- One shared rotation. Callers supply server time, contract templates and player state.
local Rules = {}

export type Template = { id: string, region: string?, kind: string, count: number, warning: string? }
export type Limits = { MaxRewardCoins: number?, MaxRewardCp: number? }
type Range = { min: number, max: number }
type Rewards = { credits: Range, materials: Range, fp: Range }
export type Listing = {
	id: string,
	period: number,
	rarity: string,
	risk: string,
	task: Template,
	rewards: Rewards,
}
export type Board = { period: number, listings: { Listing }, reserves: { Template }, limits: Limits? }

local function range(low: number, high: number, cap: number?): Range
	local ceiling = math.min(high, cap or high)
	return { min = math.min(low, ceiling), max = ceiling }
end

-- Provisional bands before claim caps. Materials count units in one stack.
local RewardBands: { [string]: Rewards } = {
	common = { credits = range(20, 35), materials = range(2, 4), fp = range(8, 12) },
	uncommon = { credits = range(35, 55), materials = range(4, 6), fp = range(12, 18) },
	rare = { credits = range(55, 90), materials = range(6, 9), fp = range(18, 28) },
	epic = { credits = range(90, 140), materials = range(8, 12), fp = range(28, 40) },
	legendary = { credits = range(140, 200), materials = range(10, 15), fp = range(40, 60) },
}
local difficulty: { [string]: { scale: number, risk: string } } = {
	common = { scale = 1, risk = "Low" },
	uncommon = { scale = 1.5, risk = "Moderate" },
	rare = { scale = 2, risk = "High" },
	epic = { scale = 2.5, risk = "Severe" },
	legendary = { scale = 3, risk = "Extreme" },
}

function Rules.period(now: number): number
	return math.floor(now / 21600)
end

local function seedFor(period: number): number
	local seed = (period * 7919) % 2147483646 + 1
	for _ = 1, 3 do
		seed = bit32.bxor(seed, bit32.rshift(seed, 13))
		seed = (seed * 48271) % 2147483647
	end
	return seed
end

-- A natural roll resets the guarantee. During a dry streak force every eighth
-- period from that roll, so a forced legendary also resets the counter.
local function highSlot(period: number): string
	local anchor = period
	while anchor > 0 and seedFor(anchor) % 5 ~= 0 do
		anchor -= 1
	end
	return if (period - anchor) % 8 == 0 then "legendary" else "epic"
end

local function listing(period: number, template: Template, rarity: string, limits: Limits?): Listing
	local band = RewardBands[rarity]
	local level = difficulty[rarity]
	local task = table.clone(template)
	task.count = math.round(task.count * level.scale)
	return {
		id = `{period}:{task.id}`,
		period = period,
		task = task,
		rarity = rarity,
		risk = level.risk,
		rewards = {
			credits = range(band.credits.min, band.credits.max, limits and limits.MaxRewardCoins),
			materials = table.clone(band.materials),
			fp = range(band.fp.min, band.fp.max, limits and limits.MaxRewardCp),
		},
	}
end

local function eligible(task: Template, rarity: string): boolean
	if task.warning == "hunted" then
		return task.kind == "survive" and rarity == "legendary"
	end
	return rarity == "epic" or (task.kind ~= "defend" and task.kind ~= "escort")
end

-- Pool ids are unique. Sort before shuffling so input enumeration cannot affect servers.
function Rules.board(period: number, pool: { Template }, limits: Limits?): Board
	local ordered = table.clone(pool)
	table.sort(ordered, function(a: Template, b: Template)
		return a.id < b.id
	end)
	local seed = seedFor(period)
	for i = #ordered, 2, -1 do
		seed = (seed * 48271) % 2147483647
		local j = seed % i + 1
		ordered[i], ordered[j] = ordered[j], ordered[i]
	end
	local slots =
		{ "common", "common", "common", "common", "uncommon", "uncommon", "uncommon", "rare", "rare", highSlot(period) }
	local listings: { Listing } = {}
	for _, rarity in slots do
		for i, task in ordered do
			if eligible(task, rarity) then
				table.insert(listings, listing(period, task, rarity, limits))
				table.remove(ordered, i)
				break
			end
		end
	end
	return { period = period, listings = listings, reserves = ordered, limits = limits }
end

function Rules.view(board: Board, reachableRegions: { [string]: boolean }): { Listing }
	local function reachable(task: Template): boolean
		return task.region == nil or reachableRegions[task.region] == true
	end
	local rows: { Listing } = {}
	local reserves = table.clone(board.reserves)
	for _, row in board.listings do
		if reachable(row.task) then
			table.insert(rows, row)
		else
			for i, task in reserves do
				if reachable(task) and eligible(task, row.rarity) then
					table.insert(rows, listing(board.period, task, row.rarity, board.limits))
					table.remove(reserves, i)
					break
				end
			end
		end
	end
	return rows
end

-- Keep accepted ids per player even after a listing leaves their held set.
function Rules.canAccept(row: Listing, heldCount: number, accepted: { [string]: boolean }): boolean
	return heldCount < 3 and not accepted[row.id]
end

return table.freeze(Rules)
