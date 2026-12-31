--!strict
-- FACTION RULES (pure, Lune-tested). Faction data lives in Shared/Factions/<id>.luau and is
-- validated by FactionSchema; see games/extract/docs/factions.md (the FACTION CONTRACT).
--
-- Standing per faction is stored in profile.factions[id] (see Stash.cleanFactions):
--   cp       spendable contribution points (some offers cost CP)
--   cpTotal  lifetime CP earned; it alone sets the tier (spending CP never lowers a tier)
--   quests   { [questKey] = { progress, claimed } }, questKey = "<questId>@<d|w><period>"
-- CP comes from quest rewards and from selling the faction's genre items to its vendor.
-- Every function takes `now` (os.time()) so tests can drive the daily/weekly rotation.

-- The offline harness and economy simulator load source chunks without a ModuleScript
-- or a relative require context. Load the same pure rules and catalogs there.
local function offlineModule(name: string): any
	local path = "games/extract/shared/src/shared/" .. name .. ".luau"
	local luneRequire: any = require
	return luneRequire("@lune/luau").load(luneRequire("@lune/fs").readFile(path), { debugName = path })()
end

local Merge = if script then require(script.Parent.RustLandsMerge) else offlineModule("RustLandsMerge")
local western = if script then require(script.Parent.Factions.western) else offlineModule("Factions/western")
local postapoc = if script then require(script.Parent.Factions.postapoc) else offlineModule("Factions/postapoc")
-- OT-510: the weekly FP allowance (spec 07 section 3, D209, D345). Every FP source but the
-- Convergence reward (Evolution, D292) pays through it.
local Cap = if script then require(script.Parent.FactionWeeklyCap) else offlineModule("FactionWeeklyCap")
-- OT-512: the D41 genre FP multiplier (spec 07 section 4, D210), off by default.
local Config = if script then require(script.Parent.Config) else offlineModule("Config")
local GenreMatrix = if script then require(script.Parent.GenreMatrix) else offlineModule("GenreMatrix")
local ClassKits = if script then require(script.Parent.ClassKits) else offlineModule("ClassKits")

local Faction = {}

-- The config the genre FP flag is read from (Config.GenreFpMultiplier). Tests may swap it.
Faction.Config = Config

Faction.DaySeconds = 86400
Faction.WeekSeconds = 7 * 86400
Faction.QuestKinds = { "extract_items", "deliver_items", "survive_raids", "drive_off" }

export type Standing = { cp: number, cpTotal: number, quests: { [string]: { progress: number, claimed: boolean } } }

-- `gear` (optional, view, buy and sell): the Stash module, passed by HubServer so weapon
-- offers and sales use instances (WeaponAffix.shopPrice / instanceValue; weapon-scaling.md
-- section 6) without requiring Stash here. Without it, weapons are counts.
local function offerUnitPrice(o: any, gear: any): number
	if gear and gear.isWeapon(o.itemId) then
		return gear.shopPrice(o.price, o.tier)
	end
	return o.price
end

function Faction.standing(profile: any, factionId: string): Standing
	local s = profile.factions[factionId]
	if not s then
		s = { cp = 0, cpTotal = 0, quests = {} }
		profile.factions[factionId] = s
	end
	return s
end

-- Tier number (1..#tiers) for a lifetime CP total.
function Faction.tierOf(faction: any, cpTotal: number): number
	local tier = 1
	for i, t in faction.tiers do
		if cpTotal >= t.cp then
			tier = i
		end
	end
	return tier
end

function Faction.addCp(s: Standing, amount: number)
	amount = math.max(0, math.floor(amount))
	s.cp += amount
	s.cpTotal += amount
end

-- OT-510: pays FP to a faction's standing through the weekly allowance. The counter lives on
-- the profile (`profile.fpWeek`, Stash.cleanFpWeek) and changes in the same record as the FP,
-- so one save holds both or neither. Returns the FP paid (never above what is left this week;
-- the Ashfall Union's two ledgers share one allowance).
--
-- OT-512 (spec 07 section 4, D41, D210, D292): with Config.GenreFpMultiplier on, the FP the
-- cap lets through is then multiplied by the player's class genre against the faction's
-- genre (GenreMatrix: own genre 1.10, hostile down to 0.60). The cap counts the base FP, so
-- an own-genre pairing can earn up to 660 FP a week and a hostile one up to 360.
function Faction.earnCp(profile: any, factionId: string, amount: number, now: number?): number
	local pay, counts = Cap.pay(profile.fpWeek, factionId, amount, now or os.time())
	profile.fpWeek = counts
	local gain = Faction.applyGenre(profile, factionId, pay.paid)
	if gain > 0 then
		Faction.addCp(Faction.standing(profile, factionId), gain)
	end
	return gain
end

-- Fusion FP is never multiplied (D41); it keeps its own ledger.
Faction.UnmultipliedFactions = table.freeze({ fusion = true })

-- The genre FP multiplier for a profile and faction: 1 while the flag is off, for Fusion,
-- and for an unpicked, unknown or genre-less class (GenreMatrix gives 1 for those). Faction
-- ids are their genre ids, so the faction's genre is its id.
function Faction.genreMultiplier(profile: any, factionId: string): number
	local cfg = Faction.Config
	if type(cfg) ~= "table" or cfg.GenreFpMultiplier ~= true then
		return 1
	end
	if Faction.UnmultipliedFactions[factionId] then
		return 1
	end
	local classId = if type(profile) == "table" then profile.class else nil
	return GenreMatrix.multiplier(ClassKits.forClass(classId).genre, factionId)
end

-- The FP a capped base amount pays after the genre multiplier, as a whole number.
function Faction.applyGenre(profile: any, factionId: string, paid: number): number
	local base = math.max(0, math.floor(paid))
	local m = Faction.genreMultiplier(profile, factionId)
	if m == 1 then
		return base
	end
	-- small epsilon so 100 * 1.10 stays 110 despite floating point
	return math.max(0, math.floor(base * m + 1e-9))
end

-- FP a faction can still pay this week.
function Faction.fpLeft(profile: any, factionId: string, now: number?): number
	return Cap.remaining(profile.fpWeek, factionId, now or os.time())
end

-- Day or week number for a rotation.
function Faction.period(rotation: string, now: number): number
	if rotation == "weekly" then
		return math.floor(now / Faction.WeekSeconds)
	end
	return math.floor(now / Faction.DaySeconds)
end

function Faction.questKey(q: any, period: number): string
	return `{q.id}@{if q.rotation == "weekly" then "w" else "d"}{period}`
end

local function hash(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 2147483647
	end
	return h
end

-- Whether a quest can be done today: every item exists, and raid quests have a map.
function Faction.questAvailable(faction: any, q: any, itemDb: any, mapList: { any }): boolean
	if q.items then
		for _, id in q.items do
			if not itemDb.get(id) then
				return false
			end
		end
	end
	if q.kind == "survive_raids" then
		for _, m in mapList do
			if Faction.mapCounts(faction, q, m.id, mapList) then
				return true
			end
		end
		return false
	end
	return true
end

-- Does an extraction from mapId count for this quest? q.maps if set, else every map whose
-- MapList theme equals the faction genre.
function Faction.mapCounts(faction: any, q: any, mapId: string, mapList: { any }): boolean
	if q.maps then
		return table.find(q.maps, mapId) ~= nil
	end
	for _, m in mapList do
		if m.id == mapId then
			return m.theme == faction.genre
		end
	end
	return false
end

-- A deterministic pick of `want` entries from `pool` (seeded by `seedId`, rotation and period).
local function pick(seedId: string, pool: { any }, want: number, rotation: string, period: number): { any }
	want = math.min(#pool, want)
	local seed = (hash(seedId .. rotation) + period * 7919) % 2147483647
	local function nextRandom(): number
		seed = (seed * 48271) % 2147483647
		return seed
	end
	-- partial Fisher-Yates
	for i = 1, want do
		local j = i + nextRandom() % (#pool - i + 1)
		pool[i], pool[j] = pool[j], pool[i]
	end
	local out = {}
	for i = 1, want do
		table.insert(out, pool[i])
	end
	return out
end

-- One faction's own pick (every faction but the Ashfall Union, and the Ashfall Union's two
-- records before OT-514): faction.rotation[rotation] quests from its own list.
function Faction.legacyPick(faction: any, rotation: string, period: number, itemDb: any, mapList: { any }): { any }
	local pool = {}
	for _, q in faction.quests or {} do
		if q.rotation == rotation and Faction.questAvailable(faction, q, itemDb, mapList) then
			table.insert(pool, q)
		end
	end
	return pick(faction.id, pool, (faction.rotation and faction.rotation[rotation]) or 0, rotation, period)
end

-- OT-514 (spec 07, D120, D136): the Ashfall Union offers one shared rotation, 3 daily and 2
-- weekly quests drawn from both old records' lists. Each quest stays on the record it came
-- from (its progress, claim and FP), so lifetime FP and quest keys keep their original ids.
Faction.AshfallRotation = table.freeze({ daily = 3, weekly = 2 })
Faction.AshfallSeed = "ashfall_union"

local mergedRecords: { [string]: any } = { western = western, postapoc = postapoc }

-- How many quests the shared rotation offers in a period: Faction.AshfallRotation, less the
-- slots a contracts swap takes (Quests.swappedRotation lowers `faction.rotation`). Each record
-- carries the same rotation counts as the shared rotation, so the swap is taken once for the
-- whole Union, and both records compute the same pick.
function Faction.ashfallCount(faction: any, rotation: string): number
	local shared = Faction.AshfallRotation[rotation] or 0
	local own = faction.rotation and faction.rotation[rotation]
	return if type(own) == "number" then math.max(0, math.min(shared, own)) else shared
end

-- The shared Ashfall Union pick for a period: { { quest, source } } in pick order. `faction`
-- (one of the two records) supplies its own quest list; the other comes from its data file.
function Faction.ashfallPick(faction: any, rotation: string, period: number, itemDb: any, mapList: { any }): { any }
	local pool = {}
	for _, id in Merge.Ids do
		local record = if id == faction.id then faction else mergedRecords[id]
		for _, q in (record and record.quests) or {} do
			if q.rotation == rotation and Faction.questAvailable(record, q, itemDb, mapList) then
				table.insert(pool, { quest = q, source = id })
			end
		end
	end
	return pick(Faction.AshfallSeed, pool, Faction.ashfallCount(faction, rotation), rotation, period)
end

-- The quests on offer for one rotation ("daily" | "weekly") in a period. For the Ashfall
-- Union's records, the shared pick's quests that belong to this record; for every other
-- faction, its own deterministic pick (seeded by faction id, rotation and period).
function Faction.rotationPick(faction: any, rotation: string, period: number, itemDb: any, mapList: { any }): { any }
	if not Merge.isMergedId(faction.id) then
		return Faction.legacyPick(faction, rotation, period, itemDb, mapList)
	end
	local out = {}
	for _, entry in Faction.ashfallPick(faction, rotation, period, itemDb, mapList) do
		if entry.source == faction.id then
			table.insert(out, entry.quest)
		end
	end
	return out
end

-- Active quests right now (both rotations), plus the previous period's (claimable only,
-- so finishing a quest just before midnight is not lost). Each entry: { quest, key, current }.
function Faction.activeQuests(faction: any, now: number, itemDb: any, mapList: { any }): { any }
	local out = {}
	for _, rotation in { "daily", "weekly" } do
		local p = Faction.period(rotation, now)
		for _, prev in { false, true } do
			local period = if prev then p - 1 else p
			for _, q in Faction.rotationPick(faction, rotation, period, itemDb, mapList) do
				table.insert(out, { quest = q, key = Faction.questKey(q, period), current = not prev })
			end
		end
	end
	return out
end

-- OT-510 (D345): a completed quest stays claimable for 7 days after its period, so a player
-- at the weekly FP cap can wait for the reset: daily quests of the last 7 days and weekly
-- quests of the last week. Past the active window (activeQuests), only a quest finished by
-- raid progress and not yet claimed can be claimed; a deliver quest is completed when its
-- items are handed in, so it follows the active window as before.
Faction.ClaimDays = 7

-- Splits a quest key into its rotation and period ("<id>@d<n>" or "<id>@w<n>").
function Faction.parseQuestKey(key: string): (string?, string?, number?)
	local id, tag, n = string.match(key, "^(.+)@([dw])(%-?%d+)$")
	if not id then
		return nil, nil, nil
	end
	return id, if tag == "w" then "weekly" else "daily", tonumber(n)
end

-- Whether a key's period is still inside the claim window at `now`.
function Faction.inClaimWindow(key: string, now: number): boolean
	local _, rotation, period = Faction.parseQuestKey(key)
	if not rotation or not period then
		return false
	end
	local back = Faction.period(rotation, now) - period
	return back >= 0 and back <= (if rotation == "weekly" then 1 else Faction.ClaimDays)
end

-- An older quest (past the active window, inside the claim window) for a key, or nil.
-- The entry is { quest, key, current = false, older = true }.
--
-- OT-514: an Ashfall Union quest saved from a record's own pick before the shared rotation
-- (Faction.legacyPick) is carried: `carried = true`, and `current` while its period is the
-- current one, so it keeps taking raid progress until it is finished or expires. Like every
-- older quest, it is claimable only with a saved entry (Faction.claim).
function Faction.olderQuest(faction: any, key: string, now: number, itemDb: any, mapList: { any }): any
	if not Faction.inClaimWindow(key, now) then
		return nil
	end
	local id, rotation, period = Faction.parseQuestKey(key)
	for _, q in Faction.rotationPick(faction, rotation :: string, period :: number, itemDb, mapList) do
		if q.id == id and q.kind ~= "deliver_items" then
			return { quest = q, key = key, current = false, older = true }
		end
	end
	if Merge.isMergedId(faction.id) then
		for _, q in Faction.legacyPick(faction, rotation :: string, period :: number, itemDb, mapList) do
			if q.id == id and q.kind ~= "deliver_items" then
				local current = period == Faction.period(rotation :: string, now)
				return { quest = q, key = key, current = current, older = true, carried = true }
			end
		end
	end
	return nil
end

-- OT-514: the Ashfall Union quests this profile carries from before the shared rotation that
-- are still in their period and unfinished: saved, unclaimed entries not in the active list.
function Faction.carriedQuests(profile: any, faction: any, now: number, itemDb: any, mapList: { any }): { any }
	local out = {}
	local s = profile.factions[faction.id]
	if not s or not Merge.isMergedId(faction.id) then
		return out
	end
	local active: { [string]: boolean } = {}
	for _, a in Faction.activeQuests(faction, now, itemDb, mapList) do
		active[a.key] = true
	end
	local keys: { string } = {}
	for key, e in s.quests do
		if not active[key] and not e.claimed then
			table.insert(keys, key)
		end
	end
	table.sort(keys)
	for _, key in keys do
		local a = Faction.olderQuest(faction, key, now, itemDb, mapList)
		if a and a.carried and a.current then
			table.insert(out, a)
		end
	end
	return out
end

-- Drop progress for quests that are no longer active or claimable.
function Faction.prune(profile: any, factions: { any }, now: number, itemDb: any, mapList: { any })
	for _, f in factions do
		local s = profile.factions[f.id]
		if s then
			local keep: { [string]: boolean } = {}
			for _, a in Faction.activeQuests(f, now, itemDb, mapList) do
				keep[a.key] = true
			end
			for key, e in s.quests do
				-- OT-510: unclaimed progress stays for the claim window; claimed markers go
				-- with the active window, as before
				if not keep[key] and (e.claimed or not Faction.inClaimWindow(key, now)) then
					s.quests[key] = nil
				end
			end
		end
	end
end

-- Raid report (map server, at extraction; saved in the same record as the extraction, so
-- it cannot be credited twice). info = { mapId, result, carried, driveOffs }.
-- Only extractions count: you report back alive. Updates current-period quests only.
function Faction.recordRaid(profile: any, factions: { any }, info: any, now: number, itemDb: any, mapList: { any })
	if info.result ~= "extracted" then
		return
	end
	for _, f in factions do
		if f.status == "open" then
			local entries = Faction.activeQuests(f, now, itemDb, mapList)
			-- OT-514: carried Ashfall Union quests keep taking progress until finished
			for _, a in Faction.carriedQuests(profile, f, now, itemDb, mapList) do
				table.insert(entries, a)
			end
			for _, a in entries do
				local q = a.quest
				if a.current and q.kind ~= "deliver_items" then
					local add = 0
					if q.kind == "extract_items" then
						for _, id in q.items do
							add += info.carried[id] or 0
						end
					elseif q.kind == "survive_raids" then
						add = if Faction.mapCounts(f, q, info.mapId, mapList) then 1 else 0
					elseif q.kind == "drive_off" then
						add = info.driveOffs or 0
					end
					if add > 0 then
						local s = Faction.standing(profile, f.id)
						local e: { progress: number, claimed: boolean } = s.quests[a.key]
							or { progress = 0, claimed = false }
						e.progress = math.min(q.count, e.progress + add)
						s.quests[a.key] = e
					end
				end
			end
		end
	end
end

local function findActive(faction: any, key: string, now: number, itemDb: any, mapList: { any }): any
	for _, a in Faction.activeQuests(faction, now, itemDb, mapList) do
		if a.key == key then
			return a
		end
	end
	return Faction.olderQuest(faction, key, now, itemDb, mapList)
end

-- How far a quest is: deliver quests count the matching items in the stash.
function Faction.progressOf(profile: any, faction: any, a: any): number
	local q = a.quest
	local s = profile.factions[faction.id]
	if q.kind == "deliver_items" then
		local have = 0
		for _, id in q.items do
			have += profile.stash[id] or 0
		end
		return math.min(q.count, have)
	end
	local e = s and s.quests[a.key]
	return if e then math.min(q.count, e.progress) else 0
end

-- Claim a finished quest. Returns ok, error text, and what was paid { coins, cp, cpFull }:
-- at the weekly cap the Credits and items are paid in full and only the FP left (OT-510).
function Faction.claim(
	profile: any,
	faction: any,
	key: string,
	now: number,
	itemDb: any,
	mapList: { any },
	cap: number
): (boolean, string?, any)
	if faction.status ~= "open" then
		return false, "This faction is not open yet."
	end
	local a = findActive(faction, key, now, itemDb, mapList)
	if not a then
		return false, "That quest has expired."
	end
	local q = a.quest
	local s = Faction.standing(profile, faction.id)
	if a.older and s.quests[key] == nil then
		return false, "That quest has expired."
	end
	local e: { progress: number, claimed: boolean } = s.quests[key] or { progress = 0, claimed = false }
	if e.claimed then
		return false, "Already claimed."
	end
	if Faction.progressOf(profile, faction, a) < q.count then
		return false, "Not finished yet."
	end
	if q.kind == "deliver_items" then
		local need = q.count
		local take: { [string]: number } = {}
		-- hand in the cheapest matching items first
		local order = table.clone(q.items)
		table.sort(order, function(x: string, y: string): boolean
			local ix, iy = itemDb.get(x), itemDb.get(y)
			return (if ix then ix.value else 0) < (if iy then iy.value else 0)
		end)
		for _, id in order do
			local n = math.min(need, profile.stash[id] or 0)
			if n > 0 then
				take[id] = n
				need -= n
			end
		end
		if need > 0 then
			return false, "Not finished yet."
		end
		for id, n in take do
			local left = (profile.stash[id] or 0) - n
			profile.stash[id] = if left > 0 then left else nil
		end
		e.progress = q.count
	end
	e.claimed = true
	s.quests[key] = e
	local r = q.rewards or {}
	profile.coins += r.coins or 0
	local cpFull = math.max(0, math.floor(r.cp or 0))
	local cpPaid = Faction.earnCp(profile, faction.id, cpFull, now)
	for id, n in r.items or {} do
		if itemDb.get(id) then
			profile.stash[id] = math.min(cap, (profile.stash[id] or 0) + n)
		end
	end
	return true, nil, { coins = r.coins or 0, cp = cpPaid, cpFull = cpFull }
end

local function offerKind(offer: any, item: any): string
	if offer.cosmeticId ~= nil then
		return "cosmetic"
	end
	return if item and item.category == "weapon" then "weapon" else "consumable"
end

local function shopStanding(profile: any, faction: any): (number, number, number)
	if Merge.isMergedId(faction.id) then
		local merged = Merge.combinedStanding(profile.factions)
		return merged.cp, merged.cpTotal, merged.tier
	end
	local s = profile.factions[faction.id]
	local lifetime = if s then s.cpTotal else 0
	return if s then s.cp else 0, lifetime, Faction.tierOf(faction, lifetime)
end

-- Called only after checking affordability. Keep lifetime CP and quests on their original ids.
local function spendCp(profile: any, id: string, price: number)
	if not Merge.isMergedId(id) then
		Faction.standing(profile, id).cp -= price
		return
	end
	local own = profile.factions[id]
	if own then
		local paid = math.min(own.cp, price)
		own.cp -= paid
		price -= paid
	end
	if price > 0 then
		local other = if id == "western" then "postapoc" else "western"
		profile.factions[other].cp -= price
	end
end

-- Returns ok, error text, and the authoritative CP receipt for CP-only offers.
function Faction.buy(
	profile: any,
	faction: any,
	offerId: string,
	count: number,
	itemDb: any,
	cap: number,
	gear: any?
): (boolean, string?, { spent: number, balance: number, count: number }?)
	if faction.status ~= "open" then
		return false, "This faction is not open yet."
	end
	local offer = nil
	for _, o in faction.shop do
		if o.id == offerId then
			offer = o
			break
		end
	end
	if not offer then
		return false, nil
	end
	local item = if offer.itemId ~= nil then itemDb.get(offer.itemId) else nil
	if not item and offer.cosmeticId == nil then
		return false, nil
	end
	if not (count >= 1 and count <= 20 and count % 1 == 0) then
		return false, nil
	end

	local available, _, tier = shopStanding(profile, faction)
	if tier < offer.tier then
		return false, `Needs {faction.tiers[offer.tier].name} standing (tier {offer.tier}).`
	end
	if offer.price == nil then
		local kind = offerKind(offer, item)
		if kind ~= "consumable" then
			count = 1
		end
		if kind == "cosmetic" and profile.cosmetics.owned[offer.cosmeticId] then
			return false, "Already owned."
		end
		local cp = offer.cpPrice * count
		if available < cp then
			return false, "Not enough faction points."
		end

		-- Catalog checks and capacity before any mutation. A valid CP offer can only
		-- spend the requested, deliverable quantity. No yielding in the purchase.
		if kind == "weapon" then
			local spec = if gear then gear.exclusiveSpec(offer, itemDb) else nil
			if not spec then
				return false, nil
			end
			if #profile.gear >= gear.MaxGear then
				return false, "Your stash has no room for more weapons."
			end
			table.insert(profile.gear, gear.exclusiveGear(profile, offer.itemId, spec))
		elseif kind == "cosmetic" then
			profile.cosmetics.owned[offer.cosmeticId] = true
		else
			local current = profile.stash[offer.itemId] or 0
			if current + count > cap then
				return false, "Your stash has no room for that many items."
			end
			profile.stash[offer.itemId] = current + count
		end
		spendCp(profile, faction.id, cp)
		return true, nil, { spent = cp, balance = available - cp, count = count }
	end

	-- Compatibility while the existing coin shops (including their old surcharges)
	-- migrate. Their pricing and count-vs-instance behavior are unchanged.
	local weapon = gear ~= nil and gear.isWeapon(offer.itemId)
	local coins = offerUnitPrice(offer, gear) * count
	local cp = (offer.cpPrice or 0) * count
	if profile.coins < coins then
		return false, "Not enough Credits."
	end
	if available < cp then
		return false, "Not enough faction points."
	end
	if weapon and #profile.gear + count > gear.MaxGear then
		return false, "Your stash has no room for more weapons."
	end
	profile.coins -= coins
	spendCp(profile, faction.id, cp)
	if weapon then
		for _ = 1, count do
			table.insert(profile.gear, (gear.shopGear(profile, offer.itemId, offer.price, offer.tier)))
		end
	else
		profile.stash[offer.itemId] = math.min(cap, (profile.stash[offer.itemId] or 0) + count)
	end
	return true, nil
end

-- Empty clears the selection. No other input changes ownership or equips an unowned beam.
function Faction.equipCosmetic(profile: any, cosmeticId: string, cosmetics: any): boolean
	if cosmeticId == "" then
		profile.cosmetics.beam = nil
	elseif profile.cosmetics.owned[cosmeticId] == true and cosmetics.isCosmetic(cosmeticId) then
		profile.cosmetics.beam = cosmeticId
	else
		return false
	end
	return true
end

-- What a sale would pay now, without changing anything (OT-510, D345): the Credits in full,
-- the FP before and after the weekly cap. The hub shows the reduced FP before the player
-- confirms. Returns coins, cpFull, cpPaid (all 0 if the sale is not allowed).
function Faction.sellPreview(
	profile: any,
	faction: any,
	itemId: string,
	count: number,
	itemDb: any,
	gear: any?,
	now: number?
): (number, number, number)
	if faction.status ~= "open" or count < 1 then
		return 0, 0, 0
	end
	local coins = 0
	if gear and (gear.isUid(itemId) or gear.isWeapon(itemId)) then
		local sold: { any } = {}
		if gear.isUid(itemId) then
			local g = gear.findGear(profile.gear, itemId)
			if g and not g.bound then
				sold = { g }
			end
		else
			sold = gear.cheapestGear(profile, itemId, count, itemDb, nil, true)
			if #sold < count then
				return 0, 0, 0
			end
		end
		if #sold == 0 or not table.find(faction.sellItems or {}, sold[1].id) then
			return 0, 0, 0
		end
		for _, g in sold do
			coins += gear.gearValue(g, itemDb)
		end
	else
		local item = itemDb.get(itemId)
		if not table.find(faction.sellItems or {}, itemId) or not item or (profile.stash[itemId] or 0) < count then
			return 0, 0, 0
		end
		coins = item.value * count
	end
	local cpFull = math.floor(coins * faction.cpPerCoin)
	local capped = math.min(cpFull, Faction.fpLeft(profile, faction.id, now))
	return coins, cpFull, Faction.applyGenre(profile, faction.id, capped)
end

-- Sell a genre item to the faction: the trader's price in coins plus CP.
-- Returns coins, cp (0, 0 if not allowed). OT-510: the Credits are paid in full and the CP
-- only up to what the weekly allowance has left; the returned cp is the CP actually paid.
-- `itemId` may be a gear uid (with `gear`): that one instance sells at its instance value.
-- A weapon catalog id sells the cheapest unpacked instances first.
function Faction.sell(
	profile: any,
	faction: any,
	itemId: string,
	count: number,
	itemDb: any,
	gear: any?,
	now: number?
): (number, number)
	if gear and (gear.isUid(itemId) or gear.isWeapon(itemId)) then
		if faction.status ~= "open" or count < 1 then
			return 0, 0
		end
		local sold: { any } = {}
		if gear.isUid(itemId) then
			local g = gear.findGear(profile.gear, itemId)
			if g and not g.bound then
				sold = { g }
			end
		else
			sold = gear.cheapestGear(profile, itemId, count, itemDb, nil, true)
			if #sold < count then
				return 0, 0
			end
		end
		if #sold == 0 or not table.find(faction.sellItems or {}, sold[1].id) then
			return 0, 0
		end
		local coins = 0
		for _, g in sold do
			coins += gear.gearValue(g, itemDb)
			gear.takeGear(profile, g.uid)
		end
		profile.coins += coins
		return coins, Faction.earnCp(profile, faction.id, math.floor(coins * faction.cpPerCoin), now)
	end
	if faction.status ~= "open" or not table.find(faction.sellItems or {}, itemId) then
		return 0, 0
	end
	local item = itemDb.get(itemId)
	if not item or count < 1 or (profile.stash[itemId] or 0) < count then
		return 0, 0
	end
	local left = profile.stash[itemId] - count
	profile.stash[itemId] = if left > 0 then left else nil
	local coins = item.value * count
	profile.coins += coins
	return coins, Faction.earnCp(profile, faction.id, math.floor(coins * faction.cpPerCoin), now)
end

-- Display data for the hub UI (sent to the owning client; no secrets).
function Faction.view(profile: any, faction: any, now: number, itemDb: any, mapList: { any }, gear: any?): any
	local s = profile.factions[faction.id] or { cp = 0, cpTotal = 0, quests = {} }
	local cp, cpTotal, tier = shopStanding(profile, faction)
	local nextTier = faction.tiers[tier + 1]
	local offers = {}
	for _, o in faction.shop or {} do
		local item = if o.itemId then itemDb.get(o.itemId) else nil
		local kind = offerKind(o, item)
		local spec = if o.price == nil and kind == "weapon" and gear then gear.exclusiveSpec(o, itemDb) else nil
		table.insert(offers, {
			id = o.id,
			itemId = o.itemId,
			cosmeticId = o.cosmeticId,
			kind = kind,
			price = if o.price ~= nil then offerUnitPrice(o, gear) else nil,
			cpPrice = o.cpPrice or 0,
			rarity = if spec then spec.rarity else nil,
			level = if spec then spec.level else nil,
			prefixes = if spec then spec.prefixes else nil,
			owned = kind == "cosmetic" and profile.cosmetics.owned[o.cosmeticId] == true,
			tier = o.tier,
			tierName = faction.tiers[o.tier].name,
			locked = tier < o.tier,
		})
	end
	local quests = {}
	if faction.status == "open" then
		local listed = Faction.activeQuests(faction, now, itemDb, mapList)
		local seen: { [string]: boolean } = {}
		for _, a in listed do
			seen[a.key] = true
		end
		-- OT-510: finished, unclaimed quests from earlier in the claim window
		local older: { string } = {}
		for key, e in s.quests do
			if not seen[key] and not e.claimed then
				table.insert(older, key)
			end
		end
		table.sort(older)
		for _, key in older do
			local a = Faction.olderQuest(faction, key, now, itemDb, mapList)
			if a then
				table.insert(listed, a)
			end
		end
		for _, a in listed do
			local e = s.quests[a.key]
			local claimed = e ~= nil and e.claimed
			if a.current or (not claimed and Faction.progressOf(profile, faction, a) >= a.quest.count) then
				table.insert(quests, {
					key = a.key,
					name = a.quest.name,
					text = a.quest.text,
					rotation = a.quest.rotation,
					kind = a.quest.kind,
					progress = Faction.progressOf(profile, faction, a),
					count = a.quest.count,
					claimed = claimed,
					rewards = a.quest.rewards,
					expiring = not a.current,
				})
			end
		end
	end
	return {
		id = faction.id,
		name = faction.name,
		genre = faction.genre,
		status = faction.status,
		description = faction.description,
		npcName = faction.npc.name,
		tier = tier,
		tierName = faction.tiers[tier].name,
		tierCount = #faction.tiers,
		cp = cp,
		cpTotal = cpTotal,
		nextTierCp = if nextTier then nextTier.cp else nil,
		cpPerCoin = faction.cpPerCoin,
		sellItems = faction.sellItems or {},
		offers = offers,
		shopLists = if Merge.isMergedId(faction.id) then Merge.shopLists(western, postapoc) else nil,
		quests = quests,
		fpLeft = Faction.fpLeft(profile, faction.id, now), -- OT-510: FP this faction can still pay this week
		fpAllowance = Cap.Allowance,
	}
end

return Faction
