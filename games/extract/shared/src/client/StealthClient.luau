--!strict
-- Stealth buttons (OT-293, Bible rev 40 D170), raid places only. Sends the Crouch (on / off)
-- and Vanish requests; the server (Stealth) decides everything and this only draws what its
-- attributes say: Crouching, Vanished and VanishReadyAt (a server time).
--
-- Inputs, all free of existing binds:
--   * Crouch (toggle): Left Ctrl on a keyboard; hold RB and click the left stick on a
--     controller (LS alone stays Run); a Crouch touch button.
--   * Vanish: T on a keyboard; hold RB and press Y on a controller (Y alone stays Bag; RB+Y is
--     free since kits have 3 skills); a Vanish touch button.
-- Every bind steps aside while a panel is open (Nav.active). Stealth stays optional: nothing
-- here runs until the Rifter presses one of these.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))

local Device = require(script.Parent.Device)
local MobileControls = require(script.Parent.MobileControls)
local Nav = require(script.Parent.Nav)
local Ui = require(script.Parent.Ui)

local StealthClient = {}

StealthClient.CrouchAction = "EX_Crouch"
StealthClient.VanishAction = "EX_Vanish"
StealthClient.PadAction = "EX_StealthPad"
StealthClient.CrouchKey = Enum.KeyCode.LeftControl
StealthClient.VanishKey = Enum.KeyCode.T

local started = false

function StealthClient.start()
	if started then
		return
	end
	started = true
	local player = Players.LocalPlayer

	local function alive(): boolean
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		return humanoid ~= nil and humanoid.Health > 0
	end
	local function vanishLeft(): number
		local at = player:GetAttribute("VanishReadyAt")
		return if type(at) == "number" then math.max(0, at - workspace:GetServerTimeNow()) else 0
	end
	local function toggleCrouch()
		if not alive() then
			return
		end
		Net.get("Crouch"):FireServer(player:GetAttribute("Crouching") ~= true)
	end
	local function vanish()
		if not alive() or vanishLeft() > 0 then
			return
		end
		Net.get("Vanish"):FireServer()
	end
	local function rbHeld(): boolean
		return UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonR1)
	end

	-- Controller: hold RB, then LS (crouch) or Y (vanish). Above Run (LS) and Bag (Y), below
	-- Nav's back button, like the skill layer.
	ContextActionService:BindActionAtPriority(
		StealthClient.PadAction,
		function(_name: string, inputState: Enum.UserInputState, input: InputObject)
			if Nav.active() or not rbHeld() then
				return Enum.ContextActionResult.Pass
			end
			if inputState == Enum.UserInputState.Begin then
				if input.KeyCode == Enum.KeyCode.ButtonL3 then
					toggleCrouch()
				elseif input.KeyCode == Enum.KeyCode.ButtonY then
					vanish()
				end
			end
			return Enum.ContextActionResult.Sink
		end,
		false,
		Enum.ContextActionPriority.High.Value + 50,
		Enum.KeyCode.ButtonL3,
		Enum.KeyCode.ButtonY
	)

	-- Keyboard keys and touch buttons.
	local function bind(action: string, key: Enum.KeyCode, title: string, fn: () -> ())
		ContextActionService:BindActionAtPriority(action, function(_name: string, inputState: Enum.UserInputState)
			if Nav.active() then
				return Enum.ContextActionResult.Pass
			end
			if inputState == Enum.UserInputState.Begin then
				fn()
			end
			return Enum.ContextActionResult.Sink
		end, true, Enum.ContextActionPriority.Medium.Value, key)
		ContextActionService:SetTitle(action, title)
	end
	bind(StealthClient.CrouchAction, StealthClient.CrouchKey, "Crouch", toggleCrouch)
	bind(StealthClient.VanishAction, StealthClient.VanishKey, "Vanish", vanish)
	MobileControls.manage({ StealthClient.CrouchAction, StealthClient.VanishAction })

	-- A small status line above the class bar: words first, so it never relies on colour.
	local gui = Ui.make("ScreenGui", {
		Name = "EX_Stealth",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local status = Ui.label(gui, "", UDim2.fromOffset(240, 20), {
		Name = "StealthStatus",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -68),
		BackgroundTransparency = 0.35,
		BackgroundColor3 = Ui.Colors.Panel,
		Visible = false,
	})
	Ui.corner(status, 6)
	local function keyHint(padKey: string, key: Enum.KeyCode): string
		if Device.isGamepad() then
			return `{Device.glyph("ButtonR1")}+{Device.glyph(padKey)} `
		elseif not Device.isTouch() then
			return key.Name .. " "
		end
		return ""
	end
	task.spawn(function()
		while gui.Parent do
			local crouching = player:GetAttribute("Crouching") == true
			local vanished = player:GetAttribute("Vanished") == true
			local left = vanishLeft()
			-- shown once stealth is in use: crouched, vanished or on cooldown
			local show = alive() and not Nav.active() and (crouching or vanished or left > 0)
			status.Visible = show
			if show then
				local first = if vanished then "VANISHED" elseif crouching then "Crouched" else "Standing"
				local second = if left > 0
					then `Vanish {math.ceil(left)}`
					else `{keyHint("ButtonY", StealthClient.VanishKey)}Vanish ready`
				status.Text = `{first} · {second}`
				status.TextColor3 = if vanished or crouching then Ui.Colors.Accent else Ui.Colors.Text
			end
			task.wait(0.2)
		end
	end)
end

return StealthClient
