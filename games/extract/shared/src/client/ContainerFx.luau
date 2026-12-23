--!strict
-- OT-118: the server owns opening and loot. Only short-lived, inert client copies move.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ContainerTypes = require(Shared:WaitForChild("ContainerTypes"))
local Net = require(Shared:WaitForChild("Net"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local VisualQuality = require(Shared:WaitForChild("VisualQuality"))

local ContainerFx = {}
local NEAR = 28
local OPEN_WINDOW = 1
local REPLICATION_LEAD = 0.12
local POP_SECONDS = 0.14
local DUST_SECONDS = 0.35
local MAX_ACTIVE_POPS = 16
local MAX_RECENT = 32
local MAX_MODEL_PARTS = 6

export type Ghost = { source: BasePart, copy: BasePart, mask: number, tween: Tween? }
type Watch = {
	model: Model,
	opened: boolean,
	effects: { Ghost },
	dust: Attachment?,
	loop: Sound?,
	prompt: ProximityPrompt?,
	connections: { RBXScriptConnection },
}
type OpenWindow = { frame: CFrame, size: Vector3, deadline: number, openedAt: number }
type Recent = { pickup: BasePart, at: number }
type Pop = { effects: { Ghost }, gone: RBXScriptConnection? }

local started = false

function ContainerFx.flags(tier: string): (boolean, boolean)
	return tier == "low" or tier == "medium" or tier == "high", tier == "medium" or tier == "high"
end

function ContainerFx.wobbleTarget(closed: CFrame): CFrame
	return closed * CFrame.new(0.036, 0.018, 0) * CFrame.Angles(0, 0, math.rad(2.7))
end

function ContainerFx.isInFront(frame: CFrame, size: Vector3, point: Vector3): boolean
	local p = frame:PointToObjectSpace(point)
	local forward = -p.Z - size.Z / 2
	return forward >= -0.15 and forward <= 4.8 and math.abs(p.X) <= size.X / 2 + 2.1 and math.abs(p.Y) <= 6
end

function ContainerFx.pickupPose(pivot: Vector3, target: CFrame, scale: number): CFrame
	return target.Rotation + (pivot + (target.Position - pivot) * scale)
end

function ContainerFx.copyPart(source: BasePart, folder: Instance): Ghost?
	if not source.Parent or not source.Archivable then
		return nil
	end
	local copy = source:Clone()
	copy:ClearAllChildren()
	copy.Name = "ContainerFxPart"
	copy.Anchored = true
	copy.CanCollide = false
	copy.CanQuery = false
	copy.CanTouch = false
	copy.CastShadow = false
	local mask = source.LocalTransparencyModifier
	copy.LocalTransparencyModifier = mask
	copy.Parent = folder
	source.LocalTransparencyModifier = 1
	return { source = source, copy = copy, mask = mask, tween = nil }
end

function ContainerFx.restore(effects: { Ghost })
	for _, part in effects do
		if part.tween then
			part.tween:Cancel()
			part.tween:Destroy()
		end
		part.copy:Destroy()
		if part.source.Parent then
			part.source.LocalTransparencyModifier = part.mask
		end
	end
	table.clear(effects)
end

local function clearDust(w: Watch)
	if w.dust then
		w.dust:Destroy()
		w.dust = nil
	end
end

local function stopHold(w: Watch)
	w.prompt = nil
	ContainerFx.restore(w.effects)
	if w.loop then
		w.loop:Destroy()
		w.loop = nil
	end
	clearDust(w)
end

local function bodyOf(model: Model): BasePart?
	local body = model:FindFirstChild("Body")
	return if body and body:IsA("BasePart") then body else nil
end

local function emitterFor(w: Watch, body: BasePart, holding: boolean, offset: Vector3?): ParticleEmitter
	clearDust(w)
	local anchor = Instance.new("Attachment")
	anchor.Name = "LocalSearchDust"
	anchor.Position = offset or Vector3.new(0, math.min(0.48, body.Size.Y * 0.25), -(body.Size.Z / 2 + 0.14))
	anchor.Parent = body
	w.dust = anchor

	local dust = Instance.new("ParticleEmitter")
	dust.Name = "SearchDust"
	-- Default sprite, subdued so this cue does not compete with the rarity ring.
	dust.Color = ColorSequence.new(Color3.fromRGB(201, 182, 149), Color3.fromRGB(161, 145, 117))
	dust.LightEmission = 0
	dust.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(0.65, 0.72),
		NumberSequenceKeypoint.new(1, 1),
	})
	dust.Size = NumberSequence.new(0.12, 0.26)
	dust.Lifetime = NumberRange.new(0.18, 0.3)
	dust.Speed = NumberRange.new(0.45, 1.3)
	dust.Drag = 2
	dust.EmissionDirection = Enum.NormalId.Front
	dust.SpreadAngle = Vector2.new(26, 18)
	dust.Rate = if holding then 5 else 0
	dust.Enabled = holding
	dust.Parent = anchor
	return dust
end

local function startRummage(w: Watch, body: BasePart)
	local def = Sounds.container_rummage
	if not def or type(def.id) ~= "number" then
		return -- silent until the lead supplies a vetted id
	end
	local sound = Instance.new("Sound")
	sound.Name = "LocalRummage"
	sound.SoundId = "rbxassetid://" .. tostring(def.id)
	sound.Volume = def.volume
	sound.Looped = def.looped
	sound.RollOffMaxDistance = 18
	sound.Parent = body
	w.loop = sound
	sound:Play()
end

local function containerModel(instance: Instance): boolean
	local folder = instance.Parent
	local map = folder and folder.Parent
	return instance:IsA("Model")
		and folder ~= nil
		and folder.Name == "Containers"
		and map ~= nil
		and map.Name == "Map"
		and map.Parent == workspace
end

function ContainerFx.start()
	if started then
		return
	end
	local player = Players.LocalPlayer
	if not player then
		return
	end
	started = true
	local options = UserSettings():GetService("UserGameSettings")
	local function flags(): (boolean, boolean)
		local ok, value = pcall(function()
			return options.SavedQualityLevel.Value
		end)
		local tier = VisualQuality.tier(if ok then value else nil, UserInputService.TouchEnabled)
		return ContainerFx.flags(tier)
	end
	local function near(pos: Vector3): boolean
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		return root ~= nil and root:IsA("BasePart") and (root.Position - pos).Magnitude <= NEAR
	end
	local effectsFolder = Instance.new("Folder")
	effectsFolder.Name = "LocalContainerFx"
	effectsFolder.Parent = workspace
	local connections: { RBXScriptConnection } = {}
	local watches: { [Model]: Watch } = {}
	local windows: { [Model]: OpenWindow } = {}
	local recent: { Recent } = {}
	local pops: { [BasePart]: Pop } = {}
	local handled: { [BasePart]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	local popCount = 0
	local running = true
	local held: Watch? = nil

	local function release()
		local w = held
		held = nil
		if w then
			stopHold(w)
		end
	end

	local function finishPop(root: BasePart)
		local pop = pops[root]
		if not pop then
			return
		end
		pops[root] = nil
		popCount -= 1
		if pop.gone then
			pop.gone:Disconnect()
		end
		ContainerFx.restore(pop.effects)
	end

	local function animatePickup(root: BasePart): boolean
		if handled[root] or popCount >= MAX_ACTIVE_POPS then
			return true
		end
		-- The invisible root, prompt and rarity ring never scale or move.
		local pivot = root.CFrame:PointToWorldSpace(Vector3.new(0, -root.Size.Y / 2, 0))
		local pop: Pop = { effects = {}, gone = nil }
		for _, item in root:GetChildren() do
			if not item:IsA("BasePart") or item.Name == "RarityRing" or item.Transparency >= 1 then
				continue
			end
			local part = ContainerFx.copyPart(item, effectsFolder)
			if part then
				local frame, size = part.copy.CFrame, part.copy.Size
				part.copy.CFrame = ContainerFx.pickupPose(pivot, frame, 0.68)
				part.copy.Size = size * 0.68
				local tween = TweenService:Create(
					part.copy,
					TweenInfo.new(POP_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Size = size, CFrame = frame }
				)
				part.tween = tween
				tween:Play()
				table.insert(pop.effects, part)
				if #pop.effects >= MAX_MODEL_PARTS then
					break
				end
			end
		end
		if #pop.effects == 0 then
			return false
		end
		handled[root] = true
		pops[root] = pop
		popCount += 1
		pop.gone = root.AncestryChanged:Connect(function()
			if not root:IsDescendantOf(workspace) then
				finishPop(root)
			end
		end)
		task.delay(POP_SECONDS, function()
			finishPop(root)
		end)
		return true
	end

	local function matchPickup(root: BasePart, arrivedAt: number, now: number): boolean
		for model, window in windows do
			if now > window.deadline then
				windows[model] = nil
			elseif
				arrivedAt <= window.deadline
				and arrivedAt >= window.openedAt - REPLICATION_LEAD
				and ContainerFx.isInFront(window.frame, window.size, root.Position)
			then
				if not animatePickup(root) then
					task.delay(0.06, function()
						local _, allow = flags()
						if
							running
							and allow
							and windows[model] == window
							and os.clock() <= window.deadline
							and root:IsDescendantOf(workspace)
						then
							animatePickup(root)
						end
					end)
				end
				return true
			end
		end
		return false
	end

	local function watch(model: Model): Watch
		local present = watches[model]
		if present then
			return present
		end
		local w: Watch = {
			model = model,
			opened = model:GetAttribute("Opened") == true,
			effects = {},
			dust = nil,
			loop = nil,
			prompt = nil,
			connections = {},
		}
		watches[model] = w
		table.insert(
			w.connections,
			model:GetAttributeChangedSignal("Opened"):Connect(function()
				if w.opened or model:GetAttribute("Opened") ~= true then
					return
				end
				w.opened = true
				if held == w then
					release()
				end
				local body = bodyOf(model)
				local dust, full = flags()
				if not body or not dust or not near(body.Position) then
					return
				end
				local emitter = emitterFor(w, body, false, nil)
				emitter:Emit(if full then 7 else 4)
				local attachment = w.dust
				task.delay(DUST_SECONDS, function()
					if w.dust == attachment then
						clearDust(w)
					end
				end)
				if not full then
					return
				end
				local now = os.clock()
				local opening = { frame = body.CFrame, size = body.Size, deadline = now + OPEN_WINDOW, openedAt = now }
				windows[model] = opening
				task.delay(OPEN_WINDOW, function()
					if windows[model] == opening then
						windows[model] = nil
					end
				end)
				-- An already-reserved pickup may replicate a few frames before the open flag.
				for i = #recent, 1, -1 do
					local previous = recent[i]
					if
						now - previous.at > REPLICATION_LEAD
						or not previous.pickup.Parent
						or (
							previous.pickup:GetAttribute("OwnerUserId") == player.UserId
							and matchPickup(previous.pickup, previous.at, now)
						)
					then
						table.remove(recent, i)
					end
				end
			end)
		)
		table.insert(
			w.connections,
			model.AncestryChanged:Connect(function()
				if containerModel(model) then
					return
				end
				if held == w then
					release()
				else
					stopHold(w)
				end
				for _, connection in w.connections do
					connection:Disconnect()
				end
				watches[model] = nil
				windows[model] = nil
			end)
		)
		return w
	end

	local function promptModel(prompt: ProximityPrompt): (Model?, BasePart?, Attachment?)
		if prompt.Name ~= "Search" then
			return nil, nil, nil
		end
		local anchor = prompt.Parent
		local body = anchor and anchor.Parent
		local model = body and body.Parent
		if
			not anchor
			or not anchor:IsA("Attachment")
			or anchor.Name ~= "SearchPrompt"
			or not body
			or not body:IsA("BasePart")
			or body.Name ~= "Body"
			or not model
			or not model:IsA("Model")
			or not containerModel(model)
		then
			return nil, nil, nil
		end
		return model, body, anchor
	end

	table.insert(
		connections,
		ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt, who)
			local dust, full = flags()
			if who ~= player or not dust then
				return
			end
			local model, body, anchor = promptModel(prompt)
			if
				not model
				or not body
				or not anchor
				or model:GetAttribute("Opened") == true
				or not near(body.Position)
			then
				return
			end
			release()
			local w = watch(model)
			held, w.prompt = w, prompt
			emitterFor(w, body, true, anchor.Position)
			if not full then
				return
			end
			local def = ContainerTypes.get(model:GetAttribute("ContainerType"))
			if def then
				local copied: { [string]: boolean } = {}
				for _, move in def.open do
					for _, name in move.parts do
						local piece = model:FindFirstChild(name)
						if not copied[name] and piece and piece:IsA("BasePart") then
							copied[name] = true
							local part = ContainerFx.copyPart(piece, effectsFolder)
							if part then
								local tween = TweenService:Create(
									part.copy,
									TweenInfo.new(0.095, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
									{ CFrame = ContainerFx.wobbleTarget(piece.CFrame) }
								)
								table.insert(w.effects, part)
								part.tween = tween
								tween:Play()
							end
						end
					end
				end
			end
			startRummage(w, body)
		end)
	)
	table.insert(
		connections,
		ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt, who)
			if who == player and held and held.prompt == prompt then
				release()
			end
		end)
	)
	table.insert(
		connections,
		ProximityPromptService.PromptHidden:Connect(function(prompt)
			if held and held.prompt == prompt then
				release()
			end
		end)
	)

	table.insert(
		connections,
		workspace.DescendantAdded:Connect(function(node)
			if node:IsA("Model") and containerModel(node) then
				watch(node :: Model)
				return
			end
			local parent = node.Parent
			if
				not node:IsA("BasePart")
				or not parent
				or parent.Name ~= "Loot"
				or parent.Parent ~= workspace
				or string.sub(node.Name, 1, 7) ~= "Pickup_"
				or not near(node.Position)
			then
				return
			end
			local _, full = flags()
			if not full then
				return
			end
			local now = os.clock()
			-- Let streamed direct children arrive before cloning the authored model parts.
			task.defer(function()
				local _, allow = flags()
				if not running or not allow or node.Parent ~= parent or matchPickup(node, now, os.clock()) then
					return
				end
				if #recent >= MAX_RECENT then
					table.remove(recent, 1)
				end
				table.insert(recent, { pickup = node, at = now })
			end)
		end)
	)
	local map = workspace:FindFirstChild("Map")
	local initial = map and map:FindFirstChild("Containers")
	if initial then
		for _, node in initial:GetChildren() do
			if node:IsA("Model") and containerModel(node) then
				watch(node :: Model)
			end
		end
	end

	local function clearTransient()
		release()
		for _, w in watches do
			clearDust(w)
		end
		for root in pops do
			finishPop(root)
		end
		table.clear(windows)
		table.clear(recent)
	end

	local function stop()
		if not running then
			return
		end
		running = false
		started = false
		clearTransient()
		for _, w in watches do
			for _, connection in w.connections do
				connection:Disconnect()
			end
		end
		table.clear(watches)
		for _, connection in connections do
			connection:Disconnect()
		end
		effectsFolder:Destroy()
	end
	table.insert(
		connections,
		Net.get("RaidState").OnClientEvent:Connect(function(state: any)
			if type(state) == "table" and state.phase == "ended" then
				stop()
			end
		end)
	)
	table.insert(connections, options:GetPropertyChangedSignal("SavedQualityLevel"):Connect(clearTransient))
	table.insert(connections, player.CharacterRemoving:Connect(clearTransient))
	table.insert(connections, script.Destroying:Connect(stop))
end

return ContainerFx
