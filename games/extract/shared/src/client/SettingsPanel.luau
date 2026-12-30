--!strict
-- Settings: touch button size, HUD size, left-handed buttons, vibration, controller button
-- hints, brightness (a client exposure offset, -0.3 to +0.6 stops), and (hub) restart the tutorial. Saved in the profile through SaveSettings;
-- applied live. Opens from the gear button or the Y menu (the hub menu, or the raid bag);
-- it has no controller key of its own (OT-151). Gamepad navigable (modal, B closes and saves).
local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local Settings = require(Shared:WaitForChild("Settings"))
local Strings = require(Shared:WaitForChild("Strings"))

local Device = require(script.Parent.Device)
local Nav = require(script.Parent.Nav)
local Ui = require(script.Parent.Ui)

local SettingsPanel = {}

export type Api = { toggle: () -> (), isOpen: () -> boolean }

-- Adds a gear button (top right, under the top bar) that opens the panel.
function SettingsPanel.mount(gui: GuiObject, inHub: boolean): Api
	Strings.setLocale(Strings.localeFor(LocalizationService.RobloxLocaleId))
	local height = if inHub then 422 else 366
	local panel = Ui.panel(gui, UDim2.fromOffset(340, height), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	panel.Visible = false
	panel.ZIndex = 20
	Ui.label(panel, Strings.get("settings.title"), UDim2.new(1, -52, 0, 32), { Font = Enum.Font.GothamBold })
	local draft = table.clone(Device.settings)

	local function hideAndSave()
		panel.Visible = false
		Device.save(draft)
	end
	local function close()
		Nav.close("settings")
		hideAndSave()
	end
	Ui.button(panel, Strings.get("settings.close"), UDim2.fromOffset(44, 44), close).Position = UDim2.new(1, -44, 0, -6)

	-- a scrolling list, so the panel can shrink to the title-safe area (small TV, big HUD
	-- scale) without cutting rows off
	local rows = Ui.make("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -44),
		Position = UDim2.fromOffset(0, 44),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		Selectable = false,
		Parent = panel,
	})
	Ui.make("UISizeConstraint", { MaxSize = Vector2.new(340, height), Parent = panel })
	local function fit()
		local w, h = Device.screen()
		local s = math.max(0.1, Device.hudScale)
		local m = Device.margin()
		panel.Size =
			UDim2.fromOffset(math.min(340, w * (1 - 2 * m) / s - 16), math.min(height, h * (1 - 2 * m) / s - 16))
	end
	fit()
	Device.onChange(fit)
	Ui.make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = rows })

	local refreshers: { () -> () } = {}
	local function refresh()
		for _, fn in refreshers do
			fn()
		end
	end

	local function row(order: number): Frame
		return Ui.make(
			"Frame",
			{ Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, LayoutOrder = order, Parent = rows }
		)
	end

	local function stepper(order: number, text: string, key: string)
		local r = row(order)
		local label = Ui.label(r, "", UDim2.fromScale(0.52, 1), { TextXAlignment = Enum.TextXAlignment.Left })
		local lim = Settings.Limits[key]
		Ui.button(r, Strings.get("settings.decrease"), UDim2.new(0.22, -4, 1, 0), function()
			draft[key] = math.max(lim[1], draft[key] - 0.1)
			draft = Settings.sanitize(draft)
			Device.preview(draft) -- live preview; saved on close
			refresh()
		end).Position =
			UDim2.fromScale(0.54, 0)
		Ui.button(r, Strings.get("settings.increase"), UDim2.new(0.22, -4, 1, 0), function()
			draft[key] = math.min(lim[2], draft[key] + 0.1)
			draft = Settings.sanitize(draft)
			Device.preview(draft)
			refresh()
		end).Position =
			UDim2.fromScale(0.78, 0)
		table.insert(refreshers, function()
			label.Text =
				Strings.get("settings.scale_value", { name = text, percent = math.floor(draft[key] * 100 + 0.5) })
		end)
	end

	local function toggle(order: number, text: string, key: string)
		local r = row(order)
		Ui.label(r, text, UDim2.fromScale(0.52, 1), { TextXAlignment = Enum.TextXAlignment.Left })
		local b, setState = Ui.toggle(r, draft[key] == true, function(value)
			draft[key] = value
			Device.preview(draft)
			refresh()
		end)
		b.Position = UDim2.fromScale(1, 0.5)
		b.AnchorPoint = Vector2.new(1, 0.5)
		table.insert(refreshers, function()
			setState(draft[key] == true)
		end)
	end

	-- Brightness: same - / + stepper pattern (touch, mouse and gamepad focus + A), shown in
	-- stops with a sign, e.g. "Brightness +0.3". 0 is the map's own lighting.
	local function brightnessRow(order: number)
		local r = row(order)
		local label = Ui.label(r, "", UDim2.fromScale(0.52, 1), { TextXAlignment = Enum.TextXAlignment.Left })
		local lim = Settings.Limits.brightness
		local function nudge(delta: number)
			draft.brightness = math.clamp(draft.brightness + delta, lim[1], lim[2])
			draft = Settings.sanitize(draft)
			Device.preview(draft) -- live preview; saved on close
			refresh()
		end
		Ui.button(r, Strings.get("settings.decrease"), UDim2.new(0.22, -4, 1, 0), function()
			nudge(-Settings.BrightnessStep)
		end).Position =
			UDim2.fromScale(0.54, 0)
		Ui.button(r, Strings.get("settings.increase"), UDim2.new(0.22, -4, 1, 0), function()
			nudge(Settings.BrightnessStep)
		end).Position =
			UDim2.fromScale(0.78, 0)
		table.insert(refreshers, function()
			label.Text = Strings.get("settings.brightness_value", {
				name = Strings.get("settings.brightness"),
				value = Settings.brightnessText(draft.brightness),
			})
		end)
	end

	stepper(1, Strings.get("settings.button_scale"), "buttonScale")
	stepper(2, Strings.get("settings.hud_scale"), "hudScale")
	brightnessRow(3)
	toggle(4, Strings.get("settings.left_handed"), "leftHanded")
	toggle(5, Strings.get("settings.haptics"), "haptics")
	toggle(6, Strings.get("settings.show_hints"), "showHints")
	toggle(7, Strings.get("settings.subtitles"), "subtitles") -- OT-158
	toggle(8, Strings.get("settings.colorblind_markers"), "colorblindMarkers") -- OT-158

	local popupRow = row(9)
	Ui.label(
		popupRow,
		Strings.get("settings.popups"),
		UDim2.fromScale(0.52, 1),
		{ TextXAlignment = Enum.TextXAlignment.Left }
	)
	local nextMode = { Full = "Reduced", Reduced = "Off", Off = "Full" }
	local modeLabels = {
		Full = Strings.get("settings.popups_full"),
		Reduced = Strings.get("settings.popups_reduced"),
		Off = Strings.get("settings.popups_off"),
	}
	local popupButton = Ui.button(popupRow, "", UDim2.new(0.46, -8, 1, 0), function()
		draft.popups = nextMode[draft.popups]
		Device.preview(draft)
		refresh()
	end)
	popupButton.Position = UDim2.fromScale(0.54, 0)
	table.insert(refreshers, function()
		popupButton.Text = modeLabels[draft.popups]
	end)

	if inHub then
		local r = row(10)
		Ui.button(r, Strings.get("settings.restart_tutorial"), UDim2.fromScale(1, 1), function()
			Net.get("TutorialAction"):FireServer("restart")
			close()
		end)
	end

	local function open()
		draft = table.clone(Device.settings)
		refresh()
		panel.Visible = true
		Nav.open("settings", {
			root = panel,
			first = function()
				return Nav.first(rows)
			end,
			onClose = hideAndSave,
			trap = true,
		})
	end

	local function toggleOpen()
		if panel.Visible then
			close()
		else
			open()
		end
	end

	local gear = Ui.button(gui, Strings.get("settings.open"), UDim2.fromOffset(44, 44), toggleOpen)
	gear.Name = "SettingsButton"
	gear.Position = UDim2.new(1, -8, 0, 8)
	gear.AnchorPoint = Vector2.new(1, 0)
	refresh()
	return {
		toggle = toggleOpen,
		isOpen = function()
			return panel.Visible
		end,
	}
end

return SettingsPanel
