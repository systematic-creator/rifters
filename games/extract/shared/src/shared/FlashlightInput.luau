--!strict
-- Flashlight button logic (pure, no Roblox APIs; tested offline).
-- The client binds one button (Controls "light": LB on a controller, F on a keyboard, the
-- on-screen Light button on touch) and asks this module what to do with each input event:
--   * only the press (Begin) toggles; release and cancel never do (no double toggle);
--   * nothing happens while a menu has the controller (the press goes to the menu);
--   * a second press within DebounceSeconds is ignored (two bindings, a bounce);
--   * the next state is based on what the player last asked for while the server's answer
--     is still on its way, so two quick presses do not send "on" twice;
--   * switching on with an empty battery sends nothing and says why.
export type State = { pending: boolean?, pendingAt: number, lastAt: number }
export type Result = { fire: boolean?, reason: string? } -- fire = the "on" value to send

local FlashlightInput = {}

FlashlightInput.DebounceSeconds = 0.2
FlashlightInput.PendingSeconds = 0.6 -- how long our own request outranks the replicated attribute

function FlashlightInput.new(): State
	return { pending = nil, pendingAt = -math.huge, lastAt = -math.huge }
end

function FlashlightInput.press(
	state: State,
	inputState: string,
	attributeOn: boolean,
	battery: number?,
	menuOpen: boolean,
	now: number
): Result
	if inputState ~= "Begin" then
		return {}
	end
	if menuOpen then
		return { reason = "menu" }
	end
	if now - state.lastAt < FlashlightInput.DebounceSeconds then
		return { reason = "debounce" }
	end
	local base = attributeOn
	if state.pending ~= nil and now - state.pendingAt < FlashlightInput.PendingSeconds then
		base = state.pending
	end
	local want = not base
	state.lastAt = now
	if want and (type(battery) ~= "number" or battery <= 0) then
		state.pending = nil
		return { reason = "empty" }
	end
	state.pending = want
	state.pendingAt = now
	return { fire = want }
end

-- The server's answer arrived (the FlashlightOn attribute changed): trust it again.
function FlashlightInput.confirmed(state: State)
	state.pending = nil
end

return FlashlightInput
