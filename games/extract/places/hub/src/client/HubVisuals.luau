--!strict
-- Client-only LOD and growth for replicated island geometry.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Settings = UserSettings():GetService("UserGameSettings")

local HubVisuals = {}
local started = false
local MAX_ANIMATING = 60
local MAX_ISLAND_LIGHTS = 24 - 19 -- reserve for the plaza fixtures (verified by hub_budget)

type Growth = { tween: Tween, complete: RBXScriptConnection?, size: Vector3, transparency: number }
type Watch = { added: RBXScriptConnection, removing: RBXScriptConnection }

local function distanceToCamera(model: Model): number
	local camera = workspace.CurrentCamera
	return if camera then (camera.CFrame.Position - model:GetPivot().Position).Magnitude else math.huge
end

local function canUseEffects(): boolean
	local quality = Settings.SavedQualityLevel
	return quality == Enum.SavedQualitySetting.Automatic or quality.Value > 3
end

-- Locked-wedge blockers are owned by the server. The client only fades
-- the opaque, non-colliding visuals after the server removes the blockers.
local function startLockedWedges(): () -> ()
	local CollectionService = game:GetService("CollectionService")
	local tag = "EX_HubLockedWedge"
	local watched: { [Model]: () -> () } = {}

	local function watch(model: Instance)
		if not model:IsA("Model") or watched[model] then
			return
		end
		local tweens: { [BasePart]: Tween } = {}
		local function cancel(part: BasePart)
			local tween = tweens[part]
			if tween then
				tween:Cancel()
				tweens[part] = nil
			end
		end
		local function update(child: Instance, animate: boolean)
			local fog = model:FindFirstChild("FogVisuals")
			if not child:IsA("BasePart") or not fog or not child:IsDescendantOf(fog) then
				return
			end
			cancel(child)
			if model:GetAttribute("Locked") ~= false then
				child.LocalTransparencyModifier = 0
			elseif animate and canUseEffects() then
				local tween = TweenService:Create(child, TweenInfo.new(0.85), { LocalTransparencyModifier = 1 })
				tweens[child] = tween
				tween:Play()
			else
				child.LocalTransparencyModifier = 1
			end
		end
		local locked = model:GetAttributeChangedSignal("Locked"):Connect(function()
			for _, child in model:GetDescendants() do
				update(child, true)
			end
		end)
		local added = model.DescendantAdded:Connect(function(child)
			update(child, false)
		end)
		local removing = model.DescendantRemoving:Connect(function(child)
			if child:IsA("BasePart") then
				cancel(child)
			end
		end)
		watched[model] = function()
			locked:Disconnect()
			added:Disconnect()
			removing:Disconnect()
			for part in tweens do
				cancel(part)
			end
		end
		for _, child in model:GetDescendants() do
			update(child, false)
		end
	end

	local added = CollectionService:GetInstanceAddedSignal(tag):Connect(watch)
	local removed = CollectionService:GetInstanceRemovedSignal(tag):Connect(function(model)
		if model:IsA("Model") and watched[model] then
			watched[model]()
			watched[model] = nil
		end
	end)
	for _, model in CollectionService:GetTagged(tag) do
		watch(model)
	end
	return function()
		added:Disconnect()
		removed:Disconnect()
		for _, cleanup in watched do
			cleanup()
		end
		table.clear(watched)
	end
end

function HubVisuals.start()
	local player = Players.LocalPlayer
	if started or not player then
		return
	end
	started = true
	local stopLockedWedges = startLockedWedges()
	local watches: { [Model]: Watch } = {}
	local running: { [BasePart]: Growth } = {}
	local seen = setmetatable({} :: { [BasePart]: boolean }, { __mode = "k" })
	local listeners: { RBXScriptConnection } = {}
	local animating = 0

	local function finish(part: BasePart, cancel: boolean)
		local state = running[part]
		if not state then
			return
		end
		running[part] = nil
		animating -= 1
		if state.complete then
			state.complete:Disconnect()
		end
		if cancel then
			state.tween:Cancel()
		end
		if part.Parent then
			part.Size, part.Transparency = state.size, state.transparency
		end
	end

	local function grow(part: BasePart, model: Model)
		if seen[part] or part:GetAttribute("GrowthReady") == true then
			return
		end
		seen[part] = true
		-- Never shrink a walkable floor, rail, roof or wall on a client.
		local distance = distanceToCamera(model)
		if part.CanCollide or not canUseEffects() or distance > 300 or animating >= MAX_ANIMATING then
			return
		end
		local size, transparency = part.Size, part.Transparency
		part.Size, part.Transparency = Vector3.new(0.05, 0.05, 0.05), 1
		local tween = TweenService:Create(
			part,
			TweenInfo.new(
				math.clamp(1.5 + distance / 150, 1.5, 4),
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.Out,
				0,
				false,
				math.min(distance / 900, 0.2)
			),
			{ Size = size, Transparency = transparency }
		)
		local entry: Growth = { tween = tween, size = size, transparency = transparency }
		running[part] = entry
		animating += 1
		entry.complete = tween.Completed:Connect(function()
			finish(part, false)
		end)
		tween:Play()
	end

	local function watch(model: Model)
		local function added(child: Instance)
			if child:IsA("BasePart") and child.Parent ~= model:FindFirstChild("Content") then
				grow(child, model)
			elseif child:IsA("Light") or child:IsA("ParticleEmitter") then
				-- New streamed effects wait for their next shared LOD allocation.
				local effect = child :: any
				effect.Enabled = false
			end
		end
		watches[model] = {
			added = model.DescendantAdded:Connect(added),
			removing = model.DescendantRemoving:Connect(function(child)
				if child:IsA("BasePart") then
					finish(child, true)
				end
			end),
		}
		for _, child in model:GetDescendants() do
			added(child)
		end
	end

	local function forget(model: Model)
		local w = watches[model]
		watches[model] = nil
		w.added:Disconnect()
		w.removing:Disconnect()
	end

	local function stop()
		if not started then
			return
		end
		started = false
		stopLockedWedges()
		for _, signal in listeners do
			signal:Disconnect()
		end
		for model in watches do
			forget(model)
		end
		for part in running do
			finish(part, true)
		end
	end

	table.insert(
		listeners,
		player.AncestryChanged:Connect(function(_, parent)
			if not parent then
				stop()
			end
		end)
	)
	table.insert(
		listeners,
		Players.PlayerRemoving:Connect(function(leaving)
			if leaving == player then
				stop()
			end
		end)
	)
	table.insert(listeners, script.Destroying:Connect(stop))

	task.spawn(function()
		while started do
			local root = workspace:FindFirstChild("HubWorld")
			local islands = root and root:FindFirstChild("Islands")
			local byDistance: { { model: Model, distance: number } } = {}
			local present: { [Model]: boolean } = {}
			if islands then
				for _, child in islands:GetChildren() do
					if child:IsA("Model") then
						present[child] = true
						if not watches[child] then
							watch(child)
						end
						table.insert(byDistance, { model = child, distance = distanceToCamera(child) })
					end
				end
			end
			-- Beacons stream independently of the island bodies; never apply their LOD.
			local beacons = islands and islands:FindFirstChild("Beacons")
			if beacons then
				for _, holder in beacons:GetChildren() do
					local pillar = holder:FindFirstChild("BeaconPillar")
					if pillar and pillar:IsA("BasePart") and pillar.LocalTransparencyModifier ~= 0 then
						pillar.LocalTransparencyModifier = 0
					end
				end
			end
			for model in watches do
				if not present[model] then
					forget(model)
				end
			end
			table.sort(byDistance, function(a, b)
				return a.distance < b.distance or (a.distance == b.distance and a.model.Name < b.model.Name)
			end)
			local remainingLights = MAX_ISLAND_LIGHTS
			local effects = canUseEffects()
			for _, row in byDistance do
				local near = row.distance <= 150
				local allowDetail = effects and near
				for _, child in row.model:GetDescendants() do
					if child:IsA("BasePart") then
						local visible = near or child.Name == "Turf" or (row.distance <= 300 and child.Name ~= "Plaque")
						local modifier = if visible then 0 else 1
						if child.LocalTransparencyModifier ~= modifier then
							child.LocalTransparencyModifier = modifier
						end
					elseif child:IsA("Light") then
						local enabled = allowDetail and remainingLights > 0
						if enabled then
							remainingLights -= 1
						end
						if child.Enabled ~= enabled then
							child.Enabled = enabled
						end
					elseif child:IsA("ParticleEmitter") and child.Enabled ~= allowDetail then
						child.Enabled = allowDetail
					end
				end
			end
			task.wait(1)
		end
	end)
end

return HubVisuals
