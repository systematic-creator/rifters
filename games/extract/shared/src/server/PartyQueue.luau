--!strict
-- The same-Hub party, ready-up and launch service behind the Central Rift Portal (OT-237, H7,
-- D178). The rules are PartyQueueRules (pure, tested); this module owns the Book, the portal's
-- own remotes and the deploy.
--
--   * Remotes: HubRiftPortalBoot makes ReplicatedStorage.PartyQueue with "Request" (client ->
--     server, one flat table; bound to PartyQueue.onRequest), "State" (server -> client, the
--     player's view) and "Open" (server -> client, open the Ready-Up Panel). Net, Remotes and
--     RemoteArgs are not touched (other listings own them).
--   * Every request is rate-limited per player and checked for shape (PartyQueueRules.
--     parseRequest) and meaning (the rules: leader only, caps, locked maps, ready checks);
--     shape failures and floods are flagged to AntiCheat like Remotes.on does.
--   * Launch: the same deploy as a gateway squad (HubServer's launch): clamp the loadout,
--     Stash.beginRaid, save, then Teleport.toMap with the map's default region and rift (Drop
--     Select defaults unchanged). A failed save or teleport puts the loadout back.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local HubDistricts = require(Shared:WaitForChild("HubDistricts"))
local Inventory = require(Shared:WaitForChild("Inventory"))
local ItemDb = require(Shared:WaitForChild("ItemDb"))
local MapList = require(Shared:WaitForChild("MapList"))
local Rules = require(Shared:WaitForChild("PartyQueueRules"))
local Stash = require(Shared:WaitForChild("Stash"))
local AntiCheat = require(script.Parent.AntiCheat)
local Analytics = require(script.Parent.Analytics)
local Onboarding = require(script.Parent.Onboarding)
local ProfileStore = require(script.Parent.ProfileStore)
local Remotes = require(script.Parent.Remotes)
local Teleport = require(script.Parent.Teleport)

local PartyQueue = {}

PartyQueue.MinInterval = 0.15 -- seconds between two requests from one player
PartyQueue.FloodPerSecond = 30 -- dropped requests per second before a flag
PartyQueue.TickSeconds = 0.5

local started = false
local book = Rules.newBook()
local cards = Rules.cards(MapList, HubDistricts.wedges)
local stateEvent: RemoteEvent? = nil
local openEvent: RemoteEvent? = nil

local function mapCapOf(mapId: string?): number?
	if mapId == nil then
		return nil
	end
	local _, card = Rules.mapOpen(cards, mapId)
	return if card then card.cap else nil
end

local function capOf(party: any): number
	return Rules.cap(party, mapCapOf(party.mapId))
end

local function message(player: Player, text: string)
	pcall(Remotes.fire, "Message", player, text)
end

local function send(player: Player)
	local ev = stateEvent
	if ev and player.Parent then
		local view = Rules.view(book, player.UserId, os.clock(), capOf)
		view.cards = cards
		ev:FireClient(player, view)
	end
end

local function sendParty(party: any)
	if party == nil then
		return
	end
	for _, uid in party.members do
		local p = Players:GetPlayerByUserId(uid)
		if p then
			send(p)
		end
	end
	for uid in party.invites do
		local p = Players:GetPlayerByUserId(uid)
		if p then
			send(p)
		end
	end
end

-- Opens the Ready-Up Panel for a player (the portal prompt calls this).
function PartyQueue.open(player: Player)
	if not started then
		return
	end
	Rules.ensure(book, player.UserId)
	send(player)
	local ev = openEvent
	if ev then
		ev:FireClient(player)
	end
end

-- ---------------------------------------------------------------- deploy (as a gateway squad)

local function packedGear(profile: any): { any }
	local out = {}
	for _, uid in profile.loadoutGear do
		local g = Stash.findGear(profile.gear, uid)
		if g then
			table.insert(out, g)
		end
	end
	return out
end

-- Keep the saved loadout within what the stash holds and the backpack fits (HubServer's rule).
local function clampLoadout(profile: any)
	Stash.normalizeGear(profile, Config)
	local capacity = Stash.capacity(profile.backpackLevel, Config)
	local wanted: { [string]: number } = {}
	for id, n in profile.loadout do
		local have = profile.stash[id] or 0
		if have > 0 then
			wanted[id] = math.min(n, have)
		end
	end
	local inv = Inventory.fromCounts(wanted, capacity, ItemDb)
	profile.loadout = inv.items
	local kept: { string } = {}
	local packed: { any } = {}
	for _, g in packedGear(profile) do
		table.insert(packed, g)
		if Inventory.fitsWithGear(inv, packed, ItemDb) then
			table.insert(kept, g.uid)
		else
			table.remove(packed)
		end
	end
	profile.loadoutGear = kept
end

local function refresh(player: Player)
	local ok, HubServer = pcall(require, script.Parent:FindFirstChild("HubServer") :: any)
	local fn = if ok and type(HubServer) == "table" then (HubServer :: any).refresh else nil
	if fn then
		pcall(fn, player)
	end
end

local function deploy(mapId: string, players: { Player })
	local ready: { Player } = {}
	for _, player in players do
		local profile = ProfileStore.get(player)
		if player.Parent and profile and profile.raid == nil then
			clampLoadout(profile)
			if Stash.beginRaid(profile, mapId, HttpService:GenerateGUID(false), os.time()) then
				Onboarding.onDeploy(profile)
				if ProfileStore.save(player) then
					table.insert(ready, player)
					Analytics.log(player, "tutorial_step", Analytics.tutorial(profile, "deployed"))
				else
					Stash.cancelRaid(profile, Config.StashItemCap)
					refresh(player)
					message(player, "Could not save your deployment. Try again in a moment.")
				end
			else
				message(player, "Your loadout changed; ready up again.")
			end
		end
	end
	if #ready == 0 then
		return
	end
	local ok, err = Teleport.toMap(mapId, ready)
	if not ok then
		for _, player in ready do
			local profile = ProfileStore.get(player)
			if profile then
				Stash.cancelRaid(profile, Config.StashItemCap)
				ProfileStore.save(player)
				refresh(player)
			end
			message(player, err or "Teleport failed.")
		end
	end
end

local function launch(group: { any })
	local mapId = group[1] and group[1].mapId
	if type(mapId) ~= "string" then
		return
	end
	local players: { Player } = {}
	for _, uid in Rules.members(group) do
		local p = Players:GetPlayerByUserId(uid)
		if p then
			table.insert(players, p)
		end
	end
	for _, party in group do
		Rules.dissolve(book, party)
	end
	for _, p in players do
		send(p)
	end
	task.spawn(deploy, mapId, players)
end

-- ---------------------------------------------------------------- requests

local lastCall: { [Player]: number } = {}
type Flood = { count: number, since: number }
local flood: { [Player]: Flood } = {}

local function allow(player: Player): boolean
	local now = os.clock()
	local last = lastCall[player]
	if last and now - last < PartyQueue.MinInterval then
		local f: Flood = flood[player] or { count = 0, since = now }
		if now - f.since > 1 then
			f.count, f.since = 0, now
		end
		f.count += 1
		flood[player] = f
		if f.count == PartyQueue.FloodPerSecond then
			AntiCheat.flag(player, "remote_flood", "PartyRequest")
		end
		return false
	end
	lastCall[player] = now
	return true
end

local function handle(player: Player, raw: any, ...: any)
	if select("#", ...) > 0 then
		AntiCheat.flag(player, "bad_args", "PartyRequest")
		return
	end
	local req = Rules.parseRequest(raw)
	if req == nil then
		AntiCheat.flag(player, "bad_args", "PartyRequest")
		return
	end
	local uid = player.UserId
	local now = os.clock()
	local before = Rules.ensure(book, uid)
	local ok, err = true, nil :: string?
	local action = req.action
	if action == "invite" then
		local target = Players:GetPlayerByUserId(req.target :: number)
		if not target then
			ok, err = false, "That Rifter is not in this Hub."
		else
			ok, err = Rules.invite(book, uid, target.UserId, now, mapCapOf(before.mapId))
			if ok then
				Rules.ensure(book, target.UserId)
				send(target)
				message(target, `{player.DisplayName} invited you to their party. Open the Central Rift to answer.`)
			end
		end
	elseif action == "accept" then
		local party = book.parties[req.partyId :: number]
		local old = Rules.partyFor(book, uid)
		ok, err = Rules.accept(book, uid, req.partyId :: number, now, mapCapOf(party and party.mapId))
		if ok then
			sendParty(old)
		end
	elseif action == "decline" then
		local party = book.parties[req.partyId :: number]
		ok, err = Rules.decline(book, uid, req.partyId :: number)
		sendParty(party)
	elseif action == "leave" then
		if #before.members > 1 then
			Rules.leave(book, uid)
			sendParty(before)
		end
	elseif action == "kick" then
		ok, err = Rules.kick(book, uid, req.target :: number)
		local kicked = Players:GetPlayerByUserId(req.target :: number)
		if ok and kicked then
			send(kicked)
		end
	elseif action == "promote" then
		ok, err = Rules.promote(book, uid, req.target :: number)
	elseif action == "ready" then
		ok, err = Rules.setReady(book, uid, req.on == true)
	elseif action == "mode" then
		ok, err = Rules.setMode(book, uid, req.mode :: string, mapCapOf(before.mapId))
	elseif action == "fill" then
		ok, err = Rules.setFill(book, uid, req.on == true)
	elseif action == "map" then
		local mapId = req.mapId :: string
		ok, err = Rules.pickMap(book, uid, mapId, function(id: string): boolean
			return (Rules.mapOpen(cards, id))
		end)
		local cap = mapCapOf(mapId)
		if ok and cap and #before.members > Rules.cap(before, cap) then
			ok, err = false, "Too many members for that map."
		end
	elseif action == "launch" then
		local group
		group, err = Rules.launchNow(book, uid, now, capOf)
		ok = group ~= nil
		if group then
			launch(group)
			return
		end
	end
	if not ok and err then
		message(player, err)
	end
	sendParty(Rules.partyFor(book, uid) or before)
end

-- ---------------------------------------------------------------- start

export type RemoteSet = { state: RemoteEvent, open: RemoteEvent }

-- One client request (the boot script binds ReplicatedStorage.PartyQueue.Request to this):
-- rate-limited, then checked for shape and meaning. Guarded.
function PartyQueue.onRequest(player: Player, ...: any)
	if not started or not allow(player) then
		return
	end
	local args = table.pack(...)
	local ok, err = pcall(function()
		handle(player, table.unpack(args, 1, args.n))
	end)
	if not ok then
		warn(`[PartyQueue] request from {player.Name} failed: {err}`)
	end
end

-- Starts the service with the portal's own remotes (made by HubRiftPortalBoot under
-- ReplicatedStorage.PartyQueue).
function PartyQueue.start(remotes: RemoteSet)
	if started then
		return
	end
	started = true
	stateEvent = remotes.state
	openEvent = remotes.open

	Players.PlayerRemoving:Connect(function(player: Player)
		local party = Rules.partyFor(book, player.UserId)
		Rules.leave(book, player.UserId)
		lastCall[player] = nil
		flood[player] = nil
		sendParty(party)
	end)

	local acc = 0
	local lastSent: { [number]: string } = {}
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < PartyQueue.TickSeconds then
			return
		end
		acc = 0
		local ok, err = pcall(function()
			for _, group in Rules.tick(book, os.clock(), capOf) do
				launch(group)
			end
			-- queued parties see their countdown and fill count move
			for _, party in book.parties do
				if party.queuedAt ~= nil then
					local key = `{math.ceil(Rules.launchNowIn(party, os.clock()) or 0)}`
					if lastSent[party.id] ~= key then
						lastSent[party.id] = key
						sendParty(party)
					end
				else
					lastSent[party.id] = nil
				end
			end
		end)
		if not ok then
			warn(`[PartyQueue] tick failed: {err}`)
		end
	end)
end

-- For the spec: the module's book (tests drive the rules directly).
function PartyQueue.book(): any
	return book
end

return PartyQueue
