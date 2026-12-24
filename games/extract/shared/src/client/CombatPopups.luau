--!strict
-- Floating damage numbers, crits and XP popups (OT-284, D81, D96, D169). The rules
-- (crit text, caps, stacking, Full / Reduced / Off) are pure in shared/PopupRules.luau;
-- this module only draws. Damage popups are BillboardGuis on reused invisible anchors
-- at the hit point: they rise and fade, at most a few on screen, merged within 0.3 s.
-- Crits are larger, bold and say CRIT (a word, never colour alone) in amber -- never
-- red, which is danger only. XP popups ("+N XP") sit at the bottom right on extraction.
-- No asset ids, no new remotes: damage comes from HitFx's HitConfirm handling, XP from
-- the existing RaidResult event. Started by HitFx.start() inside its pcall, so every
-- map gets popups with no map file change.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local PopupRules = require(Shared:WaitForChild("PopupRules"))

local Device = require(script.Parent.Device)

local CombatPopups = {}

type Mode = PopupRules.Mode

type Entry = {
	anchor: Part,
	label: TextLabel,
	active: boolean,
	generation: number,
	startedAt: number,
	damage: number,
	crit: boolean,
}

local TEXT = Color3.fromRGB(238, 240, 244) -- UiTheme Text
local CRIT = Color3.fromRGB(255, 200, 90) -- UiTheme Warn (amber, never red)
local XP = Color3.fromRGB(120, 255, 140) -- UiTheme Go (extract / gain)

local started = false
local currentMode: Mode = "Full"
local entries: { Entry } = {}
local xpGui: ScreenGui? = nil
local xpActive = 0

-- The popup mode (Full shows all, Reduced fewer and smaller, Off none).
function CombatPopups.setMode(raw: any)
	currentMode = PopupRules.normalizeMode(raw)
end

function CombatPopups.mode(): Mode
	return currentMode
end

local function hitPosition(data: any): Vector3?
	if type(data) ~= "table" then
		return nil
	end
	local function bad(n: any): boolean
		return type(n) ~= "number" or n ~= n or math.abs(n) > 1e6
	end
	if bad(data.x) or bad(data.y) or bad(data.z) then
		return nil
	end
	return Vector3.new(data.x, data.y, data.z)
end

local function buildEntry(): Entry
	local anchor = Instance.new("Part")
	anchor.Name = "EX_CombatPopupAnchor"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	local gui = Instance.new("BillboardGui")
	gui.Name = "EX_CombatPopup"
	gui.Size = UDim2.fromOffset(140, 40)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1.5, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 80
	gui.LightInfluence = 0
	gui.Adornee = anchor
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.Text = ""
	label.TextColor3 = TEXT
	label.TextStrokeTransparency = 0.3
	label.TextTransparency = 1
	label.Parent = gui
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MinTextSize, constraint.MaxTextSize = 12, 32
	constraint.Parent = label
	gui.Enabled = false
	anchor.Parent = workspace.CurrentCamera or workspace
	return { anchor = anchor, label = label, active = false, generation = 0, startedAt = 0, damage = 0, crit = false }
end

local function activeDamageCount(): number
	local count = 0
	for _, entry in entries do
		if entry.active then
			count += 1
		end
	end
	return count
end

local function present(entry: Entry, at: Vector3)
	local style = PopupRules.style(currentMode, entry.crit)
	entry.label.Text = PopupRules.damageText(entry.damage, entry.crit) or ""
	entry.label.TextColor3 = if entry.crit then CRIT else TEXT
	entry.label.Font = if entry.crit then Enum.Font.GothamBlack else Enum.Font.GothamBold
	entry.label.TextSize = style.textSize
	entry.label.TextTransparency = 0
	entry.label.TextStrokeTransparency = 0.3
	entry.anchor.Position = at
	local gui = entry.anchor:FindFirstChildOfClass("BillboardGui")
	if gui then
		gui.Enabled = true
	end
	entry.generation += 1
	local generation = entry.generation
	TweenService:Create(
		entry.anchor,
		TweenInfo.new(PopupRules.Lifetime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = at + Vector3.new(0, PopupRules.RiseStuds, 0) }
	):Play()
	TweenService:Create(
		entry.label,
		TweenInfo.new(PopupRules.Lifetime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }
	):Play()
	task.delay(PopupRules.Lifetime, function()
		if entry.generation == generation then
			entry.active = false
			if gui then
				gui.Enabled = false
			end
		end
	end)
end

-- Shows a damage popup for one HitConfirm payload (position plus the optional
-- damage / crit fields from Melee). Older payloads without damage show nothing.
function CombatPopups.showHit(data: any)
	local damage, crit = PopupRules.hitFromConfirm(data)
	local at = hitPosition(data)
	if damage == nil or at == nil or currentMode == "Off" then
		return
	end
	local now = os.clock()
	-- Merge a hit that lands within the window into the popup already showing.
	for _, entry in entries do
		if entry.active and PopupRules.shouldMerge(entry.startedAt, now) then
			entry.damage = PopupRules.mergedDamage(entry.damage, damage)
			entry.crit = entry.crit or crit
			entry.label.Text = PopupRules.damageText(entry.damage, entry.crit) or ""
			if entry.crit then
				entry.label.TextColor3 = CRIT
				entry.label.Font = Enum.Font.GothamBlack
				entry.label.TextSize = PopupRules.style(currentMode, true).textSize
			end
			return
		end
	end
	if not PopupRules.canShow(activeDamageCount(), currentMode, "damage") then
		return
	end
	for _, entry in entries do
		if not entry.active then
			entry.active = true
			entry.startedAt = now
			entry.damage = damage
			entry.crit = crit
			present(entry, at)
			return
		end
	end
end

local function buildXpGui(player: Player)
	local gui = Instance.new("ScreenGui")
	gui.Name = "EX_CombatPopups"
	gui.IgnoreGuiInset = false
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")
	xpGui = gui
end

-- Shows "+N XP" for a RaidResult payload; only an extraction gains XP.
function CombatPopups.showResult(data: any)
	local text = PopupRules.xpText(PopupRules.xpFromResult(data))
	if text == nil or currentMode == "Off" or xpGui == nil then
		return
	end
	if not PopupRules.canShow(xpActive, currentMode, "xp") then
		return
	end
	local gui = xpGui :: ScreenGui
	local label = Instance.new("TextLabel")
	label.Name = "XpPopup"
	label.AnchorPoint = Vector2.new(1, 1)
	label.Position = UDim2.new(1, -24, 1, -120 - xpActive * 26)
	label.Size = UDim2.fromOffset(180, 24)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.Text = text
	label.TextColor3 = XP
	label.TextStrokeTransparency = 0.3
	label.TextSize = if currentMode == "Reduced" then PopupRules.XpSizeReduced else PopupRules.XpSizeFull
	label.TextXAlignment = Enum.TextXAlignment.Right
	label.Parent = gui
	xpActive += 1
	TweenService:Create(
		label,
		TweenInfo.new(PopupRules.XpLifetime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = label.Position - UDim2.fromOffset(0, 24), TextTransparency = 1, TextStrokeTransparency = 1 }
	):Play()
	task.delay(PopupRules.XpLifetime, function()
		label:Destroy()
		xpActive = math.max(0, xpActive - 1)
	end)
end

function CombatPopups.start()
	if started then
		return
	end
	started = true
	local function applyMode()
		CombatPopups.setMode(Device.settings.popups)
	end
	applyMode()
	Device.onChange(applyMode)

	local player = Players.LocalPlayer
	for _ = 1, PopupRules.MaxDamageFull do
		table.insert(entries, buildEntry())
	end
	buildXpGui(player)
	Net.get("RaidResult").OnClientEvent:Connect(function(data: any)
		CombatPopups.showResult(data)
	end)
end

return CombatPopups
