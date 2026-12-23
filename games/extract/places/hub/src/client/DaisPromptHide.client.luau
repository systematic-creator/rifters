--!strict
-- Hides the class dais "Choose class" prompt on this client once the local
-- Rifter has picked a class (OT-307). The server prompt in HubClassDais stays
-- enabled for everyone else; this LocalScript only flips the replicated
-- prompt's Enabled on this client, and only while the player's Class
-- attribute sanitizes to a valid picked class. It fires no remotes.
local DaisPromptHide = {}

-- Pure decision: a picked (valid) class hides the prompt; nil, unknown or
-- malformed values show it.
function DaisPromptHide.shouldHide(classValue: any, sanitize: (any) -> string?): boolean
	return sanitize(classValue) ~= nil
end

-- Applies the decision to one prompt. Returns whether it is now hidden.
function DaisPromptHide.apply(prompt: ProximityPrompt, classValue: any, sanitize: (any) -> string?): boolean
	local hide = DaisPromptHide.shouldHide(classValue, sanitize)
	prompt.Enabled = not hide
	return hide
end

local function findPrompt(): ProximityPrompt?
	local dais = workspace:FindFirstChild("ClassDais", true)
	if not dais then
		return nil
	end
	local stone = dais:FindFirstChild("DaisStone2")
	if not stone then
		return nil
	end
	local prompt = stone:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		return prompt :: ProximityPrompt
	end
	return nil
end

local function start()
	local Players = game:GetService("Players")
	local player = Players.LocalPlayer
	if not player then
		return
	end
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local ClassProfile = require(Shared:WaitForChild("ClassProfile"))
	local sanitize = ClassProfile.sanitize

	local function refresh()
		local prompt = findPrompt()
		if prompt then
			DaisPromptHide.apply(prompt, player:GetAttribute("Class"), sanitize)
		end
	end

	player:GetAttributeChangedSignal("Class"):Connect(refresh)
	workspace.DescendantAdded:Connect(function(child: Instance)
		if child.Name == "ClassDais" or child.Name == "DaisStone2" or child:IsA("ProximityPrompt") then
			refresh()
		end
	end)
	refresh()
end

start()

return DaisPromptHide
