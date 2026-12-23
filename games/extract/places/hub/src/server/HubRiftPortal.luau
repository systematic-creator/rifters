--!strict
-- The Single Central Rift Portal (OT-237, H7, D178): a "Delve" prompt on the LayoutV2 Rift
-- pillar (HubBeacon's `RiftPillar`) that opens the Delve / Ready-Up Panel. No gate ring and no
-- new parts: the prompt sits on an Attachment on the pillar's south face, toward the spawn,
-- so a Rifter walking in from the spawn sees "Delve" first. The Convergence prompt
-- (HubEvolution, on the Beacon model at the pillar's centre) stays the nearest X prompt from
-- the north side; ProximityPrompts show one prompt per button, the nearest.
-- Only built when Config.Hub.LayoutV2 is on (the boot checks); the gateways keep working.
local HubRiftPortal = {}

HubRiftPortal.PromptName = "DelvePrompt"
HubRiftPortal.FaceGap = 0.4 -- studs outside the pillar's surface
HubRiftPortal.Height = 2.2 -- studs above the pillar's centre (hand height on the courtyard)

-- Where the prompt goes for a pillar at `centre` with `radius`: the south (+z) face.
function HubRiftPortal.promptPosition(centre: Vector3, radius: number): Vector3
	return centre + Vector3.new(0, HubRiftPortal.Height - 1.6, radius + HubRiftPortal.FaceGap)
end

-- Adds the Delve prompt to the pillar (once) and calls `onDelve(player)` when it is used.
function HubRiftPortal.attach(pillar: BasePart, onDelve: (Player) -> ()): ProximityPrompt
	local existing = pillar:FindFirstChild(HubRiftPortal.PromptName, true)
	if existing and existing:IsA("ProximityPrompt") then
		return existing
	end
	local radius = math.min(pillar.Size.Y, pillar.Size.Z) / 2
	local att = Instance.new("Attachment")
	att.Name = "DelveAnchor"
	att.Parent = pillar
	att.WorldCFrame = CFrame.new(HubRiftPortal.promptPosition(pillar.Position, radius))
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = HubRiftPortal.PromptName
	prompt.ActionText = "Delve"
	prompt.ObjectText = "Central Rift"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX -- Controls.PromptGamepadKey
	prompt.ClickablePrompt = true -- touch: the prompt itself is the button
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = att
	prompt.Triggered:Connect(function(player: Player)
		onDelve(player)
	end)
	return prompt
end

return HubRiftPortal
