--!strict
-- Sink for code-owned, allowlisted gameplay metrics. No remotes or stored event queue.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Events = require(Shared:WaitForChild("AnalyticsEvents"))

local Analytics = {}
local ENABLED = true -- Set false to turn off all collection without changing gameplay.
local SEND = ENABLED and not RunService:IsStudio()
local LIMIT = 20
local WINDOW = 60
local recent: { [Player]: { number } } = setmetatable({}, { __mode = "k" }) :: any

local function coinBucket(value: number): string
	if value <= 0 then
		return "none"
	elseif value < 100 then
		return "1_99"
	elseif value < 500 then
		return "100_499"
	elseif value < 2000 then
		return "500_1999"
	end
	return "2000_plus"
end

local function durationBucket(value: number): string
	if value < 60 then
		return "0_59"
	elseif value < 180 then
		return "60_179"
	elseif value < 360 then
		return "180_359"
	end
	return "360_plus"
end

local function countBucket(value: number): string
	if value == 1 then
		return "1"
	elseif value <= 5 then
		return "2_5"
	elseif value <= 20 then
		return "6_20"
	end
	return "21_plus"
end

local function allow(player: Player, now: number): boolean
	local history = recent[player]
	if not history then
		history = {}
		recent[player] = history
	end
	while history[1] and now - history[1] >= WINDOW do
		table.remove(history, 1)
	end
	if #history >= LIMIT then
		return false
	end
	table.insert(history, now)
	return true
end

function Analytics.log(player: Player, name: string, fields: any)
	if not SEND or not player.Parent then
		return
	end
	local clean = Events.validate(name, fields)
	if not clean or not allow(player, os.clock()) then
		return
	end
	local event = Events.catalogue[name]
	task.defer(function()
		-- Older engines or unavailable services can fail here. Do not retry, stall the
		-- gameplay caller, print the payload, or keep a persistent queue.
		pcall(function()
			local service = game:GetService("AnalyticsService")
			local keys = Enum.AnalyticsCustomFieldKeys
			local dimensions: { [string]: string } = {}
			if event.kind == "economy" then
				-- Keep the faction as a dimension, rather than giving each vendor a
				-- currency name (Roblox limits how many can be charted).
				local cpAmount = clean.cpSpent
				local amount = (cpAmount or clean.coins) :: number
				local endingBalance = (if cpAmount then clean.cpBalance else clean.balance) :: number
				local currency = if cpAmount then "CP" else "Coins"
				dimensions[keys.CustomField01.Name] = (clean.vendor or "trader") :: string
				dimensions[keys.CustomField02.Name] = countBucket(clean.quantity :: number)
				dimensions[keys.CustomField03.Name] = coinBucket(amount)
				local buy = name == "shop_buy"
				local flow = if buy then Enum.AnalyticsEconomyFlowType.Sink else Enum.AnalyticsEconomyFlowType.Source
				local sku = if buy then clean.product :: string else name
				service:LogEconomyEvent(player, flow, currency, amount, endingBalance, "Shop", sku, dimensions)
			elseif event.kind == "funnel" then
				local step = clean.step :: string
				local index = table.find(Events.steps, step)
				if index then
					service:LogFunnelStepEvent(player, "ExtractOnboarding", nil, index, step)
				end
			else
				dimensions[keys.CustomField01.Name] = (clean.map or clean.faction) :: string
				local detail = clean.killer or clean.reason or clean.rotation or clean.container
				if clean.seconds then
					detail = durationBucket(clean.seconds :: number)
					if clean.exit then
						-- OT-211: three custom fields only, so the exit kind rides on the duration
						detail = Analytics.exitDetail(detail :: string, clean.exit :: string, clean.home == 1)
					end
				elseif clean.rift then
					-- OT-211 rift_drop: "r<region>_p<rift>" (at most 64 values) and default / picked
					detail = `r{clean.region}_p{clean.rift}`
					dimensions[keys.CustomField03.Name] = if clean.default == 1 then "default" else "picked"
				end
				if name == "enemy_level" then
					-- OT-192: the band, then the nudge and both raid rolls ("n0_k1_m-1")
					detail = `b{clean.bandMin}_{clean.bandMax}`
				elseif name == "enemy_spawn_level" then
					detail = clean.enemy -- OT-192: which enemy; its level rides on the kind below
				end
				if detail then
					dimensions[keys.CustomField02.Name] = detail :: string
				end
				if name == "enemy_level" then
					dimensions[keys.CustomField03.Name] = `n{clean.nudge}_k{clean.raidRollKiller}_m{clean.raidRollMob}`
				elseif name == "enemy_spawn_level" then
					dimensions[keys.CustomField03.Name] = `{clean.kind}_lv{clean.level}`
				elseif clean.value_bucket then
					dimensions[keys.CustomField03.Name] = clean.value_bucket :: string
					if clean.reward_taper then
						-- OT-196: "500_1999_t52" when the player's XP was tapered to 52 %
						dimensions[keys.CustomField03.Name] = `{clean.value_bucket}_t{clean.reward_taper}`
					end
				elseif clean.kind then
					dimensions[keys.CustomField03.Name] = clean.kind :: string -- a contract's objective
				end
				-- OT-097: the Convergence and cosmetic events carry one breakdown each
				if clean.chapter then
					dimensions[keys.CustomField01.Name] = `chapter_{clean.chapter}`
				elseif clean.result then
					dimensions[keys.CustomField01.Name] = clean.result :: string
				elseif clean.cosmetic then
					dimensions[keys.CustomField01.Name] = clean.cosmetic :: string
				end
				service:LogCustomEvent(player, name, 1, dimensions)
			end
		end)
	end)
end

-- The raid_extract duration dimension with the exit kind: "60_179_field", "60_179_rift" or
-- "60_179_home" (the squad's home rift).
function Analytics.exitDetail(duration: string, exit: string, home: boolean): string
	local kind = if exit == "rift" then (if home then "home" else "rift") else "field"
	return `{duration}_{kind}`
end

-- raid_extract fields plus the exit kind (OT-211). `kind` is "rift" or "field" (nil: the
-- ordinary event, e.g. a map without rifts never sets it).
function Analytics.withExit(fields: Events.Fields, kind: string?, home: boolean?): Events.Fields
	if kind ~= "rift" and kind ~= "field" then
		return fields
	end
	local out = table.clone(fields)
	out.exit = kind
	out.home = if kind == "rift" and home then 1 else 0
	return out
end

-- rift_drop fields (OT-211) for a landing at `riftId` in `regionId`, or nil when either is not
-- in the manifest. Only small indices leave the server.
function Analytics.riftDrop(manifest: any, regionId: string, riftId: string, defaultRift: string?): Events.Fields?
	local regions = if type(manifest.regions) == "table" then manifest.regions else {}
	for ri, region in regions do
		if region.id == regionId and type(region.rifts) == "table" then
			for pi, rift in region.rifts do
				if rift.id == riftId and ri <= 8 and pi <= 8 then
					local fields: Events.Fields = {
						map = manifest.id,
						region = ri,
						rift = pi,
						default = if riftId == defaultRift then 1 else 0,
					}
					return fields
				end
			end
		end
	end
	return nil
end

function Analytics.raid(
	mapId: string,
	phase: string,
	endsAt: number,
	raidSeconds: number,
	lootValue: number?
): Events.Fields
	local elapsed = if phase == "raid" or phase == "ended"
		then raidSeconds - (endsAt - workspace:GetServerTimeNow())
		else 0
	local fields: Events.Fields = { map = mapId, seconds = math.clamp(math.floor(elapsed), 0, 3600) }
	if lootValue ~= nil then
		fields.value_bucket = coinBucket(lootValue)
	end
	return fields
end

function Analytics.purchase(product: string, count: number, coins: number, balance: number): Events.Fields
	return { vendor = "trader", product = product, quantity = count, coins = coins, balance = balance }
end

function Analytics.sale(vendor: string?, count: number, coins: number, balance: number): Events.Fields
	local fields: Events.Fields = { quantity = count, coins = coins, balance = balance }
	if vendor then
		fields.vendor = vendor
	end
	return fields
end

function Analytics.factionPurchase(faction: any, offerId: string, count: number, balance: number): Events.Fields?
	for _, offer in faction.shop do
		if offer.id == offerId then
			local fields: Events.Fields = {
				vendor = faction.id,
				product = "faction_item",
				quantity = count,
				coins = offer.price * count,
				balance = balance,
			}
			return fields
		end
	end
	return nil
end

function Analytics.quest(factionId: string, key: string): Events.Fields?
	-- Never forward the quest key, which includes a rotation period.
	local tag = string.match(key, "@([dw])%d+$")
	if not tag then
		return nil
	end
	local fields: Events.Fields = { faction = factionId, rotation = if tag == "d" then "daily" else "weekly" }
	return fields
end

function Analytics.tutorial(profile: any, event: string): Events.Fields?
	local state = profile.tutorial
	if not state or state.skipped or event == "skip" or event == "raid_tips_seen" then
		return nil
	end
	if event == "first_extract" then
		if profile.stats.extracts ~= 1 or state.step ~= "done" then
			return nil
		end
		local fields: Events.Fields = { step = "first_extract" }
		return fields
	elseif event == "loaded" and state.step == "done" then
		return nil -- don't retroactively report a finished tutorial on every join
	end
	return { step = state.step }
end

return Analytics
