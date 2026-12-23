--!strict
-- Client device state shared by the hub and raid HUDs: the input mode (touch, keyboard,
-- gamepad; from UserInputService.PreferredInput and LastInputType), the saved settings
-- (from the server), HUD scaling with safe-area insets (a TV-safe margin on consoles),
-- controller button glyphs, and optional haptics (phone vibration or controller rumble).
-- Decisions are pure in shared/InputMode.luau, Controls.luau, Settings.luau (tested offline).
local GuiService = game:GetService("GuiService")
local HapticService = game:GetService("HapticService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Controls = require(Shared:WaitForChild("Controls"))
local InputMode = require(Shared:WaitForChild("InputMode"))
local Net = require(Shared:WaitForChild("Net"))
local SafeArea = require(Shared:WaitForChild("SafeArea"))
local Settings = require(Shared:WaitForChild("Settings"))

local Ui = require(script.Parent.Ui)

local Device = {}

-- Consoles (and TV mode) report a 10-foot interface.
Device.tenFoot = GuiService:IsTenFootInterface()
Device.mode = InputMode.initial(
	UserInputService.TouchEnabled,
	UserInputService.KeyboardEnabled,
	UserInputService.GamepadEnabled,
	Device.tenFoot
)
Device.settings = Settings.default()
-- UIScale of the HUD (set by applyScale); AbsoluteSize / hudScale gives HUD units.
Device.hudScale = 1
-- Never UserInputService:GetPlatform(): it is RobloxScript-only and throws in game
-- scripts, which took down every module that requires Device (the whole HUD).
Device.style = Controls.styleFromButtonA((function(): string?
	local ok, name = pcall(function()
		return UserInputService:GetStringForKeyCode(Enum.KeyCode.ButtonA)
	end)
	return if ok and type(name) == "string" then name else nil
end)())

local listeners: { () -> () } = {}
local started = false

local function notify()
	for _, fn in listeners do
		task.spawn(fn)
	end
end

local function setMode(mode: InputMode.Mode)
	if mode ~= Device.mode then
		Device.mode = mode
		notify()
	end
end

-- fn() runs whenever the mode, the settings or the screen size changes.
function Device.onChange(fn: () -> ())
	table.insert(listeners, fn)
end

function Device.isTouch(): boolean
	return InputMode.showTouchButtons(Device.mode)
end

function Device.isGamepad(): boolean
	return Device.mode == "gamepad"
end

-- Text for a controller button (Xbox or PlayStation naming).
function Device.glyph(keyName: string): string
	return Controls.glyph(keyName, Device.style)
end

-- Roblox's own icon for a controller button, or nil (the caller falls back to text).
function Device.glyphImage(keyName: string): string?
	local ok, image = pcall(function()
		return UserInputService:GetImageForKeyCode((Enum.KeyCode :: any)[keyName])
	end)
	if ok and type(image) == "string" and image ~= "" then
		return image
	end
	return nil
end

-- Screen size below the Roblox top bar, and the top bar height.
function Device.screen(): (number, number, number)
	local camera = workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1000, 600)
	local inset = GuiService:GetGuiInset()
	return size.X, size.Y - inset.Y, inset.Y
end

-- Title-safe margin (fraction of the screen per side) for the current device and input.
function Device.margin(): number
	return InputMode.safeMarginFor(Device.tenFoot, Device.mode)
end

-- The title-safe rectangle in screen pixels below the top bar (same coordinates as
-- Device.screen()), and the conversion of a rect in those pixels to HUD units inside the
-- safe frame that Device.applyScale returns (its origin is the safe area's corner).
function Device.safeArea(): SafeArea.Rect
	local w, h = Device.screen()
	return SafeArea.area(w, h, Device.margin())
end

function Device.toSafeFrame(rect: SafeArea.Rect): SafeArea.Rect
	local w, h = Device.screen()
	local m = Device.margin()
	local s = math.max(0.1, Device.hudScale)
	return { x = (rect.x - w * m) / s, y = (rect.y - h * m) / s, w = rect.w / s, h = rect.h / s }
end

-- Applies settings locally without saving (live preview in the settings panel).
function Device.preview(s: any)
	Device.settings = Settings.sanitize(s)
	notify()
end

function Device.save(s: any)
	local clean = Settings.sanitize(s)
	Device.settings = clean
	notify()
	Net.get("SaveSettings"):FireServer(clean)
end

-- Sets up a ScreenGui for the HUD and returns two frames to build in:
--   root: the whole screen (full-screen overlays, dimmers, the red chase edge)
--   safe: the same, minus the TV-safe margin on consoles (everything else)
-- Both are scaled for the screen and the player's HUD size. The scale lives on `root`,
-- which is made 1/scale bigger first, so UDim2 scale positions still reach the screen
-- edges (a UIScale placed straight in a ScreenGui would shrink everything toward the corner).
function Device.applyScale(gui: ScreenGui): (Frame, Frame)
	gui.IgnoreGuiInset = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	local root = Ui.make("Frame", {
		Name = "Root",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Parent = gui,
	})
	local scale = Ui.make("UIScale", { Parent = root })
	local safe = Ui.make("Frame", {
		Name = "Safe",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Parent = root,
	})
	local m = Device.margin()
	local padding = Ui.make("UIPadding", {
		PaddingLeft = UDim.new(m, 0),
		PaddingRight = UDim.new(m, 0),
		PaddingTop = UDim.new(m, 0),
		PaddingBottom = UDim.new(m, 0),
		Parent = safe,
	})
	local function update()
		local margin = Device.margin() -- follows the input: a pad on a TV-connected PC too
		padding.PaddingLeft, padding.PaddingRight = UDim.new(margin, 0), UDim.new(margin, 0)
		padding.PaddingTop, padding.PaddingBottom = UDim.new(margin, 0), UDim.new(margin, 0)
		local w, h = Device.screen()
		local s = InputMode.hudScale(w, h, Device.settings.hudScale, Device.tenFoot)
		scale.Scale = s
		Device.hudScale = s
		root.Size = UDim2.fromScale(1 / s, 1 / s)
	end
	update()
	Device.onChange(update)
	return root, safe
end

-- A short vibration: the controller rumbles while a gamepad is in use, the phone buzzes
-- on touch; silently nothing where unsupported or when the player turned it off.
function Device.pulse(strength: number, seconds: number)
	if not Device.settings.haptics then
		return
	end
	local inputType = if Device.mode == "gamepad"
		then Enum.UserInputType.Gamepad1
		elseif Device.mode == "touch" then Enum.UserInputType.Touch
		else nil
	if not inputType then
		return
	end
	local motors = { Enum.VibrationMotor.Large }
	if inputType == Enum.UserInputType.Gamepad1 then
		table.insert(motors, Enum.VibrationMotor.Small)
	end
	local active: { Enum.VibrationMotor } = {}
	for _, motor in motors do
		local ok, supported = pcall(function()
			return HapticService:IsVibrationSupported(inputType) and HapticService:IsMotorSupported(inputType, motor)
		end)
		if ok and supported then
			table.insert(active, motor)
			pcall(function()
				HapticService:SetMotor(inputType, motor, strength)
			end)
		end
	end
	if #active > 0 then
		task.delay(seconds, function()
			for _, motor in active do
				pcall(function()
					HapticService:SetMotor(inputType, motor, 0)
				end)
			end
		end)
	end
end

function Device.start()
	if started then
		return
	end
	started = true
	Ui.MinText = InputMode.minText(Device.tenFoot)
	if Device.tenFoot then
		-- Roblox console guidelines: no chat window on consoles.
		pcall(function()
			TextChatService.ChatWindowConfiguration.Enabled = false
			TextChatService.ChatInputBarConfiguration.Enabled = false
		end)
	end
	local ok, preferred = pcall(function()
		return UserInputService.PreferredInput
	end)
	if ok and preferred then
		setMode(InputMode.fromPreferred(preferred.Name) or Device.mode)
	end
	pcall(function()
		UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
			local mode = InputMode.fromPreferred(UserInputService.PreferredInput.Name)
			if mode then
				setMode(mode)
			end
		end)
	end)
	UserInputService.LastInputTypeChanged:Connect(function(inputType: Enum.UserInputType)
		setMode(InputMode.fromInputType(inputType.Name, Device.mode))
	end)
	Net.get("Settings").OnClientEvent:Connect(function(s: any)
		Device.settings = Settings.sanitize(s)
		notify()
	end)
	local function watchCamera(camera: Camera?)
		if camera then
			camera:GetPropertyChangedSignal("ViewportSize"):Connect(notify)
		end
	end
	watchCamera(workspace.CurrentCamera)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		watchCamera(workspace.CurrentCamera)
		notify()
	end)
end

return Device
