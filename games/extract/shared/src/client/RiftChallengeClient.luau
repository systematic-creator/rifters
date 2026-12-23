--!strict
-- Rift Challenge visuals (OT-299, Bible rev 42 D173). Display only: the server
-- (RiftChallengeServer) owns every challenge and publishes it as attributes on a part tagged
-- EX_RiftChallenge; this draws a floating crack from primitives around each one, colour-coded
-- by rarity with a shape, a shard count and a name too (and the colour-blind palette when that
-- setting is on), and shows the objective and its timer while one runs. The open prompt is the
-- server's own ProximityPrompt (hold on keyboard, controller and touch alike).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ItemDb = require(Shared:WaitForChild("ItemDb"))
local RiftChallenges = require(Shared:WaitForChild("RiftChallenges"))

local Device = require(script.Parent.Device)
local Ui = require(script.Parent.Ui)

local RiftChallengeClient = {}

RiftChallengeClient.Tag = "EX_RiftChallenge"
RiftChallengeClient.ShowWithin = 70 -- studs: the HUD line shows for a running rift this near

local started = false

local function colourOf(rarity: string): Color3
	local colorblind = type(Device.settings) == "table" and (Device.settings :: any).colorblindMarkers == true
	local palette: any = if colorblind then ItemDb.RaritiesColorblind else ItemDb.Rarities
	local entry = palette[rarity] or ItemDb.Rarities.common
	local c = entry.color
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- The crack: neon shards in the rarity's count and pattern, slowly turning, plus a name tag.
local function build(part: BasePart): () -> ()
	local folder = Instance.new("Folder")
	folder.Name = "RiftChallengeFx"
	folder.Parent = workspace
	local shards: { Part } = {}
	local rarity = ""
	local function rebuild()
		for _, s in shards do
			s:Destroy()
		end
		table.clear(shards)
		local r = part:GetAttribute("RiftRarity")
		rarity = if type(r) == "string" and RiftChallenges.Look[r] then r else "common"
		local look = RiftChallenges.Look[rarity]
		local colour = colourOf(rarity)
		local rings = if look.pattern == "double_ring" then 2 else 1
		for ring = 1, rings do
			for i = 1, look.shards do
				local s = Instance.new("Part")
				s.Anchored, s.CanCollide, s.CanQuery, s.CanTouch = true, false, false, false
				s.Material = Enum.Material.Neon
				s.Color = colour
				s.CastShadow = false
				-- the shape cue: long cracks, diamonds, stars or a crown of spikes
				local tall = if look.shape == "crack" then 2.6 elseif look.shape == "crown" then 2 else 1.4
				s.Size = Vector3.new(0.25, tall + (i % 2) * 0.6, if look.shape == "diamond" then 0.9 else 0.25)
				s:SetAttribute("Ring", ring)
				s:SetAttribute("Index", i)
				s.Parent = folder
				table.insert(shards, s)
			end
		end
	end
	rebuild()
	local tagGui = Instance.new("BillboardGui")
	tagGui.Size = UDim2.fromOffset(200, 40)
	tagGui.StudsOffset = Vector3.new(0, 3.4, 0)
	tagGui.AlwaysOnTop = false
	tagGui.MaxDistance = 80
	tagGui.Adornee = part
	tagGui.Parent = folder
	local tagLabel = Ui.label(tagGui, "", UDim2.fromScale(1, 1), { TextStrokeTransparency = 0.4 })
	local conns = {
		part:GetAttributeChangedSignal("RiftRarity"):Connect(rebuild),
		RunService.Heartbeat:Connect(function()
			if not part.Parent then
				return
			end
			local t = os.clock()
			local look = RiftChallenges.Look[rarity]
			local state = part:GetAttribute("RiftState")
			local spin = if state == "running" then 1.6 else 0.5
			for _, s in shards do
				local ring = s:GetAttribute("Ring") :: number
				local i = s:GetAttribute("Index") :: number
				local a = (i / look.shards) * 2 * math.pi + t * spin * (if ring == 2 then -1 else 1)
				local radius = if look.pattern == "single" then 0.4 elseif ring == 2 then 2.2 else 1.4
				local bob = math.sin(t * 2 + i) * 0.25
				s.CFrame = CFrame.new(part.Position + Vector3.new(math.cos(a) * radius, bob, math.sin(a) * radius))
					* CFrame.Angles(0, -a, if look.pattern == "forked" then 0.35 * (i % 2 * 2 - 1) else 0)
				s.Transparency = if state == "faded" or state == "lost" then 0.8 else 0.1
			end
			local label = part:GetAttribute("RiftLabel")
			tagLabel.Text = if type(label) == "string" then label else "Rift"
			tagLabel.TextColor3 = colourOf(rarity)
		end),
	}
	return function()
		for _, c in conns do
			c:Disconnect()
		end
		folder:Destroy()
	end
end

function RiftChallengeClient.start()
	if started then
		return
	end
	started = true
	local player = Players.LocalPlayer
	local cleanups: { [Instance]: () -> () } = {}
	local function add(inst: Instance)
		if inst:IsA("BasePart") and not cleanups[inst] then
			cleanups[inst] = build(inst)
		end
	end
	CollectionService:GetInstanceAddedSignal(RiftChallengeClient.Tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(RiftChallengeClient.Tag):Connect(function(inst)
		local done = cleanups[inst]
		if done then
			done()
			cleanups[inst] = nil
		end
	end)
	for _, inst in CollectionService:GetTagged(RiftChallengeClient.Tag) do
		add(inst)
	end

	-- The objective line: top centre, under the raid timer, only while a nearby rift runs.
	local screen = Ui.make("ScreenGui", {
		Name = "EX_RiftChallenge",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local line = Ui.label(screen, "", UDim2.fromOffset(340, 24), {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 96),
		BackgroundTransparency = 0.3,
		BackgroundColor3 = Ui.Colors.Panel,
		Visible = false,
	})
	Ui.corner(line, 6)
	task.spawn(function()
		while screen.Parent do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local shown: BasePart? = nil
			if root and root:IsA("BasePart") then
				for _, inst in CollectionService:GetTagged(RiftChallengeClient.Tag) do
					if
						inst:IsA("BasePart")
						and inst:GetAttribute("RiftState") == "running"
						and (inst.Position - root.Position).Magnitude <= RiftChallengeClient.ShowWithin
					then
						shown = inst
						break
					end
				end
			end
			line.Visible = shown ~= nil
			if shown then
				local p = shown :: BasePart
				local endsAt = p:GetAttribute("RiftEndsAt")
				local left = if type(endsAt) == "number" then endsAt - workspace:GetServerTimeNow() else 0
				local objective = p:GetAttribute("RiftObjective")
				local progress = p:GetAttribute("RiftProgress")
				local goal = p:GetAttribute("RiftGoal")
				local label = p:GetAttribute("RiftLabel")
				local text = RiftChallenges.objectiveText(
					if objective == "waves" or objective == "survive" then objective else "defeat",
					left,
					if type(progress) == "number" then progress else 0,
					if type(goal) == "number" then goal else 0
				)
				line.Text = `{if type(label) == "string" then label else "Rift"}: {text}`
				local rarity = p:GetAttribute("RiftRarity")
				line.TextColor3 = colourOf(if type(rarity) == "string" then rarity else "common")
			end
			task.wait(0.25)
		end
	end)
end

return RiftChallengeClient
