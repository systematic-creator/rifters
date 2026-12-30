--!strict
-- Raid HUD: timer, backpack, battery, stamina, weapon, extract countdown, chase warning,
-- messages, result screen, chase music and UI sounds.
-- Controls (keyboard / controller / touch button); the controller map is shared/Controls.luau:
--   F / LB / Light = flashlight, Shift / L3 or LT (hold) / Run = sprint (D58 plans to move
--   the flashlight to L3 and leave LT alone as Run; that change is not made yet),
--   E / RT / Hit = swing, prompt key / X (native prompt) / Use = interact,
--   G / RS (click) / Drop = drop the selected item, B / Y / Bag = show or hide the backpack,
--   V / D-pad Down / View = camera (third person by default, first person on toggle,
--   OT-278; wheel fully in / out does the same on PC). B = close a panel. Settings: the gear in the backpack header (or the gear button), not a
--   D-pad key (OT-151). Start and Select are never bound (Roblox menu).
--   Xbox: Nav turns GuiNavigation off during gameplay so the D-pad is not stolen by UI
--   selection (owner playtest: flashlight did nothing until that was fixed).
-- Touch buttons are placed by MobileControls (thumb-sized, clear of jump and the stick)
-- and only show while the player is on touch. Controller hints: Hints.luau. Panels: Nav.luau.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local ItemDb = require(Shared:WaitForChild("ItemDb"))
local Net = require(Shared:WaitForChild("Net"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Strings = require(Shared:WaitForChild("Strings"))
local TouchIcons = require(Shared:WaitForChild("TouchIcons"))

local Controls = require(Shared:WaitForChild("Controls"))
local GridLayout = require(Shared:WaitForChild("GridLayout"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local WeaponAffix = require(Shared:WaitForChild("WeaponAffix"))
local Weapons = require(Shared:WaitForChild("Weapons"))
local FlashlightInput = require(Shared:WaitForChild("FlashlightInput"))
local InputMode = require(Shared:WaitForChild("InputMode"))
local LevelDisplay = require(Shared:WaitForChild("LevelDisplay"))

local Device = require(script.Parent.Device)
local Guide = require(script.Parent.Guide)
local Hints = require(script.Parent.Hints)
local InventoryGrid = require(script.Parent.InventoryGrid)
local MobileControls = require(script.Parent.MobileControls)
local Nav = require(script.Parent.Nav)
local RiftFx = require(script.Parent.RiftFx)
local SettingsPanel = require(script.Parent.SettingsPanel)
local Ui = require(script.Parent.Ui)

local RaidHud = {}

-- The touch buttons MobileControls places; the backpack grid is kept clear of them.
-- EX_Camera (OT-278) is last: it gets the staircase cell furthest from the thumb.
local TOUCH_NAMES = { "EX_Swing", "EX_Sprint", "EX_Flashlight", "EX_Interact", "EX_Drop", "EX_Bag", "EX_Camera" }

-- Client-only sound (only this player hears it).
local function localSound(name: string): Sound?
	local def = Sounds[name]
	if not def or not def.id then
		return nil
	end
	local snd = Instance.new("Sound")
	snd.Name = name
	snd.SoundId = "rbxassetid://" .. tostring(def.id)
	snd.Volume = def.volume
	snd.Parent = SoundService
	return snd
end

local function readable(label: TextLabel, min: number)
	Ui.minText(label, min)
end

function RaidHud.start()
	require(script.Parent.PlayerSteps).start()
	require(script.Parent.KillerTells).start()
	require(script.Parent.EnemyAttackAnim).startMobs()
	local player = Players.LocalPlayer
	Device.start()
	Nav.start()
	-- OT-278: raid camera toggle (third person by default, first person on toggle;
	-- the hub never starts this). Guarded so a failure can never take the HUD down.
	local cameraOk, cameraErr = pcall(function()
		require(script.Parent.CameraMode).start()
	end)
	if not cameraOk then
		warn(`[EX] camera mode failed: {cameraErr}`)
	end
	local screen = Ui.make("ScreenGui", {
		Name = "RaidHud",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		Parent = player:WaitForChild("PlayerGui"),
	})
	-- root = whole screen (overlays), gui = inside the TV-safe margin (the HUD itself)
	local root, gui = Device.applyScale(screen)

	-- Lay out the content and CAS buttons in the same inset-relative screen coordinates.
	local function hudRects(): InputMode.RaidHudRects
		local w, h = Device.screen()
		return InputMode.raidHudRects(
			TOUCH_NAMES,
			w,
			h,
			Device.mode,
			Device.settings.buttonScale,
			Device.settings.leftHanded,
			Device.hudScale,
			Device.margin()
		)
	end

	local function applyRect(frame: GuiObject, rect: InputMode.Rect, fullScreen: boolean?)
		local w, h = Device.screen()
		local margin = if fullScreen then 0 else Device.margin()
		local scale = math.max(0.1, Device.hudScale)
		frame.Position = UDim2.fromOffset((rect.x - w * margin) / scale, (rect.y - h * margin) / scale)
		frame.Size = UDim2.fromOffset(rect.w / scale, rect.h / scale)
	end

	-- The map name only joins the timer pill for the initial five seconds.
	local top = Ui.make("Frame", {
		BackgroundTransparency = 1,
		Parent = gui,
	})
	local timerLabel = Ui.chip(top, "--:--", UDim2.fromScale(0.58, 1), {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
	}, "timer")
	readable(timerLabel, 18)
	local mapLabel = Ui.label(top, "", UDim2.new(0.4, -6, 1, 0), {
		Position = UDim2.new(0.6, 6, 0, 0),
		TextColor3 = Ui.Colors.Dim,
		Scale = UiTheme.Type.Caption,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	mapLabel.Visible = false
	local mapIntroEnds = 0
	local lastMap: string? = nil

	-- Backpack: a slot grid. On keyboard it is a narrow panel at the right; on touch and
	-- gamepad it opens with the Bag button inside InputMode.panelRect, the free band between
	-- the move stick and the touch buttons, so it never lies under a thumb or an action button.
	local bag = Ui.panel(gui, UDim2.fromOffset(340, 240), UDim2.fromOffset(0, 8))
	local bagHeader = Ui.make("Frame", {
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundTransparency = 1,
		Parent = bag,
	})
	-- three chips, then the Settings gear (OT-151) in the last 28 px of the header
	local function bagChip(index: number, text: string, icon: string): TextLabel
		return Ui.chip(bagHeader, text, UDim2.new(1 / 3, -14, 1, 0), {
			Position = UDim2.new((index - 1) / 3, 2 - (index - 1) * 10, 0, 0),
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, icon)
	end
	local bagWeight = bagChip(1, "0 kg", "weight")
	local bagSlotsLabel = bagChip(2, "0/8", "slots")
	local bagValue = bagChip(3, "0C", "coin")
	local selected: string? = nil
	local openItem: (string) -> ()
	local bagGrid = InventoryGrid.new(bag, {
		name = "BagGrid",
		minCells = 8,
		onSelect = function(id: string)
			openItem(id)
		end,
	})
	bagGrid.frame.Position = UDim2.fromOffset(0, 28)
	bagGrid.frame.Size = UDim2.new(1, 0, 1, -28)
	local bagOpen: boolean? = nil -- nil = follow the input mode
	local lastMode = Device.mode
	local bagSlots = 8
	local function placeBag()
		local rect = hudRects().bag
		local scale = math.max(0.1, Device.hudScale)
		local width = rect.w / scale
		local slot = InventoryGrid.slotSize()
		local cols = GridLayout.columns(width - 22, slot, UiTheme.SlotGap)
		local rows = GridLayout.rows(bagSlots, cols)
		rect.h = math.min(rect.h, (22 + 8 + rows * (slot + UiTheme.SlotGap) + 22) * scale)
		applyRect(bag, rect)
	end
	local function updateBag()
		if bagOpen == nil then
			bag.Visible = not InputMode.compactBag(Device.mode)
		else
			bag.Visible = bagOpen
		end
		if bag.Visible then
			placeBag()
		end
	end
	updateBag()
	Device.onChange(function()
		if Device.mode ~= lastMode then
			lastMode = Device.mode
			bagOpen = nil -- a new input device gets its own default
		end
		updateBag()
	end)

	-- Weapon chip beside two icon meters. Their tracks are six UI pixels high.
	local meters = Ui.make("Frame", {
		BackgroundTransparency = 1,
		Parent = gui,
	})
	local weaponLabel = Ui.chip(meters, "", UDim2.new(0.46, -6, 0, 30), {
		Position = UDim2.new(0, 0, 0.5, -15),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	-- OT-072: the equipped instance's short name ("Keen Axe L12") in its rarity colour, from
	-- the attributes Melee publishes (no prefix attribute yet, so no prefix word here).
	local weaponKey = ""
	local function weaponChip(weapon: string?)
		local rarity, level = player:GetAttribute("WeaponRarity"), player:GetAttribute("WeaponLevel")
		local key = `{weapon}:{rarity}:{level}`
		if key == weaponKey then
			return
		end
		weaponKey = key
		if not weapon then
			weaponLabel.Text = ""
			return
		end
		local d = WeaponAffix.display({
			id = weapon,
			rarity = if type(rarity) == "string" then rarity else "common",
			level = if type(level) == "number" then level else 1,
			prefixes = {},
		}, ItemDb, Config.WeaponAffix, Weapons)
		weaponLabel.Text = d.short
		weaponLabel.TextColor3 = Ui.rgb(d.color)
	end
	local weaponImage = Ui.make("ImageLabel", {
		Size = UDim2.fromOffset(16, 16),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 13, 0.5, 0),
		BackgroundTransparency = 1,
		Image = TouchIcons.imageFor("EX_Swing") or "",
		Parent = weaponLabel,
	})
	local weaponPadding = weaponLabel:FindFirstChildOfClass("UIPadding")
	local function meter(icon: string, fallback: string, y: number, color: Color3): (TextLabel, Frame)
		local row = Ui.make("Frame", {
			Position = UDim2.new(0.46, 0, 0, y),
			Size = UDim2.new(0.54, 0, 0, 20),
			BackgroundTransparency = 1,
			Parent = meters,
		})
		local badge = Ui.make("Frame", {
			Size = UDim2.fromOffset(20, 20),
			BackgroundTransparency = 1,
			Parent = row,
		})
		local iconImage = Ui.icon(badge, icon, 16, color)
		local letter = Ui.label(badge, fallback, UDim2.fromScale(1, 1), { Scale = UiTheme.Type.Caption })
		if iconImage then
			local function updateIcon()
				letter.Visible = not iconImage.IsLoaded
			end
			iconImage:GetPropertyChangedSignal("IsLoaded"):Connect(updateIcon)
			updateIcon()
		end
		local value = Ui.label(row, "", UDim2.fromOffset(34, 20), {
			Position = UDim2.new(1, -34, 0, 0),
			Scale = UiTheme.Type.Caption,
			TextColor3 = Ui.Colors.Danger,
		})
		local track = Ui.make("Frame", {
			Position = UDim2.fromOffset(22, 7),
			Size = UDim2.new(1, -56, 0, 6),
			BackgroundColor3 = Ui.Colors.Surface,
			BorderSizePixel = 0,
			Parent = row,
		})
		Ui.corner(track, 3)
		local fill = Ui.make("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Parent = track,
		})
		Ui.corner(fill, 3)
		return value, fill
	end
	local battLabel, battFill = meter("battery", "L", 2, Ui.Colors.Warn)
	local stamLabel, stamFill = meter("stamina", "S", 26, Ui.Colors.Info)

	-- Chase warning: a big red banner and a pulsing red screen edge
	local vignette = Ui.make("Frame", {
		Size = UDim2.new(1, -28, 1, -28),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = root,
	})
	local stroke = Ui.make("UIStroke", {
		Color = Ui.Colors.Danger,
		Thickness = 14,
		Transparency = 0.3,
		Parent = vignette,
	})
	-- Chase, extraction hints and ordinary toasts share a single status line.
	local statusLine = Ui.label(gui, "", UDim2.fromOffset(360, 24), {
		Font = Enum.Font.GothamBold,
		TextScaled = false,
		TextSize = 18,
		TextStrokeTransparency = 0.3,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local chaseText, extractHint, toastText = "", "", ""
	local toastSerial = 0
	local function updateStatus()
		statusLine.Text = if chaseText ~= "" then chaseText elseif extractHint ~= "" then extractHint else toastText
		statusLine.TextColor3 = if chaseText ~= ""
			then Ui.Colors.Danger
			elseif extractHint ~= "" then Ui.Colors.Accent
			else Ui.Colors.Text
	end
	local function showMessage(text: string)
		toastSerial += 1
		local serial = toastSerial
		toastText = text
		updateStatus()
		task.delay(3, function()
			if toastSerial == serial then
				toastText = ""
				updateStatus()
			end
		end)
	end

	-- A tight 240 × 64 extract countdown; the place hint is on the status line.
	local extract = Ui.panel(gui, UDim2.fromOffset(240, 64), UDim2.fromOffset(0, 0))
	extract.Visible = false
	local extractCount = Ui.label(extract, "", UDim2.fromScale(1, 0.8), {
		Font = Enum.Font.GothamBlack,
		TextColor3 = Ui.Colors.Accent,
	})
	readable(extractCount, 22)
	local extractBar = Ui.make("Frame", {
		Size = UDim2.fromOffset(0, 6),
		Position = UDim2.new(0, 0, 1, -6),
		BackgroundColor3 = Ui.Colors.Accent,
		BorderSizePixel = 0,
		Parent = extract,
	})
	Ui.corner(extractBar, 3)

	-- Item detail popup (tap an item in the backpack)
	local items: { [string]: number } = {}
	local popup = Ui.panel(gui, UDim2.fromOffset(300, 190), UDim2.fromOffset(0, 0))
	popup.Visible = false
	popup.ZIndex = 15
	local popupTitle = Ui.label(popup, "", UDim2.new(1, -50, 0, 30), { Font = Enum.Font.GothamBold })
	local popupInfo =
		Ui.label(popup, "", UDim2.new(1, 0, 0, 44), { Position = UDim2.fromOffset(0, 34), TextColor3 = Ui.Colors.Dim })
	-- closing from a button: hide, and give the controller its row back
	local function closePopup()
		popup.Visible = false
		Nav.close("item_popup")
	end
	local popupClose = Ui.button(popup, "X", UDim2.fromOffset(44, 44), closePopup)
	popupClose.Position = UDim2.new(1, -44, 0, -6)
	local useBtn = Ui.button(popup, "Use", UDim2.new(1, 0, 0, 44), function()
		if selected then
			Net.get("UseItem"):FireServer(selected)
		end
		closePopup()
	end)
	useBtn.Position = UDim2.new(0, 0, 1, -94)
	local dropOne = Ui.button(popup, "Drop 1", UDim2.new(0.49, 0, 0, 44), function()
		if selected then
			Net.get("DropItem"):FireServer(selected, 1)
		end
		closePopup()
	end)
	dropOne.Position = UDim2.new(0, 0, 1, -44)
	local dropAll = Ui.button(popup, "Drop all", UDim2.new(0.49, 0, 0, 44), function()
		if selected and items[selected] then
			Net.get("DropItem"):FireServer(selected, items[selected])
		end
		closePopup()
	end)
	dropAll.Position = UDim2.new(1, 0, 1, -44)
	dropAll.AnchorPoint = Vector2.new(1, 0)

	openItem = function(id: string)
		local item = ItemDb.get(id)
		if not item then
			return
		end
		selected = id
		popupTitle.Text = `{item.name} x{items[id] or 0}`
		popupTitle.TextColor3 = Ui.rarityColor(ItemDb, item.rarity)
		popupInfo.Text = `{item.rarity} · {item.value}C each · {item.weight} kg`
		useBtn.Visible = item.use ~= nil
		useBtn.Text = if item.use == "equip"
			then (if player:GetAttribute("Weapon") == id then "Unequip" else "Equip")
			else "Use"
		popup.Visible = true
		bagGrid.set(items, { selected = selected })
		Nav.open("item_popup", {
			root = popup,
			first = if item.use then useBtn else dropOne,
			onClose = function()
				popup.Visible = false
			end,
			trap = true,
			returnTo = bagGrid.frame,
		})
	end

	-- Result screen
	local result = Ui.make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Ui.Colors.Panel,
		BackgroundTransparency = 0.2,
		Visible = false,
		ZIndex = 10,
		Parent = root,
	})
	local resultLabel = Ui.label(result, "", UDim2.fromScale(0.8, 0.2), {
		Font = Enum.Font.GothamBlack,
		ZIndex = 11,
		Scale = UiTheme.Type.Big,
	})

	-- OT-207: the nearest exit (rift or field exit), its distance and state, under the status line
	RiftFx.start()
	local riftChip = Ui.label(gui, "", UDim2.fromOffset(RiftFx.ChipWidth, RiftFx.ChipHeight), {
		Name = "RiftChip",
		TextColor3 = Ui.Colors.Text,
		Scale = UiTheme.Type.Caption,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	readable(riftChip, 12)
	riftChip.Visible = false

	local function placeHud()
		local rect = hudRects()
		applyRect(riftChip, RiftFx.chipRect(rect.status, Device.hudScale, InputMode.Gap))
		applyRect(top, rect.timer)
		applyRect(statusLine, rect.status)
		applyRect(meters, rect.meters)
		applyRect(extract, rect.extract)
		applyRect(popup, rect.popup)
		applyRect(resultLabel, rect.result, true)
	end
	placeHud()
	Device.onChange(placeHud)
	task.spawn(function()
		while riftChip.Parent do
			task.wait(0.25)
			local character = player.Character
			local hrp = character and character:FindFirstChild("HumanoidRootPart")
			local text = ""
			if hrp and hrp:IsA("BasePart") then
				local p = hrp.CFrame.Position
				text = RiftFx.chipText(RiftFx.nearest(RiftFx.exits(), p.X, p.Y, p.Z))
			end
			riftChip.Text = text
			riftChip.Visible = text ~= ""
		end
	end)

	-- State from the server
	local endsAt = 0
	local phase = "waiting"
	Net.get("RaidState").OnClientEvent:Connect(function(s: any)
		phase = s.phase
		endsAt = s.endsAt
		if type(s.mapName) == "string" and s.mapName ~= "" and s.mapName ~= lastMap then
			lastMap = s.mapName
			mapLabel.Text = s.mapName
			mapIntroEnds = os.clock() + 5
		end
	end)

	Net.get("Inventory").OnClientEvent:Connect(function(inv: any)
		bagWeight.Text = string.format("%.1f/%d", inv.weight, inv.maxWeight)
		bagSlotsLabel.Text = `{inv.slots}/{inv.maxSlots}`
		bagValue.Text = `{inv.value}C`
		items = inv.items
		bagSlots = inv.maxSlots
		if selected and not items[selected] then
			selected = nil
			closePopup()
		end
		-- one slot per stack, rarity-coloured; a tap opens the item popup (Use / Drop)
		Nav.rebuild(bagGrid.frame, function()
			bagGrid.set(items, { selected = selected })
		end)
		updateBag()
	end)

	local flashClick = localSound("flashlight_click")
	local lowBatterySound = localSound("battery_low")
	local batteryWasLow = false
	local beep = localSound("extract_beep")
	local doneBeep = localSound("extract_done")
	local lastRemaining: number? = nil
	Net.get("ExtractProgress").OnClientEvent:Connect(function(info: any)
		extract.Visible = info.active == true
		if not info.active then
			lastRemaining = nil
		elseif info.remaining ~= lastRemaining then
			lastRemaining = info.remaining
			local tick = if info.remaining == 0 and doneBeep then doneBeep else beep
			if tick then
				tick:Play()
			end
		end
		extractHint = if info.active then `Extracting at {info.name}` else ""
		if info.active then
			extractCount.Text = `{info.remaining}`
			extractBar.Size = UDim2.new(math.clamp(info.progress, 0, 1), 0, 0, 6)
		end
		updateStatus()
	end)

	Net.get("Message").OnClientEvent:Connect(showMessage)

	local stinger: Sound? = nil
	local chased = false
	-- OT-197: the chasing boss's level, from the `ex_level` attribute on its model (tagged
	-- EX_Killer, named after it); the nearest such model when two share a name. Mobs never
	-- send a chase, so they show no level.
	local function bossLevel(name: any): number?
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		local from = if hrp and hrp:IsA("BasePart") then hrp.Position else nil
		local best: number?, bestDistance = nil, math.huge
		for _, m in game:GetService("CollectionService"):GetTagged("EX_Killer") do
			local level = m:GetAttribute("ex_level")
			if m:IsA("Model") and m.Name == name and type(level) == "number" then
				local d = if from then (m:GetPivot().Position - from).Magnitude else 0
				if d < bestDistance then
					best, bestDistance = level, d
				end
			end
		end
		return best
	end
	Net.get("KillerChase").OnClientEvent:Connect(function(info: any)
		if info.active then
			chaseText = LevelDisplay.chaseText(tostring(info.killer), bossLevel(info.killer))
			if not chased then
				Device.pulse(0.8, 0.35)
			end
			chased = true
			if stinger then
				stinger:Destroy()
			end
			stinger = if type(info.sound) == "string" then localSound(info.sound) else nil
			if stinger then
				stinger:Play()
			end
		else
			chaseText = ""
			chased = false
		end
		vignette.Visible = chased
		updateStatus()
	end)

	-- A short rumble when you get hurt
	local function watchHealth(character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			local last = humanoid.Health
			humanoid.HealthChanged:Connect(function(health: number)
				if health < last - 0.5 then
					Device.pulse(0.6, 0.2)
				end
				last = health
			end)
		end
	end
	if player.Character then
		task.spawn(watchHealth, player.Character)
	end
	player.CharacterAdded:Connect(watchHealth)

	Net.get("RaidResult").OnClientEvent:Connect(function(r: any)
		result.Visible = true
		if r.result == "extracted" then
			resultLabel.Text = `EXTRACTED\n+{r.value}C of loot`
			resultLabel.TextColor3 = Ui.Colors.Accent
		else
			resultLabel.Text = if r.result == "mia" then "MISSING IN ACTION\nLoot lost" else "YOU DIED\nLoot lost"
			resultLabel.TextColor3 = Ui.Colors.Danger
		end
	end)

	-- Controls ---------------------------------------------------------------
	local PRIORITY = Enum.ContextActionPriority.High.Value
	local PASS, SINK = Enum.ContextActionResult.Pass, Enum.ContextActionResult.Sink
	local function pad(id: string): { Enum.KeyCode }
		local out = {}
		for _, name in Controls.bindKeys(id) do
			table.insert(out, (Enum.KeyCode :: any)[name])
		end
		return out
	end
	local function bind(
		name: string,
		handler: (string, Enum.UserInputState) -> Enum.ContextActionResult,
		touch: boolean,
		title: string?,
		id: string,
		...: Enum.KeyCode
	)
		local keys = pad(id)
		for _, k in { ... } do
			table.insert(keys, k)
		end
		ContextActionService:BindActionAtPriority(name, handler, touch, PRIORITY, table.unpack(keys))
		if title then
			ContextActionService:SetTitle(name, title)
		end
	end
	-- Fires once on press. While a controller user is inside a panel it steps aside (Pass),
	-- so the D-pad and triggers navigate the menu instead of acting in the world.
	local function onBegin(fn: () -> ()): (string, Enum.UserInputState) -> Enum.ContextActionResult
		return function(_name: string, state: Enum.UserInputState)
			if Nav.blocking() then
				return PASS
			end
			if state == Enum.UserInputState.Begin then
				fn()
			end
			return SINK
		end
	end
	local function sprint(_name: string, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin then
			if Nav.blocking() then
				return PASS
			end
			Net.get("Sprint"):FireServer(true)
		elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
			Net.get("Sprint"):FireServer(false) -- always let go, even if a panel opened meanwhile
		end
		return SINK
	end

	-- Use (touch button): holds the nearest shown prompt (loot, doors, extracts) like its
	-- own key would. Controllers use the prompt's own button (X) natively: every prompt
	-- sets GamepadKeyCode = ButtonX (tested), so no binding is needed there.
	local shownPrompt: ProximityPrompt? = nil
	ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
		shownPrompt = prompt
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
		if shownPrompt == prompt then
			shownPrompt = nil
		end
	end)
	local holding: ProximityPrompt? = nil
	local function interact(_name: string, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin then
			holding = shownPrompt
			if holding then
				holding:InputHoldBegin()
			end
		elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
			if holding then
				holding:InputHoldEnd()
				holding = nil
			end
		end
		return SINK
	end

	local function setBag(open: boolean)
		bagOpen = open
		updateBag()
		if open then
			Nav.open("bag", {
				root = bag,
				trap = true, -- the selection stays in the backpack, never on the world or the HUD
				first = function()
					return Nav.first(bagGrid.frame)
				end,
				onClose = function()
					bagOpen = false
					updateBag()
					popup.Visible = false
				end,
			})
		else
			Nav.close("item_popup")
			Nav.close("bag")
			popup.Visible = false
		end
	end

	local function dropSelected()
		local sel = GuiService.SelectedObject
		local id = if sel then sel:GetAttribute("ItemId") else nil
		if type(id) ~= "string" then
			id = selected
		end
		if type(id) == "string" and items[id] then
			Net.get("DropItem"):FireServer(id, 1)
		else
			showMessage("Open your bag and pick an item first.")
			if not bag.Visible then
				setBag(true)
			end
		end
	end

	bind(
		"EX_Swing",
		onBegin(function()
			Net.get("Swing"):FireServer()
			Device.pulse(0.3, 0.1)
		end),
		true,
		"Hit",
		"hit",
		Enum.KeyCode.E
	)
	bind("EX_Sprint", sprint, true, "Run", "run", Enum.KeyCode.LeftShift)
	-- One button toggles the light (LB on a controller, F on a keyboard, Light on touch).
	-- FlashlightInput decides: press only, never while a menu is open, debounced, and it
	-- tells the player when the battery is empty instead of doing nothing.
	local flashInput = FlashlightInput.new()
	player:GetAttributeChangedSignal("FlashlightOn"):Connect(function()
		FlashlightInput.confirmed(flashInput)
	end)
	bind("EX_Flashlight", function(_name: string, state: Enum.UserInputState)
		local press = FlashlightInput.press(
			flashInput,
			state.Name,
			player:GetAttribute("FlashlightOn") == true,
			player:GetAttribute("Battery") :: any,
			Nav.blocking(),
			os.clock()
		)
		if press.reason == "menu" then
			return PASS
		end
		if press.reason == "empty" then
			showMessage("Flashlight battery is empty.")
		elseif press.fire ~= nil then
			Net.get("ToggleFlashlight"):FireServer(press.fire)
			if flashClick then
				flashClick:Play()
			end
		end
		return SINK
	end, true, "Light", "light", Enum.KeyCode.F)
	ContextActionService:BindAction("EX_Interact", interact, true) -- touch only
	ContextActionService:SetTitle("EX_Interact", "Use")
	bind("EX_Drop", onBegin(dropSelected), true, "Drop", "drop", Enum.KeyCode.G)
	bind(
		"EX_Bag",
		onBegin(function()
			setBag(not bag.Visible)
		end),
		true,
		"Bag",
		"bag",
		Enum.KeyCode.B
	)
	MobileControls.manage({ "EX_Swing", "EX_Sprint", "EX_Flashlight", "EX_Interact", "EX_Drop", "EX_Bag", "EX_Camera" })
	-- Spotlights do not draw on low graphics (phones): add a beam and an ambient lift. Guarded so
	-- a failure here can never take the rest of the HUD down.
	local fxOk, fxErr = pcall(function()
		require(script.Parent.FlashlightFx).start()
	end)
	if not fxOk then
		warn(`[EX] flashlight effects failed: {fxErr}`)
	end
	-- The lit patch ahead of you and other players' beams (separate pcall: independent of the above).
	local patchOk, patchErr = pcall(function()
		require(script.Parent.FlashlightPatch).start()
	end)
	if not patchOk then
		warn(`[EX] flashlight patch failed: {patchErr}`)
	end

	-- OT-151: Settings is not a world bind; it opens from the gear in the backpack header (the
	-- bag closes first, so B then closes Settings) and from the gear button.
	local settingsApi = SettingsPanel.mount(gui, false)
	local bagSettings = Ui.button(bagHeader, Strings.get("settings.open"), UDim2.fromOffset(24, 24), function()
		setBag(false)
		settingsApi.toggle()
	end)
	bagSettings.Name = "BagSettings"
	bagSettings.AnchorPoint = Vector2.new(1, 0)
	bagSettings.Position = UDim2.fromScale(1, 0)
	-- controller only: touch and mouse have the 44 px gear button (a 24 px target is too small)
	local function syncBagSettings()
		bagSettings.Visible = Device.mode == "gamepad"
	end
	syncBagSettings()
	Device.onChange(syncBagSettings)
	Hints.mount(gui, Controls.RaidHints)
	require(script.Parent.CaptionsHud).mount(gui, hudRects) -- OT-158: subtitles for key sounds
	Guide.start(root, false)

	RunService.Heartbeat:Connect(function()
		local showMap = os.clock() < mapIntroEnds
		if mapLabel.Visible ~= showMap then
			mapLabel.Visible = showMap
			timerLabel.Size = if showMap then UDim2.fromScale(0.6, 1) else UDim2.fromScale(0.58, 1)
			timerLabel.AnchorPoint = if showMap then Vector2.zero else Vector2.new(0.5, 0)
			timerLabel.Position = if showMap then UDim2.fromScale(0, 0) else UDim2.fromScale(0.5, 0)
		end
		local left = math.max(0, endsAt - workspace:GetServerTimeNow())
		if phase == "raid" or phase == "deploying" then
			timerLabel.Text =
				string.format("%s%02d:%02d", if phase == "deploying" then "In " else "", left // 60, left % 60)
			timerLabel.TextColor3 = if phase == "raid" and left < 60 then Ui.Colors.Danger else Ui.Colors.Text
		else
			timerLabel.Text = if phase == "waiting" then "Waiting" elseif phase == "ended" then "Raid ended" else "--:--"
		end
		local battery = player:GetAttribute("Battery")
		local frac = if type(battery) == "number" then battery / Config.BatteryMaxSeconds else 0
		frac = math.clamp(frac, 0, 1)
		battFill.Size = UDim2.fromScale(frac, 1)
		battFill.BackgroundColor3 = if frac < 0.2 then Ui.Colors.Danger else Ui.Colors.Warn
		if frac < 0.2 and not batteryWasLow and player:GetAttribute("FlashlightOn") and lowBatterySound then
			lowBatterySound:Play()
		end
		batteryWasLow = frac < 0.2
		battLabel.Text = if frac < 0.2 then `{math.floor(frac * 100)}%` else ""
		local stamina = player:GetAttribute("Stamina")
		local sfrac = if type(stamina) == "number" then stamina / Config.StaminaMax else 1
		stamFill.Size = UDim2.fromScale(math.clamp(sfrac, 0, 1), 1)
		stamFill.BackgroundColor3 = if sfrac < 0.25 then Ui.Colors.Danger else Ui.Colors.Info
		stamLabel.Text = if sfrac < 0.25 then `{math.floor(math.max(0, sfrac) * 100)}%` else ""
		if chased then
			stroke.Transparency = 0.25 + 0.35 * (0.5 + 0.5 * math.sin(os.clock() * 8))
		end
		local weapon = player:GetAttribute("Weapon")
		local item = if type(weapon) == "string" then ItemDb.get(weapon) else nil
		weaponLabel.Visible = item ~= nil
		weaponChip(if item then weapon else nil)
		if weaponPadding then
			weaponPadding.PaddingLeft = UDim.new(0, if weaponImage.IsLoaded then 24 else UiTheme.Space.Sm)
		end
	end)
end

return RaidHud
