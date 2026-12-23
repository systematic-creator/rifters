--!strict
-- TV-safe layout math (pure, no Roblox APIs; tested offline).
-- Consoles on a TV can crop the edges of the picture (overscan), so every hub panel has to
-- sit inside a title-safe area (about 5 % of the screen on each side) and never be larger
-- than that area. All rects are in pixels; `Rect` is the same shape as InputMode.Rect.
export type Rect = { x: number, y: number, w: number, h: number }

local SafeArea = {}

SafeArea.Pad = 8 -- gap kept between a panel and the edge of the safe area
SafeArea.TopReserve = 60 -- the gear button (44 px at 8 px) sits in the top right corner
SafeArea.HintReserve = 112 -- the controller hint stack (up to three rows) at the bottom right

-- The title-safe rectangle of a w x h screen: `margin` (0.05 = 5 %) cut from every side.
function SafeArea.area(w: number, h: number, margin: number): Rect
	local m = math.clamp(margin, 0, 0.25)
	local mx, my = w * m, h * m
	return { x = mx, y = my, w = math.max(0, w - 2 * mx), h = math.max(0, h - 2 * my) }
end

-- The same area in HUD units for a frame that lives inside the safe padding (a UIScale of
-- `scale` on the root): its size is what a child can use, with its own origin at 0, 0.
function SafeArea.content(w: number, h: number, scale: number, margin: number): (number, number)
	local s = math.max(0.1, scale)
	local a = SafeArea.area(w, h, margin)
	return a.w / s, a.h / s
end

-- Moves (and, if it is too big, shrinks) `r` so it lies fully inside `area`.
function SafeArea.clampRect(r: Rect, area: Rect): Rect
	local w = math.clamp(r.w, 0, area.w)
	local h = math.clamp(r.h, 0, area.h)
	return {
		x = math.clamp(r.x, area.x, area.x + area.w - w),
		y = math.clamp(r.y, area.y, area.y + area.h - h),
		w = w,
		h = h,
	}
end

function SafeArea.inside(r: Rect, area: Rect): boolean
	local eps = 1e-6
	return r.x >= area.x - eps
		and r.y >= area.y - eps
		and r.x + r.w <= area.x + area.w + eps
		and r.y + r.h <= area.y + area.h + eps
end

-- Size of a docked panel: the wanted size, never above the max and never above the free
-- space of the safe area (after the pad on both sides and the reserved top/bottom bands).
function SafeArea.panelSize(
	freeW: number,
	freeH: number,
	wantW: number,
	wantH: number,
	maxW: number?,
	maxH: number?
): (number, number)
	local pad = SafeArea.Pad
	local w = math.min(wantW, maxW or wantW, math.max(0, freeW - 2 * pad))
	local h = math.min(wantH, maxH or wantH, math.max(0, freeH - 2 * pad))
	return w, h
end

-- A panel docked to the right edge of `area`, centred in the band between the top reserve
-- (gear button) and the bottom reserve (controller hints). Always inside `area`.
function SafeArea.dockRight(
	area: Rect,
	wantW: number,
	wantH: number,
	maxW: number?,
	maxH: number?,
	reserveTop: number?,
	reserveBottom: number?
): Rect
	local pad = SafeArea.Pad
	local top, bottom = reserveTop or 0, reserveBottom or 0
	local w, h = SafeArea.panelSize(area.w, area.h - top - bottom, wantW, wantH, maxW, maxH)
	local bandH = math.max(0, area.h - top - bottom)
	local rect: Rect = {
		x = area.x + area.w - pad - w,
		y = area.y + top + (bandH - h) / 2,
		w = w,
		h = h,
	}
	return SafeArea.clampRect(rect, area)
end

-- A panel centred in `area` (modals: settings, confirmations, first-raid tips).
function SafeArea.centered(area: Rect, wantW: number, wantH: number, maxW: number?, maxH: number?): Rect
	local w, h = SafeArea.panelSize(area.w, area.h, wantW, wantH, maxW, maxH)
	return SafeArea.clampRect({ x = area.x + (area.w - w) / 2, y = area.y + (area.h - h) / 2, w = w, h = h }, area)
end

return SafeArea
