--!strict
-- QuestService (OT-137, docs/quests.md sections 6 and 8). The server side of contracts:
--   * loads the contract pools (Shared/Quests/contracts) once,
--   * offers each player the current contracts for their factions (Quests.offers, rank-gated),
--   * handles the one QuestAction request (accept / abandon / claim / share) in the hub,
--   * counts objective events in a raid (QuestService.report) for every squad member who holds
--     the contract, in memory, and commits them at extraction (QuestService.onExtract), so the
--     progress is written in the same save as the extraction,
--   * pays a claim and checks the caps in the same save (Quests.claim, then one ProfileStore.save),
--   * keeps the `ex_quest` player attribute (the HUD tracker) and sends `QuestState` (display only).
-- Objective modules (OT-139 eliminate, OT-140 capture, OT-166 scavenge) call registerObjective and report;
-- the contract board (OT-138) calls start in the hub. Nothing here trusts the client.
-- Analytics (OT-170, docs/analytics.md): quest_accept, quest_abandon, quest_claim, quest_complete
-- (at extraction) and quest_fail, with coarse enums only (never a contract id or offer key).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Faction = require(Shared:WaitForChild("Faction"))
local FactionRegistry = require(Shared:WaitForChild("FactionRegistry"))
local ItemDb = require(Shared:WaitForChild("ItemDb"))
local MapList = require(Shared:WaitForChild("MapList"))
local Quests = require(Shared:WaitForChild("Quests"))
local RemoteArgs = require(Shared:WaitForChild("RemoteArgs"))
local Stash = require(Shared:WaitForChild("Stash"))

local AntiCheat = require(script.Parent.AntiCheat)
local ProfileStore = require(script.Parent.ProfileStore)
local Remotes = require(script.Parent.Remotes)

local QuestService = {}

QuestService.Attribute = "ex_quest"

local contractList: { any }? = nil
local contractById: { [string]: any } = {}
local objectives: { [string]: (any, any) -> number } = {}
-- this raid's uncommitted progress: [player][offerKey] = count (lost on death or leaving)
local raidProgress: { [Player]: { [string]: number } } = {}
local squadOf: ((Player) -> { Player })? = nil
local started = false
local analytics: any = nil

-- The Analytics sink, required on first use (offline loaders with a fixed module map are
-- unchanged); analytics never blocks a quest, so a missing sink just logs nothing.
local function sink(): any
	if not analytics then
		local ok, m = pcall(function()
			return require(script.Parent.Analytics) :: any
		end)
		analytics = if ok then m else nil
	end
	return analytics
end

-- A contract's coarse analytics fields: its faction (or "freelance"), tier and objective.
function QuestService.analyticsFields(c: any): { [string]: string }
	local kind = if table.find(Quests.Kinds, c.kind) then c.kind else "other"
	return { faction = c.faction or "freelance", rotation = c.tier, kind = kind }
end

-- One quest analytics event (accept, abandon, claim, complete, fail) for a contract. A
-- failure uses a reason in place of the tier. Fails open.
local function note(player: Player, event: string, c: any, reason: string?)
	local Analytics = sink()
	if not Analytics or not c then
		return
	end
	local fields: any = QuestService.analyticsFields(c)
	pcall(function()
		if event == "accept" then
			Analytics.log(player, "quest_accept", fields)
		elseif event == "abandon" then
			Analytics.log(player, "quest_abandon", fields)
		elseif event == "claim" then
			Analytics.log(player, "quest_claim", { faction = fields.faction, rotation = fields.rotation })
		elseif event == "complete" then
			Analytics.log(player, "quest_complete", fields)
		elseif event == "fail" then
			Analytics.log(player, "quest_fail", { faction = fields.faction, reason = reason, kind = fields.kind })
		end
	end)
end

-- The pools as data tables (Shared/Quests/contracts/*). Test-only pools are skipped.
local function poolModules(): { any }
	local pools = {}
	local folder = Shared:WaitForChild("Quests"):FindFirstChild("contracts")
	if folder then
		for _, m in folder:GetChildren() do
			if m:IsA("ModuleScript") then
				local ok, pool = pcall(require, m)
				if ok then
					table.insert(pools, pool)
				else
					warn(`[Quests] {m.Name} failed to load: {pool}`)
				end
			end
		end
	end
	return pools
end

-- Every offerable contract (valid and available), loaded once.
function QuestService.contracts(): { any }
	if contractList then
		return contractList
	end
	local factions: { [string]: boolean } = {}
	for _, f in FactionRegistry.all() do
		factions[f.id] = true
	end
	-- sold: a scavenge contract may not ask for anything a shop sells (OT-166). Required here,
	-- not at the top, so offline loaders with a fixed module map are unchanged.
	local sold = Quests.soldItems(require(Shared:WaitForChild("Shop")) :: any, FactionRegistry.all())
	local list, errs = Quests.loadPools(
		poolModules(),
		{ itemDb = ItemDb, mapList = MapList, config = Config, factions = factions, sold = sold }
	)
	for _, e in errs do
		warn("[Quests] " .. e)
	end
	contractList = list
	for _, c in list do
		contractById[c.id] = c
	end
	return list
end

-- Replace the pools (tests and tools); nil reloads from Shared on the next call.
function QuestService.setContracts(list: { any }?)
	contractList = list
	table.clear(contractById)
	if list then
		for _, c in list do
			contractById[c.id] = c
		end
	end
end

-- An objective module counts events of one kind: fn(contract, event) -> progress to add.
function QuestService.registerObjective(kind: string, fn: (any, any) -> number)
	objectives[kind] = fn
end

-- Who shares progress with a player (the raid server's squad). Default: everyone on this
-- server, since a raid server holds one squad.
function QuestService.setSquadProvider(fn: ((Player) -> { Player })?)
	squadOf = fn
end

local function contractFor(key: string): any
	local id = Quests.parseKey(key)
	if not id then
		return nil
	end
	QuestService.contracts()
	return contractById[id]
end

-- The contracts the block holds, by offer key.
function QuestService.byKey(block: any): { [string]: any }
	local out: { [string]: any } = {}
	for key in block.active do
		local c = contractFor(key)
		if c then
			out[key] = c
		end
	end
	return out
end

-- OT-265: the stage of the profile's open time-specific contract, or nil. Read from the
-- server-loaded profile only (the raid server's time-of-day override, RaidManager).
function QuestService.timeStageOf(profile: any, now: number): string?
	if type(profile) ~= "table" or type(profile.quests) ~= "table" then
		return nil
	end
	local block = Quests.block(profile)
	local _, stage = Quests.activeTimeQuest(block, QuestService.byKey(block), now)
	return stage
end

-- OT-196: the reward taper (RewardTaper), looked up by name; nil where there is none (the
-- offline harnesses give this module no such sibling), and then nothing is tapered.
local requireByName: (any) -> any = require :: any
local function rewardTaper(): any?
	local ok, module = pcall(function()
		return (script.Parent :: any).RewardTaper
	end)
	return if ok and module then requireByName(module) else nil
end

-- OT-196: a contract as it pays this profile: coins, CP and components times the taper of the
-- player's level against the contract's band (enemy_levels.md 6.2; gear is paid in full).
function QuestService.taperedContract(profile: any, c: any): any
	local taper = rewardTaper()
	if not taper or c == nil then
		return c
	end
	local t = taper.factor(Stash.level(profile.xp or 0), taper.contractBand(c, MapList))
	return taper.contract(c, t, ItemDb)
end

local function rankOf(profile: any, factionId: string?): number
	if not factionId then
		return 0
	end
	local f = FactionRegistry.get(factionId)
	local s = profile.factions and profile.factions[factionId]
	return if f then Faction.tierOf(f, if s then s.cpTotal else 0) else 0
end

-- The contracts offered to this profile right now: for every open faction its daily and
-- weekly contracts and its next questline step, plus the freelance jobs.
function QuestService.offersFor(profile: any, now: number): { any }
	local list = QuestService.contracts()
	local block = Quests.block(profile)
	local out = {}
	for _, f in FactionRegistry.all() do
		if f.status == "open" then
			for _, o in Quests.offers(list, f.id, now, Config.Quests.Offers) do
				table.insert(out, o)
			end
			for _, o in Quests.lineOffers(list, block, f.id) do
				table.insert(out, o)
			end
		end
	end
	for _, o in Quests.offers(list, "freelance", now, { daily = Config.Quests.FreelanceOffers, weekly = 0 }) do
		table.insert(out, o)
	end
	-- OT-196: no gear or blueprint contract more than 14 levels above its band
	local taper = rewardTaper()
	if taper then
		local level = Stash.level(profile.xp or 0)
		local kept = {}
		for _, o in out do
			if taper.offerAllowed(o.contract, level, taper.contractBand(o.contract, MapList), ItemDb) then
				table.insert(kept, o)
			end
		end
		out = kept
	end
	return out
end

local function findOffer(profile: any, key: string, now: number): any
	for _, o in QuestService.offersFor(profile, now) do
		if o.key == key then
			return o
		end
	end
	return nil
end

-- The QuestState snapshot: display data only (no rule runs on the client).
function QuestService.view(profile: any, now: number): any
	local block = Quests.block(profile)
	Quests.resetCaps(block, now)
	local active, offers = {}, {}
	for key, e in block.active do
		local c = contractFor(key)
		if c and e.state ~= "claimed" then
			table.insert(active, Quests.card(QuestService.taperedContract(profile, c), key, e)) -- OT-196: as paid
		end
	end
	for _, o in QuestService.offersFor(profile, now) do
		local held = block.active[o.key]
		if o.current and not held then
			local card = Quests.card(QuestService.taperedContract(profile, o.contract), o.key, nil)
			card.locked = o.contract.faction ~= nil and rankOf(profile, o.contract.faction) < (o.contract.rank or 1)
			table.insert(offers, card)
		end
	end
	local function byKeyOrder(a: any, b: any): boolean
		return a.key < b.key
	end
	table.sort(active, byKeyOrder)
	table.sort(offers, byKeyOrder)
	local caps, cfg = block.caps, Config.Quests
	return {
		active = active,
		offers = offers,
		caps = {
			payoutsLeft = math.max(0, math.min(cfg.DayPayouts - caps.dayPaid, cfg.WeekPayouts - caps.weekPaid)),
			coinsLeft = math.max(0, cfg.DayCoins - caps.dayCoins),
			cpLeft = math.max(0, cfg.DayCp - caps.dayCp),
		},
	}
end

-- The ex_quest attribute: committed progress plus this raid's, per open contract.
local function refreshAttribute(player: Player, profile: any)
	local block = Quests.block(profile)
	local pending = raidProgress[player]
	local shown = { active = {} } :: any
	for key, e in block.active do
		local p = if type(e.progress) == "number" then e.progress else 0
		shown.active[key] = { progress = p + (if pending then pending[key] or 0 else 0), state = e.state }
	end
	local byKey = QuestService.byKey(block)
	for key, e in shown.active do
		local c = byKey[key]
		if c then
			e.progress = math.min(c.target.count, e.progress)
		end
	end
	player:SetAttribute(QuestService.Attribute, Quests.attribute(shown, byKey))
end

function QuestService.sendState(player: Player)
	local profile = ProfileStore.get(player)
	if not profile then
		return
	end
	refreshAttribute(player, profile)
	Remotes.fire("QuestState", player, QuestService.view(profile, os.time()))
end

-- One validated request against a profile (no saving). Returns ok, the message for the
-- player, and whether the profile changed (the caller saves once if it did). `player`, when
-- given, gets the quest analytics events (contracts that expired, then the action's own).
function QuestService.act(
	profile: any,
	request: { action: string, id: string },
	now: number,
	player: Player?
): (boolean, string, boolean)
	local block = Quests.block(profile)
	local open: { [string]: boolean } = {}
	for k, e in block.active do
		if e.state ~= "claimed" then
			open[k] = true
		end
	end
	Quests.prune(block, now)
	if player then
		for k in open do
			if block.active[k] == nil then
				note(player, "fail", contractFor(k), "expired")
			end
		end
	end
	local key = request.id
	if request.action == "accept" then
		local offer = findOffer(profile, key, now)
		-- OT-265: the held contracts by key, so a second time-specific quest is refused
		local rank = if offer then rankOf(profile, offer.contract.faction) else 0
		local ok, err = Quests.accept(block, offer, now, Config, rank, QuestService.byKey(block))
		if ok and player then
			note(player, "accept", (offer :: any).contract)
		end
		return ok, if ok then "Contract accepted." else err or "Cannot accept that.", ok
	elseif request.action == "abandon" then
		local ok, err = Quests.abandon(block, key)
		if ok and player then
			note(player, "abandon", contractFor(key))
		end
		return ok, if ok then "Contract abandoned." else err or "Cannot abandon that.", ok
	elseif request.action == "share" then
		local ok, err = Quests.share(block, key)
		return ok, if ok then "Contract shared with your squad." else err or "Cannot share that.", ok
	elseif request.action == "claim" then
		local paid = QuestService.taperedContract(profile, contractFor(key)) -- OT-196
		local ok, err = Quests.claim(profile, key, paid, now, Config, ItemDb, Config.StashItemCap)
		if ok then
			Stash.normalizeGear(profile, Config) -- weapon rewards become instances
			if player then
				note(player, "claim", contractFor(key))
			end
		end
		return ok, if ok then "Contract complete. Rewards added." else err or "Cannot claim that.", ok
	end
	return false, "Unknown request.", false
end

-- In a raid: an objective event by `player` ({ kind = ..., ... }) adds progress to every
-- contract it matches, for every squad member who holds that contract (shared progress).
-- Kept in memory until extraction; returns the number of member contracts that moved.
function QuestService.report(player: Player, event: any): number
	local squad = if squadOf then squadOf(player) else Players:GetPlayers()
	if not table.find(squad, player) then
		table.insert(squad, player)
	end
	local holders: { [Player]: any } = {}
	for _, member in squad do
		local profile = ProfileStore.get(member)
		if profile then
			holders[member] = Quests.block(profile)
		end
	end
	local moved = 0
	local seen: { [string]: boolean } = {}
	for _, block in holders do
		for key in block.active do
			if not seen[key] then
				seen[key] = true
				local c = contractFor(key)
				local add = if c then Quests.progressFor(c, event, objectives) else 0
				if add > 0 then
					for _, member in Quests.whoCounts(holders, key) do
						local pending = raidProgress[member] or {}
						raidProgress[member] = pending
						pending[key] = math.min(c.target.count, (pending[key] or 0) + add)
						moved += 1
					end
				end
			end
		end
	end
	for member in holders do
		local profile = ProfileStore.get(member)
		if profile then
			refreshAttribute(member, profile)
		end
	end
	return moved
end

-- At extraction, before the extraction's save: commit this raid's progress (contracts at
-- their count become "ready"). Returns the offer keys made ready.
function QuestService.onExtract(player: Player, profile: any, mapId: string): { string }
	local block = Quests.block(profile)
	local ready = Quests.commitRaid(block, raidProgress[player] or {}, QuestService.byKey(block), mapId, MapList)
	raidProgress[player] = nil
	for _, key in ready do
		note(player, "complete", contractFor(key))
	end
	refreshAttribute(player, profile)
	return ready
end

-- Death, time-out or leaving: this raid's progress is lost (nothing pays). Each contract
-- that had progress in this raid logs one quest_fail.
function QuestService.clearRaid(player: Player)
	local pending = raidProgress[player]
	if pending then
		for key, n in pending do
			if n > 0 then
				note(player, "fail", contractFor(key), "raid_lost")
			end
		end
	end
	raidProgress[player] = nil
end

-- Hub: bind the QuestAction request. Safe to call more than once.
function QuestService.start()
	if started then
		return
	end
	started = true
	Remotes.on("QuestAction", Config.Quests.ActionInterval, function(player: Player, raw: any)
		local request = RemoteArgs.questAction(raw)
		if not request then
			return AntiCheat.flag(player, "bad_args", "QuestAction")
		end
		local profile = ProfileStore.get(player)
		if not profile then
			return
		end
		local _, text, changed = QuestService.act(profile, request, os.time(), player)
		if changed then
			ProfileStore.save(player)
		end
		Remotes.fire("Message", player, text)
		QuestService.sendState(player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		raidProgress[player] = nil
	end)
end

return QuestService
