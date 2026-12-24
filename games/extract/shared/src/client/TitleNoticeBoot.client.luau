--!strict
-- Title unlock notice (OT-317, Bible rev 46, D169): a small top-centre notice, "Title
-- unlocked: <name>", when a title newly unlocks. This LocalScript lives in shared/src/client,
-- which every place mounts as StarterPlayerScripts.FrameworkClient, so it starts on its own
-- in the hub and in raids. It only watches the SkillLevel_<id> player attributes and the
-- existing HubState event: it sends no remotes and saves nothing. The rules (first read
-- records a baseline and shows nothing, missing character level skips character titles,
-- malformed attributes never error, the Popups caps) are pure in shared/TitleNotice.luau.
-- Guarded so a failure can never take a HUD down.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

local ok, err = pcall(function()
	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local Net = require(Shared:WaitForChild("Net"))
	local SkillLevels = require(Shared:WaitForChild("SkillLevels"))
	local TitleNotice = require(Shared:WaitForChild("TitleNotice"))
	local UiTheme = require(Shared:WaitForChild("UiTheme"))

	local Device = require(script.Parent:WaitForChild("Device"))
	local Ui = require(script.Parent:WaitForChild("Ui"))

	Device.start()

	local gui = Ui.make("ScreenGui", {
		Name = "TitleNotice",
		ResetOnSpawn = false,
		DisplayOrder = 7,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local _root, safe = Device.applyScale(gui)

	-- Top centre inside the safe area, below the level banner area: the hub banner sits at
	-- 8 + ChipHeight + 4 + Touch (HubHud/LevelBanner) and is ChipHeight tall, so the notice
	-- starts a little under it. Positions are in the safe frame, so phone and TV safe areas
	-- keep it clear of the edges at 1024x473 and on Xbox.
	local chipH = UiTheme.Components.ChipHeight
	local noticeTop = 8 + chipH + 4 + UiTheme.Touch + 32 + 4
	local container = Ui.make("Frame", {
		Name = "Notice",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, noticeTop),
		Size = UDim2.new(1, 0, 0, TitleNotice.MaxLines * (chipH + 4)),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		Parent = safe,
	})
	Ui.make("UISizeConstraint", {
		MaxSize = Vector2.new(360, TitleNotice.MaxLines * (chipH + 4)),
		Parent = container,
	})
	local labels: { TextLabel } = {}
	for i = 1, TitleNotice.MaxLines do
		local label = Ui.chip(container, "", UDim2.new(1, 0, 0, chipH), {
			Name = `Line{i}`,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, (i - 1) * (chipH + 4)),
			TextColor3 = Ui.Colors.Info,
			BackgroundTransparency = 0.1,
			Visible = false,
			ZIndex = 10,
		})
		table.insert(labels, label)
	end

	local state = TitleNotice.newState()
	local generation = 0

	local function hide()
		generation += 1
		container.Visible = false
	end

	local function show(lines: { string }?)
		if not lines or #lines == 0 then
			return
		end
		local duration = TitleNotice.durationFor(Device.settings.popups)
		if duration <= 0 then
			hide()
			return
		end
		for i, label in labels do
			label.Text = lines[i] or ""
			label.Visible = lines[i] ~= nil
		end
		container.Visible = true
		generation += 1
		local current = generation
		task.delay(duration, function()
			if generation == current and container.Parent then
				container.Visible = false
			end
		end)
	end

	-- Popups Off hides a notice that is already up; turning it back on never replays one,
	-- because TitleNotice records titles even while Off.
	Device.onChange(function()
		if Device.settings.popups == "Off" then
			hide()
		end
	end)

	local function skillAttributes(): { [string]: any }
		local attrs: { [string]: any } = {}
		for _, id in SkillLevels.Ids do
			attrs[id] = player:GetAttribute("SkillLevel_" .. id)
		end
		return attrs
	end

	-- Attribute changes are coalesced into one read, so the server publishing every skill
	-- level at once is read as one snapshot. Until at least one attribute has arrived there
	-- is no first read yet, so levels published on join become the baseline, not a notice.
	local attributesArrived = false
	local flushPending = false
	local function flushSkills()
		flushPending = false
		local attrs = skillAttributes()
		if not attributesArrived then
			for _, value in attrs do
				if value ~= nil then
					attributesArrived = true
					break
				end
			end
			if not attributesArrived then
				return
			end
		end
		local _, lines = TitleNotice.observeSkills(state, attrs, Device.settings.popups)
		show(lines)
	end
	local function scheduleSkills()
		if flushPending then
			return
		end
		flushPending = true
		task.defer(flushSkills)
	end
	for _, id in SkillLevels.Ids do
		player:GetAttributeChangedSignal("SkillLevel_" .. id):Connect(scheduleSkills)
	end
	scheduleSkills()

	-- The hub character level rides HubState; the first one only records its baseline, and
	-- in a raid there is none, so character-level titles are simply skipped there.
	Net.get("HubState").OnClientEvent:Connect(function(snapshot: any)
		local _, lines = TitleNotice.observeCharacter(state, snapshot, Device.settings.popups)
		show(lines)
	end)
end)
if not ok then
	warn(`[EX] title notice failed: {err}`)
end
