--!strict
-- Optional local cues for nearby loot. No effect changes a pickup or its prompt on the server.
local LootFx = {}
local MAX_EFFECTS = 12
local MAX_DISTANCE_SQUARED = 60 * 60
local SCAN_INTERVAL = 1

type Kind = "glow" | "beam"
type Candidate = { order: number, distanceSquared: number, rarity: string }

function LootFx.effectFor(rarity: string, tier: string): Kind?
	if tier == "minimal" then
		return nil
	end
	if rarity == "uncommon" or rarity == "rare" then
		return "glow"
	end
	if (tier == "medium" or tier == "high") and (rarity == "epic" or rarity == "legendary") then
		return "beam"
	end
	return nil
end

-- The colour for a rarity (rgb). With the "Colour-blind markers" setting on (OT-158) it comes
-- from ItemDb.RaritiesColorblind (no green against red); otherwise the default ItemDb.Rarities.
function LootFx.colorFor(itemDb: any, rarity: string, colorblind: boolean): { number }
	local alt = if colorblind and type(itemDb.RaritiesColorblind) == "table"
		then itemDb.RaritiesColorblind[rarity]
		else nil
	if alt then
		return alt.color
	end
	local def = itemDb.Rarities[rarity] or itemDb.Rarities.common
	return def.color
end

-- The snapshot's order is a unique, stable local pickup order. It also breaks distance ties.
function LootFx.nearest(candidates: { Candidate }, tier: string): { Candidate }
	local selected = {}
	for _, candidate in candidates do
		if
			candidate.distanceSquared >= 0
			and candidate.distanceSquared <= MAX_DISTANCE_SQUARED
			and LootFx.effectFor(candidate.rarity, tier)
		then
			table.insert(selected, candidate)
		end
	end
	table.sort(selected, function(a, b)
		if a.distanceSquared == b.distanceSquared then
			return a.order < b.order
		end
		return a.distanceSquared < b.distanceSquared
	end)
	while #selected > MAX_EFFECTS do
		table.remove(selected)
	end
	return selected
end

type Active = { kind: Kind, rarity: string, colorblind: boolean, roots: { Attachment } }
local started = false

local function create(pickup: BasePart, kind: Kind, rarity: string, colorblind: boolean, color: Color3): Active
	local bottom = Instance.new("Attachment")
	bottom.Name = "EX_LocalLootBase"
	bottom.Position = Vector3.new(0, pickup.Size.Y / 2, 0)
	bottom.Parent = pickup
	local roots = { bottom }
	if kind == "beam" then
		local top = Instance.new("Attachment")
		top.Name = "EX_LocalLootTip"
		top.Position = bottom.Position + Vector3.yAxis * 14
		top.Parent = pickup
		table.insert(roots, top)
		local beam = Instance.new("Beam")
		beam.Name = "EX_LocalLootBeam"
		beam.Attachment0 = bottom
		beam.Attachment1 = top
		beam.FaceCamera = true
		beam.Width0, beam.Width1 = 0.45, 0.13
		beam.Segments = 5
		beam.LightEmission = 1
		beam.Color = ColorSequence.new(color)
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.20),
			NumberSequenceKeypoint.new(0.6, 0.62),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Parent = bottom
	else
		local glow = Instance.new("ParticleEmitter")
		glow.Name = "EX_LocalLootGlow"
		glow.Rate = 3
		glow.Lifetime = NumberRange.new(0.38, 0.72)
		glow.Speed = NumberRange.new(0.25, 0.7)
		glow.SpreadAngle = Vector2.new(32, 32)
		glow.LightEmission = 0.65
		glow.Color = ColorSequence.new(color)
		glow.Size = NumberSequence.new(0.26, 0.09)
		glow.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.34),
			NumberSequenceKeypoint.new(0.6, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		glow.Parent = bottom
	end
	return { kind = kind, rarity = rarity, colorblind = colorblind, roots = roots }
end

function LootFx.start()
	local Players = game:GetService("Players")
	local player = Players.LocalPlayer
	if started or not player then
		return
	end
	local Settings = UserSettings():GetService("UserGameSettings")
	local Input = game:GetService("UserInputService")
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local VisualQuality = require(Shared:WaitForChild("VisualQuality"))
	local ItemDb = require(Shared:WaitForChild("ItemDb"))
	local colors: { [string]: { color: { number }, order: number } } = ItemDb.Rarities
	started = true
	-- The player's "Colour-blind markers" setting (OT-158), read from the client Device module.
	-- Guarded: without it (an offline loader) the default palette is used.
	local device: any = nil
	local function colorblindOn(): boolean
		if device == nil then
			local ok, mod = pcall(function()
				return require(script.Parent.Device)
			end)
			device = if ok and type(mod) == "table" then mod else false
		end
		return device ~= false and type(device.settings) == "table" and device.settings.colorblindMarkers == true
	end

	local active: { [BasePart]: Active } = {}
	local orderOf = setmetatable({} :: { [BasePart]: number }, { __mode = "k" })
	local orderCounter = 0
	local lastFolder: Folder?
	local removeConnection: RBXScriptConnection?
	local scheduled: thread?
	local connections: { RBXScriptConnection } = {}

	local function remove(pickup: BasePart)
		local record = active[pickup]
		if record then
			active[pickup] = nil
			for _, attachment in record.roots do
				attachment:Destroy()
			end
		end
	end

	local function detachFolder()
		if removeConnection then
			removeConnection:Disconnect()
			removeConnection = nil
		end
		lastFolder = nil
		for pickup in active do
			remove(pickup)
		end
	end

	local function currentTier(): string
		local readable, level = pcall(function()
			return Settings.SavedQualityLevel.Value
		end)
		local phone = Input.TouchEnabled and not Input.KeyboardEnabled
		return VisualQuality.tier(if readable and type(level) == "number" then level else 0, phone)
	end

	local function refresh()
		local tier = currentTier()
		local character = player.Character
		local center = character and character:FindFirstChild("HumanoidRootPart")
		local loot = workspace:FindFirstChild("Loot")
		if tier == "minimal" or not center or not center:IsA("BasePart") or not loot or not loot:IsA("Folder") then
			detachFolder()
			return
		end
		if lastFolder ~= loot then
			detachFolder()
			lastFolder = loot
			removeConnection = loot.ChildRemoved:Connect(function(child)
				if child:IsA("BasePart") then
					remove(child)
				end
			end)
		end
		local candidates: { Candidate } = {}
		local byOrder: { [number]: BasePart } = {}
		for _, child in loot:GetChildren() do
			if child:IsA("BasePart") and string.sub(child.Name, 1, 7) == "Pickup_" then
				local delta = child.Position - center.Position
				local squared = delta:Dot(delta)
				if squared <= MAX_DISTANCE_SQUARED then
					local rarity = child:GetAttribute("Rarity")
					if type(rarity) ~= "string" or not colors[rarity] then
						-- Stackables replicate their item id rather than an instance rarity.
						local itemId = child:GetAttribute("ItemId")
						local item = if type(itemId) == "string" then ItemDb.get(itemId) else nil
						rarity = if item then item.rarity else "common"
					end
					local order = orderOf[child]
					if not order then
						orderCounter += 1
						order = orderCounter
						orderOf[child] = order
					end
					table.insert(candidates, { order = order, distanceSquared = squared, rarity = rarity })
					byOrder[order] = child
				end
			end
		end

		local colorblind = colorblindOn()
		local desired: { [BasePart]: { kind: Kind, rarity: string } } = {}
		for _, candidate in LootFx.nearest(candidates, tier) do
			local kind = LootFx.effectFor(candidate.rarity, tier)
			if kind then
				local spec: { kind: Kind, rarity: string } = { kind = kind :: Kind, rarity = candidate.rarity }
				desired[byOrder[candidate.order]] = spec
			end
		end
		-- Remove stale effects first, including upgraded/downgraded stacks, so no refresh exceeds the cap.
		for pickup, effect in active do
			local nextEffect = desired[pickup]
			if
				not nextEffect
				or nextEffect.kind ~= effect.kind
				or nextEffect.rarity ~= effect.rarity
				or effect.colorblind ~= colorblind
			then
				remove(pickup)
			end
		end
		for pickup, spec in desired do
			if not active[pickup] then
				local rgb = LootFx.colorFor(ItemDb, spec.rarity, colorblind)
				active[pickup] =
					create(pickup, spec.kind, spec.rarity, colorblind, Color3.fromRGB(rgb[1], rgb[2], rgb[3]))
			end
		end
	end

	local function stop()
		if scheduled then
			task.cancel(scheduled)
			scheduled = nil
		end
		detachFolder()
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		started = false
	end

	table.insert(
		connections,
		Settings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(function()
			local tier = currentTier()
			if tier == "minimal" then
				detachFolder()
			elseif tier == "low" then
				for pickup, effect in active do
					if effect.kind == "beam" then
						remove(pickup)
					end
				end
			end
		end)
	)
	table.insert(connections, script.Destroying:Connect(stop))
	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(leaving)
			if leaving == player then
				stop()
			end
		end)
	)

	local function tick()
		refresh()
		scheduled = task.delay(SCAN_INTERVAL, tick)
	end
	tick()
end

return LootFx
