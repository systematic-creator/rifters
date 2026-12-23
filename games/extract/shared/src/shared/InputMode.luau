--!strict
-- Input mode and touch-control layout (pure, no Roblox APIs; tested offline).
-- The client feeds it UserInputService.PreferredInput / LastInputType names and the
-- screen size; it decides whether touch buttons show and where they go so they never
-- cover Roblox's own jump button or the move-stick start zone.
export type Mode = string -- "touch" | "keyboard" | "gamepad"
export type Rect = { x: number, y: number, w: number, h: number }
export type Button = { x: number, y: number, size: number } -- centre and side, in pixels

local InputMode = {}

InputMode.Gap = 8
InputMode.Margin = 4
InputMode.MinButton = 44 -- smallest comfortable touch target
InputMode.StickStrip = 80 -- left-handed: free width kept in the move-stick zone

-- Enum.PreferredInput item name -> mode.
function InputMode.fromPreferred(name: string): Mode?
	if name == "Touch" then
		return "touch"
	elseif name == "KeyboardAndMouse" then
		return "keyboard"
	elseif name == "Gamepad" or name == "MicroGamepad" then
		return "gamepad"
	end
	return nil
end

-- Enum.UserInputType item name -> mode. Unknown types (focus, sensors, text) keep the
-- current mode; phones fire mouse movement after taps, so that never leaves touch.
function InputMode.fromInputType(name: string, current: Mode): Mode
	if name == "Touch" then
		return "touch"
	elseif string.sub(name, 1, 7) == "Gamepad" then
		return "gamepad"
	elseif name == "MouseMovement" then
		return if current == "touch" then "touch" else "keyboard"
	elseif name == "Keyboard" or name == "MouseWheel" or string.sub(name, 1, 11) == "MouseButton" then
		return "keyboard"
	end
	return current
end

function InputMode.showTouchButtons(mode: Mode): boolean
	return mode == "touch"
end

local function isSmall(w: number, h: number): boolean
	return math.min(w, h) <= 500
end

-- Roblox's default touch jump button (TouchJump in the PlayerModule).
function InputMode.jumpRect(w: number, h: number): Rect
	if isSmall(w, h) then
		return { x = w - 95, y = h - 90, w = 70, h = 70 }
	end
	return { x = w - 170, y = h - 210, w = 120, h = 120 }
end

-- Where the default dynamic thumbstick starts (left 40%, bottom two thirds).
function InputMode.thumbZone(w: number, h: number): Rect
	return { x = 0, y = h / 3, w = w * 0.4, h = h * 2 / 3 }
end

function InputMode.rectOf(b: Button): Rect
	return { x = b.x - b.size / 2, y = b.y - b.size / 2, w = b.size, h = b.size }
end

function InputMode.overlaps(a: Rect, b: Rect): boolean
	return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

local function fits(buttons: { [string]: Button }, w: number, h: number, topInset: number, avoid: { Rect }): boolean
	local list: { Rect } = {}
	for _, b in buttons do
		local r = InputMode.rectOf(b)
		if
			r.x < InputMode.Margin
			or r.y < topInset + InputMode.Margin
			or r.x + r.w > w - InputMode.Margin
			or r.y + r.h > h - InputMode.Margin
		then
			return false
		end
		for _, a in avoid do
			if InputMode.overlaps(r, a) then
				return false
			end
		end
		for _, other in list do
			if InputMode.overlaps(r, other) then
				return false
			end
		end
		table.insert(list, r)
	end
	return true
end

-- Right hand: a staircase around the jump button, left of and above it. Cell (cx, cy)
-- counts columns to the left and rows up; the first names get the cells nearest the thumb.
local CELLS = { { 1, 0 }, { 1, 1 }, { 0, 1 }, { 2, 0 }, { 2, 1 }, { 0, 2 }, { 3, 0 }, { 1, 2 } }

local function arc(names: { string }, w: number, h: number, size: number): { [string]: Button }
	local j = InputMode.jumpRect(w, h)
	local cx, cy = j.x + j.w / 2, j.y + j.h / 2
	local gap = InputMode.Gap
	local first = math.max(j.w / 2 + gap + size / 2, size + gap) -- jump centre to the first cell
	local function offset(k: number): number
		return if k == 0 then 0 else first + (k - 1) * (size + gap)
	end
	local out: { [string]: Button } = {}
	for i, name in names do
		local cell = CELLS[i]
		out[name] = { x = cx - offset(cell[1]), y = cy - offset(cell[2]), size = size }
	end
	return out
end

-- Left hand: a two-column grid on the left edge, low on the screen. The move stick still
-- starts in the part of its zone to the right of the grid (Roblox keeps it on the left).
local function grid(names: { string }, _w: number, h: number, size: number): { [string]: Button }
	local gap = InputMode.Gap
	local rows = math.ceil(#names / 2)
	local out: { [string]: Button } = {}
	for i, name in names do
		local col = (i - 1) % 2
		local row = (i - 1) // 2
		out[name] = {
			x = InputMode.Margin + gap + size / 2 + col * (size + gap),
			y = h - InputMode.Margin - gap - size / 2 - (rows - 1 - row) * (size + gap),
			size = size,
		}
	end
	return out
end

-- Button centres for a w x h screen (pixels, below topInset). Shrinks the buttons when
-- the requested scale does not fit, down to MinButton.
function InputMode.layout(
	names: { string },
	w: number,
	h: number,
	topInset: number,
	buttonScale: number,
	leftHanded: boolean
): { [string]: Button }
	local base = if isSmall(w, h) then 56 else 72
	local size = math.max(InputMode.MinButton, math.floor(base * buttonScale))
	local zone = InputMode.thumbZone(w, h)
	local avoid = { InputMode.jumpRect(w, h) }
	if leftHanded then
		-- keep a strip of the stick zone free to the right of the grid
		local free = InputMode.StickStrip
		table.insert(avoid, { x = zone.w - free, y = 0, w = free, h = h })
	else
		table.insert(avoid, zone)
	end
	local out = {}
	while true do
		out = if leftHanded then grid(names, w, h, size) else arc(names, w, h, size)
		if size <= InputMode.MinButton or fits(out, w, h, topInset, avoid) then
			return out
		end
		size = math.max(InputMode.MinButton, size - 4)
	end
end

-- The rectangle (pixels, below the top bar) a modal panel such as the backpack grid may use.
-- Touch: the widest vertical band that overlaps neither the move-stick zone, Roblox's jump
-- button nor any touch button, so a panel never sits under a thumb or an action button.
-- Keyboard and gamepad have no touch cluster: a narrow panel at the right edge.
function InputMode.panelRect(
	names: { string },
	w: number,
	h: number,
	mode: Mode,
	buttonScale: number,
	leftHanded: boolean
): Rect
	local height = math.max(120, math.min(h - 2 * InputMode.Gap, 340))
	if mode ~= "touch" then
		local width = math.min(316, w * 0.3)
		return { x = w - width - InputMode.Gap, y = InputMode.Gap, w = width, h = height }
	end
	local avoid: { Rect } = { InputMode.jumpRect(w, h) }
	for _, b in InputMode.layout(names, w, h, 0, buttonScale, leftHanded) do
		table.insert(avoid, InputMode.rectOf(b))
	end
	local zone = InputMode.thumbZone(w, h)
	if leftHanded then
		local free = InputMode.StickStrip
		table.insert(avoid, { x = zone.w - free, y = 0, w = free, h = h })
	else
		table.insert(avoid, zone)
	end
	table.sort(avoid, function(a: Rect, b: Rect): boolean
		return a.x < b.x
	end)
	-- free x-intervals between the (merged) avoided bands
	local bestLo, bestHi = 0, 0
	local cursor = 0
	local function consider(lo: number, hi: number)
		if hi - lo > bestHi - bestLo then
			bestLo, bestHi = lo, hi
		end
	end
	for _, r in avoid do
		if r.x > cursor then
			consider(cursor, r.x)
		end
		cursor = math.max(cursor, r.x + r.w)
	end
	if cursor < w then
		consider(cursor, w)
	end
	local lo, hi = bestLo + InputMode.Gap, bestHi - InputMode.Gap
	local width = math.max(160, math.min(hi - lo, 380))
	return { x = lo + (hi - lo - width) / 2, y = InputMode.Gap, w = width, h = height }
end

-- Mode at startup, from what the device reports (the preferred input then takes over).
function InputMode.initial(touch: boolean, keyboard: boolean, gamepad: boolean, tenFoot: boolean): Mode
	if tenFoot then
		return "gamepad"
	elseif touch and not keyboard then
		return "touch"
	elseif gamepad and not keyboard and not touch then
		return "gamepad"
	end
	return "keyboard"
end

-- Controller hints are drawn only for a gamepad player who has not turned them off.
function InputMode.showHints(mode: Mode, enabled: boolean): boolean
	return mode == "gamepad" and enabled
end

-- On consoles, Roblox turns the D-pad into GUI selection (GuiNavigationEnabled and
-- AutoSelectGuiEnabled) even when no panel is open. That ate the flashlight, drop and
-- settings binds (D-pad Up / Down / Right) in the owner's Xbox playtest; since then the light
-- is on LB, Drop on RS and Settings in the menus (OT-151), so no world action uses the D-pad.
-- Keep GUI navigation off during gameplay; turn it on only while a controller user is in a panel.
function InputMode.guiNavigation(mode: Mode, panelOpen: boolean): boolean
	return mode == "gamepad" and panelOpen
end

-- Touch and gamepad players start with the backpack closed (it is a screen of its own).
function InputMode.compactBag(mode: Mode): boolean
	return mode ~= "keyboard"
end

-- TV-safe margin as a fraction of the screen on every side (about 5 %), consoles only.
function InputMode.safeMargin(tenFoot: boolean): number
	return if tenFoot then 0.05 else 0
end

-- The margin to use right now: consoles (10-foot) always, and any player whose last input
-- was a controller (a pad on a TV-connected PC, Xbox app) so panels never touch the edges.
function InputMode.safeMarginFor(tenFoot: boolean, mode: Mode): number
	return if tenFoot or mode == "gamepad" then 0.05 else 0
end

-- Smallest text size (before UIScale) for the 10-foot UI.
function InputMode.minText(tenFoot: boolean): number
	return if tenFoot then 18 else 0
end

-- UIScale for the HUD: designed at about 1000x560; phones get smaller panels, big
-- screens a little bigger, TVs (10-foot) clearly bigger, then the player's own hudScale.
function InputMode.hudScale(w: number, h: number, userScale: number, tenFoot: boolean?): number
	local fit = math.min(w / 1000, h / 560)
	local base = if tenFoot then math.clamp(fit * 0.75, 1.25, 1.5) else math.clamp(fit, 0.8, 1.15)
	return math.clamp(base * userScale, 0.55, if tenFoot then 1.9 else 1.45)
end

-- HUD content rects, in the same inset-relative screen pixels as layout(). Backdrops
-- (chase edge and result dimmer) are non-interactive and deliberately not rects here.
export type RaidHudRects = {
	timer: Rect,
	status: Rect,
	meters: Rect,
	extract: Rect,
	bag: Rect,
	popup: Rect,
	result: Rect,
}

function InputMode.raidHudRects(
	names: { string },
	w: number,
	h: number,
	mode: Mode,
	buttonScale: number,
	leftHanded: boolean,
	scale: number,
	safeMargin: number?
): RaidHudRects
	local pad = InputMode.Gap
	local mx, my = w * (safeMargin or 0), h * (safeMargin or 0)
	local left, right = mx + pad, w - mx - pad
	local top, bottom = my + pad, h - my - pad
	local avoid: { Rect } = {}
	if mode == "touch" then
		table.insert(avoid, InputMode.jumpRect(w, h))
		table.insert(avoid, InputMode.thumbZone(w, h))
		for _, button in InputMode.layout(names, w, h, 0, buttonScale, leftHanded) do
			table.insert(avoid, InputMode.rectOf(button))
		end
		table.sort(avoid, function(a: Rect, b: Rect): boolean
			return a.x < b.x
		end)
	end

	-- Project just the obstacles that share this row into horizontal intervals.
	-- Keep the requested width if possible, then pick the placement nearest the anchor.
	local function fit(x: number, y: number, width: number, height: number): Rect
		local hh = math.clamp(height, 0, math.max(0, bottom - top))
		local yy = math.clamp(y, top, math.max(top, bottom - hh))
		local best: Rect = { x = left, y = yy, w = 0, h = hh }
		local distance = math.huge
		local cursor = left
		local function consider(lo: number, hi: number)
			local ww = math.min(width, hi - lo)
			if ww <= 0 then
				return
			end
			local xx = math.clamp(x - ww / 2, lo, math.max(lo, hi - ww))
			local d = math.abs(xx + ww / 2 - x)
			if ww > best.w or (ww == best.w and d < distance) then
				best = { x = xx, y = yy, w = ww, h = hh }
				distance = d
			end
		end
		for _, r in avoid do
			if r.y - pad < yy + hh and yy < r.y + r.h + pad then
				consider(cursor, math.min(right, r.x - pad))
				cursor = math.max(cursor, r.x + r.w + pad)
			end
		end
		consider(cursor, right)
		return best
	end

	local s = math.max(0.1, scale)
	local timer = fit(w / 2, top, 228 * s, 34 * s)
	local status = fit(w / 2, timer.y + timer.h + pad, 360 * s, 24 * s)
	local meters = fit(w / 2, bottom - 48 * s, 244 * s, 48 * s)
	local extract = fit(w / 2, math.max(h * 0.36, status.y + status.h + pad), 240 * s, 64 * s)
	local slotPanel = InputMode.panelRect(names, w, h, mode, buttonScale, leftHanded)
	local bag = fit(slotPanel.x + slotPanel.w / 2, top, slotPanel.w, slotPanel.h)
	local popup = fit(bag.x - 150 * s - pad, h * 0.24, 300 * s, 190 * s)
	if mode == "touch" and (popup.w < math.min(220 * s, bag.w) or InputMode.overlaps(bag, popup)) then
		-- On a narrow screen the detail replaces part of the bag rather than
		-- intruding into the touch controls on either side.
		popup = fit(bag.x + bag.w / 2, h * 0.24, math.min(300 * s, bag.w), 190 * s)
	end

	return {
		timer = timer,
		status = status,
		meters = meters,
		extract = extract,
		bag = bag,
		popup = popup,
		result = fit(w / 2, h * 0.32, 340 * s, 74 * s),
	}
end

return InputMode
