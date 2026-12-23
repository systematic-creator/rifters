--!strict
-- When the server's SpotLight cannot be trusted to show (pure, tested offline).
-- Roblox does not draw SpotLights at graphics level 4 and below, and phones start on low or
-- automatic quality, so a phone player could press Light (the HUD said "LIGHT ON") and see
-- nothing change. The client then adds a light that does not depend on the lighting engine:
-- a visible beam from the mount and a small lift of the ambient light. Both are local only.
local FlashlightRules = {}

-- Visible lamp (D176): names and primitive sizes for the server-built lamp model.
-- Primitives only; no asset ids. The lens is the beam origin, never the face.
FlashlightRules.Lamp = {
	modelName = "EX_FlashLamp",
	bodyName = "EX_FlashLampBody",
	lensName = "EX_FlashLampLens",
	strapName = "EX_FlashLampStrap",
	handheld = "handheld",
	headlamp = "headlamp",
	bodySize = { 0.34, 0.34, 0.95 },
	lensSize = { 0.4, 0.4, 0.14 },
	strapSize = { 1.2, 0.16, 1.2 },
	headlampBodySize = { 0.46, 0.3, 0.26 },
	handheldOffset = { 0, -0.5, -0.65 },
	headlampOffset = { 0, 0.42, -0.62 },
	strapOffset = { 0, 0.34, 0 },
}

-- Hands are visibly full when a weapon is held or a two-handed item occupies both hands.
function FlashlightRules.handsFull(holdingWeapon: boolean, twoHanded: boolean?): boolean
	return holdingWeapon == true or twoHanded == true
end

function FlashlightRules.lampMode(handsFull: boolean): string
	return if handsFull then FlashlightRules.Lamp.headlamp else FlashlightRules.Lamp.handheld
end

-- Character part that carries the lamp in each mode.
function FlashlightRules.lampHost(mode: string): string
	return if mode == FlashlightRules.Lamp.headlamp then "Head" else "RightHand"
end

-- Use the lamp lens when the visible model exists, else the replicated socket,
-- including during streaming.
function FlashlightRules.mount(character: Model): (BasePart | Attachment)?
	local lens = character:FindFirstChild(FlashlightRules.Lamp.lensName, true)
	if lens and lens:IsA("BasePart") then
		return lens
	end
	local chest = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root ~= chest then
		local socket = root:FindFirstChild("EX_FlashMount")
		if socket and socket:IsA("Attachment") then
			return socket
		end
	end
	if chest and chest:IsA("BasePart") then
		return chest
	end
	local fallback = character:FindFirstChild("Head")
	return if fallback and fallback:IsA("BasePart") then fallback else nil
end

-- Enum.QualityLevel values 1-4 hide spotlights; 5 and up draw them. 0 = automatic (unknown).
FlashlightRules.SpotlightMinQuality = 5

-- Touch devices always get the fallback (their automatic quality is not readable); other
-- devices get it only when the graphics level is a known low one. Consoles (ten-foot)
-- also get it when quality is automatic (0), unknown, or below SpotlightMinQuality:
-- Xbox does not expose a reliable quality level, and a hidden SpotLight looks like
-- the flashlight is broken.
function FlashlightRules.needsFallback(touch: boolean, quality: number?, tenFoot: boolean?): boolean
	if touch then
		return true
	end
	if tenFoot and (type(quality) ~= "number" or quality < FlashlightRules.SpotlightMinQuality) then
		return true
	end
	return type(quality) == "number" and quality >= 1 and quality < FlashlightRules.SpotlightMinQuality
end

-- The floating Neon disc patch (D176): never on consoles (ten-foot), where the real
-- SpotLight plus the forward cone beam replaces it. Phones and low graphics keep it.
function FlashlightRules.drawsPatch(touch: boolean, quality: number?, tenFoot: boolean?): boolean
	if tenFoot then
		return false
	end
	return FlashlightRules.needsFallback(touch, quality, tenFoot)
end

-- The forward cone beam: drawn whenever the fallback applies, and always on consoles
-- so a console whose SpotLight is unreliable still shows a beam from the lamp.
function FlashlightRules.needsBeam(touch: boolean, quality: number?, tenFoot: boolean?): boolean
	if tenFoot then
		return true
	end
	return FlashlightRules.needsFallback(touch, quality, tenFoot)
end

-- First person is the locked camera mode; the beam then aims along the camera.
function FlashlightRules.isFirstPerson(cameraMode: string?): boolean
	return cameraMode == "LockFirstPerson"
end

function FlashlightRules.aimLook(firstPerson: boolean, cameraLook: any, mountLook: any): any
	return if firstPerson and cameraLook ~= nil then cameraLook else mountLook
end

-- Low-battery cue (D176): at or below 20 % (36 s of the 180 s charge, matching the
-- existing battery_low sound) the lamp and beam flicker before the battery is empty.
FlashlightRules.LowBatteryFraction = 0.2
FlashlightRules.LowBatterySeconds = 36

function FlashlightRules.batteryFraction(battery: number?, maxSeconds: number?): number
	if type(battery) ~= "number" or type(maxSeconds) ~= "number" or maxSeconds <= 0 then
		return 0
	end
	return math.clamp(battery / maxSeconds, 0, 1)
end

function FlashlightRules.isLowBattery(battery: number?, maxSeconds: number?): boolean
	if type(battery) ~= "number" then
		return false
	end
	return FlashlightRules.batteryFraction(battery, maxSeconds) <= FlashlightRules.LowBatteryFraction
end

-- Brightness scale for the cue: 1 is steady. Below the threshold, "full" alternates
-- 1 / 0.35 about twice a second (a brightness pattern, never colour alone);
-- "reduced" and "off" hold a steady dim so the cue never strobes.
function FlashlightRules.flickerScale(battery: number?, maxSeconds: number?, time: number, effectsMode: string?): number
	if not FlashlightRules.isLowBattery(battery, maxSeconds) then
		return 1
	end
	if effectsMode == "reduced" then
		return 0.62
	end
	if effectsMode == "off" then
		return 0.72
	end
	return if math.floor(math.max(0, time) * 4) % 2 == 0 then 1 else 0.35
end

-- Ambient light (0-255 per channel) used while the light is on and the fallback is active.
-- Never darkens the map: each channel is max(current, lift).
-- Raised 2026-12-07 (owner t102u: "flashlight still doesn't work"): after the #198 brightness
-- pass the night ambient was 36-56, so the old lift of 46-58 changed almost nothing on screen.
-- The lift must stay clearly above every night preset (tested) so the light is felt.
FlashlightRules.AmbientLift = { 72, 74, 90 }

function FlashlightRules.liftChannel(current: number, lift: number): number
	return math.max(current, lift)
end

-- Beam drawn from the mount: length and end width in studs. The real flashlight reaches
-- Reach studs (the server SpotLight Range); the beam and the lit floor patch match it.
FlashlightRules.Reach = 55
FlashlightRules.ConeAngle = 55 -- degrees, full cone (server SpotLight Angle, tested)
FlashlightRules.Beam = { length = 55, startWidth = 1, endWidth = 24, transparency0 = 0.45, transparency1 = 0.9 }

-- How far ahead the lit patch sits: where the look ray hits something, never past Reach.
function FlashlightRules.patchDistance(hit: number?): number
	if type(hit) ~= "number" or hit ~= hit then
		return FlashlightRules.Reach
	end
	return math.clamp(hit, 3, FlashlightRules.Reach)
end

-- Width of the lit patch on the floor or wall at that distance (the cone's width there).
function FlashlightRules.patchDiameter(distance: number): number
	local half = math.rad(FlashlightRules.ConeAngle / 2)
	return math.clamp(2 * distance * math.tan(half), 8, 36)
end

-- Beams drawn on other players' mounts (the local device cannot see their SpotLight).
FlashlightRules.OtherBeam = { length = 40, startWidth = 0.8, endWidth = 18, transparency0 = 0.55, transparency1 = 0.92 }

-- Resolve the tints from server-owned cosmetic data without depending on a Player
-- or a Roblox color type. The second result distinguishes a selection from default.
function FlashlightRules.tintOf(beamId: any, owned: any, cosmetics: any): ({ number }, boolean)
	if type(beamId) == "string" and type(owned) == "table" and owned[beamId] == true then
		local cosmetic = cosmetics.get(beamId)
		if cosmetic and cosmetic.kind == "beam" then
			return cosmetic.color, true
		end
	end
	return cosmetics.defaultBeam, false
end

return FlashlightRules
