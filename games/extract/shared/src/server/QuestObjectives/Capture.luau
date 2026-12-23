--!strict
-- Capture objective, server side (OT-140; docs/quests.md section 2.2). Shared/Quests/objectives/
-- capture decides everything; this module only reads the world for it:
--   * hold_zone: every 0.2 s it measures the raiders (Zones) against the map's EX_QuestZone
--     markers, reports whole held seconds to QuestService (shared with the squad) and makes
--     extract-loud Noise at a held zone.
--   * carry_item: when a raider holds a carry contract it spawns the raid's one quest item at
--     the EX_QuestItem marker (LootSpawner, taken with the raid's own pickup handler), shows a
--     beacon to the contract holders only (a BillboardGui in their PlayerGui), drops the item
--     where its carrier died, and reports it when its carrier extracts (call onExtract from the
--     extraction, before the extracted items are banked).
-- Markers stay on the server: the map's markers are read once and never shown. Call start()
-- on a raid server, once.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MapList = require(Shared:WaitForChild("MapList"))
local Markers = require(Shared:WaitForChild("Markers"))
local Quests = require(Shared:WaitForChild("Quests"))
local Rules = require(Shared:WaitForChild("Quests"):WaitForChild("objectives"):WaitForChild("capture"))

local Server = script.Parent.Parent
local LootSpawner = require(Server:WaitForChild("LootSpawner"))
local Noise = require(Server:WaitForChild("Noise"))
local ProfileStore = require(Server:WaitForChild("ProfileStore"))
local QuestService = require(Server:WaitForChild("QuestService"))
local Zones = require(Server:WaitForChild("Zones"))

local Capture = {}

export type Options = {
	mapId: string,
	root: Instance, -- the built map (its EX_QuestZone and EX_QuestItem markers)
	isActive: () -> boolean,
	raiders: () -> { Player }, -- players alive in the raid
	onPickup: (Player, BasePart) -> (), -- the raid's pickup handler (puts it in the raid backpack)
	held: (Player) -> number, -- quest items in the player's raid backpack
	squadOf: ((Player) -> { Player })?, -- default: everyone in the server is one squad
}

local STEP = 0.2
local BEACON = "EX_QuestBeacon"

local carry = Rules.newCarry()
local extracted: { [number]: boolean } = {}
local started = false

-- The capture contracts a player holds that count on this map.
local function captureContracts(player: Player, mapId: string): { any }
	local out = {}
	local profile = ProfileStore.get(player)
	if not profile then
		return out
	end
	local block = Quests.block(profile)
	for key, c in QuestService.byKey(block) do
		local entry = block.active[key]
		if
			c.kind == Rules.Kind
			and type(entry) == "table"
			and entry.state == "active"
			and Quests.mapCounts(c, mapId, MapList)
		then
			table.insert(out, c)
		end
	end
	return out
end

local function squadKey(player: Player, squadOf: ((Player) -> { Player })?): string
	if not squadOf then
		return "all"
	end
	local low = player.UserId
	for _, member in squadOf(player) do
		low = math.min(low, member.UserId)
	end
	return tostring(low)
end

-- Capture markers are Attachments on the map's ground part (no extra parts, so the map
-- budgets do not move); a marker Part is read the same way.
local function markers(root: Instance, tag: string): { { at: Vector3, inst: Instance } }
	local out: { { at: Vector3, inst: Instance } } = {}
	for _, inst in root:GetDescendants() do
		if inst:HasTag(tag) then
			if inst:IsA("Attachment") then
				table.insert(out, { at = inst.WorldPosition, inst = inst :: Instance })
			elseif inst:IsA("BasePart") then
				table.insert(out, { at = inst.Position, inst = inst :: Instance })
			end
		end
	end
	return out
end

local function zonesOf(root: Instance): { Rules.Zone }
	local zones = {}
	for _, m in markers(root, Markers.QuestTags.Zone) do
		local zone, why = Rules.zoneFrom(m.inst:GetAttributes(), m.at.X, m.at.Y, m.at.Z)
		if zone and #zones < Rules.MaxZones then
			table.insert(zones, zone)
		elseif not zone then
			warn(`[Capture] {m.inst:GetFullName()}: {why}`)
		end
	end
	return zones
end

-- Only the holder's own PlayerGui gets the beacon, so nobody else sees where the item is.
local function setBeacon(player: Player, target: BasePart?)
	local gui = player:FindFirstChildOfClass("PlayerGui")
	if not gui then
		return
	end
	local beacon = gui:FindFirstChild(BEACON)
	if not target then
		if beacon then
			beacon:Destroy()
		end
		return
	end
	if not beacon then
		local b = Instance.new("BillboardGui")
		b.Name = BEACON
		b.AlwaysOnTop = true
		b.ResetOnSpawn = false
		b.Size = UDim2.fromOffset(72, 22)
		b.StudsOffset = Vector3.new(0, 3, 0)
		b.MaxDistance = 600
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 0.35
		label.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
		label.TextColor3 = Color3.fromRGB(255, 214, 120) -- not red: red means danger
		label.TextScaled = true
		label.Font = Enum.Font.GothamBold
		label.Text = "QUEST ITEM"
		label.Parent = b
		b.Parent = gui
		beacon = b
	end
	local billboard = beacon :: BillboardGui
	if billboard.Adornee ~= target then
		billboard.Adornee = target
	end
end

local function findItemPickup(known: BasePart?): BasePart?
	if known and known.Parent then
		return known
	end
	local found = workspace:FindFirstChild("Pickup_" .. Rules.ItemId, true)
	return if found and found:IsA("BasePart") then found else nil
end

-- Extraction (before the extracted items are banked): report the item if this player carries
-- it, and take it out of `carried` so it never reaches the stash. Returns true when it counted.
function Capture.onExtract(player: Player, carried: { [string]: number }): boolean
	extracted[player.UserId] = true
	local event = Rules.extract(carry, player.UserId, carried[Rules.ItemId] or 0)
	Rules.stripCarried(carried)
	if event then
		QuestService.report(player, event)
		return true
	end
	return false
end

function Capture.start(opts: Options)
	if started then
		return
	end
	started = true
	QuestService.registerObjective(Rules.Kind, Rules.progress)
	local zones = zonesOf(opts.root)
	local itemSpots = markers(opts.root, Markers.QuestTags.Item)
	local hold = Rules.newHold()
	local itemPart: BasePart? = nil
	local lastPos: { [number]: Vector3 } = {}
	local lastCarrier: number? = nil
	local sinceSearch = 0

	local function spawnItem()
		local spot = itemSpots[1]
		if not spot then
			return
		end
		itemPart = LootSpawner.createPickup(Rules.ItemId, 1, spot.at, opts.onPickup)
		if itemPart then
			Rules.spawned(carry)
		end
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		if not extracted[player.UserId] then
			Rules.lose(carry, player.UserId)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(STEP)
			if opts.isActive() then
				local alive = opts.raiders()
				local holders: { Rules.Holder } = {}
				local itemHolders: { Player } = {}
				local held: { [number]: number } = {}
				local byId: { [number]: Player } = {}
				for _, player in alive do
					byId[player.UserId] = player
					local root = Zones.rootOf(player)
					if root then
						lastPos[player.UserId] = root.Position
					end
					held[player.UserId] = opts.held(player)
					local wants: { [string]: boolean } = {}
					local any: boolean, wantsItem: boolean = false, false
					for _, c in captureContracts(player, opts.mapId) do
						if Rules.wantsItem(c) then
							wantsItem = true
						elseif Rules.wantsZone(c, "") then
							any = true -- names no zone
						else
							for _, zone in zones do
								if Rules.wantsZone(c, zone.id) then
									wants[zone.id] = true
								end
							end
						end
					end
					if wantsItem then
						table.insert(itemHolders, player)
					end
					if root and (any or next(wants) ~= nil) then
						local p = root.Position
						local holder: Rules.Holder = {
							userId = player.UserId,
							squad = squadKey(player, opts.squadOf),
							alive = Zones.humanoidOf(player) ~= nil,
							x = p.X,
							y = p.Y,
							z = p.Z,
							wants = wants,
							any = any,
						}
						table.insert(holders, holder)
					end
				end

				-- hold_zone
				local reports, noisy = Rules.holdStep(hold, zones, holders, STEP)
				for _, r in reports do
					local player = byId[r.userId]
					if player then
						QuestService.report(player, r.event)
					end
				end
				for _, zone in noisy do
					Noise.emit(Vector3.new(zone.x, zone.y, zone.z), Rules.NoiseRadius, "quest_zone")
				end

				-- carry_item
				if carry.state == "waiting" and #itemHolders > 0 then
					spawnItem()
				end
				local carrier = Rules.sync(carry, held)
				if lastCarrier and carrier == nil and carry.state == "ground" and not byId[lastCarrier] then
					-- the carrier died with it: it drops where they fell, like loot
					local at = lastPos[lastCarrier]
					if at and not extracted[lastCarrier] then
						itemPart = LootSpawner.createPickup(Rules.ItemId, 1, at - Vector3.new(0, 2, 0), opts.onPickup)
					end
				end
				lastCarrier = carrier
				sinceSearch += STEP
				if carry.state == "ground" and (not itemPart or not itemPart.Parent) and sinceSearch >= 1 then
					sinceSearch = 0
					itemPart = findItemPickup(itemPart) -- dropped with the drop button
				end
				local target: BasePart? = nil
				if carry.state == "ground" then
					target = itemPart
				elseif carry.state == "carried" and carrier then
					local p = byId[carrier]
					target = if p then Zones.rootOf(p) else nil
				end
				for _, player in itemHolders do
					setBeacon(player, if carrier == player.UserId then nil else target)
				end
				for _, player in alive do
					if not table.find(itemHolders, player) then
						setBeacon(player, nil)
					end
				end
			end
		end
	end)
end

return Capture
