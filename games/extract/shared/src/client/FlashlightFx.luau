--!strict
-- Local flashlight feedback that works on low graphics (see shared/FlashlightRules.luau).
-- The server still owns the flashlight (Flashlight.luau, attribute FlashlightOn); this only
-- draws what the owner sees: a beam from the mount and a lift of the ambient light.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))
local FlashlightRules = require(Shared:WaitForChild("FlashlightRules"))

local Device = require(script.Parent.Device)

local FlashlightFx = {}
local started = false

-- Battery charge the cue thresholds are fractions of (Config.BatteryMaxSeconds).
local BATTERY_MAX = FlashlightRules.LowBatterySeconds / FlashlightRules.LowBatteryFraction

local function qualityLevel(): number?
	local ok, level = pcall(function()
		return (settings() :: any).Rendering.QualityLevel.Value
	end)
	return if ok and type(level) == "number" then level else nil
end

function FlashlightFx.start()
	if started then
		return
	end
	started = true
	local player = Players.LocalPlayer
	local beamParts: { Instance } = {}
	local savedAmbient: Color3? = nil
	local savedOutdoor: Color3? = nil
	local beamRef: any = nil
	local beamToRef: any = nil
	local beamMountRef: any = nil
	local elapsed = 0

	local waiting: RBXScriptConnection? = nil
	local function clearBeam()
		if waiting then
			waiting:Disconnect()
			waiting = nil
		end
		for _, inst in beamParts do
			inst:Destroy()
		end
		table.clear(beamParts)
		beamRef, beamToRef, beamMountRef = nil, nil, nil
	end

	local function effectsMode(): string?
		local settings: any = (Device :: any).settings
		return if type(settings) == "table" and type(settings.effectsMode) == "string"
			then settings.effectsMode
			else nil
	end

	local function restoreAmbient()
		if savedAmbient and savedOutdoor then
			Lighting.Ambient = savedAmbient
			Lighting.OutdoorAmbient = savedOutdoor
		end
		savedAmbient, savedOutdoor = nil, nil
	end

	-- Keep the stock ambient lift when untinted. For a color, only redistribute
	-- some of the lift across channels; keep the same total lift.
	local function lift(c: Color3, tint: Color3?): Color3
		local l = FlashlightRules.AmbientLift
		local r, g, b = l[1], l[2], l[3]
		if tint then
			local weighted = r * tint.R + g * tint.G + b * tint.B
			if weighted > 0 then
				local scale = (r + g + b) / weighted
				r *= 0.75 + 0.25 * scale * tint.R
				g *= 0.75 + 0.25 * scale * tint.G
				b *= 0.75 + 0.25 * scale * tint.B
			end
		end
		return Color3.new(
			FlashlightRules.liftChannel(math.floor(c.R * 255 + 0.5), r) / 255,
			FlashlightRules.liftChannel(math.floor(c.G * 255 + 0.5), g) / 255,
			FlashlightRules.liftChannel(math.floor(c.B * 255 + 0.5), b) / 255
		)
	end

	local function showBeam(tint: Color3)
		clearBeam()
		local character = player.Character
		local mount = character and FlashlightRules.mount(character)
		if character and (not mount or (not mount:IsA("Attachment") and character.DescendantAdded)) then
			waiting = character.DescendantAdded:Connect(function(child)
				if
					child.Name == "EX_FlashMount"
					or child.Name == "UpperTorso"
					or child.Name == "Torso"
					or child.Name == "Head"
					or child.Name == FlashlightRules.Lamp.lensName
				then
					showBeam(tint)
				end
			end)
		end
		if not mount then
			return
		end
		local b = FlashlightRules.Beam
		local from = Instance.new("Attachment")
		from.Name = "EX_FlashBeamFrom"
		from.Parent = mount
		local to = Instance.new("Attachment")
		to.Name = "EX_FlashBeamTo"
		to.CFrame = CFrame.new(0, 0, -b.length) -- the mount looks along -Z
		to.Parent = mount
		local beam = Instance.new("Beam")
		beam.Name = "EX_FlashBeam"
		beam.Attachment0, beam.Attachment1 = from, to
		beam.Color = ColorSequence.new(tint)
		beam.LightEmission = 1
		beam.FaceCamera = true
		beam.Width0, beam.Width1 = b.startWidth, b.endWidth
		beam.Transparency = NumberSequence.new(b.transparency0, b.transparency1)
		beam.Segments = 8
		beam.Parent = from
		beamParts = { beam, from, to }
		beamRef, beamToRef, beamMountRef = beam, to, mount
	end

	-- True while this client has dimmed the SpotLight or hidden the local headlamp,
	-- so both are put back once when the flashlight turns off.
	local localCueApplied = false

	local function isFirstPerson(): boolean
		local modeName: string? = nil
		local okMode, mode = pcall(function()
			return (player :: any).CameraMode
		end)
		if okMode and mode then
			modeName = mode.Name
		end
		return FlashlightRules.isFirstPerson(modeName)
	end

	-- Puts the local SpotLight brightness and the headlamp visibility back to normal.
	local function resetLocalCue()
		if not localCueApplied then
			return
		end
		localCueApplied = false
		pcall(function()
			local character = player.Character
			if not character then
				return
			end
			local light = character:FindFirstChild("EX_Flashlight", true)
			if light and light:IsA("SpotLight") then
				light.Brightness = 3
			end
			local lamp = character:FindFirstChild(FlashlightRules.Lamp.modelName)
			if lamp then
				for _, inst in lamp:GetDescendants() do
					if inst:IsA("BasePart") then
						(inst :: BasePart).LocalTransparencyModifier = 0
					end
				end
			end
		end)
	end

	-- Per-frame: aim the cone along the camera in first person (mount otherwise),
	-- flicker beam and the local SpotLight below the low-battery threshold,
	-- and keep the local headlamp out of the first-person view. The SpotLight
	-- flicker and headlamp hiding also run where no cone beam is drawn
	-- (desktop at high graphics, beamRef nil).
	local function step(dt: number)
		elapsed += dt
		if player:GetAttribute("FlashlightOn") ~= true then
			resetLocalCue()
			return
		end
		local scale = FlashlightRules.flickerScale(player:GetAttribute("Battery"), BATTERY_MAX, elapsed, effectsMode())
		local b = FlashlightRules.Beam
		local beam = beamRef
		if beam then
			beam.Transparency = NumberSequence.new(
				math.clamp(b.transparency0 + (1 - scale) * 0.45, 0, 1),
				math.clamp(b.transparency1 + (1 - scale) * 0.05, 0, 1)
			)
		end
		pcall(function()
			local character = player.Character
			local camera = workspace.CurrentCamera
			local first = isFirstPerson()
			local mount = beamMountRef
			if beamToRef and mount then
				local frame = if mount:IsA("Attachment") then mount.WorldCFrame else mount.CFrame
				local look =
					FlashlightRules.aimLook(first, if camera then camera.CFrame.LookVector else nil, frame.LookVector)
				-- Place the far end b.length studs ahead in the mount's own space.
				beamToRef.CFrame = CFrame.new(frame:VectorToObjectSpace(look * b.length))
			end
			if character then
				localCueApplied = true
				local light = character:FindFirstChild("EX_Flashlight", true)
				if light and light:IsA("SpotLight") then
					light.Brightness = 3 * scale
				end
				local lamp = character:FindFirstChild(FlashlightRules.Lamp.modelName)
				local strap = lamp and lamp:FindFirstChild(FlashlightRules.Lamp.strapName)
				if lamp then
					local hide = strap ~= nil and first
					for _, inst in lamp:GetDescendants() do
						if inst:IsA("BasePart") then
							(inst :: BasePart).LocalTransparencyModifier = if hide then 1 else 0
						end
					end
				end
			end
		end)
	end

	local function refresh()
		local on = player:GetAttribute("FlashlightOn") == true
		if not on then
			clearBeam()
			restoreAmbient()
			resetLocalCue()
			return
		end
		-- Cone beam from the lamp on fallback devices and always on consoles;
		-- the ambient lift stays fallback-only (phones and low graphics).
		if FlashlightRules.needsBeam(Device.isTouch(), qualityLevel(), Device.tenFoot) then
			local rawTint = player:GetAttribute("BeamTint")
			local tint = if typeof(rawTint) == "Color3" then rawTint else nil
			showBeam(tint or Color3.fromRGB(table.unpack(Cosmetics.defaultBeam)))
		else
			clearBeam()
		end
		if FlashlightRules.needsFallback(Device.isTouch(), qualityLevel(), Device.tenFoot) then
			local rawTint = player:GetAttribute("BeamTint")
			local tint = if typeof(rawTint) == "Color3" then rawTint else nil
			if not savedAmbient then
				savedAmbient, savedOutdoor = Lighting.Ambient, Lighting.OutdoorAmbient
			end
			Lighting.Ambient = lift(savedAmbient :: Color3, tint)
			Lighting.OutdoorAmbient = lift(savedOutdoor :: Color3, tint)
		else
			restoreAmbient()
		end
	end

	player:GetAttributeChangedSignal("FlashlightOn"):Connect(refresh)
	player:GetAttributeChangedSignal("BeamTint"):Connect(refresh)
	player.CharacterAdded:Connect(function()
		clearBeam()
		restoreAmbient()
		task.defer(refresh)
	end)
	Device.onChange(refresh)
	local okRun, runService = pcall(function()
		return game:GetService("RunService")
	end)
	if okRun and runService then
		runService.Heartbeat:Connect(step)
	end
	refresh()
end

return FlashlightFx
