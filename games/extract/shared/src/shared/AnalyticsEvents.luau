--!strict
-- Closed vocabulary for server telemetry. There is deliberately no free-text rule.
export type Fields = { [string]: number | string }
export type Rule = { kind: "enum", values: { [string]: boolean } } | { kind: "integer", min: number, max: number }
export type Event = {
	kind: "custom" | "economy" | "funnel",
	fields: { [string]: Rule },
	sample: Fields,
}

local MAX_STRING = 24
local function enum(allowed: { string }): Rule
	local values: { [string]: boolean } = {}
	for _, value in allowed do
		values[value] = true
	end
	return { kind = "enum", values = table.freeze(values) }
end

local function integer(min: number, max: number): Rule
	return { kind = "integer", min = min, max = max }
end

local map = enum({ "forest_cabin", "slasher_town", "dust_creek" })
local killer = enum({
	"masked_slasher",
	"carnival_clown",
	"killer_doll",
	"butcher",
	"shade",
	"trapper",
	"phantom_bride",
	"thornmother", -- OT-227
})
local knockoutStage = integer(1, 3)
local mob = enum({
	"gremlin",
	"hollowed",
	"thornling",
	"glimmer",
	"prospector_husk",
	"dust_coyote",
})
-- OT-192: an enemy at spawn (enemy_spawn_level)
local enemyKind = enum({ "killer", "mob" })
local enemy = enum({
	"masked_slasher",
	"carnival_clown",
	"killer_doll",
	"butcher",
	"shade",
	"trapper",
	"phantom_bride",
	"thornmother", -- OT-227
	"gremlin",
	"hollowed",
	"thornling",
	"glimmer",
	"prospector_husk",
	"dust_coyote",
	"training_dummy",
})
local factionIds = { "horror", "fantasy", "scifi", "cartoon", "postapoc", "western", "cyberpunk" }
local faction = enum(factionIds)
local vendorIds = table.clone(factionIds)
table.insert(vendorIds, "trader")
local vendor = enum(vendorIds)
-- ContainerTypes.ids() (a test keeps the two lists equal)
local container =
	enum({ "cabinet", "cash_box", "crate", "drawer", "fridge", "locker", "reliquary_chest", "safe", "toolbox" })
local seconds = integer(0, 3600)
local quantity = integer(1, 9999)
local coins = integer(1, 100_000_000)
local balance = integer(0, 1_000_000_000_000)
local bucket = enum({ "none", "1_99", "100_499", "500_1999", "2000_plus" })
-- Contracts (OT-170, quests.md): coarse enums only, never the contract id or offer key.
-- quest_claim also covers faction-rotation claims (HubServer), hence the shared enums.
local contractGroupIds = table.clone(factionIds)
table.insert(contractGroupIds, "freelance")
local contractGroup = enum(contractGroupIds)
local contractTier = enum({ "daily", "weekly", "line" })
-- Quests.Kinds, plus "other" for anything new (a test keeps the two lists in step)
local contractKind = enum({ "eliminate", "capture", "survive", "defend", "escort", "scavenge", "other" })
-- OT-097: the Convergence (hub-world.md section 8) and cosmetic equips. The beam ids are
-- Cosmetics' (a test keeps the two lists equal); "default" is the unequip.
local cosmetic = enum({
	"beam_amber",
	"beam_moonsilver",
	"beam_ion",
	"beam_bubblegum",
	"beam_ember",
	"beam_minelamp",
	"beam_magenta",
	"default",
})
local steps = table.freeze({
	"welcome",
	"stash",
	"vesper",
	"deploy_board",
	"extract_or_lose",
	"deploy",
	"done",
	"first_extract",
})

local catalogue: { [string]: Event } = {
	raid_start = {
		kind = "custom",
		fields = { map = map },
		sample = { map = "forest_cabin" },
	},
	raid_extract = {
		kind = "custom",
		fields = { map = map, seconds = seconds, value_bucket = bucket },
		sample = { map = "slasher_town", seconds = 121, value_bucket = "100_499" },
	},
	raid_death = {
		kind = "custom",
		fields = { map = map, seconds = seconds },
		sample = { map = "dust_creek", seconds = 82 },
	},
	raid_mia = {
		kind = "custom",
		fields = { map = map, seconds = seconds },
		sample = { map = "forest_cabin", seconds = 600 },
	},
	killer_drive_off = {
		kind = "custom",
		fields = { map = map, killer = killer },
		sample = { map = "dust_creek", killer = "trapper" },
	},
	killer_knockout = {
		kind = "custom",
		fields = { map = map, killer = killer, stage = knockoutStage },
		sample = { map = "dust_creek", killer = "trapper", stage = 1 },
	},
	mob_kill = {
		kind = "custom",
		fields = { map = map, mob = mob },
		sample = { map = "slasher_town", mob = "gremlin" },
	},
	mob_steal = {
		kind = "custom",
		fields = { map = map, mob = mob },
		sample = { map = "slasher_town", mob = "gremlin" },
	},
	container_search = {
		kind = "custom",
		fields = { map = map, container = container, found = integer(0, 20) },
		sample = { map = "dust_creek", container = "safe", found = 2 },
	},
	tutorial_step = {
		kind = "funnel",
		fields = { step = enum(steps) },
		sample = { step = "deploy_board" },
	},
	shop_buy = {
		kind = "economy",
		fields = {
			vendor = vendor,
			product = enum({ "supplies", "backpack", "faction_item" }),
			quantity = quantity,
			coins = coins,
			balance = balance,
		},
		sample = { vendor = "trader", product = "supplies", quantity = 1, coins = 30, balance = 42 },
	},
	trader_sell = {
		kind = "economy",
		fields = { quantity = quantity, coins = coins, balance = balance },
		sample = { quantity = 2, coins = 50, balance = 100 },
	},
	faction_sell = {
		kind = "economy",
		fields = { vendor = faction, quantity = quantity, coins = coins, balance = balance },
		sample = { vendor = "western", quantity = 2, coins = 50, balance = 100 },
	},
	quest_claim = {
		kind = "custom",
		fields = { faction = contractGroup, rotation = contractTier },
		sample = { faction = "western", rotation = "daily" },
	},
	quest_accept = {
		kind = "custom",
		fields = { faction = contractGroup, rotation = contractTier, kind = contractKind },
		sample = { faction = "horror", rotation = "daily", kind = "eliminate" },
	},
	quest_abandon = {
		kind = "custom",
		fields = { faction = contractGroup, rotation = contractTier, kind = contractKind },
		sample = { faction = "freelance", rotation = "daily", kind = "capture" },
	},
	quest_complete = {
		kind = "custom",
		fields = { faction = contractGroup, rotation = contractTier, kind = contractKind },
		sample = { faction = "western", rotation = "weekly", kind = "scavenge" },
	},
	quest_fail = {
		kind = "custom",
		fields = { faction = contractGroup, reason = enum({ "raid_lost", "expired" }), kind = contractKind },
		sample = { faction = "horror", reason = "raid_lost", kind = "defend" },
	},
	-- OT-211 (docs/rift_points.md section 11): a player lands at a rift point. Indices only:
	-- the region's place in the manifest (1 to 8), the rift's place in that region (1 to 8),
	-- and whether it was the region's default rift (0 or 1). Never ids, names or coordinates.
	rift_drop = {
		kind = "custom",
		fields = { map = map, region = integer(1, 8), rift = integer(1, 8), default = integer(0, 1) },
		sample = { map = "dust_creek", region = 1, rift = 3, default = 1 },
	},
	-- OT-192 (docs/enemy_levels.md section 3): the raid's enemy level roll, once per raid and
	-- region. The raid id goes as its 32-bit seed hash (the server log line prints both);
	-- the region is its place in the manifest; partyAvg10 is the squad average x 10.
	enemy_level = {
		kind = "custom",
		fields = {
			raid = integer(0, 4294967295),
			map = map,
			region = integer(1, 8),
			bandMin = integer(1, 200),
			bandMax = integer(1, 200),
			partyAvg10 = integer(0, 990),
			nudge = integer(-1, 1),
			raidRollKiller = integer(-1, 1),
			raidRollMob = integer(-1, 1),
		},
		sample = {
			raid = 123456789,
			map = "slasher_town",
			region = 1,
			bandMin = 1,
			bandMax = 8,
			partyAvg10 = 30,
			nudge = 0,
			raidRollKiller = 1,
			raidRollMob = -1,
		},
	},
	-- OT-192: one enemy's level at spawn (every killer; mobs sampled 1 in 10).
	enemy_spawn_level = {
		kind = "custom",
		fields = { raid = integer(0, 4294967295), map = map, kind = enemyKind, enemy = enemy, level = integer(1, 200) },
		sample = { raid = 123456789, map = "dust_creek", kind = "killer", enemy = "trapper", level = 5 },
	},
	-- OT-097: a Convergence chapter completed (1 Three Fronts, 2 Hold the Line, 3 Tribute)
	convergence_chapter = {
		kind = "custom",
		fields = { chapter = integer(1, 3) },
		sample = { chapter = 3 },
	},
	-- OT-097: a player's part in a ritual charge at the Beacon
	convergence_ritual = {
		kind = "custom",
		fields = { result = enum({ "joined", "completed", "failed" }) },
		sample = { result = "joined" },
	},
	-- OT-097: a flashlight beam colour equipped (CosmeticEquip), or "default" to clear it
	cosmetic_equip = {
		kind = "custom",
		fields = { cosmetic = cosmetic },
		sample = { cosmetic = "beam_amber" },
	},
	deploy_cancelled = {
		kind = "custom",
		fields = {
			map = map,
			-- left_select: a member left (or the squad dissolved) during Drop Select (OT-211)
			reason = enum({ "left_squad", "save_failed", "loadout_changed", "teleport_failed", "left_select" }),
		},
		sample = { map = "forest_cabin", reason = "left_squad" },
	},
}

for _, event in catalogue do
	for _, rule in event.fields do
		if not table.isfrozen(rule) then
			table.freeze(rule)
		end
	end
	table.freeze(event.fields)
	table.freeze(event.sample)
	table.freeze(event)
end

local AnalyticsEvents = {
	catalogue = table.freeze(catalogue),
	steps = steps,
	maxString = MAX_STRING,
}

-- A second, complete payload contract for a CP-only purchase. The ordinary
-- shop_buy schema stays unchanged; partial CP receipts and coin/CP mixes fail.
local cpPurchaseFields: { [string]: Rule } = table.freeze({
	vendor = faction,
	product = enum({ "faction_item" }),
	quantity = integer(1, 20),
	coins = integer(0, 0),
	balance = balance,
	cpSpent = integer(1, 100_000),
	cpBalance = integer(0, 1_000_000_000),
})

-- OT-211: raid_extract with the exit kind. A second, complete contract like the CP purchase:
-- the ordinary raid_extract stays unchanged; an exit field without the other fails.
local exitExtractFields: { [string]: Rule } = table.freeze({
	map = map,
	seconds = seconds,
	value_bucket = bucket,
	exit = enum({ "rift", "field" }),
	home = integer(0, 1), -- 1: the squad's home (drop) rift
})
AnalyticsEvents.exitExtractFields = exitExtractFields

-- OT-196: raid_extract with the reward taper the player's XP got, as a whole percent (25 to
-- 99), sent only when the taper applies. Either raid_extract contract above plus that field.
local taperRule = integer(25, 99)
local function withTaper(rules: { [string]: Rule }): { [string]: Rule }
	local out = table.clone(rules)
	out.reward_taper = taperRule
	return table.freeze(out)
end
AnalyticsEvents.taperExtractFields = withTaper(catalogue.raid_extract.fields)
AnalyticsEvents.taperExitExtractFields = withTaper(exitExtractFields)

function AnalyticsEvents.validate(name: any, fields: any): Fields?
	if type(name) ~= "string" or #name > MAX_STRING or type(fields) ~= "table" or getmetatable(fields) ~= nil then
		return nil
	end
	local event = catalogue[name]
	if not event then
		return nil
	end
	local rules: { [string]: Rule } = if name == "shop_buy" and (fields.cpSpent ~= nil or fields.cpBalance ~= nil)
		then cpPurchaseFields
		elseif name == "raid_extract" and (fields.exit ~= nil or fields.home ~= nil) then exitExtractFields
		else event.fields
	if name == "raid_extract" and fields.reward_taper ~= nil then
		rules = if rules == exitExtractFields
			then AnalyticsEvents.taperExitExtractFields
			else AnalyticsEvents.taperExtractFields
	end
	for key in fields do
		if type(key) ~= "string" or not rules[key] then
			return nil
		end
	end
	local cleaned: Fields = {}
	for key, rule in rules do
		local value = fields[key]
		if rule.kind == "enum" then
			if type(value) ~= "string" or #value > MAX_STRING or rule.values[value] ~= true then
				return nil
			end
		else
			if type(value) ~= "number" or not (value >= rule.min and value <= rule.max and value % 1 == 0) then
				return nil
			end
		end
		cleaned[key] = value
	end
	return cleaned
end

return AnalyticsEvents
