--!strict
-- Raid-only, event-driven knockout tells. The collapse is local scenery, never
-- a transform or physics change to the authoritative killer.
local KillerTells = {}
local started = false

type Aura = { color: { number }, fill: number, outline: number }
local AURAS: { Aura } = {
	{ color = { 173, 36, 57 }, fill = 0.83, outline = 0.48 },
	{ color = { 231, 47, 36 }, fill = 0.69, outline = 0.26 },
	{ color = { 255, 112, 42 }, fill = 0.54, outline = 0.08 },
}

function KillerTells.describe(stage: any, knockedOut: any, state: any): (Aura?, boolean)
	if state == "dead" then
		return nil, false
	end
	local n = if type(stage) == "number" and stage >= 1 and stage <= 3 and stage % 1 == 0 then stage else 0
	return AURAS[n], knockedOut == true
end

type Pose = { proxy: Model, hidden: { [BasePart]: number } }
type Watch = { connections: { RBXScriptConnection }, aura: Highlight?, pose: Pose? }

local function clearPose(pose: Pose?)
	if not pose then
		return
	end
	for part, previous in pose.hidden do
		if part.Parent then
			part.LocalTransparencyModifier = previous
		end
	end
	pose.proxy:Destroy()
end

-- Support the current welded primitive rigs without posing or unwelding them on
-- the client. Align the visual proxy to the original lowest visible point.
local function bottom(cf: CFrame, size: Vector3): number
	return cf.Position.Y
		- (
				math.abs(cf.RightVector.Y) * size.X
				+ math.abs(cf.UpVector.Y) * size.Y
				+ math.abs(cf.LookVector.Y) * size.Z
			)
			/ 2
end

local function collapse(model: Model, folder: Folder): Pose?
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil
	end
	local proxy = Instance.new("Model")
	proxy.Name = "LocalKnockoutPose"
	local hidden: { [BasePart]: number } = {}
	local copies: { Part } = {}
	local originalBottom, posedBottom = math.huge, math.huge
	local pivot = root.CFrame
	local tilt = CFrame.Angles(0, 0, math.rad(-70))
	for _, part in model:GetDescendants() do
		if part:IsA("Part") and part ~= root and part.Transparency < 1 then
			local visual = Instance.new("Part")
			visual.Name, visual.Shape = part.Name, part.Shape
			visual.Size, visual.Color = part.Size, part.Color
			visual.Material, visual.Transparency = part.Material, part.Transparency
			visual.Anchored, visual.CanCollide, visual.CanQuery, visual.CanTouch = true, false, false, false
			visual.CastShadow = false
			visual.CFrame = pivot * tilt * pivot:ToObjectSpace(part.CFrame)
			originalBottom = math.min(originalBottom, bottom(part.CFrame, part.Size))
			posedBottom = math.min(posedBottom, bottom(visual.CFrame, visual.Size))
			visual.Parent = proxy
			table.insert(copies, visual)
			hidden[part] = part.LocalTransparencyModifier
		end
	end
	if #copies == 0 then
		proxy:Destroy()
		return nil
	end
	local offset = Vector3.new(0, originalBottom - posedBottom + 0.04, 0)
	for _, copy in copies do
		copy.CFrame += offset
	end
	proxy.Parent = folder
	for part in hidden do
		part.LocalTransparencyModifier = 1
	end
	return { proxy = proxy, hidden = hidden }
end

function KillerTells.start()
	if started then
		return
	end
	started = true
	local collection = game:GetService("CollectionService")
	local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Net = require(shared:WaitForChild("Net"))
	local folder = Instance.new("Folder")
	folder.Name = "LocalKillerTells"
	folder.Parent = workspace
	local watched: { [Model]: Watch } = {}
	local listeners: { RBXScriptConnection } = {}
	local finished = false

	local function forget(model: Model)
		local watch = watched[model]
		if not watch then
			return
		end
		watched[model] = nil
		for _, signal in watch.connections do
			signal:Disconnect()
		end
		clearPose(watch.pose)
		if watch.aura then
			watch.aura:Destroy()
		end
	end

	local function stop()
		if finished then
			return
		end
		finished = true
		for _, signal in listeners do
			signal:Disconnect()
		end
		for model in watched do
			forget(model)
		end
		folder:Destroy()
		started = false
	end

	local function track(instance: Instance)
		if finished or not instance:IsA("Model") or watched[instance] then
			return
		end
		local model = instance
		local watch: Watch = { connections = {} }
		watched[model] = watch

		local function render()
			local aura, down = KillerTells.describe(
				model:GetAttribute("KnockoutStage"),
				model:GetAttribute("KnockedOut"),
				model:GetAttribute("State")
			)
			if down then
				watch.pose = watch.pose or collapse(model, folder)
			else
				clearPose(watch.pose)
				watch.pose = nil
			end
			if not aura then
				if watch.aura then
					watch.aura:Destroy()
					watch.aura = nil
				end
				return
			end
			local light: Highlight = watch.aura or Instance.new("Highlight")
			if not watch.aura then
				light.Name = "KnockoutBuffTell"
				light.DepthMode = Enum.HighlightDepthMode.Occluded
				light.Parent = folder
				watch.aura = light
			end
			local rgb = aura.color
			local tint = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
			light.Adornee = if watch.pose then watch.pose.proxy else model
			light.FillColor, light.OutlineColor = tint, tint
			light.FillTransparency, light.OutlineTransparency = aura.fill, aura.outline
		end

		for _, attribute in { "KnockoutStage", "KnockedOut", "State" } do
			table.insert(watch.connections, model:GetAttributeChangedSignal(attribute):Connect(render))
		end
		-- Streaming can deliver a rig's root or visible parts after its model/tag.
		table.insert(
			watch.connections,
			model.DescendantAdded:Connect(function(child)
				if child:IsA("Part") and model:GetAttribute("KnockedOut") == true then
					clearPose(watch.pose)
					watch.pose = nil
					render()
				end
			end)
		)
		render()
	end

	local tag = "EX_Killer"
	table.insert(listeners, collection:GetInstanceAddedSignal(tag):Connect(track))
	table.insert(
		listeners,
		collection:GetInstanceRemovedSignal(tag):Connect(function(instance)
			if instance:IsA("Model") then
				forget(instance)
			end
		end)
	)
	table.insert(
		listeners,
		Net.get("RaidState").OnClientEvent:Connect(function(s)
			if s.phase == "ended" then
				stop()
			end
		end)
	)
	table.insert(listeners, script.Destroying:Connect(stop))
	for _, instance in collection:GetTagged(tag) do
		track(instance)
	end
end

return KillerTells
