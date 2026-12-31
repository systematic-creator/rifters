--!strict
-- QUEST RULES (OT-137, pure, Lune-tested; docs/quests.md sections 3, 4, 6 and 8).
-- Contract pools live in Quests/contracts/<pool>.luau (data only). This module validates
-- them, picks the daily and weekly offers (the same deterministic UTC rotation as
-- Faction.luau, the same for everyone), and runs the accept / abandon / share / claim state
-- machine on profile.quests. It never reads a clock or a Roblox service: every function
-- takes `now` (os.time()) and its data, so every rule has a test.
--
-- profile.quests (Stash v7, sanitized by Stash.cleanQuests):
--   active  { [offerKey] = { acceptedAt, progress, state = "active"|"ready"|"claimed", shared } }
--   lines   { [lineId] = { step, doneSteps = { n }, claimed } }
--   hidden  { [questId] = { step, found } }                      (phase 2)
--   caps    { day, dayPaid, dayCoins, dayCp, dayFreelance, week, weekPaid, weekGear }
-- offerKey = "<contractId>@<d|w><period>" (daily, weekly) or "<contractId>@l<step>" (line).
--
-- Progress is earned in a raid and only committed at extraction (commitRaid), in the same
-- save as the extraction; rewards are paid at claim, in the same save that checks the caps.

-- OT-510: contract FP pays through the weekly FP allowance (spec 07 section 3, D209, D345).
-- The offline harness and tools load this file without a ModuleScript, as with Faction.luau.
local function offlineModule(name: string): any
	local path = "games/extract/shared/src/shared/" .. name .. ".luau"
	local luneRequire: any = require
	return luneRequire("@lune/luau").load(luneRequire("@lune/fs").readFile(path), { debugName = path })()
end
local Cap = if script then require(script.Parent.FactionWeeklyCap) else offlineModule("FactionWeeklyCap")

local Quests = {}

Quests.DaySeconds = 86400
Quests.WeekSeconds = 7 * 86400
Quests.Kinds = table.freeze({ "eliminate", "capture", "survive", "defend", "escort", "scavenge" })
Quests.TestKind = "test" -- the fake objective, only in pools marked testOnly
Quests.Tiers = table.freeze({ "daily", "weekly", "line" })
Quests.States = table.freeze({ "active", "ready", "claimed" })
Quests.Warnings = table.freeze({ "hunted" })
Quests.Actions = table.freeze({ "accept", "abandon", "claim", "share" })
-- OT-265 (D166): a contract may be tied to one raid time of day (TimeOfDay.Order)
Quests.TimeStages = table.freeze({ "dawn", "day", "dusk", "night" })
Quests.TimeSlotMessage = "You can hold only one time-specific quest at a time."
Quests.KeyPattern = "^[a-z0-9_]+@[dwl]%d+$"
Quests.IdPattern = "^[a-z][a-z0-9_]*$"
Quests.MaxStory = 140
Quests.MaxTitle = 40
Quests.MaxClaimed = 12 -- claimed markers kept (one week of payouts) so a key pays once
Quests.AttributeMax = 120 -- the ex_quest player attribute

export type Reward = { coins: number?, cp: number?, items: { { id: string, count: number } }? }
export type Contract = {
	id: string,
	kind: string,
	variant: string?,
	title: string?,
	target: { [string]: any },
	scope: { genre: string?, maps: { string }? },
	faction: string?,
	rank: number?,
	tier: string,
	line: string?,
	step: number?,
	finale: boolean?,
	reward: Reward,
	story: string,
	warn: string?,
	timeStage: string?, -- OT-265: the raid loads at this time of day (Quests.TimeStages)
}
export type Entry = { acceptedAt: number, progress: any, state: string, shared: boolean }
export type Block = {
	active: { [string]: Entry },
	lines: { [string]: { step: number, doneSteps: { number }, claimed: boolean } },
	hidden: { [string]: { step: number, found: boolean } },
	caps: {
		day: number,
		dayPaid: number,
		dayCoins: number,
		dayCp: number,
		dayFreelance: number,
		week: number,
		weekPaid: number,
		weekGear: number,
	},
}
export type Offer = { contract: Contract, key: string, current: boolean }

local function isInt(v: any, min: number, max: number): boolean
	return type(v) == "number" and v == v and v == math.floor(v) and v >= min and v <= max
end

local function shortString(v: any, max: number): boolean
	return type(v) == "string" and #v >= 1 and #v <= max
end

function Quests.emptyCaps(): any
	return { day = 0, dayPaid = 0, dayCoins = 0, dayCp = 0, dayFreelance = 0, week = 0, weekPaid = 0, weekGear = 0 }
end

function Quests.emptyBlock(): Block
	return { active = {}, lines = {}, hidden = {}, caps = Quests.emptyCaps() }
end

-- The profile's quest block, created empty if a caller hands in a profile without one.
function Quests.block(profile: any): Block
	local q = profile.quests
	if type(q) ~= "table" then
		q = Quests.emptyBlock()
		profile.quests = q
	end
	return q
end

-- Validation ----------------------------------------------------------------------------

local function mapEntry(mapList: { any }, mapId: string): any
	for _, m in mapList do
		if m.id == mapId then
			return m
		end
	end
	return nil
end

-- Does a raid on mapId count for this contract? scope.maps if set, else every map whose
-- genre (MapList `genre`, or its `theme` until OT-141 adds the field) is scope.genre.
function Quests.mapCounts(c: Contract, mapId: string, mapList: { any }): boolean
	local scope = c.scope
	if scope.maps then
		return table.find(scope.maps, mapId) ~= nil
	end
	local m = mapEntry(mapList, mapId)
	return m ~= nil and scope.genre ~= nil and (m.genre or m.theme) == scope.genre
end

-- A well-formed contract. deps = { itemDb, config, factions? = { [id] = true } }.
-- testOnly pools may use the fake "test" objective kind.
function Quests.validate(c: any, deps: any, testOnly: boolean?): (boolean, { string })
	local errs: { string } = {}
	local function bad(msg: string)
		table.insert(errs, msg)
	end
	if type(c) ~= "table" then
		return false, { "contract is not a table" }
	end
	local cfg = deps.config.Quests
	local label = if type(c.id) == "string" then c.id else "?"
	if not (shortString(c.id, 48) and string.match(c.id, Quests.IdPattern)) then
		bad("id must be lower_snake_case, at most 48 characters")
	end
	if not (table.find(Quests.Kinds, c.kind) or (testOnly and c.kind == Quests.TestKind)) then
		bad(`{label}: unknown kind {tostring(c.kind)}`)
	end
	if c.variant ~= nil and not (shortString(c.variant, 24) and string.match(c.variant, Quests.IdPattern)) then
		bad(`{label}: bad variant`)
	end
	if c.title ~= nil and not shortString(c.title, Quests.MaxTitle) then
		bad(`{label}: title is 1 to {Quests.MaxTitle} characters`)
	end
	if type(c.target) ~= "table" or not isInt(c.target.count, 1, cfg.MaxTargetCount) then
		bad(`{label}: target.count must be 1 to {cfg.MaxTargetCount}`)
	elseif c.kind == "scavenge" then
		for _, why in Quests.scavengeProblems(c, deps) do
			bad(`{label}: {why}`)
		end
	elseif c.kind == "escort" then
		for _, why in Quests.escortProblems(c) do
			bad(`{label}: {why}`)
		end
	elseif c.kind == "defend" then
		for _, why in Quests.defendProblems(c) do
			bad(`{label}: {why}`)
		end
	end
	local scope = c.scope
	if type(scope) ~= "table" or (scope.maps == nil and not shortString(scope.genre, 24)) then
		bad(`{label}: scope must name maps or a genre`)
	elseif scope.maps ~= nil then
		if type(scope.maps) ~= "table" or #scope.maps == 0 then
			bad(`{label}: scope.maps must list map ids`)
		else
			for _, id in scope.maps do
				if not shortString(id, 32) then
					bad(`{label}: bad map id in scope`)
				end
			end
		end
	end
	if not table.find(Quests.Tiers, c.tier) then
		bad(`{label}: tier must be daily, weekly or line`)
	end
	if c.tier == "line" then
		if not (shortString(c.line, 32) and string.match(c.line, Quests.IdPattern)) then
			bad(`{label}: a line step needs a line id`)
		end
		if not isInt(c.step, 1, 9) then
			bad(`{label}: a line step needs step 1 to 9`)
		end
		if c.faction == nil then
			bad(`{label}: questlines belong to a faction`)
		end
	elseif c.line ~= nil or c.step ~= nil or c.finale ~= nil then
		bad(`{label}: only line steps have line, step or finale`)
	end
	if c.faction ~= nil then
		if not (shortString(c.faction, 32) and string.match(c.faction, Quests.IdPattern)) then
			bad(`{label}: bad faction id`)
		elseif deps.factions and not deps.factions[c.faction] then
			bad(`{label}: unknown faction {c.faction}`)
		end
		if not isInt(c.rank, 1, 20) then
			bad(`{label}: a faction contract needs rank 1 or more`)
		end
	elseif c.rank ~= nil then
		bad(`{label}: freelance jobs have no rank`)
	end
	local r = c.reward
	if type(r) ~= "table" then
		bad(`{label}: reward must be a table`)
	else
		if r.coins ~= nil and not isInt(r.coins, 0, cfg.MaxRewardCoins) then
			bad(`{label}: reward.coins must be 0 to {cfg.MaxRewardCoins}`)
		end
		if r.cp ~= nil and not isInt(r.cp, 0, cfg.MaxRewardCp) then
			bad(`{label}: reward.cp must be 0 to {cfg.MaxRewardCp}`)
		end
		if r.cp ~= nil and r.cp > 0 and c.faction == nil then
			bad(`{label}: freelance jobs pay no CP`)
		end
		if r.items ~= nil then
			if type(r.items) ~= "table" or #r.items > cfg.MaxRewardItems then
				bad(`{label}: at most {cfg.MaxRewardItems} reward items`)
			else
				for _, it in r.items do
					if type(it) ~= "table" or not shortString(it.id, 64) or not isInt(it.count, 1, 20) then
						bad(`{label}: reward items are \{ id, count 1 to 20 \}`)
					end
				end
			end
		end
	end
	if not shortString(c.story, Quests.MaxStory) then
		bad(`{label}: story is 1 to {Quests.MaxStory} characters`)
	end
	if c.warn ~= nil and not table.find(Quests.Warnings, c.warn) then
		bad(`{label}: unknown warning`)
	end
	if c.timeStage ~= nil and not table.find(Quests.TimeStages, c.timeStage) then
		bad(`{label}: timeStage must be dawn, day, dusk or night`)
	end
	if c.kind == "survive" then
		for _, why in Quests.huntProblems(c) do
			bad(`{label}: {why}`)
		end
	end
	return #errs == 0, errs
end

-- Whether a valid contract can be offered today: its reward items exist, at least one
-- registered map counts, and a named mob family exists (deps.mobs, when given). A contract
-- whose maps, items or mobs do not exist is simply not offered (like faction quests).
function Quests.available(c: Contract, deps: any): boolean
	for _, it in (c.reward.items or {}) :: { any } do
		if not deps.itemDb.get(it.id) then
			return false
		end
	end
	local family = c.target.family
	if type(family) == "string" and deps.mobs and not deps.mobs[family] then
		return false
	end
	for _, m in deps.mapList do
		if Quests.mapCounts(c, m.id, deps.mapList) then
			return true
		end
	end
	return false
end

-- Every valid, available contract from the pools ({ id, testOnly?, contracts }), and the
-- problems found. Test-only pools are skipped unless includeTest; duplicate ids are dropped.
function Quests.loadPools(pools: { any }, deps: any, includeTest: boolean?): ({ Contract }, { string })
	local out: { Contract } = {}
	local errs: { string } = {}
	local seen: { [string]: boolean } = {}
	for _, pool in pools do
		if type(pool) ~= "table" or type(pool.contracts) ~= "table" then
			table.insert(errs, "a pool needs a contracts list")
			continue
		end
		local testOnly = pool.testOnly == true
		if testOnly and not includeTest then
			continue
		end
		for _, c in pool.contracts do
			local ok, problems = Quests.validate(c, deps, testOnly)
			if not ok then
				for _, p in problems do
					table.insert(errs, `{tostring(pool.id)}: {p}`)
				end
			elseif seen[c.id] then
				table.insert(errs, `{tostring(pool.id)}: duplicate contract id {c.id}`)
			elseif Quests.available(c, deps) then
				seen[c.id] = true
				table.insert(out, c)
			end
		end
	end
	table.sort(out, function(a: Contract, b: Contract): boolean
		return a.id < b.id
	end)
	return out, errs
end

-- Rotation ------------------------------------------------------------------------------

function Quests.period(tier: string, now: number): number
	if tier == "weekly" then
		return math.floor(now / Quests.WeekSeconds)
	end
	return math.floor(now / Quests.DaySeconds)
end

function Quests.offerKey(c: Contract, period: number): string
	if c.tier == "line" then
		return `{c.id}@l{c.step}`
	end
	return `{c.id}@{if c.tier == "weekly" then "w" else "d"}{period}`
end

-- contractId, tag ("d" | "w" | "l"), number; or nil for a malformed key.
function Quests.parseKey(key: any): (string?, string?, number?)
	if type(key) ~= "string" or #key > 64 or not string.match(key, Quests.KeyPattern) then
		return nil, nil, nil
	end
	local id, tag, n = string.match(key, "^([a-z0-9_]+)@([dwl])(%d+)$")
	return id, tag, tonumber(n)
end

local function hash(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 2147483647
	end
	return h
end

-- A deterministic pick of `want` contracts of one group ("<factionId>" or "freelance") and
-- tier for a period: seeded by the group, the tier and the period (as Faction.rotationPick).
function Quests.rotationPick(
	contracts: { Contract },
	group: string,
	tier: string,
	period: number,
	want: number
): { Contract }
	local pool: { Contract } = {}
	for _, c in contracts do
		if c.tier == tier and (c.faction or "freelance") == group then
			table.insert(pool, c)
		end
	end
	want = math.min(#pool, math.max(0, want))
	local seed = (hash("contracts:" .. group .. tier) + period * 7919) % 2147483647
	local function nextRandom(): number
		seed = (seed * 48271) % 2147483647
		return seed
	end
	for i = 1, want do
		local j = i + nextRandom() % (#pool - i + 1)
		pool[i], pool[j] = pool[j], pool[i]
	end
	local out: { Contract } = {}
	for i = 1, want do
		table.insert(out, pool[i])
	end
	return out
end

-- The daily and weekly offers of one group right now, plus the previous period's (claimable
-- only, so a contract finished just before midnight UTC is not lost). counts = { daily, weekly }.
function Quests.offers(contracts: { Contract }, group: string, now: number, counts: any): { Offer }
	local out: { Offer } = {}
	for _, tier in { "daily", "weekly" } do
		local p = Quests.period(tier, now)
		for _, prev in { false, true } do
			local period = if prev then p - 1 else p
			for _, c in Quests.rotationPick(contracts, group, tier, period, counts[tier] or 0) do
				table.insert(out, { contract = c, key = Quests.offerKey(c, period), current = not prev })
			end
		end
	end
	return out
end

-- The next step of each of a faction's questlines that the block has not done yet.
function Quests.lineOffers(contracts: { Contract }, block: Block, factionId: string): { Offer }
	local out: { Offer } = {}
	for _, c in contracts do
		if c.tier == "line" and c.faction == factionId then
			local line = block.lines[c.line :: string]
			local done = if line then line.step else 0
			if c.step == done + 1 then
				table.insert(out, { contract = c, key = Quests.offerKey(c, 0), current = true })
			end
		end
	end
	return out
end

-- The faction quest slots left once contracts take theirs (the swap, quests.md section 4):
-- daily 3 becomes 2 plus 1 contract, weekly 2 becomes 1 plus 1 contract.
function Quests.swappedRotation(faction: any, config: any): { daily: number, weekly: number }
	local base = faction.rotation or {}
	local take = config.Quests.Offers
	return {
		daily = math.max(0, (base.daily or 0) - take.daily),
		weekly = math.max(0, (base.weekly or 0) - take.weekly),
	}
end

-- State machine ---------------------------------------------------------------------------

local function openCount(block: Block): number
	local n = 0
	for _, e in block.active do
		if e.state ~= "claimed" then
			n += 1
		end
	end
	return n
end

-- OT-510 (D345): a ready (completed) contract stays claimable for 7 days after its period,
-- so a player at the weekly FP cap can wait for the reset: 7 days of grace for a daily,
-- one week for a weekly.
Quests.ClaimDays = 7

-- Whether prune drops this entry at `now`: a malformed key, or a daily or weekly whose period
-- has passed (a ready one stays claimable for Quests.ClaimDays). Line steps never expire.
function Quests.expired(key: string, e: Entry, now: number): boolean
	local _, tag, n = Quests.parseKey(key)
	if tag == nil then
		return true
	elseif tag == "l" then
		return false
	end
	local current = Quests.period(if tag == "w" then "weekly" else "daily", now)
	local grace = if e.state ~= "ready" then 0 elseif tag == "w" then 1 else Quests.ClaimDays
	return (n :: number) < current - grace
end

-- OT-265: the block's open (active or ready, not claimed) time-specific contract: its key and
-- stage, or nil. `held` maps the block's keys to contracts (QuestService.byKey); with `now`, an
-- entry prune would drop does not count. With more than one (never, through accept), the
-- lowest key wins so the answer is stable.
function Quests.activeTimeQuest(block: Block, held: { [string]: Contract }, now: number?): (string?, string?)
	local bestKey, bestStage = nil, nil
	for key, e in block.active do
		local c = held[key]
		local live = e.state ~= "claimed" and (now == nil or not Quests.expired(key, e, now))
		if live and c and c.timeStage and table.find(Quests.TimeStages, c.timeStage) then
			if bestKey == nil or key < bestKey then
				bestKey, bestStage = key, c.timeStage
			end
		end
	end
	return bestKey, bestStage
end

-- Accept an offer: it must be current, the faction rank met, a free slot, and the key not
-- already held (a claimed key stays as a marker, so the same offer never pays twice). OT-265: a
-- time-specific offer also needs the time slot free (Config.Quests.MaxActiveTimeSpecific, 1);
-- `held` is the block's contracts by key, needed to see which held ones are time-specific.
function Quests.accept(
	block: Block,
	offer: Offer?,
	now: number,
	config: any,
	rank: number?,
	held: { [string]: Contract }?
): (boolean, string?)
	if not offer or not offer.current then
		return false, "That contract is no longer offered."
	end
	local c = offer.contract
	if c.faction and (rank or 0) < (c.rank or 1) then
		return false, "Your faction rank is too low for that contract."
	end
	local existing = block.active[offer.key]
	if existing then
		return false, if existing.state == "claimed" then "Already done." else "Already accepted."
	end
	if openCount(block) >= config.Quests.MaxActive then
		return false, `You can hold {config.Quests.MaxActive} contracts at once.`
	end
	if c.timeStage ~= nil then
		local limit = config.Quests.MaxActiveTimeSpecific or 1
		local open = 0
		for key, e in block.active do
			local hc = held and held[key]
			if e.state ~= "claimed" and hc and hc.timeStage ~= nil then
				open += 1
			end
		end
		if open >= limit then
			return false, Quests.TimeSlotMessage
		end
	end
	block.active[offer.key] = { acceptedAt = now, progress = 0, state = "active", shared = false }
	return true, nil
end

-- Abandon is free: an active or ready contract is dropped (its progress too).
function Quests.abandon(block: Block, key: string): (boolean, string?)
	local e = block.active[key]
	if not e or e.state == "claimed" then
		return false, "You do not hold that contract."
	end
	block.active[key] = nil
	return true, nil
end

-- A squad leader shares an active contract: squad mates see it and may accept their own copy.
function Quests.share(block: Block, key: string): (boolean, string?)
	local e = block.active[key]
	if not e or e.state ~= "active" then
		return false, "Only an active contract can be shared."
	end
	e.shared = true
	return true, nil
end

-- Shared squad progress (quests.md section 6): an objective event by any squad member counts
-- for every member who holds the same active contract. holders = { [memberId] = Block }.
-- Returns the member ids that count, sorted.
function Quests.whoCounts(holders: { [any]: Block }, key: string): { any }
	local out = {}
	for id, block in holders do
		local e = block.active[key]
		if e and e.state == "active" then
			table.insert(out, id)
		end
	end
	table.sort(out, function(a: any, b: any): boolean
		return tostring(a) < tostring(b)
	end)
	return out
end

-- Progress an objective event adds to a contract: objectives = { [kind] = (contract, event)
-- -> number }, registered by the objective modules (OT-139, OT-140). Unknown kinds add 0.
function Quests.progressFor(c: Contract, event: any, objectives: { [string]: any }): number
	local fn = objectives[c.kind]
	if type(fn) ~= "function" or type(event) ~= "table" then
		return 0
	end
	local n = fn(c, event)
	return if type(n) == "number" and n == n and n > 0 then math.floor(n) else 0
end

-- At extraction (in the same save): add this raid's progress to each active contract that
-- the raid's map counts for; a contract at its target count becomes "ready". raidProgress =
-- { [offerKey] = n }; byKey = { [offerKey] = Contract }. Returns the keys made ready.
function Quests.commitRaid(
	block: Block,
	raidProgress: { [string]: number },
	byKey: { [string]: Contract },
	mapId: string,
	mapList: { any }
): { string }
	local ready: { string } = {}
	local keys: { string } = {}
	for key in raidProgress do
		table.insert(keys, key)
	end
	table.sort(keys)
	for _, key in keys do
		local e, c = block.active[key], byKey[key]
		local add = raidProgress[key]
		if
			e
			and c
			and e.state == "active"
			and type(add) == "number"
			and add > 0
			and Quests.mapCounts(c, mapId, mapList)
		then
			local count: number = c.target.count
			local before = if type(e.progress) == "number" then e.progress else 0
			e.progress = math.min(count, before + math.floor(add))
			if e.progress >= count then
				e.state = "ready"
				table.insert(ready, key)
			end
		end
	end
	return ready
end

-- Caps reset by comparing the UTC day and week, never by a timer.
function Quests.resetCaps(block: Block, now: number)
	local caps = block.caps
	local day, week = Quests.period("daily", now), Quests.period("weekly", now)
	if caps.day ~= day then
		caps.day, caps.dayPaid, caps.dayCoins, caps.dayCp, caps.dayFreelance = day, 0, 0, 0, 0
	end
	if caps.week ~= week then
		caps.week, caps.weekPaid, caps.weekGear = week, 0, 0
	end
end

local function hasGear(c: Contract, itemDb: any): boolean
	for _, it in (c.reward.items or {}) :: { any } do
		local item = itemDb.get(it.id)
		if item and item.category == "weapon" then
			return true
		end
	end
	return false
end

-- Would paying this contract now stay inside every cap? Returns ok, the reason if not.
function Quests.capCheck(block: Block, c: Contract, now: number, config: any, itemDb: any): (boolean, string?)
	Quests.resetCaps(block, now)
	local cfg, caps = config.Quests, block.caps
	local r = c.reward
	if caps.dayPaid >= cfg.DayPayouts then
		return false, "Daily contract limit reached. Claim it tomorrow."
	end
	if caps.weekPaid >= cfg.WeekPayouts then
		return false, "Weekly contract limit reached. Claim it next week."
	end
	if caps.dayCoins + (r.coins or 0) > cfg.DayCoins or caps.dayCp + (r.cp or 0) > cfg.DayCp then
		return false, "Daily contract earnings limit reached. Claim it tomorrow."
	end
	if c.faction == nil and caps.dayFreelance >= cfg.DayFreelance then
		return false, "Daily freelance limit reached. Claim it tomorrow."
	end
	if hasGear(c, itemDb) and caps.weekGear >= cfg.WeekGear then
		return false, "Weekly gear reward limit reached. Claim it next week."
	end
	return true, nil
end

-- Drop claimed markers past the cap, oldest first.
local function trimClaimed(block: Block)
	local claimed: { { key: string, at: number } } = {}
	for key, e in block.active do
		if e.state == "claimed" then
			table.insert(claimed, { key = key, at = e.acceptedAt })
		end
	end
	if #claimed <= Quests.MaxClaimed then
		return
	end
	table.sort(claimed, function(a, b): boolean
		return if a.at == b.at then a.key < b.key else a.at < b.at
	end)
	for i = 1, #claimed - Quests.MaxClaimed do
		block.active[claimed[i].key] = nil
	end
end

-- Claim a ready contract: the caps are checked and the reward paid in one step (the caller
-- saves once). A key pays exactly once: it stays as a "claimed" marker. Weapons in the reward
-- are added as counts; Stash.normalizeGear turns them into instances. Returns ok, error,
-- and what was paid { coins, cp, items }.
function Quests.claim(
	profile: any,
	key: string,
	c: Contract?,
	now: number,
	config: any,
	itemDb: any,
	cap: number
): (boolean, string?, any)
	local block = Quests.block(profile)
	local e = block.active[key]
	if not e or not c then
		return false, "You do not hold that contract.", nil
	end
	if e.state == "claimed" then
		return false, "Already claimed.", nil
	end
	if e.state ~= "ready" then
		return false, "Not finished yet. Contracts complete when you extract.", nil
	end
	local line = if c.tier == "line" then block.lines[c.line :: string] else nil
	if c.finale and line and line.claimed then
		return false, "Already claimed.", nil
	end
	local r = c.reward
	local coins, cp = r.coins or 0, r.cp or 0
	local paidItems: { [string]: number } = {}
	-- Check the entire reward before capCheck can reset payout counters.
	for _, it in (r.items or {}) :: { any } do
		if itemDb.get(it.id) and it.count > 0 then
			local total = (paidItems[it.id] or 0) + it.count
			if (profile.stash[it.id] or 0) + total > cap then
				return false, "Your stash is full. Make space, then claim this contract.", nil
			end
			paidItems[it.id] = total
		end
	end
	local ok, err = Quests.capCheck(block, c, now, config, itemDb)
	if not ok then
		return false, err, nil
	end
	profile.coins = (profile.coins or 0) + coins
	local cpFull = cp
	if c.faction and cp > 0 then
		-- OT-510: only the FP the faction's weekly allowance has left is paid; the counter is
		-- written in this same record, so the one save holds both
		local pay, counts = Cap.pay(profile.fpWeek, c.faction, cp, now)
		profile.fpWeek = counts
		cp = pay.paid
		profile.factions = profile.factions or {}
		local s = profile.factions[c.faction]
		if not s then
			s = { cp = 0, cpTotal = 0, quests = {} }
			profile.factions[c.faction] = s
		end
		s.cp += cp
		s.cpTotal += cp
	elseif not c.faction then
		cp = 0
	end
	for id, count in paidItems do
		profile.stash[id] = (profile.stash[id] or 0) + count
	end
	local caps = block.caps
	caps.dayPaid += 1
	caps.weekPaid += 1
	caps.dayCoins += coins
	caps.dayCp += cp
	if c.faction == nil then
		caps.dayFreelance += 1
	end
	if hasGear(c, itemDb) then
		caps.weekGear += 1
	end
	e.state = "claimed"
	e.shared = false
	if c.tier == "line" then
		local l: { step: number, doneSteps: { number }, claimed: boolean } = line
			or { step = 0, doneSteps = {} :: { number }, claimed = false }
		l.step = math.max(l.step, c.step :: number)
		if not table.find(l.doneSteps, c.step :: number) then
			table.insert(l.doneSteps, c.step :: number)
		end
		if c.finale then
			l.claimed = true
		end
		block.lines[c.line :: string] = l
	end
	trimClaimed(block)
	return true, nil, { coins = coins, cp = cp, cpFull = cpFull, items = paidItems }
end

-- Drop entries whose offer has gone: an active contract lasts its own period, a ready one
-- one period more (to claim it), a claimed marker until its period is over. Line steps
-- ("@l" keys) never expire; a malformed key is dropped.
function Quests.prune(block: Block, now: number)
	for key, e in block.active do
		if Quests.expired(key, e, now) then
			block.active[key] = nil
		end
	end
end

-- Display -------------------------------------------------------------------------------

-- The ex_quest player attribute the HUD tracker reads: one "<offerKey>=<progress>/<count>"
-- per open contract, joined by ";", sorted, at most AttributeMax characters.
function Quests.attribute(block: Block, byKey: { [string]: Contract }): string
	local parts: { string } = {}
	for key, e in block.active do
		local c = byKey[key]
		if c and e.state ~= "claimed" then
			local p = if type(e.progress) == "number" then e.progress else 0
			table.insert(parts, `{key}={p}/{c.target.count}`)
		end
	end
	table.sort(parts)
	local out = table.concat(parts, ";")
	return string.sub(out, 1, Quests.AttributeMax)
end

-- One contract as display data for the QuestState snapshot (no rules, no rewards logic).
function Quests.card(c: Contract, key: string, e: Entry?): any
	return {
		key = key,
		id = c.id,
		title = c.title or c.id,
		kind = c.kind,
		story = c.story,
		faction = c.faction,
		tier = c.tier,
		warn = c.warn,
		count = c.target.count,
		progress = if e and type(e.progress) == "number" then e.progress else 0,
		state = if e then e.state else "offered",
		shared = if e then e.shared else false,
		coins = c.reward.coins or 0,
		cp = c.reward.cp or 0,
	}
end

-- Scavenge (OT-166; quests.md section 2.4) ------------------------------------------------
-- "Bring out N of these items": target = { items = { itemId, ... }, count = N }. The items
-- are real loot the server rolled in this raid, counted when the raider extracts with them.
-- Nothing a raider brought in from the stash counts, and nothing a shop sells can be asked for.
-- How the count stays honest: one ledger per raid server (a raid server holds one squad)
-- tracks how many of each item raiders took from the world (server-rolled loot, mob and
-- killer drops) minus what they dropped back or used. A raider extracting is credited at most
-- min(what they carry, what the ledger holds), and that much leaves the ledger, as does what a
-- downed or leaving raider carried. So the raid can never be credited more of an item than
-- its raiders found: a loadout item never entered the ledger, and handing one to a squad mate
-- is a drop (minus) and a pick-up (plus), which nets to nothing.
Quests.Scavenge = table.freeze({
	Event = "scavenge_extracted",
	MaxItems = 4, -- item ids one contract may name
	Refused = table.freeze({ "weapon" }), -- categories that cannot be asked for (instances)
})

export type Finds = { held: { [string]: number } }

-- Ids of every item a shop sells for coins or CP: the General Store offers (kind "item") and
-- each faction's shop entries with an itemId. A scavenge contract may not ask for one of them.
function Quests.soldItems(storeOffers: { any }, factions: { any }): { [string]: boolean }
	local sold: { [string]: boolean } = {}
	for _, o in storeOffers do
		if type(o) == "table" and type(o.itemId) == "string" then
			sold[o.itemId] = true
		end
	end
	for _, f in factions do
		for _, entry in (if type(f) == "table" and type(f.shop) == "table" then f.shop else {}) :: { any } do
			if type(entry) == "table" and type(entry.itemId) == "string" then
				sold[entry.itemId] = true
			end
		end
	end
	return sold
end

-- What is wrong with a scavenge contract (empty when fine). deps.sold = Quests.soldItems(...)
-- (QuestService passes it); without it the shop rule cannot be checked here.
function Quests.scavengeProblems(c: any, deps: any): { string }
	local out: { string } = {}
	local t = c.target
	if t.family ~= nil or t.killer ~= nil or t.zone ~= nil then
		table.insert(out, "a scavenge contract names items, not a family, killer or zone")
	end
	local items = t.items
	if type(items) ~= "table" or #items < 1 or #items > Quests.Scavenge.MaxItems then
		table.insert(out, `target.items lists 1 to {Quests.Scavenge.MaxItems} item ids`)
		return out
	end
	local seen: { [string]: boolean } = {}
	for _, id in items do
		local item = if type(id) == "string" then deps.itemDb.get(id) else nil
		if not item then
			table.insert(out, `unknown item {tostring(id)}`)
		elseif seen[id] then
			table.insert(out, `{id} is listed twice`)
		elseif table.find(Quests.Scavenge.Refused, item.category) then
			table.insert(out, `{id} is a {item.category}: it cannot be asked for`)
		elseif deps.sold and deps.sold[id] then
			table.insert(out, `{id} is sold in a shop: no buy-then-deliver loop`)
		end
		if type(id) == "string" then
			seen[id] = true
		end
	end
	return out
end

-- Progress from one extraction: event = { kind = Event, items = { [itemId] = n } }, the
-- credited items; a contract counts the ones it names.
function Quests.scavengeProgress(c: any, event: any): number
	if event.kind ~= Quests.Scavenge.Event or type(event.items) ~= "table" or type(c.target.items) ~= "table" then
		return 0
	end
	local n = 0
	for _, id in c.target.items do
		local k = event.items[id]
		if type(k) == "number" and k == k and k > 0 then
			n += math.floor(k)
		end
	end
	return n
end

function Quests.newFinds(): Finds
	return { held = {} }
end

local function positiveCount(n: any): number
	return if type(n) == "number" and n == n and n > 0 and n < math.huge then math.floor(n) else 0
end

-- A raider took n of an item from the world (a loot spot, a container, a mob or killer drop,
-- or something another raider dropped).
function Quests.scavengeTake(finds: Finds, itemId: string, n: number)
	local k = positiveCount(n)
	if k > 0 then
		finds.held[itemId] = (finds.held[itemId] or 0) + k
	end
end

-- n of an item left a raider's bag other than by extracting: dropped into the world or used.
-- Not floored at zero: a dropped loadout item that a squad mate picks up nets to nothing.
function Quests.scavengeGive(finds: Finds, itemId: string, n: number)
	local k = positiveCount(n)
	if k > 0 then
		finds.held[itemId] = (finds.held[itemId] or 0) - k
	end
end

-- A raider leaves the raid carrying `carried` ({ [itemId] = n }): extracted (the result is
-- their credit) or downed / gone (the result is thrown away). Either way that much leaves the
-- ledger, so it is never credited twice.
function Quests.scavengeLeave(finds: Finds, carried: { [string]: number }): { [string]: number }
	local credit: { [string]: number } = {}
	for id, n in carried do
		local k = math.min(positiveCount(n), finds.held[id] or 0)
		if k > 0 then
			credit[id] = k
			finds.held[id] -= k
		end
	end
	return credit
end

-- Escort (OT-165; quests.md section 2.4) ----------------------------------------------------
-- Lead a slow ward NPC from the map's escort start to its end marker (target.to = "marker")
-- or to any extract (target.to = "extract"). The ward walks at WalkSpeed (10, below the
-- player's 12, so a walking raider keeps it moving) after the nearest holder, stops FollowStop
-- studs short so it never crowds a doorway, and waits where it is when every holder is more
-- than Leash studs away. It cannot die: killers and mobs only target players, and if nobody
-- leads it for HideSeconds it hides and the escort fails softly for this raid (no progress,
-- the contract stays active). Reaching the goal gives the holders one "escort_delivered"
-- event, banked at extraction like any progress. Server/QuestObjectives/Escort steps this
-- twice a second and moves the ward with MobSteering.
Quests.Escort = table.freeze({
	Event = "escort_delivered",
	Targets = table.freeze({ "marker", "extract" }),
	WalkSpeed = 10, -- below Config.WalkSpeed (12)
	ActivateRadius = 12, -- a holder this close starts the escort
	FollowStop = 6, -- the ward stops this close to its holder
	Leash = 40, -- farther than this from every holder: the ward waits
	ArriveRadius = 10, -- this close to the goal: delivered
	HideSeconds = 90, -- waiting this long: the ward hides (soft fail)
	MaxCount = 2, -- escorts one contract may ask for
})

export type Escorting = { phase: string, waitingSince: number? } -- idle, follow, delivered, hidden

-- What is wrong with an escort contract (empty when fine).
function Quests.escortProblems(c: any): { string }
	local out: { string } = {}
	local t = c.target
	if not table.find(Quests.Escort.Targets, t.to) then
		table.insert(out, 'an escort contract sets target.to to "marker" or "extract"')
	end
	if t.family ~= nil or t.killer ~= nil or t.zone ~= nil or t.items ~= nil then
		table.insert(out, "an escort contract names no family, killer, zone or items")
	end
	if type(t.count) == "number" and t.count > Quests.Escort.MaxCount then
		table.insert(out, `an escort contract asks for 1 to {Quests.Escort.MaxCount} escorts`)
	end
	if type(c.scope) == "table" and c.scope.maps == nil then
		table.insert(out, "an escort contract names its maps (the ward starts at a map's escort marker)")
	end
	return out
end

function Quests.escortProgress(_c: any, event: any): number
	return if event.kind == Quests.Escort.Event then 1 else 0
end

function Quests.newEscort(): Escorting
	return { phase = "idle" }
end

-- One step. ward = the ward's position; holders = positions of the living holders; goals =
-- the positions that count as arrived. Returns where the ward should walk (nil: stand still)
-- and an event for the server: "started", "waiting", "delivered" or "hidden" (else nil).
function Quests.escortStep(
	e: Escorting,
	now: number,
	ward: Vector3,
	holders: { Vector3 },
	goals: { Vector3 }
): (Vector3?, string?)
	local E = Quests.Escort
	if e.phase == "delivered" or e.phase == "hidden" then
		return nil, nil
	end
	local nearest, best = math.huge, nil :: Vector3?
	for _, h in holders do
		local d = (h - ward).Magnitude
		if d < nearest then
			nearest, best = d, h
		end
	end
	if e.phase == "idle" then
		if nearest <= E.ActivateRadius then
			e.phase = "follow"
			return nil, "started"
		end
		return nil, nil
	end
	for _, g in goals do
		if (g - ward).Magnitude <= E.ArriveRadius then
			e.phase = "delivered"
			return nil, "delivered"
		end
	end
	if nearest > E.Leash then
		local first = e.waitingSince == nil
		e.waitingSince = e.waitingSince or now
		if now - (e.waitingSince :: number) >= E.HideSeconds then
			e.phase = "hidden"
			return nil, "hidden"
		end
		return nil, if first then "waiting" else nil
	end
	e.waitingSince = nil
	if nearest <= E.FollowStop then
		return nil, nil
	end
	return best, nil
end

-- Survive while hunted (OT-163; quests.md section 2.3) -----------------------------------
-- A "survive" contract (variant "hunted", warn "hunted") sends the map's normal roaming killer
-- after the contract holder in hunt windows. The server (Server/QuestObjectives/SurviveHunted)
-- feeds the raid into Quests.huntStep once a second and points the pressure lure at the holder
-- it returns (KillerPressure.setHunt); everything decided is here, so it is tested offline.
--   * up to Windows windows of Config.Pressure.LureSeconds, at least Gap seconds apart, not
--     before Config.Pressure.FirstSeconds, never starting in the last NoStartLast seconds, and
--     at most MaxShare of the raid hunted in total;
--   * one holder per window: the eligible holder with the fewest windows so far (then the
--     lowest user id). Squad mates who declined the share never hold it, so are never hunted;
--   * a window ends early when the holder is downed (the contract fails for this raid),
--     leaves (fails), reaches an extract (counts, they got away) or strays farther than
--     MinRoamRadius x StraggleFactor from every other raider (no credit: the killer is not
--     dragged to a lone straggler). No window starts while another killer is hunting;
--   * a window counts only if a killer was actually lured onto the holder (Quests.huntLured);
--     it reports { kind = "hunt_survived" } for the holder. Progress, as always, is only
--     committed when the holder extracts, so dying later still loses it.
Quests.Hunt = table.freeze({
	Variant = "hunted",
	Warn = "hunted",
	Windows = 3, -- per raid
	Gap = 60, -- seconds between the end of one window and the next
	MaxShare = 0.35, -- of the raid's length, hunted in total
	NoStartLast = 90, -- no window starts this close to the end of the raid
	StraggleFactor = 1.5, -- x Config.Pressure.MinRoamRadius
	MaxWeekly = 9, -- windows a weekly contract may ask for (three raids)
})

-- The problems with a survive contract's shape (empty when fine).
function Quests.huntProblems(c: any): { string }
	local out: { string } = {}
	local H = Quests.Hunt
	if c.variant ~= H.Variant then
		table.insert(out, `a survive contract is variant {H.Variant}`)
	end
	if c.warn ~= H.Warn then
		table.insert(out, `a survive contract carries warn = "{H.Warn}"`)
	end
	local t = c.target
	if type(t) == "table" then
		local most = if c.tier == "weekly" then H.MaxWeekly else H.Windows
		if type(t.count) == "number" and (t.count < 1 or t.count > most) then
			table.insert(out, `survive 1 to {most} hunt windows`)
		end
		if t.family ~= nil or t.killer ~= nil or t.zone ~= nil then
			table.insert(out, "a survive contract names no mob, killer or zone")
		end
	end
	return out
end

-- The objective function QuestService registers for "survive".
function Quests.huntProgress(c: any, event: any): number
	if type(c) == "table" and c.kind == "survive" and type(event) == "table" and event.kind == "hunt_survived" then
		return 1
	end
	return 0
end

export type HuntWindow = { userId: number, startAt: number, endAt: number, lured: boolean }
export type HuntState = {
	active: HuntWindow?,
	started: number, -- windows started this raid
	hunted: number, -- seconds hunted so far
	lastEnd: number, -- raid seconds the last window ended (-math.huge before the first)
	windows: { [number]: number }, -- windows each holder has had
	failed: { [number]: boolean }, -- downed or left during their window: no more windows
}
-- One raider as the server sees them this tick. need: windows their contract still wants.
export type Hunted = {
	userId: number,
	need: number,
	alive: boolean,
	atExtract: boolean,
	straggling: boolean,
}

function Quests.newHunt(): HuntState
	return { active = nil, started = 0, hunted = 0, lastEnd = -math.huge, windows = {}, failed = {} }
end

-- The pressure lure locked a killer onto the active window's holder.
function Quests.huntLured(state: HuntState)
	if state.active then
		state.active.lured = true
	end
end

-- Is a raider straggling? Farther than `limit` from every other raider (alone in the raid is
-- not straggling: a solo holder can still be hunted).
function Quests.straggling(me: Vector3, others: { Vector3 }, limit: number): boolean
	if #others == 0 then
		return false
	end
	for _, p in others do
		local dx, dz = me.X - p.X, me.Z - p.Z
		if dx * dx + dz * dz <= limit * limit then
			return false
		end
	end
	return true
end

-- One tick. now: raid seconds; raidSeconds: the raid's length; holders: the raiders who hold an
-- active survive contract that counts on this map; killerBusy: another killer is hunting.
-- pressure: Config.Pressure. Returns the reports ({ userId, event }) and the user id the lure
-- must follow (nil: no window).
function Quests.huntStep(
	state: HuntState,
	now: number,
	raidSeconds: number,
	holders: { Hunted },
	killerBusy: boolean,
	pressure: any
): ({ { userId: number, event: any } }, number?)
	local H = Quests.Hunt
	local reports: { { userId: number, event: any } } = {}
	local byId: { [number]: Hunted } = {}
	for _, h in holders do
		byId[h.userId] = h
	end
	local w = state.active
	if w then
		local h = byId[w.userId]
		local over, credit, fail = false, false, false
		if not h or not h.alive then
			over, fail = true, true -- downed, or left the raid (or dropped the contract)
		elseif h.straggling and not h.atExtract then
			over = true -- no credit: the killer is not dragged to a lone straggler
		elseif h.atExtract or now >= w.endAt then
			over, credit = true, true -- got away, or outlasted the window
		end
		if not over then
			return reports, w.userId
		end
		state.hunted += math.max(0, math.min(now, w.endAt) - w.startAt)
		state.lastEnd = now
		state.active = nil
		if fail then
			state.failed[w.userId] = true
		elseif credit and w.lured then
			table.insert(reports, { userId = w.userId, event = { kind = "hunt_survived" } })
		end
		return reports, nil
	end
	local length = pressure.LureSeconds
	if
		killerBusy
		or state.started >= H.Windows
		or now < pressure.FirstSeconds
		or now < state.lastEnd + H.Gap
		or now >= raidSeconds - H.NoStartLast
		or state.hunted + length > raidSeconds * H.MaxShare
	then
		return reports, nil
	end
	local pick: Hunted? = nil
	for _, h in holders do
		local had = state.windows[h.userId] or 0
		if
			h.alive
			and h.need > had
			and not h.atExtract
			and not h.straggling
			and not state.failed[h.userId]
			and (
				pick == nil
				or had < (state.windows[pick.userId] or 0)
				or (had == (state.windows[pick.userId] or 0) and h.userId < pick.userId)
			)
		then
			pick = h
		end
	end
	if not pick then
		return reports, nil
	end
	state.started += 1
	state.windows[pick.userId] = (state.windows[pick.userId] or 0) + 1
	state.active = { userId = pick.userId, startAt = now, endAt = now + length, lured = false }
	return reports, pick.userId
end

-- Defend (OT-164; quests.md section 2.4) ----------------------------------------------------
-- Keep a beacon alive through 3 waves of mobs. The beacon stands at the map's defend site; a
-- holder walking up to it starts the defense. Each wave is telegraphed (a message and a sound)
-- WarnSeconds before it spawns, from the existing mob families, at the 40 to 110 stud ring on
-- the far side of the beacon from the squad (they come through the objective, never from
-- behind). Mobs next to the beacon wear it down, and so does leaving it unguarded during a
-- wave; holding its prompt repairs it. A wave is over when its mobs are dead, or when nothing
-- is left of it after the spawn window, or at the wave time-out (the line held). The beacon at
-- 0 health fails the defense for this raid (no progress; the contract stays active). After the
-- last wave the holders get one "defend_held" event, banked like any progress at extraction.
-- Server/QuestObjectives/Defend feeds Quests.defendStep once a second and does what it returns.
Quests.Defend = table.freeze({
	Event = "defend_held",
	WaveSizes = table.freeze({ 4, 5, 6 }), -- mobs per wave (3 waves of 4 to 6)
	Health = 100,
	ActivateRadius = 24, -- a holder this close to the beacon starts the defense
	WarnSeconds = 6, -- telegraph before each wave
	GapSeconds = 20, -- between waves
	SpawnWindow = 30, -- a wave that has spawned and has nothing left after this is over
	WaveTimeout = 90, -- a wave still alive after this counts as held
	Reach = 10, -- mobs this close wear the beacon down
	MobDps = 2, -- health per second per mob at the beacon
	GuardRadius = 40, -- no holder this close during a wave: the beacon is unguarded
	UnguardedDps = 1,
	RepairAmount = 20, -- per completed hold of the prompt
	RepairHold = 2, -- seconds the prompt is held
	RingMin = 40, -- spawn ring, from the squad (MobDirector's clear radius and ring)
	RingMax = 110,
	ArcDegrees = 120, -- the spawn arc beyond the beacon
	MaxCount = 3, -- defenses one contract may ask for
	WaveSound = "door_slam", -- an existing raid sound (no rift sound exists yet)
})

export type Defense = {
	phase: string, -- idle, warn, wave, gap, held, failed
	wave: number,
	health: number,
	nextAt: number,
	waveAt: number,
	lastAt: number?,
}
export type DefendInput = {
	near: number, -- holders within ActivateRadius
	guarded: boolean, -- a holder within GuardRadius
	spawned: number, -- this wave's mobs spawned so far
	alive: number, -- this wave's mobs alive
	atBeacon: number, -- mobs within Reach of the beacon
}

-- What is wrong with a defend contract (empty when fine).
function Quests.defendProblems(c: any): { string }
	local out: { string } = {}
	local t = c.target
	if t.family ~= nil or t.killer ~= nil or t.zone ~= nil or t.items ~= nil then
		table.insert(out, "a defend contract names no family, killer, zone or items")
	end
	if type(t.count) == "number" and t.count > Quests.Defend.MaxCount then
		table.insert(out, `a defend contract asks for 1 to {Quests.Defend.MaxCount} defenses`)
	end
	if type(c.scope) == "table" and c.scope.maps == nil then
		table.insert(out, "a defend contract names its maps (the beacon stands at a map's defend site)")
	end
	return out
end

function Quests.defendProgress(_c: any, event: any): number
	return if event.kind == Quests.Defend.Event then 1 else 0
end

function Quests.newDefense(): Defense
	return { phase = "idle", wave = 0, health = Quests.Defend.Health, nextAt = 0, waveAt = 0 }
end

local function active(d: Defense): boolean
	return d.phase == "warn" or d.phase == "wave" or d.phase == "gap"
end

-- One step (once a second). Returns the actions for the server, in order:
-- { kind = "warn", wave }, { kind = "spawn", wave, count }, { kind = "cleared", wave },
-- { kind = "held" }, { kind = "failed" }.
function Quests.defendStep(d: Defense, now: number, input: DefendInput): { any }
	local D = Quests.Defend
	local out: { any } = {}
	local dt = if d.lastAt then math.clamp(now - d.lastAt, 0, 5) else 0
	d.lastAt = now
	if not active(d) then
		if d.phase == "idle" and input.near > 0 then
			d.phase, d.wave, d.nextAt = "warn", 1, now + D.WarnSeconds
			table.insert(out, { kind = "warn", wave = 1 })
		end
		return out
	end
	-- mobs at the beacon hurt it in any phase; an empty beacon only during a wave
	local dps = math.max(0, input.atBeacon) * D.MobDps
	if d.phase == "wave" and not input.guarded then
		dps += D.UnguardedDps
	end
	d.health = math.max(0, d.health - dps * dt)
	if d.health <= 0 then
		d.phase = "failed"
		table.insert(out, { kind = "failed" })
		return out
	end
	if d.phase == "warn" and now >= d.nextAt then
		d.phase, d.waveAt = "wave", now
		table.insert(out, { kind = "spawn", wave = d.wave, count = D.WaveSizes[d.wave] })
	elseif d.phase == "wave" then
		local size = D.WaveSizes[d.wave]
		local since = now - d.waveAt
		local over = (input.spawned >= size and input.alive <= 0)
			or (input.spawned > 0 and input.alive <= 0 and since >= D.SpawnWindow)
			or since >= D.WaveTimeout
		if over then
			table.insert(out, { kind = "cleared", wave = d.wave })
			if d.wave >= #D.WaveSizes then
				d.phase = "held"
				table.insert(out, { kind = "held" })
			else
				d.phase, d.nextAt = "gap", now + D.GapSeconds
			end
		end
	elseif d.phase == "gap" and now >= d.nextAt then
		d.phase, d.wave, d.nextAt = "warn", d.wave + 1, now + D.WarnSeconds
		table.insert(out, { kind = "warn", wave = d.wave })
	end
	return out
end

-- A completed hold of the repair prompt. Only while the defense runs; never above full.
function Quests.defendRepair(d: Defense): boolean
	if not active(d) or d.health >= Quests.Defend.Health then
		return false
	end
	d.health = math.min(Quests.Defend.Health, d.health + Quests.Defend.RepairAmount)
	return true
end

-- Spawn points for a wave, as flat { x, z } offsets from the beacon: within ArcDegrees on the
-- far side of the beacon from the squad (any side if the squad stands on it), and between
-- RingMin and RingMax from the nearest squad member, so MobDirector's ring accepts them.
-- beacon = { x, z }; squad = { { x, z } }; rng() in [0, 1).
function Quests.defendSpawnPoints(beacon: any, squad: { any }, n: number, rng: () -> number): { any }
	local D = Quests.Defend
	local cx, cz = 0, 0
	for _, p in squad do
		cx += p.x / #squad
		cz += p.z / #squad
	end
	local dx, dz = beacon.x - cx, beacon.z - cz
	local base = if #squad > 0 and dx * dx + dz * dz >= 1 then math.atan2(dz, dx) else rng() * 2 * math.pi
	local half = math.rad(D.ArcDegrees) / 2
	local function nearest(x: number, z: number): number
		local best = math.huge
		for _, p in squad do
			best = math.min(best, math.sqrt((p.x - x) ^ 2 + (p.z - z) ^ 2))
		end
		return best
	end
	local out = {}
	for _ = 1, n do
		local a = base + (rng() * 2 - 1) * half
		local ux, uz = math.cos(a), math.sin(a)
		local r = D.RingMin + rng() * (D.RingMax - D.RingMin)
		-- walk out (or in) along the same bearing until the squad ring accepts the point
		for _ = 1, 40 do
			local d = nearest(beacon.x + ux * r, beacon.z + uz * r)
			if d < D.RingMin + 1 then
				r += 4
			elseif d > D.RingMax - 1 then
				r -= 4
			else
				break
			end
		end
		table.insert(out, { x = ux * r, z = uz * r })
	end
	return out
end

return Quests
