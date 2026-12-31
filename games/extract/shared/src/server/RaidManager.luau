--!strict
-- The raid loop for a map place:
--   waiting (no one loaded) -> deploying (grace period) -> raid (timer, then Rift Escalation)
--   -> ended (the Rift collapses)
-- Each player arrives with the raid record the hub saved (loadout moved out of the stash).
-- Extract: carried items go to the stash. Death, disconnect or the collapse: carried items are
-- lost. OT-287: at 0:00 the raid does not end; the Rift escalates (RiftEscalation) until it
-- collapses CollapseSeconds later.
-- Checkpoints: what each living raider carries is saved every RaidCheckpointSeconds (and
-- soon after a drop). A server shutdown returns it to the stash right away; after a crash
-- the hub returns the last checkpoint on the next join (Stash.recover).
-- All values come from the server's own inventory for the player, never from the client
-- or teleport data.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))
local FlashlightRules = require(Shared:WaitForChild("FlashlightRules"))
local Config = require(Shared:WaitForChild("Config"))
local Faction = require(Shared:WaitForChild("Faction"))
local FactionRegistry = require(Shared:WaitForChild("FactionRegistry"))
local Inventory = require(Shared:WaitForChild("Inventory"))
local ItemDb = require(Shared:WaitForChild("ItemDb"))
local LightingPresets = require(Shared:WaitForChild("LightingPresets"))
local LootTables = require(Shared:WaitForChild("LootTables"))
local ManifestSchema = require(Shared:WaitForChild("ManifestSchema"))
local MapList = require(Shared:WaitForChild("MapList"))
local KillerPressure = require(Shared:WaitForChild("KillerPressure"))
local MobCredit = require(Shared:WaitForChild("MobCredit"))
local MobRegistry = require(Shared:WaitForChild("MobRegistry"))
local MobRules = require(Shared:WaitForChild("MobRules"))
local RemoteArgs = require(Shared:WaitForChild("RemoteArgs"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Stash = require(Shared:WaitForChild("Stash"))
local TimeOfDay = require(Shared:WaitForChild("TimeOfDay"))
local RiftEscalation = require(Shared:WaitForChild("RiftEscalation"))
local TimeStageRules = require(Shared:WaitForChild("TimeStageRules"))
local ContainerTypes = require(Shared:WaitForChild("ContainerTypes"))

local AntiCheat = require(script.Parent.AntiCheat)
local Analytics = require(script.Parent.Analytics)
local Atmosphere = require(script.Parent.Atmosphere)
local ClassSkills = require(script.Parent.ClassSkills)
local Containers = require(script.Parent.Containers)
local Doors = require(script.Parent.Doors)
local Evolution = require(Shared:WaitForChild("Evolution"))
local Extraction = require(script.Parent.Extraction)
local Flashlight = require(script.Parent.Flashlight)
local Hazards = require(script.Parent.Hazards)
local KillerAI = require(script.Parent.KillerAI)
local KillerLoot = require(script.Parent.KillerLoot)
local LootSpawner = require(script.Parent.LootSpawner)
local MapLoader = require(script.Parent.MapLoader)
local MobDirector = require(script.Parent.MobDirector)
local MobLoot = require(script.Parent.MobLoot)
local MobRuntime = require(script.Parent.MobRuntime)
local Melee = require(script.Parent.Melee)
local Movement = require(script.Parent.Movement)
local Noise = require(script.Parent.Noise)
local Onboarding = require(script.Parent.Onboarding)
local ProfileStore = require(script.Parent.ProfileStore)
local QuestService = require(script.Parent.QuestService)
local Remotes = require(script.Parent.Remotes)
local Rifts = require(script.Parent.Rifts)
local SoundFx = require(script.Parent.SoundFx)
local Teleport = require(script.Parent.Teleport)
local EnemyLevelService = require(script.Parent.EnemyLevelService)
local RewardTaper = require(script.Parent.RewardTaper)
local Zones = require(script.Parent.Zones)

type Raider = {
	inv: any,
	state: string, -- "alive" | "extracted" | "dead"
	driveOffs: number, -- killers this raider drove off (faction quests, counted on extract)
	checkpointDue: boolean, -- a drop happened: checkpoint soon
	pendingCoins: number,
	pendingCp: number,
	pendingFaction: string?,
	regionId: string, -- OT-141: the region this raider entered (ManifestSchema.resolveRegion)
	riftId: string?, -- OT-202: the rift point this raider dropped at (nil: a map without rifts)
	slot: number?, -- OT-202: the landing slot on that rift's ring, in arrival order
	exitKind: string?, -- OT-203: "rift" | "field", set when an exit completes (OT-211 reads it)
	exitHome: boolean?, -- OT-203: the exit was the squad's home rift
	dropLogged: boolean?, -- OT-211: rift_drop was logged for this raid
}

local RaidManager = {}

function RaidManager.start(manifest: any, build: (Folder, any) -> ())
	local ok, errs = ManifestSchema.validate(
		manifest,
		ItemDb,
		LootTables,
		LightingPresets,
		KillerAI.archetypeIds(),
		Sounds,
		if manifest and manifest.mobs then MobRegistry.ids() else nil
	)
	if not ok then
		error(`[RaidManager] invalid manifest for {manifest and manifest.id}: ` .. table.concat(errs, "; "))
	end

	Remotes.init()
	Onboarding.start({ place = "map" }) -- settings + first-raid tips
	Players.CharacterAutoLoads = false
	Atmosphere.apply(manifest.lighting, manifest.ambience)
	-- OT-213: one time of day per raid, picked here once (seeded) and applied on top of the
	-- map preset; Lighting replicates it, so every player in the raid sees the same one.
	local timeOfDay = TimeOfDay.pick(TimeOfDay.seedFrom(game.JobId, os.time()))
	Atmosphere.applyTimeOfDay(manifest.lighting, timeOfDay)
	-- OT-265 (D166): a raider's time-specific quest overrides the seeded pick. Each raider's
	-- stage is read from their server-loaded profile (never teleport data) as it loads, before
	-- they spawn; the leader is not known on this server, so the first raider in join order
	-- holding one wins (TimeOfDay.resolveLoad). Settled once the raid begins: a late joiner
	-- never changes the sky mid-raid. A change re-applies the look and EX_TimeOfDay together
	-- (Atmosphere.applyTimeOfDay; on horror maps it restarts the day cycle from that hour).
	local seededTimeOfDay = timeOfDay
	local joinOrder: { Player } = {}
	local questStages: { [Player]: string? } = {}
	local function settleTimeOfDay()
		local stage = TimeOfDay.resolveLoad(seededTimeOfDay, joinOrder, nil, questStages)
		if stage ~= timeOfDay then
			timeOfDay = stage
			Atmosphere.applyTimeOfDay(manifest.lighting, stage)
		end
	end
	local markers = MapLoader.load(manifest, build)
	local rifts = Rifts.new(manifest, markers.rifts)

	local raiders: { [Player]: Raider } = {}
	local phase = "waiting"
	local mobDirector: MobDirector.Director? = nil
	local endsAt = 0
	local raidStartedAt = 0 -- os.clock() when the raid phase began (killer pressure pacing)
	local raidSeconds = manifest.raidSeconds or Config.DefaultRaidSeconds
	local escalationTier = 0 -- OT-287: 0 until the raid timer runs out

	local function alivePlayers(): { Player }
		local list = {}
		for player, r in raiders do
			if r.state == "alive" and player.Parent then
				table.insert(list, player)
			end
		end
		return list
	end

	local function raidActive(): boolean
		return phase == "raid"
	end

	local function broadcastState()
		Remotes.fireAll("RaidState", {
			phase = phase,
			endsAt = endsAt,
			-- OT-287: the Rift Escalation tier and when the Rift collapses (server time); the HUD
			-- shows them once it reads them (follow-up), the timer keeps counting to endsAt
			escalation = escalationTier,
			collapseAt = endsAt + RiftEscalation.CollapseSeconds,
			mapName = manifest.name,
			theme = manifest.theme,
		})
	end

	local function sendInventory(player: Player)
		local r = raiders[player]
		if not r then
			return
		end
		Remotes.fire("Inventory", player, {
			items = r.inv.items,
			weight = Inventory.weight(r.inv, ItemDb),
			maxWeight = r.inv.capacity.maxWeight,
			slots = Inventory.slotsUsed(r.inv, ItemDb),
			maxSlots = r.inv.capacity.slots,
			value = Inventory.value(r.inv.items, ItemDb),
		})
	end

	local function finish(player: Player, result: string)
		local r = raiders[player]
		local profile = ProfileStore.get(player)
		if not r or r.state ~= "alive" or not profile then
			return
		end
		local now = os.time()
		local value = 0
		if result == "extracted" then
			r.state = "extracted"
			value = Inventory.value(r.inv.items, ItemDb)
			Stash.bankPending(profile, r.pendingCoins, r.pendingCp, r.pendingFaction)
			if profile.raid then
				profile.raid.pendingCoins = nil
				profile.raid.pendingCp = nil
				profile.raid.pendingFaction = nil
			end
			-- quest progress is saved in the same record as the extraction (never twice)
			local info = {
				mapId = manifest.id,
				result = "extracted",
				carried = r.inv.items,
				driveOffs = r.driveOffs,
			}
			Faction.recordRaid(profile, FactionRegistry.all(), info, now, ItemDb, MapList)
			Evolution.recordRaid(profile, info)
			-- OT-196: the XP from extracted value is tapered by the player's own level against the
			-- band of the region they extract in (enemy_levels.md 6.2); item values never are
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local taper = RewardTaper.forPlayer(player, if root and root:IsA("BasePart") then root.Position else nil)
			local xpBefore = profile.xp
			Stash.extract(profile, r.inv.items, value, manifest.id, now, Config.StashItemCap)
			profile.xp = xpBefore + RewardTaper.xp(value, taper)
			local extractFields = Analytics.raid(manifest.id, phase, endsAt, raidSeconds, value)
			extractFields = Analytics.withExit(extractFields, r.exitKind, r.exitHome) -- OT-211
			if taper < 1 then
				extractFields.reward_taper = RewardTaper.percent(taper) -- OT-196: how often it applies
			end
			Analytics.log(player, "raid_extract", extractFields)
			Analytics.log(player, "tutorial_step", Analytics.tutorial(profile, "first_extract"))
		else
			r.state = "dead"
			Stash.lose(profile, manifest.id, result, now)
			if result == "mia" then
				Analytics.log(player, "raid_mia", Analytics.raid(manifest.id, phase, endsAt, raidSeconds))
			else
				Analytics.log(player, "raid_death", Analytics.raid(manifest.id, phase, endsAt, raidSeconds))
			end
		end
		Flashlight.set(player, false)
		Melee.reset(player)
		Movement.reset(player)
		MobRuntime.clearPlayer(player) -- mob slows, knockback records and attacker slots
		ProfileStore.save(player)
		Remotes.fire("RaidResult", player, { result = result, value = value })
		if result == "extracted" and player.Character then
			-- Leave the world right away so threats ignore the player.
			player.Character:Destroy()
		end
		local message = if result == "extracted"
			then `Extracted with {value} Credits of loot.`
			else "You did not make it out."
		task.delay(Config.ReturnToHubDelay, function()
			if player.Parent then
				Teleport.toHub(player, message)
			end
		end)
	end

	local function spawnCharacter(player: Player)
		-- LoadCharacterAsync yields; run it off the caller's thread.
		task.spawn(function()
			local spawned, spawnErr = pcall(function()
				player:LoadCharacterAsync()
			end)
			if not spawned then
				warn(`[RaidManager] could not spawn {player.Name}: {spawnErr}`)
			end
		end)
	end

	-- The floor under (x, z): a raycast down through the map (characters and markers ignored).
	local function castDown(x: number, top: number, z: number, depth: number): number?
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { markers.root }
		local hit = workspace:Raycast(Vector3.new(x, top, z), Vector3.new(0, -depth, 0), params)
		return if hit then hit.Position.Y else nil
	end

	local function onCharacter(player: Player, character: Model)
		local r = raiders[player]
		local rift = if r and r.riftId then rifts.byId[r.riftId] else nil
		if rift and r then
			-- OT-202: the squad's rift point, this raider's slot on its ring
			character:PivotTo(CFrame.new(Rifts.landing(rifts, rift, r.slot or 1, castDown)))
			Rifts.startHush(rifts, player, rift.id, os.clock()) -- OT-204: the arrival hush
			if not r.dropLogged then
				-- OT-211: once per raid (a respawn is not a new drop)
				r.dropLogged = true
				local fields = Analytics.riftDrop(
					manifest,
					rift.regionId,
					rift.id,
					ManifestSchema.resolveRift(manifest, rift.regionId, nil)
				)
				if fields then
					Analytics.log(player, "rift_drop", fields)
				end
			end
		else
			local spawnPart = markers.spawns[math.random(1, #markers.spawns)]
			character:PivotTo(spawnPart.CFrame + Vector3.new(0, 3, 0))
		end
		AntiCheat.allowTeleport(player)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.WalkSpeed = Config.WalkSpeed
			humanoid.Died:Connect(function()
				finish(player, "died")
			end)
		end
		Flashlight.setup(player, character)
	end

	local function beginRaid()
		if phase ~= "deploying" then
			return
		end
		KillerLoot.beginRaid()
		-- OT-192: enemy levels. The party average is taken now, at deploy, from the player level
		-- of every squad member loaded during the deploy grace; killers placed at map start are
		-- levelled here, mobs as they spawn (docs/enemy_levels.md section 3).
		local levels: { number } = {}
		for player in raiders do
			local profile = ProfileStore.get(player)
			if profile then
				table.insert(levels, Stash.level(profile.xp))
			end
		end
		local raidId = if game.JobId ~= "" then game.JobId else HttpService:GenerateGUID(false)
		EnemyLevelService.start(
			raidId,
			manifest,
			EnemyLevelService.partyAvgAtDeploy(levels),
			function(name: string, fields: any)
				local player = alivePlayers()[1]
				if not player then
					return
				elseif name == "enemy_level" then
					Analytics.log(player, "enemy_level", fields)
				else
					Analytics.log(player, "enemy_spawn_level", fields)
				end
			end
		)
		for _, killer in KillerAI.list() do -- spawn order
			killer.rollLevel()
		end
		phase = "raid"
		raidStartedAt = os.clock()
		endsAt = workspace:GetServerTimeNow() + raidSeconds
		broadcastState()
		-- OT-287 (D169): at 0:00 the raid does not end. The Rift escalates: every tier adds enemy
		-- levels to new spawns (EnemyLevelService) and shifts mob drops toward rarer items
		-- (MobLoot), and everyone still inside is told. Extracting still banks the haul; death and
		-- disconnect still lose it. CollapseSeconds past the timer the Rift collapses and anyone
		-- still inside is lost, as the old timeout did, so no raid runs on forever.
		task.delay(raidSeconds, function()
			local warned = false
			while raidActive() do
				local past = workspace:GetServerTimeNow() - endsAt
				if RiftEscalation.collapsed(past) then
					phase = "ended"
					EnemyLevelService.stop()
					if mobDirector then
						mobDirector.stop()
					end
					MobLoot.stop()
					broadcastState()
					for _, player in alivePlayers() do
						finish(player, "mia")
					end
					break
				end
				local tier = RiftEscalation.tier(past)
				if tier ~= escalationTier then
					escalationTier = tier
					EnemyLevelService.setEscalation(RiftEscalation.levelBonus(tier))
					MobLoot.setEscalation(tier)
					broadcastState()
					for _, player in alivePlayers() do
						Remotes.fire("Message", player, RiftEscalation.message(tier))
					end
				end
				local left = RiftEscalation.CollapseSeconds - past
				if not warned and left <= RiftEscalation.CollapseWarnSeconds then
					warned = true
					for _, player in alivePlayers() do
						Remotes.fire("Message", player, RiftEscalation.collapseWarning(left))
					end
				end
				task.wait(1)
			end
		end)
	end

	ProfileStore.onLoaded(function(player: Player, profile: any)
		-- Publish before spawning. The flashlight and fallback read this attribute,
		-- never a client request or teleport payload.
		local cosmetics = profile.cosmetics
		local rgb, equipped =
			FlashlightRules.tintOf(cosmetics and cosmetics.beam, cosmetics and cosmetics.owned, Cosmetics)
		player:SetAttribute("BeamTint", if equipped then Color3.fromRGB(table.unpack(rgb)) else nil)

		if phase == "waiting" or phase == "deploying" then
			table.insert(joinOrder, player)
			questStages[player] = QuestService.timeStageOf(profile, os.time())
			settleTimeOfDay()
		end

		local capacity = Stash.capacity(profile.backpackLevel, Config)
		if profile.raid and profile.raid.mapId ~= manifest.id then
			-- An unfinished raid on another map (crash or failed teleport): its last
			-- checkpoint goes back to the stash.
			Stash.recover(profile, os.time(), Config.StashItemCap, "recovered")
		end
		if not profile.raid then
			-- Direct join (testing, or joined this place without the hub): empty loadout.
			profile.raid = {
				id = HttpService:GenerateGUID(false),
				mapId = manifest.id,
				items = {},
				gear = {},
				mirror = true,
				startedAt = os.time(),
				checkpointAt = os.time(),
			}
			profile.stats.raids += 1
		end
		local inv = Inventory.fromCounts(profile.raid.items, capacity, ItemDb)
		Stash.checkpoint(profile, inv.items, os.time()) -- the raid record tracks what is carried
		-- teleport data is never trusted: resolveRegion keeps only an open region of this map,
		-- resolveRift only a rift of that region (OT-202, Rifts.resolve)
		local joinOk, joinData = pcall(function()
			return player:GetJoinData()
		end)
		local teleportData = if joinOk and type(joinData) == "table" then joinData.TeleportData else nil
		local drop = Rifts.resolve(rifts, manifest, teleportData, ManifestSchema.resolveRegion(manifest, teleportData))
		raiders[player] = {
			regionId = drop.regionId,
			riftId = drop.riftId,
			slot = if drop.riftId then Rifts.claimSlot(rifts, drop.riftId) else nil,
			inv = inv,
			state = "alive",
			driveOffs = 0,
			checkpointDue = false,
			pendingCoins = profile.raid.pendingCoins or 0,
			pendingCp = profile.raid.pendingCp or 0,
			pendingFaction = profile.raid.pendingFaction,
		}
		MobLoot.beginRaid(player) -- mob loot books start empty with each raid
		-- OT-287: an escalating raid is still the raid phase, so a squad member or a reconnect
		-- loads in as before (into the escalated danger); only a collapsed Rift turns them away.
		if phase == "ended" then
			finish(player, "mia")
			return
		end
		player.CharacterAdded:Connect(function(character)
			onCharacter(player, character)
		end)
		spawnCharacter(player)
		if Rifts.hasRifts(rifts) then
			Remotes.fire("RiftInfo", player, Rifts.info(rifts))
		end
		Analytics.log(player, "raid_start", { map = manifest.id })
		sendInventory(player)
		if phase == "waiting" then
			phase = "deploying"
			endsAt = workspace:GetServerTimeNow() + Config.DeployGraceSeconds
			task.delay(Config.DeployGraceSeconds, beginRaid)
		end
		broadcastState()
	end)

	ProfileStore.beforeRelease(function(player: Player, profile: any)
		local r = raiders[player]
		if r and r.state == "alive" then
			if ProfileStore.isClosing() then
				-- Server shutdown (update, owner shutdown): not the player's fault. What
				-- they carry right now goes back to the stash.
				r.state = "extracted"
				Stash.checkpoint(profile, r.inv.items, os.time())
				Stash.recover(profile, os.time(), Config.StashItemCap, "server_closed")
			else
				-- Leaving mid-raid is a loss (otherwise quitting would be a free escape).
				r.state = "dead"
				Stash.lose(profile, manifest.id, "disconnected", os.time())
			end
		end
		MobRuntime.clearPlayer(player) -- leaving: free their mob effects and attacker slots
		raiders[player] = nil
	end)
	ProfileStore.start()

	-- Pickups ----------------------------------------------------------------
	-- Removes the `n` lowest-value instances of `id` from a raid's gear and returns them.
	local function takeCheapestGear(gear: { any }, id: string, n: number): { any }
		local picks = {}
		for _, g in gear do
			if g.id == id then
				table.insert(picks, g)
			end
		end
		table.sort(picks, function(a, b)
			local va, vb = Stash.gearValue(a), Stash.gearValue(b)
			if va ~= vb then
				return va < vb
			end
			return a.uid < b.uid
		end)
		local out = {}
		for i = 1, math.min(n, #picks) do
			local at = table.find(gear, picks[i])
			if at then
				table.remove(gear, at)
				table.insert(out, picks[i])
			end
		end
		return out
	end

	local function onPickup(player: Player, pickup: BasePart)
		local r = raiders[player]
		local root = Zones.rootOf(player)
		if not r or r.state ~= "alive" or phase == "ended" or not root or not pickup.Parent then
			return
		end
		if not AntiCheat.cooldown(player, "pickup", Config.AntiCheat.PickupCooldown) then
			return
		end
		local dist = (root.Position - pickup.Position).Magnitude
		if dist > Config.PickupRange then
			if dist > Config.PickupRange + 6 then
				AntiCheat.flag(player, "pickup_range", string.format("%.0f studs", dist))
			end
			return
		end
		-- A mob drop is reserved for its owner for a few seconds. A refusal is silent: another
		-- player pressing Take on it is normal play, not a flag.
		local owner = pickup:GetAttribute("OwnerUserId")
		if
			type(owner) == "number"
			and not MobCredit.mayTake(
				owner,
				player.UserId,
				pickup:GetAttribute("CreatedAt") :: number?,
				os.clock(),
				Config.Mobs
			)
		then
			return
		end
		local itemId = pickup:GetAttribute("ItemId")
		local count = pickup:GetAttribute("Count")
		if type(itemId) ~= "string" or type(count) ~= "number" or not ItemDb.get(itemId) then
			return
		end
		-- A weapon (OT-069) is an instance the pickup holds on the server: it goes into the
		-- raid's gear with a fresh uid, and the backpack keeps one count per weapon (the
		-- mirror). The client only ever names the pickup.
		local profile, raid = nil, nil
		if LootSpawner.isWeapon(itemId) then
			profile = ProfileStore.get(player)
			raid = profile and profile.raid
			if not raid or type(raid.gear) ~= "table" then
				return
			end
			count = math.min(count, LootSpawner.weaponCount(pickup))
			if count < 1 then
				return
			end
		end
		local added, reason = Inventory.add(r.inv, ItemDb, itemId, count)
		if added > 0 then
			if raid then
				for _, inst in LootSpawner.takeWeapons(pickup, added) do
					inst.uid = Stash.newUid(profile)
					table.insert(raid.gear, inst)
				end
				r.checkpointDue = true -- the rolled weapon is saved with the next checkpoint
			end
			Noise.emit(root.Position, 20, "loot")
			SoundFx.play("pickup", root)
			if added >= count then
				pickup:Destroy()
			else
				pickup:SetAttribute("Count", count - added)
				LootSpawner.updatePrompt(pickup)
			end
			sendInventory(player)
		end
		if reason then
			Remotes.fire("Message", player, "Can't take more: " .. reason)
		end
	end

	-- OT-266 (D166): the raid's current time stage for the stage rules: the horror day cycle's
	-- phase on a map whose genre has one, else this raid's time of day (with OT-265's override).
	local mapGenre: string? = nil
	for _, entry in MapList do
		if entry.id == manifest.id then
			mapGenre = entry.genre
		end
	end
	local function currentStage(): string?
		return TimeStageRules.stageOf(timeOfDay, mapGenre, game:GetService("Lighting").ClockTime)
	end
	-- One time-window bonus cache, rolled once here (seeded, server-side) on the starting stage.
	local bonusCache = TimeStageRules.planCache(
		bit32.bxor(TimeOfDay.seedFrom(game.JobId, os.time()), 0x266),
		timeOfDay,
		mapGenre,
		ContainerTypes.Types,
		LootSpawner.tablesFor(manifest)
	)

	-- Containers (t57u) wrap some loot spots: those spots' loot waits behind a search.
	local openLoot = Containers.start(markers.loot, manifest, markers.root, {
		timeStage = currentStage,
		bonusCache = bonusCache,
		rootOf = function(player: Player): BasePart?
			local r = raiders[player]
			if not r or r.state ~= "alive" or phase == "ended" then
				return nil
			end
			return Zones.rootOf(player)
		end,
		onPickup = onPickup,
		onSearched = function(player: Player, containerType: string, found: number)
			local fields = { map = manifest.id, container = containerType, found = math.min(found, 20) }
			Analytics.log(player, "container_search", fields)
		end,
		message = function(player: Player, text: string)
			Remotes.fire("Message", player, text)
		end,
	})
	LootSpawner.spawnAll(openLoot, manifest, onPickup)

	-- Requests from clients --------------------------------------------------
	-- Every handler validates its arguments first with RemoteArgs (docs/anticheat.md): a
	-- malformed call is dropped and counted as "bad_args".
	local function badArgs(player: Player, remote: string)
		AntiCheat.flag(player, "bad_args", remote)
	end

	Remotes.on("ToggleFlashlight", 0.15, function(player: Player, rawOn: any)
		local on = RemoteArgs.boolean(rawOn)
		if on == nil then
			return badArgs(player, "ToggleFlashlight")
		end
		local r = raiders[player]
		if r and r.state == "alive" then
			Flashlight.set(player, on)
		end
	end)

	Remotes.on("Sprint", 0.1, function(player: Player, rawOn: any)
		local on = RemoteArgs.boolean(rawOn)
		if on == nil then
			return badArgs(player, "Sprint")
		end
		local r = raiders[player]
		if r and r.state == "alive" then
			Movement.setSprint(player, on)
		end
	end)

	Remotes.on("Swing", 0.15, function(player: Player, ...: any)
		if not RemoteArgs.none(...) then
			return badArgs(player, "Swing")
		end
		local r = raiders[player]
		if not r or r.state ~= "alive" or not raidActive() then
			return
		end
		Rifts.noteAttack(rifts, player) -- OT-204: attacking ends the arrival hush
		local equipped = Melee.equipped(player)
		if not equipped or (r.inv.items[equipped] or 0) < 1 then
			Melee.unequip(player)
			return
		end
		local swing = Melee.swing(player, function(itemId)
			Inventory.remove(r.inv, itemId, 1)
			sendInventory(player)
		end, function(text)
			Remotes.fire("Message", player, text)
		end)
		ClassSkills.basicHit(player, swing)
		if swing and swing.result and swing.result.finished then
			if swing.result.retreated then
				r.driveOffs += 1
				Analytics.log(player, "killer_drive_off", { map = manifest.id, killer = swing.killer })
			end
		elseif swing and swing.result and swing.result.knockedOut then
			local knockoutEvent = { map = manifest.id, killer = swing.killer, stage = swing.result.stage }
			Analytics.log(player, "killer_knockout", knockoutEvent)
		elseif swing and swing.mob and swing.killed then
			-- Mob kills never count as drive-offs or towards faction quests (docs/mobs.md).
			local credited = MobLoot.onKill(swing.mob)
			if credited then
				Analytics.log(credited, "mob_kill", { map = manifest.id, mob = swing.mob.id })
			end
		end
	end)

	Remotes.on("UseItem", 0.5, function(player: Player, rawItemId: any)
		local itemId = RemoteArgs.id(rawItemId)
		if not itemId then
			return badArgs(player, "UseItem")
		end
		local r = raiders[player]
		local humanoid = Zones.humanoidOf(player)
		if not r or r.state ~= "alive" or not humanoid then
			return
		end
		local item = ItemDb.get(itemId)
		if not item or not item.use or (r.inv.items[itemId] or 0) < 1 then
			return
		end
		if item.use == "equip" then
			Melee.equip(player, itemId)
			return -- equipping does not use the item up; breaking it does
		elseif item.use == "battery" then
			Flashlight.recharge(player, item.amount or Config.BatteryMaxSeconds)
		elseif item.use == "heal" then
			if humanoid.Health >= humanoid.MaxHealth then
				Remotes.fire("Message", player, "Already at full health.")
				return
			end
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + (item.amount or 25))
		elseif item.use == "stamina" then
			if not Movement.refillStamina(player) then
				Remotes.fire("Message", player, "Already at full stamina.")
				return
			end
		end
		Inventory.remove(r.inv, itemId, 1)
		sendInventory(player)
	end)

	Remotes.on("DropItem", 0.3, function(player: Player, rawItemId: any, rawCount: any)
		local itemId, count = RemoteArgs.id(rawItemId), RemoteArgs.count(rawCount, 999)
		if not itemId or not count then
			return badArgs(player, "DropItem")
		end
		local r = raiders[player]
		local root = Zones.rootOf(player)
		if not r or r.state ~= "alive" or not root or not ItemDb.get(itemId) then
			return
		end
		local have = r.inv.items[itemId] or 0
		local n = math.min(have, count)
		local before = table.clone(r.inv.items)
		if n < 1 or not Inventory.remove(r.inv, itemId, n) then
			return
		end
		-- A dropped weapon (OT-069) leaves the raid's gear and the pickup carries that same
		-- instance, so picking it up again can never reroll it.
		local dropped: { any }? = nil
		if LootSpawner.isWeapon(itemId) then
			local profile = ProfileStore.get(player)
			local raid = profile and profile.raid
			if raid and type(raid.gear) == "table" then
				raid.gear = Stash.settleGear(profile, raid.gear, before)
				dropped = takeCheapestGear(raid.gear, itemId, n)
			end
		end
		if Melee.equipped(player) == itemId and (r.inv.items[itemId] or 0) < 1 then
			Melee.unequip(player)
		end
		local pos = root.Position + root.CFrame.LookVector * 3 - Vector3.new(0, 2, 0)
		LootSpawner.createPickup(itemId, n, pos, onPickup, if dropped then { weapons = dropped } else nil)
		SoundFx.play("item_drop", root)
		sendInventory(player)
		-- Dropped items may end up in a squadmate's bag: checkpoint soon so a crash cannot
		-- return them to this player too.
		r.checkpointDue = true
	end)

	-- Checkpoints --------------------------------------------------------------
	local function checkpoint(player: Player)
		local r = raiders[player]
		local profile = ProfileStore.get(player)
		if r and r.state == "alive" and profile and profile.raid then
			r.checkpointDue = false
			Stash.checkpoint(profile, r.inv.items, os.time())
			ProfileStore.save(player)
		end
	end
	task.spawn(function()
		local sinceFull = 0
		while true do
			task.wait(Config.RaidDropCheckpointDelay)
			sinceFull += Config.RaidDropCheckpointDelay
			local full = sinceFull >= Config.RaidCheckpointSeconds
			if full then
				sinceFull = 0
			end
			for _, player in alivePlayers() do
				local r = raiders[player]
				if r and (full or r.checkpointDue) then
					task.spawn(checkpoint, player)
				end
			end
		end
	end)

	-- Systems ----------------------------------------------------------------
	AntiCheat.start()
	Flashlight.startDrain(alivePlayers)
	Movement.start(alivePlayers)
	Doors.start(markers.doors)
	Hazards.start(markers.hazards, alivePlayers, raidActive)
	-- OT-203 (docs/rift_points.md section 6): rift points are exits too. Every exit waits out
	-- the settle; rifts add the home lock, closing and a louder countdown. The raid clock is
	-- seconds since the raid phase began (the final call counts back from raidSeconds).
	local function raidElapsed(): number
		return if phase == "raid" then os.clock() - raidStartedAt else 0
	end
	local exitZones: { BasePart } = table.clone(markers.extracts)
	for _, part in markers.rifts do
		table.insert(exitZones, part)
	end
	Extraction.start({
		zones = exitZones,
		defaultSeconds = manifest.extractSeconds,
		isActive = raidActive,
		raiders = alivePlayers,
		onProgress = function(player, info)
			Remotes.fire("ExtractProgress", player, info)
		end,
		gate = function(zone: BasePart): (boolean, number?)
			return Rifts.gate(rifts, zone, raidElapsed(), raidSeconds)
		end,
		noiseRadius = function(zone: BasePart): number
			return if rifts.byPart[zone] then Config.RiftNoiseRadius else Extraction.FieldNoiseRadius
		end,
		onExtract = function(player, _name, zone)
			local r = raiders[player]
			local rift = rifts.byPart[zone]
			if rift then
				Rifts.noteExit(rifts, rift.id, raidElapsed())
				if Rifts.publish(rifts, raidElapsed(), raidSeconds) then
					Remotes.fireAll("RiftInfo", Rifts.info(rifts))
				end
			end
			if r then
				r.exitKind = if rift then "rift" else "field"
				r.exitHome = rift ~= nil and rifts.drop ~= nil and rifts.drop.riftId == rift.id
			end
			finish(player, "extracted")
		end,
	})
	if Rifts.hasRifts(rifts) then
		-- OT-204: the arrival hush ends on time, an attack or leaving the zone
		task.spawn(function()
			while true do
				task.wait(0.25)
				Rifts.stepHush(rifts, os.clock(), function(player: any): Vector3?
					local root = if player.Parent then Zones.rootOf(player) else nil
					return if root then root.Position else nil
				end)
			end
		end)
		Rifts.publish(rifts, 0, raidSeconds)
		task.spawn(function()
			while true do
				task.wait(1)
				if phase == "raid" and Rifts.publish(rifts, raidElapsed(), raidSeconds) then
					Remotes.fireAll("RiftInfo", Rifts.info(rifts))
				end
			end
		end)
	end

	-- Footstep noise: sprinting is loud, walking is quiet, standing still is silent.
	task.spawn(function()
		while true do
			task.wait(0.5)
			if raidActive() then
				for _, player in alivePlayers() do
					local root = Zones.rootOf(player)
					if root then
						local v = root.AssemblyLinearVelocity
						local speed = Vector3.new(v.X, 0, v.Z).Magnitude
						if speed > Config.WalkSpeed + 2 then
							Noise.emit(root.Position, 45, "sprint")
						elseif speed > 4 then
							Noise.emit(root.Position, 14, "step")
						end
					end
				end
			end
		end
	end)

	-- Killers (games/extract/docs/killers.md) ---------------------------------
	local patrol: { Vector3 } = {}
	for _, p in markers.patrol do
		table.insert(patrol, p.Position)
	end
	local function damagePlayer(player: Player, amount: number, killerName: string)
		if player:GetAttribute("Dodging") == true then
			return
		end
		local r = raiders[player]
		local humanoid = Zones.humanoidOf(player)
		if r and r.state == "alive" and humanoid and humanoid.Health > 0 then
			humanoid:TakeDamage(amount)
			if humanoid.Health > 0 then
				Remotes.fire("Message", player, `{killerName} cut you. Run!`)
			end
		end
	end
	-- Where a chaser stuck behind geometry may be put back: killer, patrol and mob markers (the places
	-- the map already uses for spawns), one root-height above each.
	local repositionPoints: { Vector3 } = {}
	for _, list in { markers.killers, markers.patrol, markers.mobs } do
		for _, p in list do
			table.insert(repositionPoints, p.Position + Vector3.new(0, 3, 0))
		end
	end
	local function repositionOk(point: Vector3): boolean
		return Rifts.killerMayAppear(rifts, alivePlayers(), point, function(player: any): Vector3?
			local root = Zones.rootOf(player)
			return if root then root.Position else nil
		end)
	end
	local killerList: { KillerAI.Killer } = {}
	for _, entry in manifest.killers do
		local archetype = KillerAI.getArchetype(entry.archetype)
		local spawns = {}
		for _, s in markers.killers do
			local a = s:GetAttribute("Killer")
			if a == nil or a == entry.archetype then
				table.insert(spawns, s)
			end
		end
		for i = 1, entry.count do
			local s = spawns[((i - 1) % math.max(1, #spawns)) + 1]
			if s and archetype then
				local radius = s:GetAttribute("TerritoryRadius")
				-- wander points: patrol markers inside this territory (else random points)
				local territory = if type(radius) == "number" then radius else archetype.territory.radius
				local points = {}
				for _, p in patrol do
					if (p - s.Position).Magnitude <= territory then
						table.insert(points, p)
					end
				end
				table.insert(
					killerList,
					KillerAI.spawn({
						archetype = archetype,
						position = s.Position + Vector3.new(0, 3, 0),
						territoryRadius = territory,
						wanderPoints = points,
						targets = alivePlayers,
						isActive = raidActive,
						isLit = Flashlight.isOn,
						damagePlayer = damagePlayer,
						worldFolder = markers.root,
						repositionPoints = repositionPoints,
						repositionOk = repositionOk,
						onLifeEvent = function(event: any)
							KillerLoot.onLifeEvent(event, {
								mapId = manifest.id,
								lootLevel = manifest.lootLevel, -- weapon rolls (nil: the map default)
								players = alivePlayers,
								raider = function(p: Player)
									return raiders[p]
								end,
								playerByUserId = function(userId: number): Player?
									for p in raiders do
										if p.UserId == userId then
											return p
										end
									end
									return nil
								end,
								profile = function(p: Player)
									return ProfileStore.get(p)
								end,
								message = function(p: Player, text: string)
									Remotes.fire("Message", p, text)
								end,
								onPickup = onPickup,
							})
						end,
					})
				)
			end
		end
	end

	-- One line in the server log per map start: which killers were placed where, and a warning when
	-- the manifest asked for more than were placed (a missing archetype or spawn marker).
	do
		local wanted = 0
		for _, entry in manifest.killers do
			wanted += entry.count
		end
		local where = {}
		for _, killer in killerList do
			local at = killer.root.Position
			table.insert(where, `{killer.id}@{math.floor(at.X)},{math.floor(at.Y)},{math.floor(at.Z)}`)
		end
		if #killerList < wanted then
			warn(`[RaidManager] {manifest.id}: {#killerList} of {wanted} killers placed ({table.concat(where, " ")})`)
		else
			print(`[RaidManager] {manifest.id}: {#killerList} killers placed ({table.concat(where, " ")})`)
		end
	end

	-- Killer pressure (Config.Pressure, docs/killers.md): about every 80 s, if no killer is
	-- already hunting or close, a roaming killer is sent to look where the nearest player is.
	-- Errors are caught so one bad tick cannot end the loop.
	local pressure = KillerPressure.new(math.random, Config.Pressure)
	task.spawn(function()
		while phase ~= "ended" do
			task.wait(1)
			if not raidActive() or #killerList == 0 then
				continue
			end
			local pressureOk, pressureErr = pcall(function()
				local views: { KillerPressure.KillerView } = {}
				for i, killer in killerList do
					views[i] = {
						pos = killer.root.Position,
						home = killer.home,
						radius = killer.radius,
						reach = killer.reach,
						state = killer.state(),
						present = killer.isPresent(),
					}
				end
				local positions: { Vector3 } = {}
				local hushed: { boolean } = {}
				for _, player in alivePlayers() do
					local root = Zones.rootOf(player)
					if root then
						table.insert(positions, root.Position)
						table.insert(hushed, Rifts.isHushed(rifts, player))
					end
				end
				local order = KillerPressure.step(
					pressure,
					os.clock() - raidStartedAt,
					views,
					positions,
					math.random,
					Config.Pressure,
					hushed
				)
				if order then
					killerList[order.index].lure(order.goal)
				end
			end)
			if not pressureOk then
				warn("[RaidManager] killer pressure tick failed, continuing: " .. tostring(pressureErr))
			end
		end
	end)

	-- The only path for mob damage. Mob and elite hits can kill (spec 06, D384): no health
	-- floor, only the player's remaining health caps the hit. Dodging still blocks it.
	local function damagePlayerByMob(player: Player, amount: number, mobName: string)
		if player:GetAttribute("Dodging") == true then
			return
		end
		local r = raiders[player]
		local humanoid = Zones.humanoidOf(player)
		if raidActive() and r and r.state == "alive" and humanoid and humanoid.Health > 0 then
			local damage = MobRules.lethalDamage(humanoid.Health, amount)
			if damage > 0 then
				humanoid:TakeDamage(damage)
				Remotes.fire("Message", player, mobName .. " hit you.")
			end
		end
	end
	MobLoot.start({
		players = alivePlayers,
		onPickup = onPickup,
		onSteal = function(victim: Player, mob: any)
			Analytics.log(victim, "mob_steal", { map = manifest.id, mob = mob.id })
		end,
	})
	mobDirector = MobDirector.start({
		manifest = manifest,
		timeStage = currentStage, -- OT-266: stage shifts for mobs as they spawn
		markers = markers,
		alivePlayers = alivePlayers,
		isActive = raidActive,
		worldFolder = markers.root,
		damagePlayerByMob = damagePlayerByMob,
		-- the hooks MobRuntime reads (steal: the raid inventory while alive, never the stash)
		inventoryOf = function(player: Player): any
			local r = raiders[player]
			return if r and r.state == "alive" then r.inv else nil
		end,
		equippedOf = Melee.equipped,
		stealsSoFar = MobLoot.stealsSoFar,
		sendInventory = sendInventory,
		noteSteal = MobLoot.noteSteal,
	})

	broadcastState()
end

return RaidManager
