--!strict
-- Quick Search hold inputs (D399, D408). Key names follow Enum.KeyCode.
export type Binding = { key: string, modifier: string? }
export type TouchButton = { contextual: boolean, slot: string }

local QuickSearchInput = {}

function QuickSearchInput.default(mode: string): (Binding | TouchButton)?
	if mode == "keyboard" then
		return { key = "LeftAlt" }
	elseif mode == "gamepad" then
		return { modifier = "ButtonR1", key = "ButtonX" }
	elseif mode == "touch" then
		return { contextual = true, slot = "use" }
	end
	return nil
end

local function reserved(key: string?): boolean
	return key == "ButtonStart" or key == "ButtonSelect"
end

-- Pass only other actions available in the same context. X alone stays Search.
function QuickSearchInput.rebindConflict(candidate: Binding, active: { Binding }): string?
	if reserved(candidate.key) or reserved(candidate.modifier) then
		return "reserved"
	end
	for _, binding in active do
		if candidate.key == binding.key and candidate.modifier == binding.modifier then
			return "clash"
		end
	end
	return nil
end

function QuickSearchInput.showPhoneButton(nearby: boolean, searchable: boolean): boolean
	return nearby and searchable
end

return QuickSearchInput
