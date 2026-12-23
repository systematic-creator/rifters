--!strict
-- Gives the three hub pillar prompts distinct labels and offsets on this
-- client only: the class dais prompt on DaisStone2, the Delve prompt and the
-- Convergence prompt. The server prompts stay unchanged for everyone else,
-- and this LocalScript never writes Enabled (the dais hide owns that), never
-- changes ActionText, key codes or MaxActivationDistance, and fires no
-- remotes. A prompt that does not exist is a quiet no-op.
local PillarPromptLabels = {}

export type Style = {
	objectText: string,
	uiOffset: Vector2,
}

-- Pure choice: the label and bubble offset for a prompt role or prompt name.
-- Unknown, nil or malformed keys are left alone (nil).
function PillarPromptLabels.styleFor(key: any): Style?
	if key == "dais" then
		return { objectText = "Rift dais: Choose class", uiOffset = Vector2.new(0, -64) }
	elseif key == "delve" or key == "DelvePrompt" then
		return { objectText = "Central Rift: Delve", uiOffset = Vector2.new(0, 0) }
	elseif key == "convergence" or key == "ConvergencePrompt" then
		return { objectText = "Rift pillar: Convergence", uiOffset = Vector2.new(0, 64) }
	end
	return nil
end

-- Applies the choice for `key` to one prompt. Returns whether it was styled.
function PillarPromptLabels.apply(prompt: ProximityPrompt?, key: any): boolean
	local style = PillarPromptLabels.styleFor(key)
	if not prompt or not style then
		return false
	end
	prompt.ObjectText = style.objectText
	prompt.UIOffset = style.uiOffset
	return true
end

local function findDaisPrompt(): ProximityPrompt?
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

local function findNamedPrompt(name: string): ProximityPrompt?
	local found = workspace:FindFirstChild(name, true)
	if found and found:IsA("ProximityPrompt") then
		return found :: ProximityPrompt
	end
	return nil
end

local function refresh()
	PillarPromptLabels.apply(findDaisPrompt(), "dais")
	PillarPromptLabels.apply(findNamedPrompt("DelvePrompt"), "delve")
	PillarPromptLabels.apply(findNamedPrompt("ConvergencePrompt"), "convergence")
end

local function start()
	workspace.DescendantAdded:Connect(function(child: Instance)
		if
			child.Name == "ClassDais"
			or child.Name == "DaisStone2"
			or child.Name == "DelveAnchor"
			or child.Name == "DelvePrompt"
			or child.Name == "Beacon"
			or child.Name == "ConvergencePrompt"
			or child:IsA("ProximityPrompt")
		then
			refresh()
		end
	end)
	refresh()
end

start()

return PillarPromptLabels
