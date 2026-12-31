--!strict
-- Persistent profiles in one DataStore shared by every place in the universe (hub and
-- maps). Simple session locking: a server writes { jobId, time } into the record while it
-- owns the player; another server waits (retries) until the lock is released or stale.
-- Every load runs Stash.sanitize, so stored data can never add items that do not exist.
-- Fallback: when DataStores are unavailable (Studio without API access), profiles live in
-- memory for the session and a warning is printed.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClassProfile = require(Shared:WaitForChild("ClassProfile"))
local Config = require(Shared:WaitForChild("Config"))
-- OT-532. Always present in Roblox; a test loader that stubs only the older modules gets
-- nil and loads profiles without a snapshot.
local ExtractionReadout: any = require(Shared:WaitForChild("ExtractionReadout"))
local ItemDb = require(Shared:WaitForChild("ItemDb"))
local PremiumStorage = require(Shared:WaitForChild("PremiumStorage"))
local Settings = require(Shared:WaitForChild("Settings"))
local Stash = require(Shared:WaitForChild("Stash"))
local Tutorial = require(Shared:WaitForChild("Tutorial"))

local ProfileStore = {}

local store: DataStore? = nil
local useMemory = false
local memory: { [string]: string } = {}
local profiles: { [Player]: any } = {}
local loadedCallbacks: { (Player, any) -> () } = {}
local releaseCallbacks: { (Player, any) -> () } = {}
local started = false
local closing = false
local releasing: { [Player]: boolean } = {}

-- Stash.sanitize plus the v3 fields (tutorial, settings) and the optional class field
-- (OT-295: sanitized here, like tutorial/settings, so Stash stays dependency-free; a
-- record without it loads unpicked, with no version bump).
local function clean(data: any): any
	local profile: any = Stash.sanitize(data, ItemDb, Config)
	local raw = if type(data) == "table" then data else nil
	profile.tutorial = Tutorial.sanitize(raw and raw.tutorial, raw)
	profile.settings = Settings.sanitize(raw and raw.settings)
	profile.class = ClassProfile.sanitize(raw and raw.class)
	profile.premium = PremiumStorage.sanitize(raw and raw.premium)
	-- OT-532 (spec 09 section 3): the server-written post-extraction readout. Kept only when
	-- it is a server-stamped snapshot, rebuilt bounded by ExtractionReadout so unknown or
	-- corrupt fields are dropped; anything else loads as none (no version bump).
	local lastExtract = nil
	if ExtractionReadout then
		lastExtract = ExtractionReadout.sanitize(raw and raw.lastExtract)
	end
	profile.lastExtract = lastExtract
	return profile
end

-- Publish the saved class as the player's `Class` attribute (cleared when unpicked), so
-- ClassKits.forClass picks the real kit in the hub and in every raid. Server-only.
local function publishClass(player: Player, profile: any)
	player:SetAttribute("Class", ClassProfile.sanitize(if type(profile) == "table" then profile.class else nil))
end

local function key(player: Player): string
	return Config.ProfileKeyPrefix .. tostring(player.UserId)
end

local function switchToMemory(reason: string)
	if not useMemory then
		useMemory = true
		warn(`[ProfileStore] DataStores unavailable ({reason}). Using in-memory profiles: nothing is saved.`)
	end
end

do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.ProfileStoreName)
	end)
	if ok then
		store = result
	else
		switchToMemory(tostring(result))
	end
end

local function isAccessError(err: any): boolean
	local s = tostring(err)
	return RunService:IsStudio()
		and (
			string.find(s, "API", 1, true) ~= nil
			or string.find(s, "403", 1, true) ~= nil
			or string.find(s, "Studio", 1, true) ~= nil
		)
end

-- UpdateAsync wrapper for both real and memory stores.
local function update(k: string, transform: (any) -> any): (boolean, any)
	if useMemory then
		local raw = memory[k]
		local old = if raw then HttpService:JSONDecode(raw) else nil
		local new = transform(old)
		if new ~= nil then
			memory[k] = HttpService:JSONEncode(new)
		end
		return true, new
	end
	local ok, result = pcall(function()
		return (store :: DataStore):UpdateAsync(k, transform)
	end)
	if not ok and isAccessError(result) then
		switchToMemory(tostring(result))
		return update(k, transform)
	end
	return ok, result
end

local function tryLock(k: string): (string, any)
	local status = "error"
	local data: any = nil
	local ok, err = update(k, function(old: any)
		local now = os.time()
		if type(old) == "table" and type(old.lock) == "table" then
			local lockTime = tonumber(old.lock.time) or 0
			if old.lock.jobId ~= game.JobId and now - lockTime < Config.SessionLockSeconds then
				status = "locked"
				return nil -- another live server owns it; do not write
			end
		end
		local record = if type(old) == "table" then old else {}
		record.lock = { jobId = game.JobId, placeId = game.PlaceId, time = now }
		status = "ok"
		data = record
		return record
	end)
	if not ok then
		return "error", err
	end
	return status, data
end

-- FIFO tickets keep release behind every save already in flight.
local queues: { [Player]: { issued: number, serving: number } } = {}
local function queued(player: Player, work: () -> boolean): boolean
	local queue = queues[player] or { issued = 0, serving = 1 }
	queues[player] = queue
	queue.issued += 1
	local ticket = queue.issued
	while queue.serving ~= ticket do
		task.wait()
	end
	local ok, result = pcall(work)
	queue.serving += 1
	if ticket == queue.issued then
		queues[player] = nil
	end
	if not ok then
		warn(`[ProfileStore] queued save failed: {result}`)
		return false
	end
	return result
end

local function mergePurchases(target: any, stored: any)
	for id, receipt in stored.receipts do
		target.receipts[id] = receipt
	end
	for id, entry in stored.inbox do
		target.inbox[id] = entry
	end
end

-- A false transform result means the stored block already contains the purchase.
function ProfileStore.updatePremium(player: Player, transform: (any) -> boolean): boolean
	local profile = profiles[player]
	if not profile or releasing[player] or useMemory then
		return false
	end
	return queued(player, function()
		if profiles[player] ~= profile or releasing[player] or useMemory then
			return false
		end
		local observed: any = nil
		local duplicate = false
		local ok, result = update(key(player), function(old: any)
			observed = nil
			duplicate = false
			if useMemory or type(old) ~= "table" or type(old.lock) ~= "table" or old.lock.jobId ~= game.JobId then
				return nil
			end
			local block = PremiumStorage.sanitize(old.premium)
			duplicate = not transform(block)
			observed = block
			if duplicate then
				return nil
			end
			old.premium = block
			return old
		end)
		if not ok or useMemory or not observed or (not duplicate and result == nil) then
			return false
		end
		mergePurchases(profile.premium, observed)
		return true
	end)
end

local function saveNow(player: Player, profile: any, release: boolean): boolean
	local k = key(player)
	local wrote = false
	local ok, err = update(k, function(old: any)
		wrote = false
		-- Write only while this server still owns the session lock. A record whose lock
		-- is gone (released or taken over by another server after ours went stale) must
		-- not be overwritten with this server's older copy: that could restore a raid
		-- record that was already recovered (a dupe) or undo another server's changes.
		local owns = type(old) == "table" and type(old.lock) == "table" and old.lock.jobId == game.JobId
		if not owns and not (old == nil and useMemory) then
			return nil
		end
		local record = table.clone(profile)
		record.premium = PremiumStorage.sanitize(profile.premium)
		mergePurchases(record.premium, PremiumStorage.sanitize(old and old.premium))
		record.lock = if release then nil else { jobId = game.JobId, placeId = game.PlaceId, time = os.time() }
		wrote = true
		return record
	end)
	if not ok then
		warn(`[ProfileStore] save failed for {player.Name}: {err}`)
	elseif not wrote then
		warn(`[ProfileStore] save skipped for {player.Name}: another server holds the session lock`)
	end
	return ok and wrote
end

local function writeRecord(player: Player, profile: any, release: boolean): boolean
	return queued(player, function()
		if not release and profiles[player] ~= profile then
			return false
		end
		return saveNow(player, profile, release)
	end)
end

-- OT-441: give back the session lock this server took on a record it will not use, without
-- changing anything else in it (a record written by a newer build). Clears only our own lock.
local function releaseUntouched(k: string)
	local ok, err = update(k, function(old: any)
		if type(old) ~= "table" or type(old.lock) ~= "table" or old.lock.jobId ~= game.JobId then
			return nil
		end
		old.lock = nil
		return old
	end)
	if not ok then
		warn(`[ProfileStore] could not release the lock on a newer save: {err}`)
	end
end

ProfileStore.NewerSaveMessage = "Your save was made by a newer version of the game. Please rejoin in a few minutes."

local function load(player: Player)
	local k = key(player)
	local status, data = "error", nil
	for attempt = 1, Config.LoadRetries do
		status, data = tryLock(k)
		if status == "ok" or not player.Parent then
			break
		end
		if attempt < Config.LoadRetries then
			task.wait(Config.LoadRetryDelay)
		end
	end
	-- a record from a newer build is never sanitized or written back here (OT-441)
	if status == "ok" and Stash.isNewerRecord(data) then
		releaseUntouched(k)
		if player.Parent then
			player:Kick(ProfileStore.NewerSaveMessage)
		end
		return
	end
	if not player.Parent then
		if status == "ok" then
			writeRecord(player, clean(data), true)
		end
		return
	end
	if status ~= "ok" then
		player:Kick(
			if status == "locked"
				then "Your save is still in use by another server. Please rejoin in a minute."
				else "Could not load your save. Please rejoin."
		)
		return
	end
	local profile = clean(data)
	profiles[player] = profile
	publishClass(player, profile)
	for _, cb in loadedCallbacks do
		task.spawn(cb, player, profile)
	end
end

local function release(player: Player)
	local profile = profiles[player]
	if not profile or releasing[player] then
		return
	end
	releasing[player] = true
	if not closing then
		-- On a shutdown, players can be removed a moment before BindToClose runs. Wait a
		-- little so release hooks see isClosing() (a shutdown returns raid loot; a normal
		-- disconnect loses it).
		task.wait(Config.ReleaseGraceSeconds)
	end
	for _, cb in releaseCallbacks do
		local ok, err = pcall(function()
			cb(player, profile)
		end)
		if not ok then
			warn(`[ProfileStore] release hook failed: {err}`)
		end
	end
	writeRecord(player, profile, true)
	profiles[player] = nil
	releasing[player] = nil
end

function ProfileStore.start()
	if started then
		return
	end
	started = true
	Players.PlayerAdded:Connect(load)
	for _, p in Players:GetPlayers() do
		task.spawn(load, p)
	end
	Players.PlayerRemoving:Connect(release)
	game:BindToClose(function()
		closing = true
		for player in profiles do
			task.spawn(release, player)
		end
		-- wait for every release (also those started by PlayerRemoving)
		local deadline = os.clock() + 25
		while next(profiles) ~= nil and os.clock() < deadline do
			task.wait(0.2)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Config.AutosaveSeconds)
			for player, profile in profiles do
				task.spawn(writeRecord, player, profile, false)
			end
		end
	end)
end

function ProfileStore.get(player: Player): any
	return profiles[player]
end

-- Save now and keep the lock (use before a teleport or after something important).
-- Returns false when nothing was written (DataStore error, or the lock was lost).
function ProfileStore.save(player: Player): boolean
	local profile = profiles[player]
	if not profile then
		return false
	end
	return writeRecord(player, profile, false)
end

-- Set the player's class (OT-295): validated on the server against the launch roster,
-- saved to the profile and published as the `Class` attribute. Returns true, or false
-- and a reason ("not_loaded" before the profile loads, "unknown_class" for any id that
-- is not one of the 8 launch classes). Whether a picked class may later change (and
-- any cost) is decided by the class-change rules and OT-242, not here.
function ProfileStore.setClass(player: Player, classId: any): (boolean, string?)
	local profile = profiles[player]
	if not profile then
		return false, "not_loaded"
	end
	local cleanId = ClassProfile.sanitize(classId)
	if not cleanId then
		return false, "unknown_class"
	end
	profile.class = cleanId
	player:SetAttribute("Class", cleanId)
	ProfileStore.save(player)
	return true, nil
end

-- cb(player, profile) after a profile is loaded and sanitized.
function ProfileStore.onLoaded(cb: (Player, any) -> ())
	table.insert(loadedCallbacks, cb)
	for player, profile in profiles do
		task.spawn(cb, player, profile)
	end
end

-- cb(player, profile) right before the final save when a player leaves.
function ProfileStore.beforeRelease(cb: (Player, any) -> ())
	table.insert(releaseCallbacks, cb)
end

-- True once the server is shutting down (BindToClose ran).
function ProfileStore.isClosing(): boolean
	return closing
end

function ProfileStore.isMemoryMode(): boolean
	return useMemory
end

return ProfileStore
