--!strict
-- EX_Door parts: hinged doors survivors open with a prompt (creak + a little noise).
-- Killers push closed doors open when they reach them. Doors carry a
-- PathfindingModifier (PassThrough) so killer paths go through them.
local CollectionService = game:GetService("CollectionService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local AntiCheat = require(script.Parent.AntiCheat)
local Noise = require(script.Parent.Noise)
local SoundFx = require(script.Parent.SoundFx)

local Doors = {}

local DOOR_NOISE = 18

type Door = { part: BasePart, closed: CFrame, open: CFrame, isOpen: boolean, prompt: ProximityPrompt }

local function setDoor(d: Door, open: boolean, sound: string)
	if d.isOpen == open then
		return
	end
	d.isOpen = open
	d.part.CFrame = if open then d.open else d.closed
	d.part.CanCollide = not open
	d.prompt.ActionText = if open then "Close" else "Open"
	SoundFx.play(sound, d.part)
	Noise.emit(d.part.Position, DOOR_NOISE, "door")
end

function Doors.start(parts: { BasePart })
	local doors: { Door } = {}
	for _, p in parts do
		p.Anchored = true
		local w = p.Size.X
		local sign = if p:GetAttribute("HingeSide") == "right" then -1 else 1
		local hinge = CFrame.new(-sign * w / 2, 0, 0)
		local opened = p.CFrame * hinge * CFrame.Angles(0, sign * math.rad(100), 0) * hinge:Inverse()
		local mod = Instance.new("PathfindingModifier")
		mod.PassThrough = true
		mod.Parent = p
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Open"
		prompt.ObjectText = "Door"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 8
		prompt.RequiresLineOfSight = false
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonX -- Controls.PromptGamepadKey
		prompt.Parent = p
		local d: Door = { part = p, closed = p.CFrame, open = opened, isOpen = false, prompt = prompt }
		table.insert(doors, d)
		prompt.Triggered:Connect(function(player: Player)
			if not AntiCheat.cooldown(player, "door", Config.AntiCheat.DoorCooldown) then
				return
			end
			setDoor(d, not d.isOpen, "door_creak")
		end)
	end

	task.spawn(function()
		while true do
			task.wait(0.3)
			local killers = CollectionService:GetTagged("EX_Killer")
			for _, d in doors do
				if not d.isOpen then
					for _, m in killers do
						local root = (m :: Model).PrimaryPart
						if root and (root.Position - d.part.Position).Magnitude < 6 then
							setDoor(d, true, "door_slam")
							break
						end
					end
				end
			end
		end
	end)
end

return Doors
