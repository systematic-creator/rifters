--!strict
-- Raid camera toggle (client only, no remote): third person by default, first
-- person on toggle. Started only by RaidHud, so the hub never loads it and stays
-- third person. The rules live in shared/CameraRules.luau (pure, tested offline).
-- Inputs: the EX_Camera ContextActionService button (the touch View button, sized
-- and placed by MobileControls with the other raid buttons, plus V on a keyboard
-- and DPadDown on a controller) and the mouse wheel (scroll fully in for first
-- person, scroll out to return). While a modal panel is open (Nav.active) the
-- toggle can exit first person and passes the input through to panel navigation.
-- In first person the local head, face and accessories hide through
-- LocalTransparencyModifier / Decal transparency, which only this client sees;
-- other players still see them, and the held EX_Weapon is never hidden. Leaving
-- first person, dying and respawning all restore visibility and third person.
-- The flashlight is untouched: its mount is the EX_FlashMount socket on the root
-- (shared/FlashlightRules.luau, OT-279), never the hidden head.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CameraRules = require(Shared:WaitForChild("CameraRules"))

local Nav = require(script.Parent.Nav)

local CameraMode = {}
local started = false

function CameraMode.start()
	if started then
		return
	end
	started = true
	local player = Players.LocalPlayer
	local state = CameraRules.new()
	local savedParts: { [Instance]: number } = {}
	local savedDecals: { [Instance]: number } = {}

	local function restoreVisibility()
		for inst, value in savedParts do
			(inst :: any).LocalTransparencyModifier = value
		end
		table.clear(savedParts)
		for inst, value in savedDecals do
			(inst :: any).Transparency = value
		end
		table.clear(savedDecals)
	end

	local function hide(inst: Instance, character: Model)
		local inAccessory = false
		local parent = inst.Parent
		while parent and parent ~= character do
			if parent:IsA("Accessory") then
				inAccessory = true
				break
			end
			parent = parent.Parent
		end
		if not CameraRules.shouldHide(inst.Name, inst.ClassName, inAccessory) then
			return
		end
		if inst:IsA("BasePart") then
			if savedParts[inst] == nil then
				savedParts[inst] = (inst :: BasePart).LocalTransparencyModifier
			end
			(inst :: any).LocalTransparencyModifier = 1
		elseif inst:IsA("Decal") then
			if savedDecals[inst] == nil then
				savedDecals[inst] = (inst :: Decal).Transparency
			end
			(inst :: any).Transparency = 1
		end
	end

	local function applyVisibility()
		if not CameraRules.isFirst(state.mode) then
			restoreVisibility()
			return
		end
		local character = player.Character
		if character then
			for _, inst in character:GetDescendants() do
				hide(inst, character)
			end
		end
	end

	local function applyCamera()
		local minZoom, maxZoom = CameraRules.zoomFor(state.mode)
		player.CameraMinZoomDistance = minZoom
		player.CameraMaxZoomDistance = maxZoom
		player.CameraMode = if CameraRules.isFirst(state.mode)
			then Enum.CameraMode.LockFirstPerson
			else Enum.CameraMode.Classic
		applyVisibility()
	end

	local function toggle(modalOpen: boolean)
		local before = state.mode
		CameraRules.toggle(state, modalOpen)
		if state.mode ~= before then
			applyCamera()
		end
	end

	ContextActionService:BindActionAtPriority(
		CameraRules.TouchAction,
		function(_name: string, inputState: Enum.UserInputState)
			local modalOpen = Nav.active()
			if inputState == Enum.UserInputState.Begin then
				toggle(modalOpen)
			end
			return if modalOpen then Enum.ContextActionResult.Pass else Enum.ContextActionResult.Sink
		end,
		true,
		Enum.ContextActionPriority.High.Value,
		(Enum.KeyCode :: any)[CameraRules.KeyboardKey],
		(Enum.KeyCode :: any)[CameraRules.GamepadKey]
	)
	ContextActionService:SetTitle(CameraRules.TouchAction, CameraRules.TouchTitle)

	UserInputService.InputChanged:Connect(function(input: InputObject, gameProcessed: boolean)
		-- A scrolling panel can process the wheel before we see the exit tick.
		if
			input.UserInputType ~= Enum.UserInputType.MouseWheel
			or (gameProcessed and not CameraRules.isFirst(state.mode))
		then
			return
		end
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local zoom = (camera.Focus.Position - camera.CFrame.Position).Magnitude
		local before = state.mode
		CameraRules.wheel(state, input.Position.Z, zoom, Nav.active())
		if state.mode ~= before then
			applyCamera()
		end
	end)

	local function onCharacter(character: Model)
		CameraRules.reset(state)
		restoreVisibility()
		applyCamera()
		character.DescendantAdded:Connect(function(inst: Instance)
			if CameraRules.isFirst(state.mode) then
				hide(inst, character)
			end
		end)
		task.spawn(function()
			local humanoid = character:WaitForChild("Humanoid", 10)
			if humanoid and humanoid:IsA("Humanoid") then
				humanoid.Died:Connect(function()
					CameraRules.reset(state)
					applyCamera()
				end)
			end
		end)
	end
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	player.CharacterAdded:Connect(onCharacter)

	applyCamera()
end

return CameraMode
