--!strict
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local AttackPoses = require(Shared:WaitForChild("AttackPoses"))
local requireByName: (any) -> any = require :: any
local EnemyAttackAnim = {}
type Frame = { [string]: { number } }
type Pose = { windup: Frame, strike: Frame, recovery: Frame }
type Joints = { [string]: Motor6D }
type Playback = { cancel: () -> (), hit: () -> (), struck: () -> boolean }

-- Rotate groups about their arm centre, keeping the grip and tools attached.
local function target(frame: Frame, name: string, joints: Joints): CFrame
	-- a second part of the same name (a killer's two "Eye" parts) is keyed "EyeJoint#2"
	local base = string.gsub(name, "#%d+$", "")
	local offset = frame[base] or frame["*"]
	if not offset then
		return CFrame.identity
	end
	local pivot = Vector3.zero
	for _, arm in { "ArmLJoint", "ArmRJoint", "Arm-1Joint", "Arm1Joint" } do
		if frame[arm] == offset and joints[arm] then
			pivot = joints[arm].C0.Position
			break
		end
	end
	return CFrame.new(pivot + Vector3.new(offset[1], offset[2], offset[3]))
		* CFrame.Angles(math.rad(offset[4]), 0, math.rad(offset[5]))
		* CFrame.new(-pivot)
end

-- Tween in root space so eyes and other rigid details follow the same arc.
-- Only active attacks need a simulation callback. Hold at full windup until
-- the caller signals contact (the director ticks more slowly than rendering).
-- `onDone` (OT-282) runs once when the playback stops, by itself or cancelled.
function EnemyAttackAnim.play(
	model: Model,
	joints: Joints,
	pose: Pose,
	windup: number,
	recovery: number,
	onDone: (() -> ())?
): Playback
	local tracks = {}
	for name, joint in joints do
		if joint:IsA("Motor6D") and joint:IsDescendantOf(model) then
			table.insert(tracks, {
				joint = joint,
				base = joint.C0,
				windup = target(pose.windup, name, joints),
				strike = target(pose.strike, name, joints),
				recovery = target(pose.recovery, name, joints),
			})
		end
	end
	local start = os.clock()
	local contact: number? = nil
	local connection: RBXScriptConnection?
	local function cancel()
		if connection then
			connection:Disconnect()
			connection = nil
			for _, track in tracks do
				track.joint.Transform = CFrame.identity
			end
			if onDone then
				onDone()
			end
		end
	end
	connection = RunService.PreSimulation:Connect(function()
		local now = os.clock()
		local hit = contact
		local t = if hit then (now - hit) / recovery else math.min(1, (now - start) / windup)
		if hit and t >= 1 then
			cancel()
			return
		end
		for _, track in tracks do
			local delta: CFrame
			if not hit then
				delta = track.windup:Lerp(CFrame.identity, 1 - t)
			elseif t < 0.14 then
				delta = track.windup:Lerp(track.strike, t / 0.14)
			elseif t < 0.5 then
				delta = track.strike:Lerp(track.recovery, (t - 0.14) / 0.36)
			else
				delta = track.recovery:Lerp(CFrame.identity, (t - 0.5) / 0.5)
			end
			track.joint.Transform = track.base:Inverse() * delta * track.base
		end
	end)
	return {
		cancel = cancel,
		hit = function()
			contact = contact or os.clock()
		end,
		struck = function(): boolean
			return contact ~= nil
		end,
	}
end

-- OT-282: killer rigs (KillerRigs, KillerAI.buildModel) join every part to the root with
-- WeldConstraints, which have no Transform. For an attack the client swaps each root weld for a
-- local Motor6D at the same offset ("<part>Joint", "#2" on for a repeated name) and disables the
-- weld; the returned restore destroys the motors and re-enables the welds. Client-only: the
-- server's rig, its root, its collision and its hitbox are never touched, and the root itself
-- is never a joint's Part1, so the root never moves.
function EnemyAttackAnim.rigJoints(model: Model): (Joints, () -> ())
	local joints: Joints = {}
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return joints, function() end
	end
	local swaps: { { weld: WeldConstraint, motor: Motor6D } } = {}
	local counts: { [string]: number } = {}
	for _, weld in model:GetDescendants() do
		if not weld:IsA("WeldConstraint") or not weld.Enabled then
			continue
		end
		local part = if weld.Part0 == root then weld.Part1 elseif weld.Part1 == root then weld.Part0 else nil
		if not part or part == root or not part:IsDescendantOf(model) then
			continue
		end
		local n = (counts[part.Name] or 0) + 1
		counts[part.Name] = n
		local motor = Instance.new("Motor6D")
		motor.Name = part.Name .. "Joint" .. (if n > 1 then "#" .. n else "")
		motor.C0 = root.CFrame:ToObjectSpace(part.CFrame)
		motor.C1 = CFrame.identity
		motor.Part0 = root
		motor.Part1 = part
		weld.Enabled = false
		motor.Parent = part
		joints[motor.Name] = motor
		table.insert(swaps, { weld = weld, motor = motor })
	end
	local restored = false
	return joints,
		function()
			if restored then
				return
			end
			restored = true
			for _, swap in swaps do
				swap.motor:Destroy()
				if swap.weld.Parent then
					swap.weld.Enabled = true
				end
			end
		end
end

-- OT-282: killer attacks, driven by the replicated `State` attribute (KillerAI): "windup" poses
-- the wind-up over the attack's windup time, "attack" plays the strike and the recovery over its
-- recovery time. A knockout, death, a new wind-up or the rig leaving (streaming out) resets it;
-- a wind-up the killer abandons is let go at once. Killers are found by the EX_Killer tag and
-- their `Killer` id; each has one attack (Killers/<id>.attacks[1]).
-- The cartoon bosses (OT-283) animate through visual doubles instead; startKillers skips them.
local CARTOON_DOUBLES = { windup_mayor = true, jack_in_the_box = true }
local killersStarted = false
function EnemyAttackAnim.startKillers()
	if killersStarted then
		return
	end
	killersStarted = true
	local CollectionService = game:GetService("CollectionService")
	local killers = Shared:WaitForChild("Killers")
	local watches: { [Model]: () -> () } = {}
	local function watch(model: Instance)
		if not model:IsA("Model") or watches[model] then
			return
		end
		local id = model:GetAttribute("Killer")
		if type(id) == "string" and CARTOON_DOUBLES[id] then
			return -- OT-283 animates these with local visual doubles (startCartoonBosses)
		end
		local module = if type(id) == "string" then killers:FindFirstChild(id) else nil
		if not module or not module:IsA("ModuleScript") then
			return
		end
		local data = requireByName(module)
		local attack = type(data.attacks) == "table" and data.attacks[1]
		if not attack then
			return
		end
		local pose = AttackPoses.get(id :: string, attack.id, attack.kind)
		if not pose then
			return
		end
		local active: Playback? = nil
		local function reset()
			if active then
				active.cancel()
				active = nil
			end
		end
		local function update()
			local state = model:GetAttribute("State")
			local down = model:GetAttribute("KnockedOut") == true or state == "dead"
			local swinging = state == "windup" or state == "attack" or state == "recover"
			-- knocked out or dead, or a wind-up the killer abandoned: back to rest at once
			if down or (not swinging and active ~= nil and not active.struck()) then
				reset()
			elseif state == "windup" then
				reset()
				local joints, restore = EnemyAttackAnim.rigJoints(model)
				active = EnemyAttackAnim.play(model, joints, pose, attack.windup, attack.recovery, restore)
			elseif state == "attack" or state == "recover" then
				if active then
					active.hit()
				end
			end
		end
		local signals = {
			model:GetAttributeChangedSignal("State"):Connect(update),
			model:GetAttributeChangedSignal("KnockedOut"):Connect(update),
		}
		watches[model] = function()
			for _, signal in signals do
				signal:Disconnect()
			end
			reset()
		end
		update()
	end
	local function unwatch(model: Instance)
		local stop = if model:IsA("Model") then watches[model] else nil
		if stop then
			watches[model :: Model] = nil
			stop()
		end
	end
	CollectionService:GetInstanceAddedSignal("EX_Killer"):Connect(watch)
	CollectionService:GetInstanceRemovedSignal("EX_Killer"):Connect(unwatch)
	workspace.DescendantRemoving:Connect(unwatch)
	for _, model in CollectionService:GetTagged("EX_Killer") do
		watch(model)
	end
end

-- The two cartoon bosses are welded primitive rigs. Animate local visual
-- doubles, not the server assembly. The original root, welds and hitboxes
-- remain untouched, and the real key/lid still controls its replicated tell.
local cartoonAttacks = { windup_mayor = "toy_lunge", jack_in_the_box = "pop_swipe" }
type ToyKey = { transform: CFrame, height: number }

local function toyKey(frame: Frame, id: string, name: string, base: CFrame): ToyKey
	local own = frame[name .. "Joint"]
	local body = frame["*"]
	local function rotation(offset: { number }, pivot: Vector3): CFrame
		return CFrame.new(pivot + Vector3.new(offset[1], offset[2], offset[3]))
			* CFrame.Angles(math.rad(offset[4]), math.rad(offset[6] or 0), math.rad(offset[5]))
			* CFrame.new(-pivot)
	end
	local height = if own then own[7] or 1 else 1
	if id == "windup_mayor" and (name == "Weapon" or name == "KeyLoopL" or name == "KeyLoopR") and own then
		-- Turn the entire key around its shaft, on top of the Mayor's lean.
		local torso = if body then rotation(body, Vector3.zero) else CFrame.identity
		return { transform = torso * rotation(own, Vector3.new(0, 0.9, 2.9)) * base, height = height }
	end
	local pivot = Vector3.zero
	if id == "jack_in_the_box" then
		if name == "Weapon" then
			pivot = Vector3.new(0.25, -1.62, 1.0)
		elseif name == "HandL" or name == "SpringArmL" then
			pivot = Vector3.new(-0.45, 0.35, 0)
		elseif name == "HandR" or name == "SpringArmR" then
			pivot = Vector3.new(0.55, 0.35, 0)
		end
	end
	local offset = own or body
	return { transform = if offset then rotation(offset, pivot) * base else base, height = height }
end

local function smoothstep(t: number): number
	local x = math.clamp(t, 0, 1)
	return x * x * (3 - 2 * x)
end

type ToyAttack = { windup: number, recovery: number, lungeTime: number? }
type ToyPlayback = { cancel: () -> (), phase: (state: string) -> () }

local function playToy(model: Model, id: string, pose: Pose, attack: ToyAttack): ToyPlayback?
	local root = model.PrimaryPart
	if not root then
		return nil
	end
	local visuals = Instance.new("Folder")
	visuals.Name = "EX_LocalCartoonAttack"
	local tracks = {}
	for _, source in model:GetChildren() do
		if not source:IsA("Part") or source == root then
			continue
		end
		local copy = Instance.new("Part")
		copy.Name = source.Name
		copy.Anchored = true
		copy.CanCollide = false
		copy.CanQuery = false
		copy.CanTouch = false
		copy.Shape = source.Shape
		copy.CastShadow = source.CastShadow
		copy.Size = source.Size
		copy.CFrame = source.CFrame
		copy.Color = source.Color
		copy.Material = source.Material
		copy.Transparency = source.Transparency
		copy.LocalTransparencyModifier = source.LocalTransparencyModifier
		copy.Parent = visuals
		local base = root.CFrame:ToObjectSpace(source.CFrame)
		table.insert(tracks, {
			source = source,
			copy = copy,
			alpha = source.LocalTransparencyModifier,
			size = source.Size,
			rest = { transform = base, height = 1 },
			windup = toyKey(pose.windup, id, source.Name, base),
			strike = toyKey(pose.strike, id, source.Name, base),
			recovery = toyKey(pose.recovery, id, source.Name, base),
		})
	end
	if #tracks == 0 then
		visuals:Destroy()
		return nil
	end
	for _, track in tracks do
		track.source.LocalTransparencyModifier = 1
	end
	visuals.Parent = workspace

	local start = os.clock()
	local hitAt: number? = nil
	local recoveryAt: number? = nil
	local connection: RBXScriptConnection?
	local function cancel()
		if not connection then
			return
		end
		connection:Disconnect()
		connection = nil
		for _, track in tracks do
			track.source.LocalTransparencyModifier = track.alpha
		end
		visuals:Destroy()
	end
	connection = RunService.PreRender:Connect(function()
		if model.PrimaryPart ~= root or not model:IsDescendantOf(workspace) then
			cancel()
			return
		end
		local now = os.clock()
		local first, last, blend = "rest", "windup", (now - start) / attack.windup
		if hitAt then
			-- The server starts a real lunge for the Mayor, but can replicate
			-- Jack's attack and recovery in the same frame. Handle both paths.
			local rise = if attack.lungeTime then math.min(0.14, attack.lungeTime) else attack.recovery * 0.14
			if now - hitAt < rise or recoveryAt == nil then
				first, last, blend = "windup", "strike", (now - hitAt) / rise
			else
				local settleAt = math.max(recoveryAt, hitAt + rise)
				local elapsed = now - settleAt
				local settleFor = math.max(0.01, attack.recovery - (settleAt - recoveryAt))
				if elapsed >= settleFor then
					cancel()
					return
				end
				local half = settleFor * 0.42
				if elapsed < half then
					first, last, blend = "strike", "recovery", elapsed / half
				else
					first, last, blend = "recovery", "rest", (elapsed - half) / (settleFor - half)
				end
			end
		end
		local t = smoothstep(blend)
		for _, track in tracks do
			local from: ToyKey
			local to: ToyKey
			if first == "rest" then
				from, to = track.rest, track.windup
			elseif first == "windup" then
				from, to = track.windup, track.strike
			elseif last == "recovery" then
				from, to = track.strike, track.recovery
			else
				from, to = track.recovery, track.rest
			end
			track.copy.CFrame = root.CFrame * from.transform:Lerp(to.transform, t)
			local height = from.height + (to.height - from.height) * t
			track.copy.Size = Vector3.new(track.size.X, track.size.Y * height, track.size.Z)
			track.copy.Color = track.source.Color
			track.copy.Material = track.source.Material
			track.copy.Transparency = track.source.Transparency
		end
	end)
	return {
		cancel = cancel,
		phase = function(state: string)
			if state == "attack" or state == "recover" then
				local now = os.clock()
				hitAt = hitAt or now
				if state == "recover" then
					recoveryAt = recoveryAt or now
				end
			end
		end,
	}
end

local function startCartoonBosses()
	local CollectionService = game:GetService("CollectionService")
	local killers = Shared:WaitForChild("Killers")
	local watches: { [Model]: () -> () } = {}
	local function watch(model: Instance)
		if not model:IsA("Model") or watches[model] then
			return
		end
		local id = model:GetAttribute("Killer")
		if type(id) ~= "string" then
			return
		end
		local attackId = cartoonAttacks[id]
		if not attackId then
			return
		end
		local module = killers:FindFirstChild(id)
		if not module or not module:IsA("ModuleScript") then
			return
		end
		local data = requireByName(module)
		local attack = data.attacks[1]
		if not attack or attack.id ~= attackId then
			return
		end
		local pose = AttackPoses.get(id, attackId, attack.kind)
		if not pose then
			return
		end
		local active: ToyPlayback? = nil
		local function update()
			local state = model:GetAttribute("State")
			if state ~= "windup" and state ~= "attack" and state ~= "recover" then
				if active then
					active.cancel()
					active = nil
				end
				return
			end
			if not active then
				active = playToy(model, id, pose, attack)
			end
			if active then
				active.phase(state)
			end
		end
		local stateChanged = model:GetAttributeChangedSignal("State"):Connect(update)
		local rootChanged = model:GetPropertyChangedSignal("PrimaryPart"):Connect(update)
		watches[model] = function()
			stateChanged:Disconnect()
			rootChanged:Disconnect()
			if active then
				active.cancel()
			end
		end
		update()
	end

	CollectionService:GetInstanceAddedSignal("EX_Killer"):Connect(watch)
	CollectionService:GetInstanceRemovedSignal("EX_Killer"):Connect(function(model)
		if model:IsA("Model") and watches[model] then
			watches[model]()
			watches[model] = nil
		end
	end)
	for _, model in CollectionService:GetTagged("EX_Killer") do
		watch(model)
	end
end

local started = false
function EnemyAttackAnim.startMobs()
	if started then
		return
	end
	started = true
	startCartoonBosses()
	local mobs = Shared:WaitForChild("Mobs")
	local watches: { [Model]: () -> () } = {}
	local function watch(model: Instance)
		if not model:IsA("Model") or watches[model] then
			return
		end
		local id = model:GetAttribute("MobId")
		if type(id) ~= "string" then
			return
		end
		local module = mobs:FindFirstChild(id)
		if not module or not module:IsA("ModuleScript") then
			return
		end
		local data = requireByName(module)
		local active: Playback? = nil
		local function reset()
			if active then
				active.cancel()
				active = nil
			end
		end
		local function update()
			local tell = model:GetAttribute("MobTell") :: string?
			if not tell and model:GetAttribute("MobState") == "attack" and active then
				active.hit()
				return
			end
			reset()
			if not tell or (model:GetAttribute("MobHealth") or 0) <= 0 then
				return
			end
			for _, attack in data.attacks do
				if attack.id == tell then
					local pose = AttackPoses.get(id, tell, attack.kind)
					if not pose then
						return
					end
					local joints: Joints = {}
					for _, child in model:GetDescendants() do
						if child:IsA("Motor6D") then
							joints[child.Name] = child
						end
					end
					active = EnemyAttackAnim.play(model, joints, pose, attack.windup, attack.recovery)
					return
				end
			end
		end
		local tell = model:GetAttributeChangedSignal("MobTell"):Connect(update)
		local health = model:GetAttributeChangedSignal("MobHealth"):Connect(function()
			if (model:GetAttribute("MobHealth") or 0) <= 0 then
				reset()
			end
		end)
		watches[model] = function()
			tell:Disconnect()
			health:Disconnect()
			reset()
		end
		update()
	end
	workspace.DescendantAdded:Connect(watch)
	workspace.DescendantRemoving:Connect(function(model)
		if model:IsA("Model") and watches[model] then
			watches[model]()
			watches[model] = nil
		end
	end)
	for _, instance in workspace:GetDescendants() do
		watch(instance)
	end
end
return EnemyAttackAnim
