--!strict
-- The part of the flashlight a phone or console can always see (owner t102u, "flashlight still
-- doesn't work"). Roblox does not draw SpotLights at low graphics, so on those devices:
--   * your own light also paints a glowing patch where it lands, up to FlashlightRules.Reach
--     studs ahead, sized to the cone, with a real PointLight on it for devices that do draw lights
--     (never on consoles, D176: no floating Neon disc on Xbox; the SpotLight and cone beam show there);
--   * other players' lit flashlights show as a beam from their mount, so everyone can see the
--     toggle (the on/off state is the server's FlashlightOn attribute on each Player).
-- Client-only visuals: no remote, no game state. Started by RaidHud inside a pcall.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))
local FlashlightRules = require(Shared:WaitForChild("FlashlightRules"))

local Device = require(script.Parent.Device)

local FlashlightPatch = {}
local started = false

local function qualityLevel(): number?
	local ok, level = pcall(function()
		return (settings() :: any).Rendering.QualityLevel.Value
	end)
	return if ok and type(level) == "number" then level else nil
end

local function tintOf(player: Player): Color3
	local raw = player:GetAttribute("BeamTint")
	if typeof(raw) == "Color3" then
		return raw
	end
	return Color3.fromRGB(table.unpack(Cosmetics.defaultBeam))
end

function FlashlightPatch.start()
	if started then
		return
	end
	started = true
	local me = Players.LocalPlayer
	local patch: Part? = nil
	local patchLight: PointLight? = nil
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true
	-- other player -> { mount, objects }
	local others: { [Player]: { mount: Instance, parts: { Instance } } } = {}

	local function needed(): boolean
		return FlashlightRules.needsFallback(Device.isTouch(), qualityLevel(), Device.tenFoot)
	end

	-- D176: consoles never draw the Neon disc; they use the SpotLight and cone beam.
	local function patchNeeded(): boolean
		return FlashlightRules.drawsPatch(Device.isTouch(), qualityLevel(), Device.tenFoot)
	end

	local function hidePatch()
		if patch then
			patch.Parent = nil
		end
	end

	local function makePatch(): Part
		local part = Instance.new("Part")
		part.Name = "EX_FlashPatch"
		part.Shape = Enum.PartType.Cylinder
		part.Material = Enum.Material.Neon
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Transparency = 0.8
		local at = Instance.new("Attachment")
		at.Name = "EX_FlashPatchLightAt"
		at.CFrame = CFrame.new(3, 0, 0) -- the cylinder's X axis points away from the surface
		at.Parent = part
		local light = Instance.new("PointLight")
		light.Name = "EX_FlashPatchLight"
		light.Range = 26
		light.Brightness = 2
		light.Shadows = false
		light.Parent = at
		patchLight = light
		return part
	end

	local function updatePatch()
		local character = me.Character
		local mount = character and FlashlightRules.mount(character)
		if me:GetAttribute("FlashlightOn") ~= true or not mount or not patchNeeded() then
			hidePatch()
			return
		end
		local reach = FlashlightRules.Reach
		local frame = if mount:IsA("Attachment") then mount.WorldCFrame else mount.CFrame
		local origin = frame.Position
		local look = frame.LookVector
		params.FilterDescendantsInstances = if patch
			then { character :: Instance, patch }
			else { character :: Instance }
		local hit = workspace:Raycast(origin, look * reach, params)
		local position: Vector3
		local normal: Vector3
		local distance: number
		if hit then
			position, normal = hit.Position, hit.Normal
			distance = FlashlightRules.patchDistance(hit.Distance)
		else
			-- nothing straight ahead: light the ground where the beam ends
			local tip = origin + look * reach
			local down = workspace:Raycast(tip, Vector3.new(0, -40, 0), params)
			if not down then
				hidePatch()
				return
			end
			position, normal = down.Position, down.Normal
			distance = FlashlightRules.patchDistance((position - origin).Magnitude)
		end
		local p: Part = patch or makePatch()
		patch = p
		local diameter = FlashlightRules.patchDiameter(distance)
		p.Size = Vector3.new(0.15, diameter, diameter)
		p.CFrame = CFrame.lookAt(position + normal * 0.08, position + normal * 2) * CFrame.Angles(0, math.rad(90), 0)
		local tint = tintOf(me)
		p.Color = tint
		if patchLight then
			patchLight.Color = tint
		end
		if p.Parent ~= workspace then
			p.Parent = workspace
		end
	end

	local function dropOther(player: Player)
		local entry: { mount: Instance, parts: { Instance } }? = others[player]
		if entry then
			for _, inst in entry.parts do
				inst:Destroy()
			end
			others[player] = nil
		end
	end

	local function syncOthers()
		local active = needed()
		for _, player in Players:GetPlayers() do
			if player ~= me then
				local character = player.Character
				local mount = character and FlashlightRules.mount(character)
				local on = active and player:GetAttribute("FlashlightOn") == true and mount ~= nil

				local entry: { mount: Instance, parts: { Instance } }? = others[player]
				if entry and (not on or entry.mount ~= mount) then
					dropOther(player)
					entry = nil
				end
				if on and not entry and mount then
					local b = FlashlightRules.OtherBeam
					local from = Instance.new("Attachment")
					from.Name = "EX_OtherBeamFrom"
					from.Parent = mount
					local to = Instance.new("Attachment")
					to.Name = "EX_OtherBeamTo"
					to.CFrame = CFrame.new(0, 0, -b.length)
					to.Parent = mount
					local beam = Instance.new("Beam")
					beam.Name = "EX_OtherBeam"
					beam.Attachment0, beam.Attachment1 = from, to
					beam.Color = ColorSequence.new(tintOf(player))
					beam.LightEmission = 1
					beam.FaceCamera = true
					beam.Width0, beam.Width1 = b.startWidth, b.endWidth
					beam.Transparency = NumberSequence.new(b.transparency0, b.transparency1)
					beam.Segments = 8
					beam.Parent = from
					others[player] = { mount = mount, parts = { beam, from, to } }
				end
			end
		end
		for player in others do
			if player.Parent == nil then
				dropOther(player)
			end
		end
	end

	local sinceSync = 0
	RunService.Heartbeat:Connect(function(dt: number)
		local ok, err = pcall(function(): any?
			updatePatch()
			return nil
		end)
		if not ok then
			hidePatch()
			warn(`[EX] flashlight patch failed: {err}`)
		end
		sinceSync += dt
		if sinceSync >= 0.25 then
			sinceSync = 0
			pcall(syncOthers)
		end
	end)
	Players.PlayerRemoving:Connect(dropOther)
	me.CharacterAdded:Connect(hidePatch)
end

return FlashlightPatch
