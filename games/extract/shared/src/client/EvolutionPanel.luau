--!strict
-- Client presentation for the Convergence. The server owns every state change.
local EvolutionPanel = {}

type Api = { open: (any?) -> (), update: (any) -> (), close: () -> () }

function EvolutionPanel.soloNotice(ready: boolean, ritualOpen: boolean, inside: boolean, players: number): string?
	if ready and ritualOpen and inside and players == 1 then
		return "You can finish the ritual alone. It takes longer solo."
	end
	return nil
end

function EvolutionPanel.mount(gui: Instance): Api
	local ReplicatedStorage = game:GetService("ReplicatedStorage")

	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local InputMode = require(Shared:WaitForChild("InputMode"))
	local Net = require(Shared:WaitForChild("Net"))
	local SafeArea = require(Shared:WaitForChild("SafeArea"))
	local Strings = require(Shared:WaitForChild("Strings"))
	local UiTheme = require(Shared:WaitForChild("UiTheme"))

	local Device = require(script.Parent:WaitForChild("Device"))
	local Nav = require(script.Parent:WaitForChild("Nav"))
	local Ui = require(script.Parent:WaitForChild("Ui"))

	local function text(key: string, args: { [string]: any }?): string
		return Strings.get("hub.evolution." .. key, args)
	end

	local panel = Ui.panel(gui, UDim2.fromOffset(420, 420), UDim2.new(1, -8, 0.5, 0), Vector2.new(1, 0.5))
	panel.Visible = false
	Ui.label(panel, text("title"), UDim2.new(1, -42, 0, 30), {
		Font = Enum.Font.GothamBold,
		Scale = UiTheme.Type.Title,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local close = Ui.button(panel, text("close"), UDim2.fromOffset(UiTheme.Touch, UiTheme.Touch), function() end)
	close.Position = UDim2.new(1, -UiTheme.Touch, 0, -8)
	local list = Ui.list(panel, UDim2.new(1, 0, 1, -42))
	list.Position = UDim2.fromOffset(0, 38)
	local state: any = nil
	local confirming = false
	local attributes: { [string]: any } = {}

	Ui.make("UISizeConstraint", { MaxSize = Vector2.new(440, 460), Parent = panel })
	local function place()
		local w, h = Device.screen()
		local scale = math.max(0.1, Device.hudScale)
		if Device.mode == "touch" then
			local rect =
				InputMode.panelRect({}, w, h, Device.mode, Device.settings.buttonScale, Device.settings.leftHanded)
			local width = math.clamp(rect.w / scale, 300, 440)
			panel.Size = UDim2.fromOffset(width, math.min(460, h / scale - 16))
			panel.AnchorPoint = Vector2.new(0, 0.5)
			panel.Position = UDim2.new(0, rect.x / scale + (rect.w / scale - width) / 2, 0.5, 0)
		else
			-- same dock as the hub panels: inside the title-safe area, clear of the gear
			-- button and the controller hints
			local hints = Device.mode == "gamepad" and Device.settings.showHints
			local rect = SafeArea.dockRight(
				Device.safeArea(),
				420 * scale,
				460 * scale,
				440 * scale,
				460 * scale,
				SafeArea.TopReserve * scale,
				if hints then SafeArea.HintReserve * scale else 0
			)
			local r = Device.toSafeFrame(rect)
			panel.Size = UDim2.fromOffset(r.w, r.h)
			panel.AnchorPoint = Vector2.new(0, 0)
			panel.Position = UDim2.fromOffset(r.x, r.y)
		end
	end
	place()
	Device.onChange(place)

	local function line(value: string, color: Color3?): TextLabel
		return Ui.label(list, value, UDim2.new(1, -8, 0, 30), {
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = color or Ui.Colors.Text,
			TextWrapped = true,
		})
	end

	local function progressBar(value: number)
		local track = Ui.make("Frame", {
			Size = UDim2.new(1, -8, 0, 8),
			BackgroundColor3 = Ui.Colors.Surface,
			BorderSizePixel = 0,
			Parent = list,
		})
		Ui.corner(track, 4)
		local fill = Ui.make("Frame", {
			Size = UDim2.fromScale(math.clamp(value, 0, 1), 1),
			BackgroundColor3 = Ui.Colors.Accent,
			BorderSizePixel = 0,
			Parent = track,
		})
		Ui.corner(fill, 4)
	end

	local root = workspace:WaitForChild("HubWorld")
	local viewer = game:GetService("Players").LocalPlayer
	local notice: TextLabel? = nil

	local function updateNotice()
		local label = notice
		if not label or not panel.Visible then
			return
		end
		-- RitualPlayers is shared. Match Zones.contains so the lone charger is the viewer.
		local beacon = root:FindFirstChild("Beacon")
		local ring = beacon and beacon:FindFirstChild("RitualRing")
		local character = viewer.Character
		local part = character and character:FindFirstChild("HumanoidRootPart")
		local inside = false
		if ring and ring:IsA("BasePart") and part and part:IsA("BasePart") then
			local pos = ring.CFrame:PointToObjectSpace(part.Position)
			local half = ring.Size / 2
			inside = math.abs(pos.X) <= half.X and math.abs(pos.Y) <= half.Y + 3 and math.abs(pos.Z) <= half.Z
		end
		local message = EvolutionPanel.soloNotice(
			state.ready == true,
			state.ritualOpen == true,
			inside,
			attributes.RitualPlayers or 0
		)
		label.Text = message or ""
		label.Visible = message ~= nil
	end

	local render: () -> ()
	render = function()
		notice = nil
		Ui.clear(list)
		if not state then
			line(text("loading"), Ui.Colors.Dim)
			return
		end
		local fronts = state.three_fronts or { progress = 0, total = 0 }
		local hold = state.hold_the_line or { progress = 0, total = 0 }
		local tribute = state.tribute or { coinsHave = 0, coinsNeeded = 0, itemsHave = 0, itemsNeeded = 0 }
		line(text("chapter_fronts", { progress = fronts.progress, total = fronts.total }), Ui.Colors.Text)
		progressBar(if fronts.total > 0 then fronts.progress / fronts.total else 0)
		line(text("chapter_hold", { progress = hold.progress, total = hold.total }), Ui.Colors.Text)
		progressBar(if hold.total > 0 then hold.progress / hold.total else 0)
		line(
			text("chapter_tribute", {
				coins = tribute.coinsNeeded,
				coinsHave = tribute.coinsHave,
				items = tribute.itemsNeeded,
				itemsHave = tribute.itemsHave,
			}),
			Ui.Colors.Text
		)
		progressBar(
			math.min(
				if tribute.coinsNeeded > 0 then tribute.coinsHave / tribute.coinsNeeded else 1,
				if tribute.itemsNeeded > 0 then tribute.itemsHave / tribute.itemsNeeded else 1
			)
		)
		if state.state == "locked" then
			local ready = state.ready == true
			line(text("start_reason", { missing = state.missing or text("none") }), Ui.Colors.Dim)
			local start = Ui.button(list, text("start"), UDim2.new(1, -8, 0, UiTheme.Touch), function()
				Net.get("EvolutionAction"):FireServer("start")
			end)
			start.Active = ready
			start.AutoButtonColor = ready
			if not ready then
				start.BackgroundColor3 = Ui.Colors.Surface
			end
		elseif state.state == "active" and not tribute.done then
			if confirming then
				line(
					text("tribute_confirm", { coins = tribute.coinsNeeded, items = tribute.itemsNeeded }),
					Ui.Colors.Warn
				)
				Ui.button(list, text("confirm"), UDim2.new(1, -8, 0, UiTheme.Touch), function()
					Net.get("EvolutionAction"):FireServer("tribute")
					confirming = false
				end)
				Ui.button(list, text("cancel"), UDim2.new(1, -8, 0, UiTheme.Touch), function()
					confirming = false
					render()
				end)
			else
				Ui.button(list, text("tribute"), UDim2.new(1, -8, 0, UiTheme.Touch), function()
					confirming = true
					render()
				end)
			end
		end
		local progress = attributes.RitualProgress or 0
		if state.ritualOpen then
			line(text("ritual", { players = attributes.RitualPlayers or 0 }), Ui.Colors.Accent)
			progressBar(progress)
			local label = line("", Ui.Colors.Accent)
			label.Size = UDim2.new(1, -8, 0, 52)
			label.Visible = false
			notice = label
			updateNotice()
		end
		if state.state == "done" then
			line(text("complete"), Ui.Colors.Accent)
		end
		Nav.rebuild(list, function() end)
	end

	local function show(visible: boolean)
		panel.Visible = visible
		updateNotice()
		if visible then
			Nav.open("convergence", {
				root = panel,
				first = function()
					return Nav.first(list)
				end,
				onClose = function()
					panel.Visible = false
				end,
				hints = { "select", "back" },
				trap = true,
			})
		else
			Nav.close("convergence")
		end
	end
	close.Activated:Connect(function()
		show(false)
	end)

	-- Players can trade places without changing the replicated count.
	local elapsed = 0
	local heartbeat = game:GetService("RunService").Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= 0.25 then
			elapsed = 0
			updateNotice()
		end
	end)
	panel.Destroying:Connect(function()
		heartbeat:Disconnect()
	end)
	for _, name in { "RitualProgress", "RitualPlayers", "RitualState", "RitualSurge" } do
		attributes[name] = root:GetAttribute(name)
		root:GetAttributeChangedSignal(name):Connect(function()
			attributes[name] = root:GetAttribute(name)
			if panel.Visible then
				render()
			end
		end)
	end

	return {
		open = function(nextState: any?)
			if nextState then
				state = nextState
			end
			confirming = false
			render()
			show(true)
		end,
		update = function(nextState: any)
			state = nextState
			if panel.Visible then
				render()
			end
		end,
		close = function()
			show(false)
		end,
	}
end

return EvolutionPanel
