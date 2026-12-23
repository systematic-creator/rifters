--!strict
-- Raid camera mode rules (pure, no Roblox APIs; tested offline).
-- Third person is the default in every raid (the hub never uses this module and stays
-- third person). In a raid the player may toggle into first person and back with the
-- on-screen View button, the keyboard key, the controller key, or the mouse wheel:
-- scrolling fully in enters first person and scrolling out returns to third person.
-- A modal panel blocks entry into first person but always allows an exit. The choice is client-only: it never changes combat,
-- movement or server rules, and it needs no remote.
export type Mode = string -- "third" | "first"
export type State = { mode: Mode }

local CameraRules = {}

CameraRules.Third = "third"
CameraRules.First = "first"
CameraRules.DefaultMode = CameraRules.Third

-- Spare inputs (checked against shared/Controls.luau): E hit/use, LeftShift run,
-- F light, G drop and B bag are bound, and Q / R / Z / X are the planned skill keys,
-- so V is free. On a controller every face and shoulder button is taken (LB is the
-- flashlight today and the planned skill menu, L3 is the planned flashlight), the
-- D-pad only moves the selection inside a panel, and Start / Select belong to the
-- Roblox menu; DPadDown is therefore the spare raid input, and the client passes it
-- through to panel navigation even when leaving first person.
CameraRules.KeyboardKey = "V"
CameraRules.GamepadKey = "DPadDown"
CameraRules.TouchAction = "EX_Camera"
CameraRules.TouchTitle = "View"
CameraRules.MinTouchTarget = 44 -- px, docs/ui-style.md section 2

-- Zoom distances (studs) the client applies for each mode. Third person stops at
-- ThirdMinZoom, so one more wheel tick in is the "fully in" toggle; first person
-- locks the zoom at FirstZoom and any wheel tick out returns to third person.
CameraRules.ThirdMinZoom = 8
CameraRules.ThirdMaxZoom = 128
CameraRules.FirstZoom = 0.5

function CameraRules.new(): State
	return { mode = CameraRules.DefaultMode }
end

function CameraRules.isFirst(mode: Mode): boolean
	return mode == CameraRules.First
end

-- Panels only block entry into first person.
function CameraRules.toggle(state: State, modalOpen: boolean): Mode
	if modalOpen and state.mode == CameraRules.Third then
		return state.mode
	end
	state.mode = if state.mode == CameraRules.First then CameraRules.Third else CameraRules.First
	return state.mode
end

-- Mouse wheel: scroll fully in (already at the third-person minimum zoom) to enter
-- first person; scroll out at any time in first person to return. Returns the mode.
function CameraRules.wheel(state: State, delta: number, zoom: number, modalOpen: boolean): Mode
	if not modalOpen and delta > 0 and state.mode == CameraRules.Third and zoom <= CameraRules.ThirdMinZoom + 0.01 then
		state.mode = CameraRules.First
	elseif delta < 0 and state.mode == CameraRules.First then
		state.mode = CameraRules.Third
	end
	return state.mode
end

-- Every raid start, respawn and death goes back to the default.
function CameraRules.reset(state: State): Mode
	state.mode = CameraRules.DefaultMode
	return state.mode
end

function CameraRules.zoomFor(mode: Mode): (number, number)
	if mode == CameraRules.First then
		return CameraRules.FirstZoom, CameraRules.FirstZoom
	end
	return CameraRules.ThirdMinZoom, CameraRules.ThirdMaxZoom
end

-- Should this local character descendant hide in first person? The head, the face
-- and accessories (hats, hair) hide only for the local player; the held EX_Weapon
-- (server/Melee.luau) never hides, so it stays visible and readable up close.
-- `inAccessory` says an ancestor (below the character) is an Accessory.
function CameraRules.shouldHide(name: string, className: string, inAccessory: boolean): boolean
	if name == "EX_Weapon" then
		return false
	end
	if inAccessory then
		return className == "Part" or className == "MeshPart" or className == "Decal"
	end
	if name == "Head" then
		return className == "Part" or className == "MeshPart"
	end
	if name == "Face" then
		return className == "Decal"
	end
	return false
end

return CameraRules
