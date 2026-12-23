--!strict
-- Server-owned flashlight with a battery. Other players and threats can see it:
-- a lit flashlight makes its holder visible from much farther away.
-- Player attributes: Battery (seconds left), FlashlightOn (boolean).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))
-- Pure lamp rules live in shared/FlashlightRules.luau; older test doubles may not
-- provide it, so keep the same constants as a local fallback.
local okRules, rulesModule = pcall(function()
	return require(Shared:WaitForChild("FlashlightRules"))
end)
local Rules: any = if okRules and type(rulesModule) == "table" then rulesModule else nil
local LAMP: any = if Rules and Rules.Lamp
	then Rules.Lamp
	else {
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

local function handsFull(holdingWeapon: boolean, twoHanded: boolean?): boolean
	return if Rules then Rules.handsFull(holdingWeapon, twoHanded) else holdingWeapon == true or twoHanded == true
end

local function lampMode(full: boolean): string
	return if Rules then Rules.lampMode(full) else if full then LAMP.headlamp else LAMP.handheld
end

local Flashlight = {}
local pending: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- A root-relative chest socket stays level through arm swings and torso twists.
local function mountOf(character: Model): Instance?
	local chest = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	local root = character:FindFirstChild("HumanoidRootPart")
	if chest and chest:IsA("BasePart") then
		if not root or not root:IsA("BasePart") or root == chest then
			return chest
		end
		local mount = root:FindFirstChild("EX_FlashMount")
		if mount and mount:IsA("Attachment") then
			return mount
		end
		local socket = Instance.new("Attachment")
		socket.Name = "EX_FlashMount"
		socket.Position = Vector3.new(-chest.Size.X * 0.2, chest.Size.Y * 0.25, -chest.Size.Z / 2 - 0.1)
		socket.Parent = root
		return socket
	end
	local fallback = character:FindFirstChild("Head")
	return if fallback and fallback:IsA("BasePart") then fallback else nil
end

local function handsFullFor(player: Player, character: Model): boolean
	local weapon = character:FindFirstChild("EX_Weapon", true)
	local holding = weapon ~= nil or player:GetAttribute("Weapon") ~= nil
	return handsFull(holding, player:GetAttribute("TwoHanded") == true)
end

local function lampLens(character: Model): BasePart?
	local part = character:FindFirstChild(LAMP.lensName, true)
	return if part and part:IsA("BasePart") and part.Name == LAMP.lensName then part else nil
end

local function lampPart(model: Model, name: string, size: { number }, color: Color3, material: Enum.Material): BasePart
	local existing = model:FindFirstChild(name)
	local part: BasePart
	if existing and existing:IsA("BasePart") then
		part = existing
	else
		part = Instance.new("Part")
		part.Name = name
		part.Parent = model
	end
	part.Size = Vector3.new(size[1], size[2], size[3])
	part.Color = color
	part.Material = material
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	return part
end

local function weldTo(part: BasePart, host: BasePart)
	local existing = part:FindFirstChild("EX_FlashLampWeld")
	local weld: WeldConstraint
	if existing and existing:IsA("WeldConstraint") then
		weld = existing
	else
		weld = Instance.new("WeldConstraint")
		weld.Name = "EX_FlashLampWeld"
		weld.Parent = part
	end
	weld.Part0 = host
	weld.Part1 = part
	weld.Enabled = true
end

-- Turns off a part's existing lamp weld so moving the part (handheld <-> headlamp)
-- cannot drag the limb it is welded to. weldTo re-enables it afterwards.
local function releaseWeld(part: BasePart)
	local existing = part:FindFirstChild("EX_FlashLampWeld")
	if existing and existing:IsA("WeldConstraint") then
		existing.Enabled = false
	end
end

-- Builds or moves the visible primitive lamp; returns its lens, the light origin.
-- Handheld is welded to the hand, headlamp to the head with a strap; with neither
-- part present it welds to the chest or root so a lamp is still visible.
local function buildLamp(player: Player, character: Model, mode: string): BasePart?
	if CFrame == nil then
		return nil
	end
	local host: Instance?
	if mode == LAMP.headlamp then
		host = character:FindFirstChild("Head")
	else
		host = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	end
	if not host or not host:IsA("BasePart") then
		host = character:FindFirstChild("UpperTorso")
			or character:FindFirstChild("Torso")
			or character:FindFirstChild("HumanoidRootPart")
			or character:FindFirstChild("Head")
	end
	if not host or not host:IsA("BasePart") then
		return nil
	end
	local hostPart = host :: BasePart
	local existingModel = character:FindFirstChild(LAMP.modelName)
	local model: Model
	if existingModel and existingModel:IsA("Model") then
		model = existingModel
	else
		model = Instance.new("Model")
		model.Name = LAMP.modelName
		model.Parent = character
	end
	local on = player:GetAttribute("FlashlightOn") == true
	local tint = player:GetAttribute("BeamTint")
	local lensColor = if typeof(tint) == "Color3" then tint else Color3.fromRGB(table.unpack(Cosmetics.defaultBeam))
	local headlamp = mode == LAMP.headlamp
	local offset = if headlamp then LAMP.headlampOffset else LAMP.handheldOffset
	local body = lampPart(
		model,
		LAMP.bodyName,
		if headlamp then LAMP.headlampBodySize else LAMP.bodySize,
		Color3.fromRGB(45, 48, 52),
		Enum.Material.SmoothPlastic
	)
	releaseWeld(body)
	body.CFrame = hostPart.CFrame * CFrame.new(offset[1], offset[2], offset[3])
	weldTo(body, hostPart)
	local lens =
		lampPart(model, LAMP.lensName, LAMP.lensSize, lensColor, if on then Enum.Material.Neon else Enum.Material.Glass)
	-- Sit the lens flush on the front face of the active body (handheld or headlamp).
	local bodyDepth = if headlamp then LAMP.headlampBodySize[3] else LAMP.bodySize[3]
	local lensZ = offset[3] - (bodyDepth + LAMP.lensSize[3]) * 0.5
	releaseWeld(lens)
	lens.CFrame = hostPart.CFrame * CFrame.new(offset[1], offset[2], lensZ)
	weldTo(lens, hostPart)
	if headlamp then
		local strap = lampPart(model, LAMP.strapName, LAMP.strapSize, Color3.fromRGB(30, 30, 34), Enum.Material.Fabric)
		local strapOffset = LAMP.strapOffset
		releaseWeld(strap)
		strap.CFrame = hostPart.CFrame * CFrame.new(strapOffset[1], strapOffset[2], strapOffset[3])
		weldTo(strap, hostPart)
	else
		local strap = model:FindFirstChild(LAMP.strapName)
		if strap then
			strap:Destroy()
		end
	end
	return lens
end

local function tryBuildLamp(player: Player, character: Model): BasePart?
	local ok, lens = pcall(buildLamp, player, character, lampMode(handsFullFor(player, character)))
	return if ok then lens else nil
end

local function lightOf(player: Player): SpotLight?
	local character = player.Character
	local light = character and character:FindFirstChild("EX_Flashlight", true)
	return if light and light:IsA("SpotLight") then light else nil
end

-- Gives a SpotLight its settings (off). A light that already exists is reconfigured, never doubled.
local function makeLight(player: Player, mount: Instance): SpotLight
	local existing = mount:FindFirstChild("EX_Flashlight")
	local light: SpotLight
	if existing and existing:IsA("SpotLight") then
		light = existing
	else
		light = Instance.new("SpotLight")
		light.Name = "EX_Flashlight"
	end
	light.Angle = 55
	light.Range = 60 -- the most Roblox allows; the client patch and beam are sized to it
	light.Brightness = 3
	local tint = player:GetAttribute("BeamTint")
	light.Color = if typeof(tint) == "Color3" then tint else Color3.fromRGB(table.unpack(Cosmetics.defaultBeam))
	light.Shadows = true
	light.Enabled = false
	light.Face = Enum.NormalId.Front
	light.Parent = mount
	return light
end

-- The light of the current character, created on the spot if setup has not run yet (a press
-- that lands before the character finished loading used to do nothing at all).
local function ensureLight(player: Player): SpotLight?
	local existing = lightOf(player)
	if existing then
		return existing
	end
	local character = player.Character
	local mount: Instance? = nil
	if character then
		mount = tryBuildLamp(player, character) or mountOf(character)
	end
	return if mount then makeLight(player, mount) else nil
end

function Flashlight.setup(player: Player, character: Model)
	if player:GetAttribute("Battery") == nil then
		player:SetAttribute("Battery", Config.BatteryMaxSeconds)
	end
	local light = lightOf(player)
	local on = light ~= nil and light.Enabled
	player:SetAttribute("FlashlightOn", on)
	local function refreshMount()
		-- The SpotLight lives on the lamp lens when the visible lamp can be built,
		-- so the beam starts at the lamp; the chest socket stays as the fallback.
		local mount: Instance? = tryBuildLamp(player, character) or mountOf(character)
		if mount then
			local existing = lightOf(player)
			if existing then
				existing.Parent = mount
			end
			local mounted = makeLight(player, mount)
			if pending[character] then
				Flashlight.set(player, true)
			else
				mounted.Enabled = player:GetAttribute("FlashlightOn") == true
			end
		end
	end
	refreshMount()
	if
		not character:FindFirstChild("HumanoidRootPart")
		or not (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso"))
	then
		character.ChildAdded:Connect(function(child)
			if
				player.Character == character
				and (
					child.Name == "UpperTorso"
					or child.Name == "Torso"
					or child.Name == "HumanoidRootPart"
					or child.Name == "Head"
				)
			then
				refreshMount()
			end
		end)
	end
	-- Switch handheld <-> headlamp as the hands fill or free (weapon grip appears
	-- or goes, or the Weapon attribute changes).
	pcall(function()
		character.ChildAdded:Connect(function(child)
			if
				player.Character == character
				and (
					child.Name == "EX_Weapon"
					or child.Name == "RightHand"
					or child.Name == "Right Arm"
					or child.Name == "Head"
					or child.Name == "UpperTorso"
					or child.Name == "Torso"
					or child.Name == "HumanoidRootPart"
				)
			then
				refreshMount()
			end
		end)
		character.ChildRemoved:Connect(function(child)
			if player.Character == character and child.Name == "EX_Weapon" then
				refreshMount()
			end
		end)
	end)
	pcall(function()
		player:GetAttributeChangedSignal("Weapon"):Connect(function()
			if player.Character == character then
				refreshMount()
			end
		end)
	end)
	-- A two-handed item also fills the hands (handsFullFor reads TwoHanded).
	pcall(function()
		player:GetAttributeChangedSignal("TwoHanded"):Connect(function()
			if player.Character == character then
				refreshMount()
			end
		end)
	end)
end

function Flashlight.set(player: Player, on: boolean)
	local character = player.Character
	local battery = player:GetAttribute("Battery")
	if character then
		pending[character] = nil
		if on and battery == nil then
			-- Setup initializes the battery. Remember this press only for this spawn.
			pending[character] = true
			return
		end
	end
	if on and (type(battery) ~= "number" or battery <= 0) then
		on = false
	end
	local light = if on then ensureLight(player) else lightOf(player)
	if light then
		light.Enabled = on
		if character then
			local lens = lampLens(character)
			if lens then
				lens.Material = if on then Enum.Material.Neon else Enum.Material.Glass
				lens.Color = light.Color
			end
		end
	else
		-- No drain or visibility until a mount actually exists.
		if character and on then
			pending[character] = true
		end
		on = false
	end
	player:SetAttribute("FlashlightOn", on)
end

function Flashlight.isOn(player: Player): boolean
	return player:GetAttribute("FlashlightOn") == true
end

function Flashlight.recharge(player: Player, seconds: number)
	local battery = player:GetAttribute("Battery")
	local current = if type(battery) == "number" then battery else 0
	player:SetAttribute("Battery", math.min(Config.BatteryMaxSeconds, current + seconds))
end

function Flashlight.drain(player: Player, seconds: number)
	local battery = player:GetAttribute("Battery")
	local current = if type(battery) == "number" then battery else 0
	local left = math.max(0, current - math.max(0, seconds))
	player:SetAttribute("Battery", left)
	if left <= 0 then
		Flashlight.set(player, false)
	end
end

-- Drains lit flashlights once a second.
function Flashlight.startDrain(players: () -> { Player })
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in players() do
				if Flashlight.isOn(player) then
					local battery = player:GetAttribute("Battery")
					local left = (if type(battery) == "number" then battery else 0) - 1
					player:SetAttribute("Battery", math.max(0, left))
					if left <= 0 then
						Flashlight.set(player, false)
					end
				end
			end
		end
	end)
end

return Flashlight
