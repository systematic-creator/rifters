--!strict
-- Game-wide tuning shared by the hub and every map place. Pure data: no Roblox APIs,
-- so tests can load it with Lune. Nothing secret lives here; clients can read it.
local Config = {
	GameName = "Rifters",
	Version = "0.1.0",

	-- DataStore: one store for the whole universe, shared by hub and map places.
	ProfileStoreName = "EX_Profiles_v1",
	ProfileKeyPrefix = "player_",
	AutosaveSeconds = 60,
	SessionLockSeconds = 120, -- a lock older than this is treated as stale (crashed server)
	LoadRetries = 8, -- attempts while another server still holds the lock
	LoadRetryDelay = 3,
	ReleaseGraceSeconds = 1, -- a leaving player's final save waits this long (see ProfileStore.release)

	-- Stash and inventory
	StashItemCap = 9999,
	StartingCoins = 100,
	Backpack = {
		BaseSlots = 8,
		BaseWeight = 20,
		SlotsPerLevel = 2,
		WeightPerLevel = 6,
		MaxLevel = 4,
	},

	-- Raids
	SquadMax = 4,
	DeployCountdown = 10,
	DefaultRaidSeconds = 900,
	DefaultExtractSeconds = 8,
	-- Rift points (OT-200; docs/rift_points.md): drop select, exfil locks, closing, hush, noise
	DropSelectSeconds = 20, -- the hub's Drop Select timer
	RiftSettleSeconds = 60, -- no exfil of any kind in the first minute
	RiftHomeLockSeconds = 150, -- the squad's own rift stays sealed this long
	RiftClosingSeconds = 15, -- no new countdown at a rift after an exit there
	RiftHushSeconds = 12, -- killers and mobs ignore a fresh arrival at a rift
	RiftNoiseRadius = 45, -- a rift countdown's noise (field exits stay 35)
	RiftFinalCallSeconds = 120, -- the settle and home lock lift in the raid's last 2 minutes
	RiftMinSeparation = 60, -- studs between rift points of one region (rift_check)
	DeployGraceSeconds = 10,
	PickupRange = 12,
	ReturnToHubDelay = 6,

	-- Flashlight
	BatteryMaxSeconds = 180,

	-- Character
	WalkSpeed = 12,
	SprintSpeed = 20,
	StaminaMax = 6, -- seconds of sprint
	StaminaRegenPerSecond = 0.75, -- refills while not sprinting (after a short pause)
	StaminaRegenDelay = 1,
	StaminaMinToSprint = 1.5, -- an empty bar must refill this much before sprinting again

	-- Mid-raid checkpoints (see design.md "Checkpoints"): carried items are saved this often,
	-- and soon after a drop, so a crash or shutdown can return them to the stash.
	RaidCheckpointSeconds = 30,
	RaidDropCheckpointDelay = 5,

	-- Anti-cheat (log + correct only, no bans in v1). Horizontal speed allowed is the
	-- server-set WalkSpeed x SpeedTolerance + SpeedSlack studs/s, averaged over SpeedWindow.
	AntiCheat = {
		SampleSeconds = 0.25,
		SpeedWindow = 1,
		SpeedTolerance = 1.35,
		SpeedSlack = 6,
		StrikesBeforeCorrect = 2, -- consecutive bad windows before a teleport back
		NoclipMinWallHeight = 9, -- only tall (taller than a jump), collidable, anchored parts count as walls
		RemoteFloodPerSecond = 30, -- dropped (too fast) remote calls per second before a flag
		PickupCooldown = 0.2,
		DoorCooldown = 0.4,
		PromptCooldown = 0.5,
		SpawnGraceSeconds = 3, -- no checks right after a (re)spawn or server teleport
		-- OT-029 movement rules (docs/anticheat.md, "Movement rules"). All generous on purpose.
		HoverVerticalSpeed = 4, -- studs/s: |vy| under this while airborne counts as hovering (a jump's apex passes in ~0.04 s)
		MaxJumpAirSeconds = 0.8, -- a default jump (7.2 studs, gravity 196.2) is in the air ~0.55 s
		FlySlack = 2.2, -- extra hover seconds before a fly correction (3 s in all: lag and ledge hangs)
		MaxJumpRise = 10, -- studs one jump can gain (7.2) plus a ledge or step (~2.8)
		VerticalSlack = 24, -- studs/s of steady climbing on top (stairs and ladders at sprint speed 20, with margin)
		TeleportMaxSpeed = 100, -- studs/s between samples (horizontal + rise): 5x sprint; falls are not counted
		SprintStaminaTolerance = 1.4, -- a stamina-empty player faster than walk speed x this is sprinting anyway
		SprintStrikesBeforeFlag = 3, -- consecutive bad windows (3 s) before a stamina flag
	},

	-- Lootable containers (Containers.luau, ContainerRules). A search is a hold on the
	-- container's prompt; the server checks the hold it saw, the distance and a cooldown.
	Containers = {
		SearchRange = 10, -- studs from the player to the container (prompt reach is 8)
		FlagSlack = 6, -- further than SearchRange + this is flagged
		SearchCooldown = 0.75, -- seconds between finished searches per player
		MinHoldFraction = 0.85, -- of searchSeconds the server must have seen held (lag margin)
		HoldGraceSeconds = 10, -- a hold older than searchSeconds + this is stale
		PromptDistance = 8,
		SearchNoise = 14, -- radius of the noise a finished search makes (killers hear it)
		ReserveSearcher = true, -- searched loot is the searcher's for Mobs.OwnerReserveSeconds
	},

	-- Lesser enemies: raid-wide caps, balance, and mobile budgets.
	Mobs = {
		PlayerHealthFloor = 15, -- not applied since OT-553: mob hits can kill (spec 06, D384)
		MaxAttackersPerTarget = 3,
		LootKillCap = 10,
		LootDecay = 0.9,
		LootDecayFloor = 0.25,
		LootValueCap = 150,
		NoDropIfKilledWithin = 10,
		OwnerReserveSeconds = 10,
		PickupLifetime = 60,
		StealCapPerRaid = 2,
		FarmFlagKills = 25,
		StepSeconds = 0.2,
		DormantRadius = 120,
		DespawnRadius = 150,
		DespawnSeconds = 20,
		PathBudgetPerSecond = 3,
		PathNearRadius = 60,
		AlertMaxRadius = 25,
		AlertMinCooldown = 15,
		SpawnClearRadius = 40,
		MarkerCooldown = 90,
		MaxAlive = 20,
		MaxAliveDefault = 14,
		MaxPartsPerMob = 18,
		MaxExpectedDropValue = 30,
		-- Mob lights (OT-091, docs/mobs.md sections 3 and 11): one shadowless PointLight per mob
		-- at most, never brighter or wider than these, and at most MaxLitMobs lit raid-wide.
		MaxLightRange = 16,
		MaxLightBrightness = 1.5,
		MaxLitMobs = 6,
	},

	-- Where and how often the mob director spawns (t57u, docs/mobs.md section 5). Kept apart from
	-- `Mobs` so that table stays the reviewed set of anti-farm and mobile-budget numbers.
	MobSpawning = {
		-- A marker spawns only while a living player is between Mobs.SpawnClearRadius (40) and this
		-- many studs away. It stays inside Mobs.DormantRadius (120), so a new mob is awake, and
		-- inside Mobs.DespawnRadius (150), so it is not culled at once.
		RingMax = 110,
		GapSeconds = 5, -- at most one spawn event (a mob or a pack) per this many seconds
	},

	-- Killer pressure (t57u, docs/killers.md "Pressure"): a roaming killer is sent toward the
	-- squad's area so a typical raid has a killer encounter in the first 2-3 minutes.
	Pressure = {
		FirstSeconds = 70, -- raid seconds before the first lure
		FirstJitter = 20, -- plus 0-20 s
		IntervalSeconds = 80, -- between lures (after one ends)
		IntervalJitter = 30,
		EngagedDelay = 30, -- when a killer is already hunting, ask again after this long
		CalmDistance = 60, -- no lure while a killer is already this close to a player
		LureSeconds = 45, -- one lure lasts at most this long
		RefreshSeconds = 3, -- the lure goal follows the nearest player this often
		MinRoamRadius = 100, -- only killers with a territory this large are lured
		ReachFraction = 0.9, -- the player must be inside this share of the killer's leash
	},

	-- The hub world (docs/hub-world.md, D29). Positions live in HubLayout.
	Hub = {
		-- H2 (OT-232, hub.md D6): the new hub layout (wedges, seams, the gate ring) is built behind
		-- this server flag and switched on once, in H14, after the owner's phone and Xbox check.
		-- Off: the live hub is the island layout. Nothing reads it until the new builders land.
		LayoutV2 = false,
		-- OT-185 (base_plots.md 2.1): one Homestead plot per player. The hub's server size is 14
		-- (a Creator Hub place setting the lead makes; this number documents it for the tests and
		-- PlotService), matching Homestead Isle's 14 slots. A slot clears this long after its owner
		-- leaves (rejoin inside it and you keep the slot).
		MaxPlayers = 14,
		PlotSlots = 14,
		PlotReleaseSeconds = 5,
		RefreshSeconds = 2, -- island stage refresh (HubStageService)
		StageDownDelay = 15, -- a lower stage applies only after this many seconds
		EvolutionStage = 4, -- every open faction at this stage unlocks the Convergence
		MinOpenFactions = 5,
		VoidY = -140, -- below this a player is returned to the spawn (= HubLayout.VoidY)
		Evolution = { -- the Convergence quest (section 8)
			MinRitualPlayers = 2,
			DevMinRitualPlayers = 1, -- while the private Dev experience is the only tester
			DevGameId = 10781154263,
			RitualSeconds = 45,
			TributeCoins = 20000,
			TributeItems = 3,
			TributeRarity = "rare",
			HoldTheLine = 8,
			RewardCp = 150,
		},
	},

	-- Melee
	SwingNoiseRadius = 30,
	KillerHitInvulnerability = 0.6, -- one player cannot hit the same killer faster than this

	-- Killer knockout loop (docs/killer-knockout.md, D31). MaxRunSpeed is derived
	-- from SprintSpeed after the table is built so the two cannot drift.
	Knockout = {
		KnockoutsBeforeDeath = 3,
		KnockoutSeconds = 20,
		RespawnSeconds = 300,
		SpeedBonusPerStage = 0.15,
		DamageBonusPerStage = 0.15,
		HealthBonusPerStage = 0.25,
		MaxBuffedDamage = 80,
		KnockoutCoins = 24,
		KnockoutCp = 4,
		PayoutCapPerPlayer = 6,
		FinalLootCapPerPlayer = 2,
		CoinCapPerPlayer = 144,
		CpCapPerPlayer = 24,
		OwnerReserveSeconds = 10,
		PickupLifetime = 60,
		SpawnCampSeconds = 15,
		SpawnCampRadius = 20,
		LegendaryChanceTop = 0.25,
		EpicChanceOther = 0.20,
		FarmFlagFinishes = 3,
	},

	-- Weapon rarity, level and prefixes (docs/weapon-scaling.md, D33).
	WeaponAffix = {
		RarityMult = { common = 1.00, uncommon = 1.15, rare = 1.30, epic = 1.50, legendary = 1.75 },
		LevelBonusPerLevel = 0.02,
		MinLevel = 1,
		MaxLevel = 50,
		MaxWeaponDamage = 110,
		MinHitsPerBar = 5,
		MaxInstanceTotalDamage = 899, -- < Masked Slasher base health
		MinSwingTime = 0.55,
		-- uncommon/rare are "chance of 1"; epic/legendary are guaranteed counts
		PrefixChance = { common = 0, uncommon = 0.20, rare = 0.60, epic = 1, legendary = 2 },
		ShopLevelByTier = { 1, 6, 12, 18, 24 },
		DefaultLootLevel = { forest_cabin = 1, slasher_town = 5, dust_creek = 7 },
		MobLevelExtra = 3,
		WorldLevelExtra = 8,
		KillerLevelPad = 10,
		KillerLevelExtra = 20,
		ConvergenceLevelMin = 40,
		ConvergenceLevelMax = 50,
		KeenSwingMult = 0.85,
		HeavyStunMult = 1.40,
		SturdyDurabilityMult = 1.25,
		NotchedDurabilityMult = 1.15,
		HexedKillerDamageMult = 1.12,
		SearingDamage = 8,
		SearingSeconds = 3,
		WardingSlowFactor = 0.80,
		WardingSeconds = 2,
		SilentNoise = 12,
		LuminousRadius = 10,
		SwiftWalk = 1.5,
		SwiftSprint = 1.5,
		SwiftWalkCap = 14,
		SwiftSprintCap = 22,
		AssayValueMult = 1.25,
		GildedValueMult = 1.20,
		WorldUpgradeStay = 0.80,
		WorldUpgradePlus1 = 0.18,
		KillerUpgradeStay = 0.50,
		KillerUpgradePlus1 = 0.35,
		ConvergenceEpicUpgrade = 0.50,
	},

	-- OT-512 (spec 07 section 4, D41, D210): apply the GenreMatrix FP multiplier (class genre
	-- against faction genre) after the weekly FP cap. Off until the economy simulation runs and
	-- the owner turns it on; with it off, every reward is unchanged.
	GenreFpMultiplier = false,

	-- Contracts (OT-137, docs/quests.md sections 4 and 8). Caps are per profile, per UTC day
	-- or week, checked in the same save that pays (Quests.claim). Offers are the swap: each
	-- open faction gives up one daily and one weekly quest slot for one contract of each.
	Quests = {
		MaxActive = 3, -- accepted contracts at once
		MaxActiveTimeSpecific = 1, -- OT-265 (D166): open contracts tied to a time of day
		MaxHidden = 10, -- hidden quest entries kept in a profile (phase 2)
		MaxLines = 20, -- questline entries kept in a profile
		DayPayouts = 3, -- contract payouts per UTC day
		WeekPayouts = 12, -- contract payouts per UTC week
		DayCoins = 600, -- coins from contracts per UTC day
		DayCp = 120, -- faction contribution from contracts per UTC day
		WeekGear = 1, -- contract payouts with a weapon in them per UTC week
		DayFreelance = 2, -- freelance (no faction) payouts per UTC day
		Offers = { daily = 1, weekly = 1 }, -- contracts per open faction and period (the swap)
		FreelanceOffers = 0, -- freelance jobs on the board per day (phase 2; none yet)
		MaxRewardCoins = 600, -- one contract's coins (the day cap)
		MaxRewardCp = 120, -- one contract's CP (the day cap)
		MaxRewardItems = 3, -- reward item stacks in one contract
		MaxTargetCount = 50, -- an objective's count (kills, seconds held, items)
		ActionInterval = 0.5, -- seconds between QuestAction requests per player
	},
	-- OT-280 chase limits: an enemy's optional `chaseLimit = { distance?, seconds?, cooldown? }`
	-- (Killers/*.luau, Mobs/*.luau). Unset, an enemy keeps today's leash only. The brains are pure
	-- and mirror Cooldown (KillerBrain.BreakOffCooldown, MobBrain.BreakOffCooldown); the schemas
	-- mirror the ranges. A test keeps them equal.
	ChaseLimit = {
		Cooldown = 6, -- seconds a broken-off chase's target is ignored (even once the enemy is home)
		Distance = { 20, 1000 }, -- studs from where the chase began
		Seconds = { 3, 300 },
		CooldownRange = { 1, 60 },
	},
	-- Enemy levels and region level bands (OT-190, docs/enemy_levels.md sections 2 to 6). The
	-- numbers are the owner's balance contract (t80u): change them only with that doc.
	Enemy = {
		L0 = 5, -- every number in Killers/ and Mobs/ data is defined at this level
		-- default band of each region tier (section 2); tiers past the last row follow TierStep
		Tiers = { { 1, 8 }, { 7, 16 }, { 15, 25 }, { 24, 35 }, { 34, 45 }, { 44, 55 }, { 54, 65 } },
		TierStep = 10, -- from tier 5 on, each tier's min is 10 above the previous one's
		TierSpan = 11, -- and its max is 11 above its own min
		BandMaxWidth = 14, -- a region's band: max - min at most 14
		BandSlack = 2, -- and inside [tierMin - 2, tierMax + 2]
		Roll = { -1, 1 }, -- raidRoll and spawnRoll range (whole levels)
		NudgeRate = 0.15, -- nudge = clamp(round((partyAvg - mid) * 0.15), -1, +1)
		NudgeMax = 1,
		-- per-level multiplier steps and their [min, max] ranges (section 4); speed, turn
		-- rates, windup, recovery and ranges never scale
		Killer = {
			health = { 0.03, 0.85, 2.20 },
			damage = { 0.01, 0.95, 1.60 },
			senses = { 0.005, 0.97, 1.25 },
			cooldown = { -0.005, 0.80, 1.02 },
		},
		Mob = {
			health = { 0.03, 0.85, 1.60 },
			damage = { 0.02, 0.90, 1.50 },
			senses = { 0.005, 0.97, 1.20 },
			cooldown = { -0.005, 0.85, 1.02 },
		},
		KillerHitCap = 60, -- damage per killer hit at any level
		MobHitCap = 15, -- damage per mob hit at any level
		LootTierStep = 8, -- lootTier = 1 + floor((level - 1) / 8)
		LootTierMax = 6,
		EdgeRate = 0.005, -- edge(d) = clamp(0.005 * d, 0, 0.10)
		EdgeMax = 0.10,
		TaperGrace = 2, -- taper(d) = 1 for d <= 2
		TaperRate = 0.06, -- then clamp(1 - 0.06 * (d - 2), 0.25, 1)
		TaperFloor = 0.25,
	},
}

Config.Knockout.MaxRunSpeed = Config.SprintSpeed - 1

return Config
