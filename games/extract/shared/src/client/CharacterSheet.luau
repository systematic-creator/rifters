--!strict
local Actions = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local InputMode = require(Shared:WaitForChild("InputMode"))
local SafeArea = require(Shared:WaitForChild("SafeArea"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))

local Device = require(script.Parent:WaitForChild("Device"))
local Nav = require(script.Parent:WaitForChild("Nav"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local Controls = require(Shared:WaitForChild("Controls"))
local Menu = require(Shared:WaitForChild("CharacterMenuModel"))
local SkillLevels = require(Shared:WaitForChild("SkillLevels"))
local ItemDb = require(Shared:WaitForChild("ItemDb"))
local TagData = require(Shared:WaitForChild("TagData"))
local TagFilter = require(Shared:WaitForChild("TagFilterModel"))
local TagRegistry = require(Shared:WaitForChild("TagRegistry"))

-- The client tag registry: public TagData over the item catalog only (spec 01 section 5.6).
local registry: any = nil
local function tagRegistry(): any
	if registry == nil then
		local ok, built = pcall(TagRegistry.build, TagData, { item = ItemDb.ById })
		registry = if ok then built else false
	end
	return if registry then registry else nil
end

local function itemName(id: string): string
	local def = ItemDb.get(id)
	return if def and type(def.name) == "string" and def.name ~= "" then def.name else id
end
local CharacterSheet = {}
function CharacterSheet.mount(gui: Instance, player: Player)
	-- Dock the outer frame in HUD units. Scale its contents independently
	-- so small HUD settings never shrink a tap target below 44 pixels.
	local frame = Ui.make("Frame", { BackgroundTransparency = 1, Parent = gui })
	local panel = Ui.panel(frame, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
	panel.Visible = false
	local zoom = Ui.make("UIScale", { Parent = panel })
	local function place()
		local w, h = Device.screen()
		local scale = math.max(0.1, Device.hudScale)
		local factor = math.max(1, scale)
		if Device.mode == "touch" then
			local rect =
				InputMode.panelRect({}, w, h, Device.mode, Device.settings.buttonScale, Device.settings.leftHanded)
			local width = rect.w / scale
			frame.Size = UDim2.fromOffset(width, math.min(460 * factor, h - 16) / scale)
			frame.AnchorPoint = Vector2.new(0, 0.5)
			frame.Position = UDim2.new(0, rect.x / scale, 0.5, 0)
		else
			-- same dock as the hub panels: inside the title-safe area, clear of the gear
			-- button and the controller hints
			local hints = Device.mode == "gamepad" and Device.settings.showHints
			local rect = SafeArea.dockRight(
				Device.safeArea(),
				500 * factor,
				460 * factor,
				500 * factor,
				460 * factor,
				SafeArea.TopReserve * scale,
				if hints then SafeArea.HintReserve * scale else 0
			)
			local r = Device.toSafeFrame(rect)
			frame.Size = UDim2.fromOffset(r.w, r.h)
			frame.AnchorPoint = Vector2.new(0, 0)
			frame.Position = UDim2.fromOffset(r.x, r.y)
		end
		-- Leave room for six rows even with controller hints on a short TV.
		factor = math.min(factor, frame.Size.Y.Offset * scale / 340)
		if Device.mode == "touch" then
			factor = math.min(factor, frame.Size.X.Offset * scale / 360)
		end
		zoom.Scale = math.max(1, factor) / scale
		panel.Size = UDim2.fromScale(1 / zoom.Scale, 1 / zoom.Scale)
	end
	place()
	Device.onChange(place)
	local touch = UiTheme.Touch
	local heading = Ui.label(
		panel,
		"",
		UDim2.new(1, -touch - 8, 0, touch),
		{ Scale = UiTheme.Type.Title, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Ui.Colors.Accent }
	)
	local close = Ui.button(panel, "X", UDim2.fromOffset(touch, touch), function()
		panel.Visible = false
		Nav.close("character")
	end)
	close.Position = UDim2.new(1, -touch, 0, 0)
	local contentTop = 2 * touch + 6
	local track = Ui.make("Frame", {
		Parent = panel,
		Position = UDim2.fromOffset(0, contentTop + 4),
		Size = UDim2.new(1, 0, 0, 5),
		BackgroundColor3 = Ui.Colors.Surface,
		BorderSizePixel = 0,
	})
	local fill = Ui.make("Frame", { Parent = track, BackgroundColor3 = Ui.Colors.Accent, BorderSizePixel = 0 })
	local body = Ui.make("Frame", {
		Parent = panel,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, contentTop + 12),
		Size = UDim2.new(1, 0, 1, -contentTop - touch - 18),
	})
	-- Inventory filter chips (spec 01 section 5.6): a controls row (All, More filters, the
	-- result count, Clear all) and a row of up to 3 suggested chips above the list. Every
	-- caption is sized by TagFilter.layout so it wraps inside its box instead of clipping.
	-- Choices last for the session only and change display only.
	local controls = TagFilter.layout(0, 0, touch).controls
	local filterState = TagFilter.new()
	local filterMode = "list" -- "list" | "more" | "details"
	local detailRow: string? = nil
	local chipRow = Ui.make("Frame", {
		Parent = panel,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, contentTop + 12),
		Size = UDim2.new(1, 0, 0, touch),
		Visible = false,
	})
	local statusRow = Ui.make("Frame", {
		Parent = panel,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, contentTop + 12 + touch + 4),
		Size = UDim2.new(1, 0, 0, touch),
		Visible = false,
	})
	local countLabel =
		Ui.label(chipRow, "", UDim2.new(controls.count, -4, 1, 0), { TextWrapped = true, TextColor3 = Ui.Colors.Dim })
	countLabel.Position = UDim2.new(controls.all + controls.more, 2, 0, 0)
	local function layoutBody(filters: boolean)
		chipRow.Visible = filters
		statusRow.Visible = filters
		local top = contentTop + 12 + (if filters then 2 * (touch + 4) else 0)
		body.Position = UDim2.fromOffset(0, top)
		body.Size = UDim2.new(1, 0, 1, -top - touch - 6)
	end
	-- Selection is a check mark and an outline, never colour alone.
	local function markChip(button: TextButton, caption: string, selected: boolean, noCheck: boolean?)
		button.Text = if selected and not noCheck then TagFilter.Check .. caption else caption
		button.TextWrapped = true
		local stroke = button:FindFirstChild("ChipOutline") :: UIStroke?
		if not stroke then
			stroke = Ui.make("UIStroke", {
				Name = "ChipOutline",
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = Ui.Colors.Accent,
				Thickness = 2,
				Parent = button,
			})
		end
		(stroke :: UIStroke).Enabled = selected
	end
	local index = 1
	local state: any = nil
	local blacksmithView: any = nil
	local tab = Menu.Tabs[1]
	local buttons: { [string]: TextButton } = {}
	local marks: { [string]: Frame } = {}
	local footer = Ui.make("Frame", {
		Parent = panel,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, touch),
		Position = UDim2.new(0, 0, 1, -touch),
	})
	local counter = Ui.label(footer, "", UDim2.new(0.28, 0, 0, touch))
	counter.Position = UDim2.fromScale(0.36, 0)
	local render: (step: number) -> ()
	local limitNote: string? = nil

	-- The filter layout for the panel's current inner width, in the panel's own units.
	local function currentLayout(): TagFilter.Layout
		local unit = heading.AbsoluteSize.Y / touch
		local width = if unit > 0 and body.AbsoluteSize.X > 0 then body.AbsoluteSize.X / unit else 356
		return TagFilter.layout(width, Ui.MinText, touch)
	end

	-- Result cards that fit in the list under the two filter rows.
	local function rowsThatFit(cardHeight: number): number
		local unit = heading.AbsoluteSize.Y / touch
		if unit <= 0 or panel.AbsoluteSize.Y <= 0 then
			return 3
		end
		local height = panel.AbsoluteSize.Y / unit - (contentTop + 12 + 2 * (touch + 4)) - touch - 6
		return math.max(1, math.floor((height + 4) / (cardHeight + 4)))
	end

	local function focus(target: GuiObject?)
		if Device.mode == "gamepad" and target and panel.Visible then
			GuiService.SelectedObject = target
		end
	end

	local function firstButton(root: Instance): GuiObject?
		for _, d in root:GetDescendants() do
			if d:IsA("GuiButton") and d.Visible then
				return d
			end
		end
		return nil
	end

	local function toggleChip(tagId: string, container: GuiObject)
		local ok, note = TagFilter.toggle(filterState, tagId)
		limitNote = if ok then nil else note
		Nav.rebuild(container, function()
			render(0)
		end)
	end

	local allButton = Ui.button(chipRow, TagFilter.AllText, UDim2.new(controls.all, -4, 1, 0), function()
		TagFilter.clear(filterState)
		limitNote = nil
		render(0)
	end)
	local suggestHolder = Ui.make("Frame", {
		Parent = statusRow,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	})
	local function leaveMore()
		filterMode = "list"
		render(0)
		Nav.close("character_filters")
	end
	local moreButton = Ui.button(chipRow, TagFilter.MoreText, UDim2.new(controls.more, -4, 1, 0), function()
		if filterMode == "more" then
			leaveMore()
			return
		end
		if filterMode == "details" then
			Nav.close("character_details")
		end
		filterMode = "more"
		-- B leaves More filters and focus returns to this button (Nav restores it).
		Nav.open("character_filters", {
			root = body,
			onClose = function()
				filterMode = "list"
				render(0)
			end,
		})
		render(0)
		focus(firstButton(body))
	end)
	moreButton.Position = UDim2.new(controls.all, 2, 0, 0)
	local clearButton = Ui.button(chipRow, TagFilter.ClearText, UDim2.new(controls.clear, -2, 1, 0), function()
		TagFilter.clear(filterState)
		limitNote = nil
		Nav.rebuild(body, function()
			render(0)
		end)
	end)
	clearButton.Position = UDim2.new(controls.all + controls.more + controls.count, 2, 0, 0)
	clearButton.TextWrapped = true

	local function openDetails(name: string)
		detailRow = name
		filterMode = "details"
		Nav.open("character_details", {
			root = body,
			returnTo = body,
			onClose = function()
				filterMode = "list"
				detailRow = nil
				render(0)
			end,
		})
		render(0)
		focus(firstButton(body))
	end

	local function drawChipRow(choices: { any })
		markChip(allButton, TagFilter.AllText, #filterState.selected == 0)
		markChip(moreButton, TagFilter.MoreText, filterMode == "more", true)
		Ui.clear(suggestHolder)
		for i, choice in TagFilter.suggested(filterState, choices) do
			local chip = Ui.button(suggestHolder, "", UDim2.new(1 / 3, -4, 1, 0), function()
				toggleChip(choice.tag, statusRow)
			end)
			chip.Position = UDim2.new((i - 1) / 3, 2, 0, 0)
			markChip(chip, choice.label, TagFilter.isSelected(filterState, choice.tag))
		end
	end

	local function drawMore(choices: { any })
		local list = Ui.list(body, UDim2.fromScale(1, 1))
		local order = 0
		local lastFamily = ""
		local line: Frame? = nil
		local inLine = 0
		for _, choice in choices do
			if choice.family ~= lastFamily then
				lastFamily = choice.family
				order += 1
				local header = Ui.label(
					list,
					TagFilter.FamilyLabels[choice.family] or choice.family,
					UDim2.new(1, 0, 0, touch * 0.7),
					{ TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Ui.Colors.Dim }
				)
				header.LayoutOrder = order
				line = nil
			end
			if line == nil or inLine >= 2 then
				order += 1
				line = Ui.make("Frame", {
					Parent = list,
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, touch),
					LayoutOrder = order,
				})
				inLine = 0
			end
			local chip = Ui.button(line :: Frame, "", UDim2.new(0.5, -4, 1, 0), function()
				toggleChip(choice.tag, body)
			end)
			chip.Position = UDim2.new(inLine * 0.5, 2, 0, 0)
			markChip(chip, choice.label, TagFilter.isSelected(filterState, choice.tag))
			inLine += 1
		end
		if #choices == 0 then
			Ui.label(list, TagFilter.EmptyText, UDim2.new(1, 0, 0, touch))
		end
	end

	local function drawDetails(reg: any, rowTags: { [string]: any })
		local name = detailRow or ""
		local back = Ui.button(body, "Back", UDim2.new(0.3, -4, 0, touch), function()
			filterMode = "list"
			detailRow = nil
			render(0)
			Nav.close("character_details")
		end)
		back.Position = UDim2.fromScale(0.7, 0)
		local title = Ui.label(
			body,
			name,
			UDim2.new(0.7, -8, 0, touch),
			{ TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Ui.Colors.Accent }
		)
		title.Position = UDim2.fromOffset(0, 0)
		local list = Ui.list(body, UDim2.new(1, 0, 1, -touch - 4))
		list.Position = UDim2.fromOffset(0, touch + 4)
		local tags = rowTags[name]
		local lines: { string } = if type(tags) == "table" then TagFilter.details(reg, tags) else {}
		for i, text in lines do
			local row = Ui.label(
				list,
				text,
				UDim2.new(1, 0, 0, touch * 0.8),
				{ TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left }
			)
			row.LayoutOrder = i
		end
	end

	render = function(step: number)
		local skillLevels: { [string]: any } = {}
		for _, id in SkillLevels.Ids do
			skillLevels[id] = player:GetAttribute("SkillLevel_" .. id)
		end
		local reg = if tab == "inventory" then tagRegistry() else nil
		local filters = reg ~= nil
		layoutBody(filters)
		if not filters then
			filterMode = "list"
		end
		local pages: { any }, progress: number?
		local rowTags: { [string]: any } = {}
		local choices: { any } = {}
		local fit: TagFilter.Layout = TagFilter.layout(356, Ui.MinText, touch)
		if filters then
			local entries = TagFilter.entries(state)
			choices = TagFilter.choices(reg, entries)
			TagFilter.prune(filterState, choices)
			local shown = TagFilter.apply(reg, state, filterState)
			local built = Menu.build("inventory", shown)
			countLabel.Text = TagFilter.countText(TagFilter.resultCount(built))
			fit = currentLayout()
			pages = TagFilter.view(built, rowsThatFit(fit.cardHeight), #filterState.selected > 0)
			rowTags = TagFilter.rowTags(reg, shown, itemName)
			drawChipRow(choices)
		else
			pages, progress = Menu.build(
				tab,
				state,
				player:GetAttribute("Class"),
				{ skillLevels = skillLevels, blacksmith = blacksmithView }
			)
		end
		local total = #pages
		index = (index - 1 + step) % total + 1
		local page = pages[index]
		local subView = filters and filterMode ~= "list"
		heading.Text = if subView and filterMode == "more"
			then TagFilter.MoreText
			elseif subView then "Details"
			elseif filters and limitNote then limitNote
			else page.name
		footer.Visible = total > 1 and not subView
		counter.Text = `{index} / {total}`
		track.Visible = index == 1 and progress ~= nil
		fill.Size = UDim2.fromScale(progress or 0, 1)
		Ui.clear(body)
		if subView and filterMode == "more" then
			drawMore(choices)
			return
		elseif subView then
			drawDetails(reg, rowTags)
			return
		end
		local firstResult: GuiObject? = nil
		for i, row in page.rows do
			local tags = if filters then rowTags[TagFilter.rowName(row)] else nil
			if type(tags) == "table" then
				local key = TagFilter.rowName(row)
				-- A card: the name line over a strip of up to 2 chips, each half the card.
				local card = Ui.button(body, "", UDim2.new(1, 0, 0, fit.cardHeight), function()
					openDetails(key)
				end)
				card.Position = UDim2.fromOffset(0, (i - 1) * (fit.cardHeight + 4))
				card.BackgroundTransparency = 0.5
				local name = Ui.label(
					card,
					row,
					UDim2.new(1, -16, 0, fit.nameHeight),
					{ TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left }
				)
				name.Position = UDim2.fromOffset(8, 0)
				local stripHeight = fit.cardHeight - fit.nameHeight - 2
				for j, caption in TagFilter.cardChips(reg, tags) do
					local chip = Ui.chip(card, caption, UDim2.new(0.5, -4, 0, stripHeight), { TextWrapped = true })
					chip.Position = UDim2.new((j - 1) * 0.5, 2, 0, fit.nameHeight)
				end
				firstResult = firstResult or card
			elseif filters then
				local label = Ui.label(
					body,
					row,
					UDim2.new(1, 0, 0, touch),
					{ TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left }
				)
				label.Position = UDim2.fromOffset(0, (i - 1) * (fit.cardHeight + 4))
			else
				local label = Ui.label(
					body,
					row,
					UDim2.fromScale(1, 1 / #page.rows),
					{ TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left }
				)
				label.Position = UDim2.fromScale(0, (i - 1) / #page.rows)
			end
		end
		-- If the focused chip or row went away, focus moves to the first result or Clear all.
		if filters and Device.mode == "gamepad" then
			task.defer(function()
				local selected = GuiService.SelectedObject
				if panel.Visible and (selected == nil or not selected:IsDescendantOf(panel)) then
					focus(firstResult or clearButton)
				end
			end)
		end
	end
	local size = UDim2.new(0.36, 0, 0, touch)
	Ui.button(footer, "Previous", size, function()
		render(-1)
	end)
	local forward = Ui.button(footer, "Next", size, function()
		render(1)
	end)
	forward.Position = UDim2.fromScale(0.64, 0)
	local function selectTab(id: string)
		if filterMode ~= "list" then
			filterMode = "list"
			detailRow = nil
			Nav.close("character_filters")
			Nav.close("character_details")
		end
		tab = id
		index = 1
		for key, mark in marks do
			mark.Visible = key == tab
		end
		render(0)
		Nav.refocus("character")
	end

	-- Give the longer captions more room at the console text floor.
	local edges = { 0, 0.29, 0.54, 0.82, 1 }
	for i, id in Menu.Tabs do
		local button = Ui.button(panel, Menu.Labels[id], UDim2.new(edges[i + 1] - edges[i], -4, 0, touch), function()
			selectTab(id)
		end)
		button.Position = UDim2.new(edges[i], 2, 0, touch + 4)
		button.TextWrapped = false
		buttons[id] = button
		marks[id] = Ui.make("Frame", {
			Parent = button,
			BorderSizePixel = 0,
			BackgroundColor3 = Ui.Colors.Accent,
			Position = UDim2.new(0, 6, 1, -5),
			Size = UDim2.new(1, -12, 0, 3),
		})
	end

	local keys: { Enum.KeyCode } = {}
	for _, name in Controls.bindKeys("tabs") do
		table.insert(keys, (Enum.KeyCode :: any)[name])
	end
	local function switchTab(_, inputState: Enum.UserInputState, input: InputObject)
		local selected = GuiService.SelectedObject
		if not panel.Visible or (selected and not selected:IsDescendantOf(panel)) then
			return Enum.ContextActionResult.Pass
		end
		if inputState == Enum.UserInputState.Begin then
			selectTab(Menu.step(tab, if input.KeyCode == keys[1] then -1 else 1))
		end
		return Enum.ContextActionResult.Sink
	end
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if not panel.Visible then
			Actions:UnbindAction("EX_CharacterTabs")
		end
	end)
	local function refresh()
		if panel.Visible then
			render(0)
		end
	end
	player:GetAttributeChangedSignal("Class"):Connect(refresh)
	for _, id in SkillLevels.Ids do
		player:GetAttributeChangedSignal("SkillLevel_" .. id):Connect(refresh)
	end
	-- Listen for the Blacksmith view without ever sending a request: the
	-- panel's State remote also reaches us when the Blacksmith sends it.
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("Blacksmith", 30)
		local stateEvent = if folder then folder:WaitForChild("State", 30) else nil
		if stateEvent and stateEvent:IsA("RemoteEvent") then
			stateEvent.OnClientEvent:Connect(function(view: any)
				if type(view) == "table" then
					blacksmithView = view
					refresh()
				end
			end)
		end
	end)
	return {
		update = function(snapshot: any)
			state = snapshot
			refresh()
		end,
		open = function()
			selectTab(Menu.Tabs[1])
			panel.Visible = true
			Nav.open("character", {
				root = panel,
				first = function()
					return buttons[tab]
				end,
				trap = true,
				hints = Controls.PanelHints,
				onClose = function()
					panel.Visible = false
				end,
			})
			Actions:BindActionAtPriority(
				"EX_CharacterTabs",
				switchTab,
				false,
				Enum.ContextActionPriority.High.Value + 1,
				table.unpack(keys)
			)
		end,
	}
end
return CharacterSheet
