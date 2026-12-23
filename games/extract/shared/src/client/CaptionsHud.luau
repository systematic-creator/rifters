--!strict
-- Subtitles for key sounds in a raid (OT-158; rules in shared/Captions.luau). No new remote:
-- it watches the Sound instances the player already hears. Server one-shots (SoundFx) are
-- new Sounds named after their Sounds key; the HUD's own cues (extract beeps, low battery)
-- are local Sounds it plays again. A captioned cue shows one short line just above the
-- meters, inside the TV-safe area (Device.safeArea()), clear of the timer, the hint stack and
-- the touch buttons. Setting "Subtitles" (default on) hides it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Captions = require(Shared:WaitForChild("Captions"))
local InputMode = require(Shared:WaitForChild("InputMode"))
local Device = require(script.Parent.Device)
local Ui = require(script.Parent.Ui)

local CaptionsHud = {}

local player = Players.LocalPlayer

-- `rects` returns the raid HUD's layout (InputMode.raidHudRects); the caption sits on it.
function CaptionsHud.mount(gui: GuiObject, rects: () -> InputMode.RaidHudRects)
	local showing: Captions.Showing? = nil
	local label = Ui.label(gui, "", UDim2.fromOffset(Captions.Width, Captions.Height), {
		Name = "Caption",
		BackgroundTransparency = 0.35,
		BackgroundColor3 = Ui.Colors.Panel,
		TextWrapped = true,
		TextStrokeTransparency = 0.4,
	})
	label.Visible = false
	label.ZIndex = 5
	Ui.corner(label, 8)
	Ui.minText(label, Captions.MinText) -- the console floor (18) comes from Ui.MinText

	local function place()
		local r = rects()
		local safe = Device.safeArea()
		local rect = Captions.rect(r.meters, r.extract, safe, Device.hudScale, InputMode.Gap)
		local frame = Device.toSafeFrame(rect)
		label.Position = UDim2.fromOffset(frame.x, frame.y)
		label.Size = UDim2.fromOffset(frame.w, frame.h)
	end

	local function heard(sound: Sound)
		if Device.settings.subtitles == false or Captions.line(sound.Name) == nil then
			return
		end
		local parent = sound.Parent
		local distance: number? = nil
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local at: Vector3? = if parent and parent:IsA("BasePart")
			then parent.Position
			elseif parent and parent:IsA("Attachment") then parent.WorldPosition
			else nil
		if at and root and root:IsA("BasePart") then
			distance = (at - root.Position).Magnitude
		elseif at then
			return -- a 3D sound with no character to hear it
		end
		if not Captions.audible(distance, sound.RollOffMaxDistance) then
			return
		end
		showing = Captions.push(showing, sound.Name, os.clock())
	end

	local watched: { [Sound]: boolean } = {}
	local function watch(inst: Instance)
		if not inst:IsA("Sound") or watched[inst] or Captions.line(inst.Name) == nil then
			return
		end
		local sound = inst :: Sound
		watched[sound] = true
		sound.Played:Connect(function()
			heard(sound)
		end)
		-- a server one-shot replicates already playing (Played only fires where Play ran)
		sound:GetPropertyChangedSignal("Playing"):Connect(function()
			if sound.Playing then
				heard(sound)
			end
		end)
		if sound.Playing then
			heard(sound)
		end
		sound.AncestryChanged:Connect(function(_, newParent)
			if newParent == nil then
				watched[sound] = nil
			end
		end)
	end
	for _, root in { workspace, SoundService } :: { Instance } do
		for _, d in root:GetDescendants() do
			watch(d)
		end
		root.DescendantAdded:Connect(watch)
	end

	place()
	Device.onChange(place)
	RunService.Heartbeat:Connect(function()
		local text = if Device.settings.subtitles == false then "" else Captions.visible(showing, os.clock())
		if label.Text ~= text then
			label.Text = text
		end
		local on = text ~= ""
		if label.Visible ~= on then
			label.Visible = on
			if on then
				place()
			end
		end
	end)
end

return CaptionsHud
