--!strict
-- Secondary, local visual cues. The replicated killer rig and knockout tells are untouched.
local KillerFx = {}
local SCAN_SECONDS = 0.35
local MOTE_DISTANCE = 50
local MOTE_RATE = 5
local TINT_SECONDS = 0.4
local RIM_DISTANCE = 70 -- studs: a faint outline so a dark killer reads against a dark map
local RIM_STEALTH = 0.5 -- the Phantom Bride keeps her stealth: no outline once she is this faded

local function hunting(state: string): boolean
	return state == "chase" or state == "windup" or state == "attack" or state == "recover"
end

function KillerFx.describe(
	tier: string,
	state: string,
	down: boolean,
	headTransparency: number,
	localChase: boolean,
	distance: number
): (number?, boolean, boolean)
	if tier == "minimal" or down or state == "dead" or headTransparency >= 1 then
		return nil, false, false
	end
	local red = localChase and hunting(state)
	local reduced = tier == "low"
	-- Preserve stealth: never make the pupil less transparent than its head.
	local alpha =
		math.max(headTransparency, if red then (if reduced then 0.40 else 0.18) else (if reduced then 0.82 else 0.68))
	local motes = not reduced and headTransparency < 0.55 and distance >= 0 and distance <= MOTE_DISTANCE
	return alpha, red, motes
end

-- The outline's OutlineTransparency (nil: no outline). The map is dark by design and the killers'
-- coats are darker still, so within RIM_DISTANCE a killer gets a thin outline that only shows
-- where nothing stands in front of it (Occluded). A stealthy killer in its fade gets none, and a
-- downed or dead one is left to KillerTells.
function KillerFx.rim(tier: string, state: string, down: boolean, stealth: number, distance: number): number?
	if tier == "minimal" or down or state == "dead" or stealth >= RIM_STEALTH then
		return nil
	end
	if distance < 0 or distance > RIM_DISTANCE then
		return nil
	end
	return if tier == "low" then 0.7 else 0.55
end

type Watch = {
	rim: Highlight?,
	head: BasePart?,
	eyes: { Part },
	sockets: { BasePart },
	originals: { [BasePart]: Color3 },
	emitter: ParticleEmitter?,
	root: BasePart?,
}
local started = false

local function childPart(model: Instance?, name: string): BasePart?
	if model then
		local part = model:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			return part
		end
	end
	return nil
end

local function createEyes(parent: Folder, head: BasePart, sockets: { BasePart }): { Part }
	local result = {}
	local diameter = math.clamp(math.min(head.Size.X, head.Size.Y) * 0.105, 0.10, 0.22)
	for i, side in { -1, 1 } do
		local socket = sockets[i]
		local size = if socket then math.min(diameter, socket.Size.Y * 0.8) else diameter
		local eye = Instance.new("Part")
		eye.Name = if side < 0 then "LeftLocalEye" else "RightLocalEye"
		eye.Shape = Enum.PartType.Ball
		eye.Size = Vector3.new(size, size, size)
		eye.Material = Enum.Material.Neon
		eye.Massless = true
		eye.CanCollide = false
		eye.CanQuery = false
		eye.CanTouch = false
		eye.CastShadow = false
		eye.Transparency = 1
		eye.CFrame = if socket
			then socket.CFrame * CFrame.new(0, 0, -socket.Size.Z / 2 - 0.018)
			else head.CFrame * CFrame.new(side * head.Size.X * 0.22, head.Size.Y * 0.09, -head.Size.Z / 2)
		local joint = Instance.new("WeldConstraint")
		joint.Part0, joint.Part1 = head, eye
		joint.Parent = eye
		-- Outside the character tree so knockout scenery never copies these parts.
		eye.Parent = parent
		table.insert(result, eye)
	end
	return result
end

local function createMotes(root: BasePart): ParticleEmitter
	local motes = Instance.new("ParticleEmitter")
	motes.Name = "EX_LocalKillerMotes"
	motes.Color = ColorSequence.new(Color3.fromRGB(48, 43, 57))
	motes.LightInfluence = 0.7
	motes.Rate = MOTE_RATE
	motes.Lifetime = NumberRange.new(0.45, 0.8)
	motes.Speed = NumberRange.new(0.35, 0.8)
	motes.SpreadAngle = Vector2.new(65, 65)
	motes.Size = NumberSequence.new(0.12, 0.035)
	motes.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.60),
		NumberSequenceKeypoint.new(0.7, 0.74),
		NumberSequenceKeypoint.new(1, 1),
	})
	motes.Parent = root
	return motes
end

function KillerFx.start()
	local Players = game:GetService("Players")
	local player = Players.LocalPlayer
	if started or not player then
		return
	end
	local CollectionService = game:GetService("CollectionService")
	local Lighting = game:GetService("Lighting")
	local TweenService = game:GetService("TweenService")
	local Input = game:GetService("UserInputService")
	local Settings = UserSettings():GetService("UserGameSettings")
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Net = require(Shared:WaitForChild("Net"))
	local VisualQuality = require(Shared:WaitForChild("VisualQuality"))
	started = true
	-- OT-282: the killers' attack animations (EnemyAttackAnim; RaidHud starts the mobs' ones).
	-- Guarded and on its own thread, so a failure or a wait there never stops the killer cues.
	if script.Parent and task.spawn then
		task.spawn(pcall, function()
			require(script.Parent:WaitForChild("EnemyAttackAnim")).startKillers()
		end)
	end

	local folder = Instance.new("Folder")
	folder.Name = "EX_LocalKillerEyes"
	folder.Parent = workspace
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "EX_ChaseTint"
	tint.Enabled = false
	tint.Parent = Lighting

	local connections: { RBXScriptConnection } = {}
	local watches: { [Model]: Watch } = {}
	local chased: { [string]: boolean? } = {}
	local scheduled: thread?
	local running = true
	local activeTint: Tween?
	local tinting = false
	local neutral = Color3.new(1, 1, 1)
	local chaseTint = Color3.fromRGB(255, 230, 231)
	local paleEye = Color3.fromRGB(182, 193, 208)
	local redEye = Color3.fromRGB(255, 93, 86)

	local function resetTintTween()
		local old = activeTint
		activeTint = nil
		if old then
			old:Cancel()
			old:Destroy()
		end
	end

	local function setTint(enabled: boolean, immediate: boolean)
		if immediate then
			resetTintTween()
			tint.Saturation, tint.TintColor = 0, neutral
			tint.Enabled = false
			tinting = false
		elseif tinting ~= enabled then
			tinting = enabled
			resetTintTween()
			tint.Enabled = true
			local tween = TweenService:Create(tint, TweenInfo.new(TINT_SECONDS, Enum.EasingStyle.Sine), {
				Saturation = if enabled then -0.10 else 0,
				TintColor = if enabled then chaseTint else neutral,
			})
			activeTint = tween
			tween.Completed:Once(function()
				if activeTint == tween then
					activeTint = nil
					tint.Enabled = tinting
					tween:Destroy()
				end
			end)
			tween:Play()
		end
	end

	local function restoreOriginals(watch: Watch)
		for eye, original in watch.originals do
			if eye.Parent then
				eye.Color = original
			end
		end
		table.clear(watch.originals)
	end

	local function clearLocalEyes(watch: Watch)
		for _, eye in watch.eyes do
			eye:Destroy()
		end
		table.clear(watch.eyes)
		table.clear(watch.sockets)
	end

	local function wipe(watch: Watch)
		local rim = watch.rim
		if rim then
			rim:Destroy()
			watch.rim = nil
		end
		restoreOriginals(watch)
		clearLocalEyes(watch)
		watch.head = nil
		local emitter = watch.emitter
		if emitter then
			emitter:Destroy()
		end
		watch.emitter, watch.root = nil, nil
	end

	local function paintEyes(watch: Watch, rig: Model, head: BasePart, alpha: number, red: boolean)
		local authored: { BasePart } = {}
		local sockets: { BasePart } = {}
		for _, part in rig:GetChildren() do
			if part:IsA("BasePart") then
				if part.Name == "Eye" and part.Material == Enum.Material.Neon then
					table.insert(authored, part)
				elseif part.Name == "EyeHole" then
					table.insert(sockets, part)
				end
			end
		end
		if #authored > 0 then
			-- The Bride, Clown and Doll already have two pupils. Reuse their colors
			-- outside a local chase instead of adding another pair or undoing stealth.
			if #watch.eyes > 0 then
				clearLocalEyes(watch)
			end
			if red then
				for _, eye in authored do
					if not watch.originals[eye] then
						watch.originals[eye] = eye.Color
					end
					eye.Color = redEye
				end
			else
				restoreOriginals(watch)
			end
			return
		end
		restoreOriginals(watch)
		if
			#watch.eyes == 0
			or #watch.sockets ~= #sockets
			or watch.sockets[1] ~= sockets[1]
			or watch.sockets[2] ~= sockets[2]
		then
			clearLocalEyes(watch)
			watch.sockets = sockets
			watch.eyes = createEyes(folder, head, sockets)
		end
		for _, eye in watch.eyes do
			eye.Color = if red then redEye else paleEye
			eye.Transparency = alpha
		end
	end

	local function refresh()
		if not running then
			return
		end
		local ok, saved = pcall(function()
			return Settings.SavedQualityLevel.Value
		end)
		local phone = Input.TouchEnabled and not Input.KeyboardEnabled
		local tier = VisualQuality.tier(if ok and type(saved) == "number" then saved else 0, phone)
		local character = player.Character
		local survivor = childPart(character, "HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local alive = survivor ~= nil and (not humanoid or humanoid.Health > 0)
		setTint(alive and next(chased) ~= nil and tier ~= "minimal", tier == "minimal" or not alive)
		local present: { [Model]: boolean } = {}
		if tier ~= "minimal" and alive then
			for _, rig in CollectionService:GetTagged("EX_Killer") do
				if not rig:IsA("Model") or not rig:IsDescendantOf(workspace) then
					continue
				end
				local head, root = childPart(rig, "Head"), childPart(rig, "HumanoidRootPart")
				if not head or not root then
					continue
				end
				local distance = if survivor then (root.Position - survivor.Position).Magnitude else math.huge
				local state = rig:GetAttribute("State")
				local alpha, red, motes = KillerFx.describe(
					tier,
					if type(state) == "string" then state else "idle",
					rig:GetAttribute("KnockedOut") == true,
					1 - (1 - head.Transparency) * (1 - head.LocalTransparencyModifier),
					chased[rig.Name] == true,
					distance
				)
				if alpha == nil then
					continue
				end
				present[rig] = true
				local watch = watches[rig]
				if not watch then
					watch =
						{ eyes = {}, sockets = {}, originals = {}, head = nil, root = nil, emitter = nil, rim = nil }
					watches[rig] = watch
				end
				if watch.head ~= head or watch.root ~= root then
					wipe(watch)
					watch.head, watch.root = head, root
				end
				paintEyes(watch, rig, head, alpha, red)
				local stealth = rig:GetAttribute("Stealth")
				local outline = KillerFx.rim(
					tier,
					if type(state) == "string" then state else "idle",
					rig:GetAttribute("KnockedOut") == true,
					if type(stealth) == "number" then stealth else 0,
					distance
				)
				if outline then
					local rim: Highlight = watch.rim or Instance.new("Highlight")
					if not watch.rim then
						rim.Name = "EX_LocalKillerRim"
						rim.FillTransparency = 1
						rim.OutlineColor = Color3.fromRGB(176, 188, 206)
						rim.DepthMode = Enum.HighlightDepthMode.Occluded
						rim.Parent = folder
						watch.rim = rim
					end
					rim.Adornee = rig
					rim.OutlineTransparency = outline
				elseif watch.rim then
					watch.rim:Destroy()
					watch.rim = nil
				end
				if motes and not watch.emitter then
					watch.emitter = createMotes(root)
				elseif not motes and watch.emitter then
					watch.emitter:Destroy()
					watch.emitter = nil
				end
			end
		end
		for rig, watch in watches do
			if not present[rig] then
				wipe(watch)
				watches[rig] = nil
			end
		end
	end

	local function stop()
		if not running then
			return
		end
		running = false
		started = false
		if scheduled then
			task.cancel(scheduled)
			scheduled = nil
		end
		for _, connection in connections do
			connection:Disconnect()
		end
		for _, watch in watches do
			wipe(watch)
		end
		resetTintTween()
		tint:Destroy()
		folder:Destroy()
	end

	table.insert(
		connections,
		Net.get("KillerChase").OnClientEvent:Connect(function(info: any)
			if type(info) == "table" and type(info.killer) == "string" and type(info.active) == "boolean" then
				chased[info.killer] = if info.active then true else nil
				refresh()
			end
		end)
	)
	table.insert(
		connections,
		Net.get("RaidState").OnClientEvent:Connect(function(state: any)
			if type(state) == "table" and state.phase == "ended" then
				stop()
			end
		end)
	)
	table.insert(connections, Settings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(refresh))
	table.insert(connections, script.Destroying:Connect(stop))
	local function tick()
		refresh()
		scheduled = task.delay(SCAN_SECONDS, tick)
	end
	tick()
end

return KillerFx
