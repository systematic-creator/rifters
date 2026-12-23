--!strict
-- OT-302 (D176): visible handheld/headlamp lamp, real forward cone beam,
-- no Neon disc on consoles, unchanged battery, low-battery flicker cue.
return function(ctx: any)
	local src = ctx.GAME .. "/shared/src/"
	local rules = ctx.loadModule(src .. "shared/FlashlightRules.luau")
	local check, eq = ctx.check, ctx.eq

	local function contains(source: string, needle: string)
		check(string.find(source, needle, 1, true) ~= nil, "missing: " .. needle)
	end

	ctx.test("OT-302 console fallback: no Neon disc on ten-foot, phone fallback kept", function()
		-- Existing fallback rule is unchanged.
		check(rules.needsFallback(true, nil), "touch fallback")
		check(rules.needsFallback(true, 10), "touch fallback at high quality")
		check(rules.needsFallback(false, 0, true), "console automatic fallback")
		check(rules.needsFallback(false, 4, true), "console low fallback")
		check(not rules.needsFallback(false, 5, true), "console high quality uses SpotLight")
		check(not rules.needsFallback(false, 10), "desktop high quality")
		-- No disc on any console, whatever the quality or touch state.
		check(not rules.drawsPatch(false, nil, true), "no disc on console, unknown quality")
		for _, quality in { 0, 1, 4, 5, 10 } do
			check(not rules.drawsPatch(false, quality, true), "no disc on console")
			check(not rules.drawsPatch(true, quality, true), "no disc on ten-foot touch")
		end
		-- Phones and low graphics keep the patch fallback.
		check(rules.drawsPatch(true, nil, false), "phone patch kept")
		check(rules.drawsPatch(true, 10, false), "phone patch at high quality")
		check(rules.drawsPatch(false, 1, false), "low graphics patch kept")
		check(rules.drawsPatch(false, 4, false), "low graphics patch kept at 4")
		check(not rules.drawsPatch(false, 5, false), "no patch on desktop high quality")
		check(not rules.drawsPatch(false, nil, false), "no patch on desktop unknown quality")
		-- The cone beam replaces the disc on consoles, even at high quality.
		check(rules.needsBeam(false, 10, true), "console beam at high quality")
		check(rules.needsBeam(false, nil, true), "console beam at unknown quality")
		check(rules.needsBeam(true, nil, false), "phone beam kept")
		check(rules.needsBeam(false, 2, false), "low graphics beam kept")
		check(not rules.needsBeam(false, 10, false), "desktop high quality uses SpotLight alone")
		-- Client wiring: the patch is gated by the no-disc rule, the beam starts in Fx.
		local patch = ctx.fs.readFile(src .. "client/FlashlightPatch.luau")
		contains(patch, "FlashlightRules.drawsPatch")
		contains(patch, "EX_FlashPatch")
		contains(patch, "FlashlightRules.needsFallback")
		local fx = ctx.fs.readFile(src .. "client/FlashlightFx.luau")
		contains(fx, "FlashlightRules.needsBeam")
		contains(fx, "FlashlightRules.needsFallback")
		contains(fx, "EX_FlashBeam")
		contains(fx, "Lighting.Ambient = savedAmbient")
	end)

	ctx.test("OT-302 handheld versus headlamp choice", function()
		check(not rules.handsFull(false), "empty hands")
		check(not rules.handsFull(false, false), "empty hands, not two-handed")
		check(rules.handsFull(true), "holding a weapon fills the hands")
		check(rules.handsFull(false, true), "a two-handed item fills the hands")
		check(rules.handsFull(true, true), "weapon and two-handed")
		eq(rules.lampMode(false), "handheld", "free hands carry the flashlight")
		eq(rules.lampMode(true), "headlamp", "full hands switch to the headlamp")
		eq(rules.lampMode(rules.handsFull(true)), rules.Lamp.headlamp, "weapon means headlamp")
		eq(rules.lampMode(rules.handsFull(false, false)), rules.Lamp.handheld, "free means handheld")
		eq(rules.lampHost("handheld"), "RightHand", "handheld is welded to the hand")
		eq(rules.lampHost("headlamp"), "Head", "headlamp is strapped to the head")
		eq(rules.Lamp.modelName, "EX_FlashLamp", "lamp model name")
		eq(rules.Lamp.lensName, "EX_FlashLampLens", "lens is the beam origin")
		check(rules.Lamp.bodySize[3] > rules.Lamp.bodySize[1], "handheld body is a long primitive")
		check(rules.Lamp.headlampOffset[2] > 0, "headlamp sits above the head centre, clear of the view")
		check(rules.Lamp.handheldOffset[3] < 0, "handheld lamp points forward of the hand")
		local server = ctx.fs.readFile(src .. "server/Flashlight.luau")
		for _, needle in
			{
				"EX_FlashLamp",
				"EX_FlashLampBody",
				"EX_FlashLampLens",
				"EX_FlashLampStrap",
				'Instance.new("Model")',
				'Instance.new("Part")',
				'Instance.new("WeldConstraint")',
				'"EX_Weapon"',
				'"RightHand"',
				'"Head"',
				'GetAttributeChangedSignal("Weapon")',
			}
		do
			contains(server, needle)
		end
		check(string.find(server, "rbxassetid", 1, true) == nil, "no invented asset ids in the lamp")
	end)

	ctx.test("OT-302 beam origin is the lamp lens and first person aims along the camera", function()
		local mountLook, cameraLook = { id = "mount" }, { id = "camera" }
		eq(rules.aimLook(false, cameraLook, mountLook), mountLook, "third person follows the mount")
		eq(rules.aimLook(true, cameraLook, mountLook), cameraLook, "first person follows the camera")
		eq(rules.aimLook(true, nil, mountLook), mountLook, "no camera falls back to the mount")
		check(rules.isFirstPerson("LockFirstPerson"), "locked first person")
		check(not rules.isFirstPerson("Classic"), "classic camera is not first person")
		check(not rules.isFirstPerson(nil), "unknown camera is not first person")
		eq(rules.Beam.length, rules.Reach, "cone beam is as long as the reach")
		eq(rules.ConeAngle, 55, "cone angle matches the server SpotLight")
		local fx = ctx.fs.readFile(src .. "client/FlashlightFx.luau")
		for _, needle in
			{
				"FlashlightRules.mount(character)",
				"FlashlightRules.aimLook",
				"FlashlightRules.isFirstPerson",
				"LocalTransparencyModifier",
				"EX_Flashlight",
			}
		do
			contains(fx, needle)
		end
		local server = ctx.fs.readFile(src .. "server/Flashlight.luau")
		contains(server, "light.Parent = mount")
		contains(server, 'Name = "EX_Flashlight"')
		contains(server, "light.Angle = 55")
		contains(server, "light.Range = 60")
		contains(server, "light.Brightness = 3")
	end)

	ctx.test("OT-302 battery loop unchanged and low-battery cue at 20 percent", function()
		eq(ctx.Config.BatteryMaxSeconds, 180, "180 second battery")
		eq(rules.LowBatteryFraction, 0.2, "cue threshold is 20 percent")
		eq(rules.LowBatterySeconds, 36, "cue starts at 36 seconds left")
		eq(
			rules.LowBatterySeconds,
			ctx.Config.BatteryMaxSeconds * rules.LowBatteryFraction,
			"threshold matches the charge"
		)
		eq(rules.batteryFraction(180, 180), 1, "full battery")
		eq(rules.batteryFraction(90, 180), 0.5, "half battery")
		eq(rules.batteryFraction(720, 180), 1, "fraction clamps at full")
		eq(rules.batteryFraction(-5, 180), 0, "fraction clamps at empty")
		eq(rules.batteryFraction(nil, 180), 0, "unknown battery reads empty")
		eq(rules.batteryFraction(90, 0), 0, "unknown charge reads empty")
		check(rules.isLowBattery(36, 180), "cue at exactly 20 percent")
		check(rules.isLowBattery(1, 180), "cue near empty")
		check(not rules.isLowBattery(37, 180), "no cue above 20 percent")
		check(not rules.isLowBattery(180, 180), "no cue when full")
		check(not rules.isLowBattery(nil, 180), "no cue for an unknown battery")
		-- Flicker pattern: steady above the threshold, alternating brightness below it.
		eq(rules.flickerScale(180, 180, 0), 1, "full battery is steady")
		eq(rules.flickerScale(180, 180, 0.3), 1, "full battery never flickers")
		eq(rules.flickerScale(36, 180, 0), 1, "cue starts bright")
		check(rules.flickerScale(36, 180, 0.3) < 1, "cue dips below full brightness")
		check(rules.flickerScale(36, 180, 0.3) > 0, "cue never blinks fully off")
		check(rules.flickerScale(20, 180, 0.55) ~= rules.flickerScale(20, 180, 0.3), "cue alternates over time")
		-- Reduced / Off hold a steady dim instead of strobing, still before empty.
		eq(rules.flickerScale(20, 180, 0, "reduced"), rules.flickerScale(20, 180, 0.3, "reduced"), "reduced is steady")
		check(rules.flickerScale(20, 180, 0, "reduced") < 1, "reduced still dims as a warning")
		eq(rules.flickerScale(20, 180, 0, "off"), rules.flickerScale(20, 180, 0.3, "off"), "off is steady")
		check(rules.flickerScale(20, 180, 0, "off") < 1, "off still dims as a warning")
		local fx = ctx.fs.readFile(src .. "client/FlashlightFx.luau")
		contains(fx, "FlashlightRules.flickerScale")
		contains(fx, 'GetAttribute("Battery")')
		local server = ctx.fs.readFile(src .. "server/Flashlight.luau")
		contains(server, "Config.BatteryMaxSeconds")
		contains(server, 'player:SetAttribute("Battery", math.max(0, left))')
		contains(server, "Flashlight.set(player, false)")
		contains(server, 'player:SetAttribute("FlashlightOn", on)')
		contains(server, 'player:SetAttribute("Battery", Config.BatteryMaxSeconds)')
	end)

	ctx.test("OT-302 server builds a visible lamp and the SpotLight starts at its lens", function()
		local r = ctx.roblox
		local folder = {
			WaitForChild = function(_, name)
				return name
			end,
		}
		local flashlight = ctx.loadModule(src .. "server/Flashlight.luau", {
			game = {
				GetService = function()
					return {
						WaitForChild = function()
							return folder
						end,
					}
				end,
			},
			require = function(name)
				if name == "FlashlightRules" then
					return rules
				end
				return ctx[name]
			end,
			Instance = r.Instance,
			Vector3 = r.Vector3,
			CFrame = r.CFrame,
			Enum = r.Enum,
			Color3 = r.Color3,
		})
		local character = r.Instance.new("Model")
		character.Name = "OT302Character"
		local function addPart(name: string, size: any): any
			local part = r.Instance.new("Part")
			part.Name = name
			part.Size = size or r.Vector3.new(1, 1, 1)
			part.Parent = character
			return part
		end
		local head = addPart("Head", r.Vector3.new(2, 1, 1))
		local hand = addPart("RightHand", r.Vector3.new(1, 1, 1))
		addPart("HumanoidRootPart", r.Vector3.new(2, 2, 1))
		addPart("UpperTorso", r.Vector3.new(2, 2, 1))
		local attrs: any = {}
		local player: any = {
			Character = character,
			GetAttribute = function(_, key)
				return attrs[key]
			end,
			SetAttribute = function(_, key, value)
				attrs[key] = value
			end,
			GetAttributeChangedSignal = function()
				return { Connect = function() end }
			end,
		}
		flashlight.setup(player, character)
		eq(attrs.Battery, 180, "setup fills the battery")
		local lamp = character:FindFirstChild("EX_FlashLamp")
		check(lamp ~= nil, "visible lamp model exists")
		local lens = character:FindFirstChild("EX_FlashLampLens", true)
		check(lens ~= nil and lens:IsA("BasePart"), "lamp lens exists")
		check(character:FindFirstChild("EX_FlashLampBody", true) ~= nil, "lamp body exists")
		eq(character:FindFirstChild("EX_FlashLampStrap", true), nil, "no strap while the hands are free")
		local bodyWeld = character:FindFirstChild("EX_FlashLampBody", true):FindFirstChild("EX_FlashLampWeld")
		check(bodyWeld ~= nil and bodyWeld.Part0 == hand, "handheld lamp is welded to the hand")
		eq(rules.mount(character), lens, "beam origin is the lens, not the face")
		flashlight.set(player, true)
		eq(attrs.FlashlightOn, true, "flashlight turns on")
		local spot = character:FindFirstChild("EX_Flashlight", true)
		check(spot ~= nil and spot:IsA("SpotLight"), "server SpotLight exists")
		eq(spot.Parent, lens, "SpotLight is parented to the lamp lens")
		check(spot.Enabled, "SpotLight is on")
		eq(lens.Material, r.Enum.Material.Neon, "lens glows while on")

		-- Hands fill: the lamp becomes a strapped headlamp and the light moves with it.
		local weapon = addPart("EX_Weapon")
		flashlight.setup(player, character)
		local strap = character:FindFirstChild("EX_FlashLampStrap", true)
		check(strap ~= nil, "headlamp strap appears when the hands fill")
		local headlampLens = character:FindFirstChild("EX_FlashLampLens", true)
		eq(spot.Parent, headlampLens, "SpotLight moves to the headlamp lens")
		local lensWeld = headlampLens:FindFirstChild("EX_FlashLampWeld")
		check(lensWeld ~= nil and lensWeld.Part0 == head, "headlamp is welded to the head")

		-- Hands free again: back to the handheld lamp, strap gone.
		weapon:Destroy()
		flashlight.setup(player, character)
		eq(character:FindFirstChild("EX_FlashLampStrap", true), nil, "strap goes when the hands free")
		local handLens = character:FindFirstChild("EX_FlashLampLens", true)
		eq(spot.Parent, handLens, "SpotLight returns to the handheld lens")
		flashlight.set(player, false)
		eq(attrs.FlashlightOn, false, "flashlight turns off")
		check(not spot.Enabled, "SpotLight is off")
		character:Destroy()
	end)

	ctx.test("OT-302 review fixes: beam length, no-beam flicker, weld release and flush headlamp lens", function()
		local fx = ctx.fs.readFile(src .. "client/FlashlightFx.luau")
		-- The far end of the cone sits b.length studs ahead, not on the mount itself.
		contains(fx, "beamToRef.CFrame = CFrame.new(frame:VectorToObjectSpace(look * b.length))")
		check(
			string.find(fx, "frame:Inverse() * CFrame.lookAt", 1, true) == nil,
			"beam end is no longer collapsed onto the mount"
		)
		-- step keeps running the SpotLight flicker and headlamp hiding without a beam.
		check(
			string.find(fx, 'FlashlightOn") ~= true or not beamRef', 1, true) == nil,
			"step does not return early when beamRef is nil"
		)
		contains(fx, "if beam then")
		contains(fx, "light.Brightness = 3 * scale")
		contains(fx, "LocalTransparencyModifier")
		contains(fx, "resetLocalCue()")
		contains(fx, "light.Brightness = 3")
		contains(fx, "child.Name == FlashlightRules.Lamp.lensName")

		local server = ctx.fs.readFile(src .. "server/Flashlight.luau")
		contains(server, "releaseWeld(body)")
		contains(server, "releaseWeld(lens)")
		contains(server, "existing.Enabled = false")
		contains(server, "weld.Enabled = true")
		contains(server, "(bodyDepth + LAMP.lensSize[3]) * 0.5")
		check(string.find(server, "offset[3] - 0.55", 1, true) == nil, "no hardcoded lens offset")
		contains(server, 'GetAttributeChangedSignal("TwoHanded")')
	end)

	ctx.test("OT-302 headlamp lens sits flush on the headlamp body after a mode switch", function()
		local r = ctx.roblox
		local folder = {
			WaitForChild = function(_, name)
				return name
			end,
		}
		local flashlight = ctx.loadModule(src .. "server/Flashlight.luau", {
			game = {
				GetService = function()
					return {
						WaitForChild = function()
							return folder
						end,
					}
				end,
			},
			require = function(name)
				if name == "FlashlightRules" then
					return rules
				end
				return ctx[name]
			end,
			Instance = r.Instance,
			Vector3 = r.Vector3,
			CFrame = r.CFrame,
			Enum = r.Enum,
			Color3 = r.Color3,
		})
		local character = r.Instance.new("Model")
		local function addPart(name: string): any
			local part = r.Instance.new("Part")
			part.Name = name
			part.Parent = character
			return part
		end
		local head = addPart("Head")
		local hand = addPart("RightHand")
		addPart("HumanoidRootPart")
		addPart("UpperTorso")
		local attrs: any = {}
		local signals: { [string]: { () -> () } } = {}
		local player: any = {
			Character = character,
			GetAttribute = function(_, key)
				return attrs[key]
			end,
			SetAttribute = function(_, key, value)
				attrs[key] = value
			end,
			GetAttributeChangedSignal = function(_, key)
				return {
					Connect = function(_, fn)
						signals[key] = signals[key] or {}
						table.insert(signals[key], fn)
					end,
				}
			end,
		}
		local L = rules.Lamp
		local function gap(): (number, any, any)
			local body = character:FindFirstChild(L.bodyName, true)
			local lens = character:FindFirstChild(L.lensName, true)
			local rel = body.CFrame:ToObjectSpace(lens.CFrame)
			return -rel.Position.Z, body, lens
		end
		flashlight.setup(player, character)
		local handheldGap, handBody = gap()
		local expectedHand = (L.bodySize[3] + L.lensSize[3]) * 0.5
		check(math.abs(handheldGap - expectedHand) < 1e-3, "handheld lens is flush on the handheld body")
		local handWeld = handBody:FindFirstChild("EX_FlashLampWeld")
		check(handWeld ~= nil and handWeld.Part0 == hand, "handheld body welded to the hand")

		-- Two-handed item: the TwoHanded listener switches to the headlamp.
		check(signals.TwoHanded ~= nil and #signals.TwoHanded > 0, "setup listens for TwoHanded changes")
		attrs.TwoHanded = true
		for _, fn in signals.TwoHanded do
			fn()
		end
		check(character:FindFirstChild(L.strapName, true) ~= nil, "TwoHanded switches to the headlamp")
		local headGap, headBody, headLens = gap()
		local expectedHead = (L.headlampBodySize[3] + L.lensSize[3]) * 0.5
		check(math.abs(headGap - expectedHead) < 1e-3, "headlamp lens is flush on the headlamp body")
		local headWeld = headBody:FindFirstChild("EX_FlashLampWeld")
		check(headWeld ~= nil and headWeld.Part0 == head, "headlamp body welded to the head")
		check(headWeld.Enabled ~= false, "body weld is re-enabled after the move")
		local lensWeld = headLens:FindFirstChild("EX_FlashLampWeld")
		check(lensWeld ~= nil and lensWeld.Part0 == head, "headlamp lens welded to the head")
		check(lensWeld.Enabled ~= false, "lens weld is re-enabled after the move")

		attrs.TwoHanded = nil
		for _, fn in signals.TwoHanded do
			fn()
		end
		eq(character:FindFirstChild(L.strapName, true), nil, "freeing the hands returns to handheld")
		local backGap = gap()
		check(math.abs(backGap - expectedHand) < 1e-3, "handheld lens flush again after switching back")
		character:Destroy()
	end)
end
