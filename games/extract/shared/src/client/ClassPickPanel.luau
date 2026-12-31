--!strict
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Kits = require(Shared:WaitForChild("ClassKits"))
local Profile = require(Shared:WaitForChild("ClassProfile"))
local Panel = {}
local genres = { "Horror", "Rust Lands", "Fantasy" }
local function realm(genre: string): number?
	if genre == "horror" then
		return 1
	elseif genre == "western" or genre == "postapoc" then
		return 2
	elseif genre == "fantasy" then
		return 3
	end
	return nil
end
-- D266 (spec 04 section 13): each class is explained by a plain role and its skills; the stat
-- summary is advanced and hidden until the player turns it on. Display only.
local roles: { [string]: string } = {
	lamplighter = "Steady and hard to drop. Lights the way and keeps creatures busy.",
	sexton = "Up close and tough. Clears the way with a spade and a bell.",
	drover = "Sturdy and fast on the trail. Shoves through and keeps going.",
	prospector = "Careful and well equipped. Finds the good stuff and hits from range.",
	scrapper = "A brawler who builds. Hits hard up close and patches gear.",
	wayfarer = "Quick and far-sighted. Strikes from range and moves on.",
	knight = "Holds the line. Shields the squad and stands firm.",
	runecaller = "Calls on runes from a distance. Strong magic, fragile up close.",
}
-- Advanced stat summaries (classes.md sections 2 and 7). Kits still use both Rust Lands ids.
local preview: { [string]: string } = {
	lamplighter = "+3 per level · Defense good · Ranged bad",
	sexton = "+2 per level · Melee good · Magic poor",
	drover = "+2 per level · Defense good · Magic poor",
	prospector = "+3 per level · Ranged decent · Magic bad",
	scrapper = "+2 per level · Melee good · Magic terrible",
	wayfarer = "+2 per level · Ranged good · Magic bad",
	knight = "+2 per level · Defense good · Magic bad",
	runecaller = "+2 per level · Magic great · Melee terrible",
}
local bases: { [string]: string } = {
	horror = "Lantern Wake Safehouse",
	western = "Frontier Homestead",
	postapoc = "Scrapyard Bunker",
	fantasy = "Warden's Bastion",
}
function Panel.rows(index: number): { string }
	local rows: { string } = {}
	for _, id in Profile.Ids do
		if realm(Kits.forClass(id).genre) == index and genres[index] then
			table.insert(rows, id)
		end
	end
	return rows
end
-- Pure: the class explanation. The plain role and the base always; the stat summary only
-- when the advanced toggle is on.
function Panel.explain(id: string, showStats: boolean): string
	local kit = Kits.forClass(id)
	local lines = { roles[id] or kit.name }
	if showStats and preview[id] then
		table.insert(lines, preview[id])
	end
	table.insert(lines, "Base: " .. (bases[kit.genre] or ""))
	return table.concat(lines, "\n")
end

-- The advanced toggle, remembered per player: kept on the local player for the session, so
-- every reopen of the class pick shows stats the way the player left them.
Panel.StatsAttribute = "ClassPickStats"
function Panel.statsShown(player: any): boolean
	if type(player) ~= "table" and typeof(player) ~= "Instance" then
		return false
	end
	return player:GetAttribute(Panel.StatsAttribute) == true
end
function Panel.toggleLabel(showStats: boolean): string
	return if showStats then "Stats: On" else "Stats: Off"
end

-- D267 fallback until skill animations exist: a text glyph for the skill's effect, its name,
-- description and cooldown. No asset ids.
-- Glyphs from the same shape set the HUD already shows (▲ ▼ ◆), so they render on every device.
local glyphs: { [string]: string } = { strike = "▲", heal = "+", stamina = "»", decoy = "◎" }
function Panel.skillGlyph(skill: any): string
	local kind = if type(skill) == "table" and type(skill.effect) == "table" then skill.effect.kind else nil
	return glyphs[kind] or "◆"
end
function Panel.skillPreview(skill: any): string
	if type(skill) ~= "table" or type(skill.name) ~= "string" then
		return ""
	end
	local cooldown = if type(skill.cooldown) == "number" then math.max(0, math.floor(skill.cooldown)) else 0
	return `{Panel.skillGlyph(skill)}  {skill.name}   ·   Cooldown {cooldown} s\n{skill.description or ""}`
end

function Panel.tap(index: number, selected: string?, id: string): (string?, boolean)
	if not table.find(Panel.rows(index), id) then
		return nil, false
	end
	return id, selected == id
end

-- Mount once under the hub safe frame. Resolve the local gate by original kit genre.
function Panel.mount(gui: Instance, remote: RemoteEvent, gateFor: (string) -> Instance?)
	if not Config.Hub.LayoutV2 then
		return
	end
	local me = game:GetService("Players").LocalPlayer
	local actions = game:GetService("ContextActionService")
	local Ui = require(script.Parent:WaitForChild("Ui"))
	local Nav = require(script.Parent:WaitForChild("Nav"))
	local Device = require(script.Parent:WaitForChild("Device"))
	local Drop = require(script.Parent:WaitForChild("DropSelect"))
	local key = "EX_ClassPick"
	local panel = Ui.panel(gui, UDim2.new(), UDim2.new(), nil)
	panel.Visible = false
	local scroll = Ui.make("ScrollingFrame", {
		Parent = panel,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		Selectable = false,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	})
	local content = Ui.make("Frame", { Parent = scroll, BackgroundTransparency = 1 })
	-- Rows: title, Realm tabs, locked note, class cards, explanation, the three skills, the
	-- skill preview, the stats toggle and Back.
	local HEIGHT = 488
	local zoom = Ui.make("UIScale", { Parent = content })
	local function place()
		local w, h = Device.screen()
		local r = Device.toSafeFrame(
			Drop.rect(w, h, Device.hudScale, Device.margin(), Device.mode == "gamepad" and Device.settings.showHints)
		)
		panel.Position = UDim2.fromOffset(r.x, r.y)
		panel.Size = UDim2.fromOffset(r.w, r.h)
		-- Counter small HUD scales so a 46-unit button stays at least 44 physical pixels.
		local factor = math.max(1, 44 / (46 * Device.hudScale))
		zoom.Scale = factor
		content.Size = UDim2.new(1 / factor, -6, 0, HEIGHT)
		scroll.CanvasSize = UDim2.fromOffset(0, math.ceil(HEIGHT * factor))
	end
	place()
	Device.onChange(place)
	local function label(text: string, y: number, height: number)
		return Ui.label(
			content,
			text,
			UDim2.new(1, 0, 0, height),
			{ Position = UDim2.fromOffset(0, y), TextWrapped = true }
		)
	end
	label("Choose a class to raid   ·   LB / RB   Realm", 0, 24)
	label("Locked: Cartoon and Neon Spire (Sci-Fi / Cyberpunk)\nOpens with its map", 76, 38)
	local details = label("", 216, 52)
	local skillPreview = label("", 322, 64)
	local skillButtons: { TextButton } = {}
	local skillShown = 0
	local index = 1
	local selected: string? = nil
	local pending = false
	local tabs: { TextButton } = {}
	local statsButton: TextButton? = nil
	local buttons: { TextButton } = {}
	local function close()
		actions:UnbindAction(key)
		panel.Visible = false
		selected = nil
		skillShown = 0
		pending = false
	end
	local function render()
		for i, b in tabs do
			b.Text = if i == index then "• " .. genres[i] else genres[i]
		end
		local rows = Panel.rows(index)
		for i, b in buttons do
			local id = rows[i]
			b.Visible = id ~= nil
			if id then
				b.Text = (if selected == id then "Confirm " else "") .. Kits.forClass(id).name
			end
		end
		local choice = selected
		details.Text = if choice
			then Panel.explain(choice, Panel.statsShown(me))
			else "Select a class to preview it. Select again to confirm."
		local skills = if choice then Kits.forClass(choice).skills else {}
		for i, b in skillButtons do
			local skill = skills[i]
			b.Visible = skill ~= nil
			if skill then
				b.Text = Panel.skillGlyph(skill) .. " " .. skill.name
			end
		end
		if skillShown > #skills then
			skillShown = 0
		end
		skillPreview.Text = if skillShown > 0
			then Panel.skillPreview(skills[skillShown])
			elseif choice then "Tap a skill to see what it does. On a controller, move to it."
			else ""
		if statsButton then
			statsButton.Text = Panel.toggleLabel(Panel.statsShown(me))
		end
	end
	local function switch(i: number)
		if pending then
			return
		end
		index = (i - 1) % #genres + 1
		selected = nil
		skillShown = 0
		render()
		Nav.refocus(key)
	end
	local function button(i: number, n: number, y: number, name: string, fn: () -> ())
		local b = Ui.button(content, name, UDim2.new(1 / n, -4, 0, 46), fn)
		b.Position = UDim2.new((i - 1) / n, 2, 0, y)
		return b
	end
	for i, name in genres do
		tabs[i] = button(i, 3, 26, name, function()
			switch(i)
		end)
	end
	for i = 1, 4 do
		buttons[i] = button((i - 1) % 2 + 1, 2, 116 + math.floor((i - 1) / 2) * 50, "", function()
			if pending or not panel.Visible then
				return
			end
			local id = Panel.rows(index)[i]
			if not id then
				return
			end
			local pick, confirmed = Panel.tap(index, selected, id)
			if pick ~= selected then
				skillShown = 0
			end
			selected = pick
			render()
			if confirmed then
				pending = true
				details.Text = "Saving class…"
				remote:FireServer(id)
			end
		end)
	end
	-- D267 fallback: tap a skill (phone), move to it (controller) or hover it (PC) to see its preview.
	for i = 1, 3 do
		local b = button(i, 3, 272, "", function()
			skillShown = i
			render()
		end)
		b.Visible = false
		local function inspect()
			if skillShown ~= i then
				skillShown = i
				render()
			end
		end
		b.SelectionGained:Connect(inspect) -- Xbox: focus shows the preview
		b.MouseEnter:Connect(inspect) -- PC: hovering shows it
		skillButtons[i] = b
	end
	-- D266: stats stay hidden until this toggle is on; the choice is remembered on the player.
	statsButton = button(1, 1, 390, Panel.toggleLabel(Panel.statsShown(me)), function()
		me:SetAttribute(Panel.StatsAttribute, not Panel.statsShown(me))
		render()
	end)
	button(1, 1, 440, "Back   ·   B", function()
		Nav.close(key)
		close()
	end)
	remote.OnClientEvent:Connect(function(message)
		if message == "retry" and panel.Visible then
			pending = false
			selected = nil
			render()
			details.Text = "Return to the dais and reopen to try again."
		elseif message == "open" and not panel.Visible and not Profile.isPicked(me:GetAttribute("Class")) then
			render()
			panel.Visible = true
			scroll.CanvasPosition = Vector2.zero
			Nav.open(key, {
				root = panel,
				first = function()
					return buttons[1]
				end,
				onClose = close,
				trap = true,
			})
			actions:BindActionAtPriority(key, function(_, state, input)
				if state == Enum.UserInputState.Begin then
					switch(index + (if input.KeyCode == Enum.KeyCode.ButtonL1 then -1 else 1))
				end
				return Enum.ContextActionResult.Sink
			end, false, Enum.ContextActionPriority.High.Value + 1, Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1)
		end
	end)
	me:GetAttributeChangedSignal("Class"):Connect(function()
		local id = Profile.sanitize(me:GetAttribute("Class"))
		if not id then
			return
		end
		if panel.Visible then
			Nav.close(key)
			close()
		end
		local gate = gateFor(Kits.forClass(id).genre)
		if gate then
			local glow = Instance.new("Highlight")
			glow.FillColor = Ui.Colors.Accent
			glow.OutlineColor = Ui.Colors.Accent
			glow.Parent = gate
			game:GetService("Debris"):AddItem(glow, 8)
		end
	end)
end
return Panel
