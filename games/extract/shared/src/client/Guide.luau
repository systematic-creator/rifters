--!strict
-- Onboarding on the client.
--   Hub: a small card with the current tutorial step (Next / Skip, with a "Skip the
--   tutorial?" confirm), and a light beam plus a marker from the player to the step's
--   target (stash, Old Vesper, a board). Controller: A = Next, B = Skip (then confirm).
--   Maps: the first-raid tips overlay, shown once (the server saves raidTips).
-- Copy and steps come from shared/Tutorial.luau (input-neutral); the button/tap line under
-- it comes from shared/TutorialHints.luau for the current input; the server decides state.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local Tutorial = require(Shared:WaitForChild("Tutorial"))
local TutorialHints = require(Shared:WaitForChild("TutorialHints"))

local InputMode = require(Shared:WaitForChild("InputMode"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))

local Device = require(script.Parent.Device)
local Nav = require(script.Parent.Nav)
local Ui = require(script.Parent.Ui)

local Guide = {}

local currentStep = "done"
local cardVisible = false
local suppressed = false
local skipPrompt: (() -> ())? = nil
local refreshCard: (() -> ())? = nil

-- The hub hides the tutorial card while one of its panels is open (they used to overlap).
function Guide.setSuppressed(value: boolean)
	suppressed = value
	if refreshCard then
		refreshCard()
	end
end

function Guide.step(): string
	return currentStep
end

-- B on a controller: ask to skip the tutorial if its card is showing. True if handled.
function Guide.requestSkip(): boolean
	if cardVisible and skipPrompt then
		skipPrompt()
		return true
	end
	return false
end

local function glyphOf(key: string): string
	return Device.glyph(key)
end

local function action(event: string)
	Net.get("TutorialAction"):FireServer(event)
end

-- Beam + marker toward a world part (client-only instances, nobody else sees them).
local function makePointer(): (Instance?) -> ()
	local player = Players.LocalPlayer
	local created: { Instance } = {}
	local target: Instance? = nil

	local function clear()
		for _, inst in created do
			inst:Destroy()
		end
		table.clear(created)
	end

	local function build()
		clear()
		local part = target
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not part or not part:IsA("BasePart") or not root then
			return
		end
		local a0 = Ui.make("Attachment", { Name = "EX_GuideFrom", Parent = root })
		local a1 = Ui.make("Attachment", { Name = "EX_GuideTo", Parent = part })
		local beam = Ui.make("Beam", {
			Attachment0 = a0,
			Attachment1 = a1,
			Color = ColorSequence.new(Ui.Colors.Accent),
			LightEmission = 1,
			Transparency = NumberSequence.new(0.35, 0.1),
			Width0 = 0.4,
			Width1 = 1.2,
			FaceCamera = true,
			Segments = 12,
			Parent = a0,
		})
		local marker = Ui.make("BillboardGui", {
			Name = "EX_GuideMarker",
			Size = UDim2.fromOffset(120, 50),
			StudsOffset = Vector3.new(0, 4, 0),
			AlwaysOnTop = true,
			Adornee = part,
			Parent = player:WaitForChild("PlayerGui"),
		})
		Ui.label(marker, "▼ HERE", UDim2.fromScale(1, 1), {
			Font = Enum.Font.GothamBlack,
			TextColor3 = Ui.Colors.Accent,
			TextStrokeTransparency = 0.2,
			Scale = UiTheme.Type.Big,
		})
		created = { beam, a0, a1, marker }
	end

	player.CharacterAdded:Connect(function(character: Model)
		character:WaitForChild("HumanoidRootPart", 10)
		build()
	end)
	return function(newTarget: Instance?)
		target = newTarget
		build()
	end
end

local function hubCard(gui: GuiObject)
	-- Docked at the bottom, in the free band between the move-stick zone and the jump button
	-- (InputMode.panelRect), so it never lands on a panel or a thumb.
	local card = Ui.panel(gui, UDim2.fromOffset(360, 132), UDim2.new(0.5, 0, 1, -8), Vector2.new(0.5, 1))
	card.Visible = false
	local function dock()
		local w, h = Device.screen()
		local rect = InputMode.panelRect({}, w, h, Device.mode, Device.settings.buttonScale, Device.settings.leftHanded)
		local s = math.max(0.1, Device.hudScale)
		if Device.mode == "touch" then
			local width = math.clamp(rect.w / s, 240, 360)
			card.Size = UDim2.fromOffset(width, 132)
			card.AnchorPoint = Vector2.new(0, 1)
			card.Position = UDim2.new(0, rect.x / s + (rect.w / s - width) / 2, 1, -8)
		else
			-- centred in the safe frame (its padding already keeps it off the TV edge)
			local contentW = (w * (1 - 2 * Device.margin())) / s
			card.Size = UDim2.fromOffset(math.clamp(contentW - 16, 240, 360), 132)
			card.AnchorPoint = Vector2.new(0.5, 1)
			card.Position = UDim2.new(0.5, 0, 1, -8)
		end
	end
	dock()
	local title = Ui.label(
		card,
		"",
		UDim2.new(1, -44, 0, 22),
		{ Font = Enum.Font.GothamBold, TextColor3 = Ui.Colors.Accent, Scale = UiTheme.Type.Title }
	)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local body = Ui.label(card, "", UDim2.new(1, 0, 0, 44), {
		Position = UDim2.fromOffset(0, 24),
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local nextBtn = Ui.button(card, "Next", UDim2.new(0.48, 0, 0, 44), function()
		action("next")
	end)
	nextBtn.Position = UDim2.new(0, 0, 1, -UiTheme.Touch)
	local skipBtn: TextButton
	skipBtn = Ui.button(card, "Skip tutorial", UDim2.new(0.48, 0, 0, 44), function()
		if skipPrompt then
			skipPrompt()
		end
	end)
	skipBtn.Position = UDim2.new(1, 0, 1, -44)
	skipBtn.AnchorPoint = Vector2.new(1, 0)
	-- the step counter sits inside the card's top-right corner (it used to spill out of it)
	local stepLabel = Ui.label(card, "", UDim2.fromOffset(40, 18), {
		Position = UDim2.fromScale(1, 0),
		AnchorPoint = Vector2.new(1, 0),
		TextColor3 = Ui.Colors.Dim,
		TextXAlignment = Enum.TextXAlignment.Right,
		Scale = UiTheme.Type.Caption,
	})
	local point = makePointer()

	-- Skip confirm (a small modal; A = yes, B = keep going)
	local confirm = Ui.panel(gui, UDim2.fromOffset(360, 150), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	confirm.Visible = false
	confirm.ZIndex = 25
	Ui.label(confirm, "Skip the tutorial?", UDim2.new(1, 0, 0, 30), { Font = Enum.Font.GothamBold })
	Ui.label(confirm, "You still get Old Vesper's starter kit.", UDim2.new(1, 0, 0, 32), {
		Position = UDim2.fromOffset(0, 34),
		TextColor3 = Ui.Colors.Dim,
		TextWrapped = true,
	})
	local function closeConfirm()
		confirm.Visible = false
	end
	local yes = Ui.button(confirm, "Yes, skip", UDim2.new(0.48, 0, 0, 44), function()
		Nav.close("tutorial_skip")
		closeConfirm()
		action("skip")
	end)
	yes.Position = UDim2.new(0, 0, 1, -44)
	local no = Ui.button(confirm, "Keep going", UDim2.new(0.48, 0, 0, 44), function()
		Nav.close("tutorial_skip")
		closeConfirm()
	end)
	no.Position = UDim2.new(1, 0, 1, -44)
	no.AnchorPoint = Vector2.new(1, 0)
	skipPrompt = function()
		confirm.Visible = true
		Nav.open("tutorial_skip", { root = confirm, first = yes, onClose = closeConfirm, trap = true })
	end

	local lastState: any = nil
	local function render()
		local s = lastState
		if not s then
			return
		end
		currentStep = if type(s.step) == "string" then s.step else "done"
		local copy = Tutorial.Copy[currentStep]
		if currentStep == "done" or not copy then
			card.Visible = false
			cardVisible = false
			point(nil)
			return
		end
		card.Visible = not suppressed
		cardVisible = true
		title.Text = copy.title
		body.Text = TutorialHints.compose(copy.body, TutorialHints.line(currentStep, Device.mode, glyphOf))
		nextBtn.Visible = copy.button == true
		nextBtn.Text = TutorialHints.nextLabel(Device.mode, glyphOf)
		skipBtn.Text = TutorialHints.skipLabel(Device.mode, glyphOf)
		local idx = Tutorial.index(currentStep) or 1
		stepLabel.Text = `{idx}/{#Tutorial.Steps - 1}`
		point(if typeof(s.target) == "Instance" then s.target else nil)
	end

	Net.get("TutorialState").OnClientEvent:Connect(function(s: any)
		lastState = s
		render()
	end)
	Device.onChange(function()
		dock()
		render() -- the how-to line follows the input device
	end)
	refreshCard = function()
		card.Visible = cardVisible and not suppressed
	end

	-- A = Next on info steps (A still jumps: Pass). Only while no panel has the selection.
	ContextActionService:BindActionAtPriority("EX_TutorialNext", function(_name: string, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin and cardVisible and nextBtn.Visible and not Nav.active() then
			action("next")
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonA)
end

local function raidTips(gui: GuiObject)
	local shown = false
	Net.get("TutorialState").OnClientEvent:Connect(function(s: any)
		if shown or s.raidTips ~= false then
			return
		end
		shown = true
		local overlay = Ui.make("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Ui.Colors.Panel,
			BackgroundTransparency = 0.35,
			ZIndex = 30,
			Parent = gui,
		})
		local box = Ui.panel(overlay, UDim2.fromOffset(460, 400), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
		box.ZIndex = 31
		Ui.label(box, "First raid tips", UDim2.new(1, 0, 0, 30), { Font = Enum.Font.GothamBlack, ZIndex = 32 })
		for i, tip in Tutorial.RaidTips do
			local text =
				TutorialHints.compose(`{tip.title}: {tip.body}`, TutorialHints.tipLine(i, Device.mode, glyphOf))
			Ui.label(box, text, UDim2.new(1, 0, 0, 64), {
				Position = UDim2.fromOffset(0, 34 + (i - 1) * 68),
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 32,
			})
		end
		local function dismiss()
			overlay:Destroy()
			action("raid_tips_seen")
		end
		local ok = Ui.button(box, "Got it", UDim2.new(1, 0, 0, 44), function()
			Nav.close("raid_tips")
			dismiss()
		end)
		ok.Position = UDim2.new(0, 0, 1, -44)
		ok.ZIndex = 32
		Nav.open("raid_tips", { root = box, first = ok, onClose = dismiss, trap = true })
	end)
end

-- hub: pass the safe frame; maps: pass the full-screen root (the tips dim everything).
function Guide.start(gui: GuiObject, inHub: boolean)
	if inHub then
		hubCard(gui)
	else
		raidTips(gui)
	end
end

return Guide
