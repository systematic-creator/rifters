--!strict
-- Subtitles for key sounds (OT-158; ui-style.md "Captions"). Pure: no Roblox state and no
-- requires, tested offline. client/CaptionsHud.luau watches for the sounds the player already
-- hears (the same Sounds keys; no new remote) and shows one short line at a time.
--   * Only critical cues are captioned: a chase starting, the extract countdown and finish, a
--     boss blink, a trap arming and snapping, a Shade flicker, a low flashlight battery, a
--     door slammed by a killer, the Clown's laugh and the Killer Doll's music box.
--   * Lines are short, plain and never gory. Each shows for 1.5 to 2.5 seconds; a new cue
--     replaces the line on screen, and the same cue again only extends it.
--   * A 3D sound is captioned only when the player could hear it (inside its roll-off).
local Captions = {}

export type Cue = { text: string, seconds: number }
export type Rect = { x: number, y: number, w: number, h: number }

Captions.Cues = table.freeze({
	chase_stinger = table.freeze({ text = "[Chase] Something is after you", seconds = 2.5 }),
	chase_butcher = table.freeze({ text = "[Chase] Something is after you", seconds = 2.5 }),
	chase_calliope = table.freeze({ text = "[Chase] Something is after you", seconds = 2.5 }),
	chase_music_box = table.freeze({ text = "[Chase] Something is after you", seconds = 2.5 }),
	chase_slasher = table.freeze({ text = "[Chase] Something is after you", seconds = 2.5 }),
	chase_choir = table.freeze({ text = "[Chase] Something is after you", seconds = 2.5 }),
	chase_hum = table.freeze({ text = "[Chase] Something is after you", seconds = 2.5 }),
	chase_drums = table.freeze({ text = "[Chase] Something is after you", seconds = 2.5 }),
	extract_beep = table.freeze({ text = "[Beeping] Extracting, stay in the zone", seconds = 1.5 }),
	extract_done = table.freeze({ text = "[Chime] Extracted", seconds = 2 }),
	bride_blink = table.freeze({ text = "[Shimmer] Phantom Bride blink", seconds = 2 }),
	trap_arm = table.freeze({ text = "[Click] A trap is armed nearby", seconds = 2 }),
	shade_flicker = table.freeze({ text = "[Flicker] The Shade noticed a light", seconds = 2 }),
	trap_snap = table.freeze({ text = "[Snap] A trap closes nearby", seconds = 2 }),
	battery_low = table.freeze({ text = "[Click] Flashlight battery low", seconds = 2.5 }),
	door_slam = table.freeze({ text = "[Slam] A door is forced open", seconds = 2 }),
	clown_laugh = table.freeze({ text = "[Laugh] A clown's laugh reveals you", seconds = 2 }),
	doll_music_box = table.freeze({ text = "[Music] A music box plays nearby", seconds = 2 }),
} :: { [string]: Cue })

Captions.MinSeconds = 1.5
Captions.MaxSeconds = 2.5
Captions.MaxChars = 40
Captions.Width = 300 -- HUD units (x hudScale); never wider than the meters row below it
Captions.Height = 44
Captions.MinText = 16 -- text floor; Ui.minText raises it to 18 on consoles

-- The caption for a sound key, or nil (unknown, empty or not a critical cue).
function Captions.line(key: any): string?
	if type(key) ~= "string" or key == "" then
		return nil
	end
	local cue = Captions.Cues[key]
	return if cue then cue.text else nil
end

-- How long a cue's line stays up (seconds), or 0 for a key without a caption.
function Captions.seconds(key: any): number
	local cue = if type(key) == "string" then Captions.Cues[key] else nil
	if not cue then
		return 0
	end
	return math.clamp(cue.seconds, Captions.MinSeconds, Captions.MaxSeconds)
end

-- Is a sound audible here? A 2D sound (no position) always is; a 3D one within its roll-off.
function Captions.audible(distance: number?, rollOff: number?): boolean
	if distance == nil then
		return true
	end
	return distance <= (rollOff or 120)
end

export type Showing = { key: string, text: string, untilAt: number }

-- One line at a time: what is on screen after `key` plays at `now` (nil key or no caption:
-- unchanged). The same cue extends its line; another cue replaces it.
function Captions.push(current: Showing?, key: string?, now: number): Showing?
	local text = Captions.line(key)
	if text == nil or key == nil then
		return current
	end
	local untilAt = now + Captions.seconds(key)
	if current and current.key == key then
		return { key = key, text = text, untilAt = math.max(current.untilAt, untilAt) }
	end
	return { key = key, text = text, untilAt = untilAt }
end

-- The line to draw at `now` ("" once it has expired).
function Captions.visible(current: Showing?, now: number): string
	if current and now < current.untilAt then
		return current.text
	end
	return ""
end

-- Where the caption goes (screen pixels, the same coordinates as InputMode.raidHudRects):
-- centred just above the meters row (which already keeps clear of the touch buttons, the
-- move stick and the jump button), no wider than it, never above the extract countdown and
-- always inside the safe area. The timer is at the top and the hint stack at the right edge.
function Captions.rect(meters: Rect, extract: Rect, safe: Rect, scale: number, gap: number): Rect
	local s = math.max(0.1, scale)
	local w = math.min(Captions.Width * s, meters.w, safe.w)
	local h = Captions.Height * s
	local x = meters.x + (meters.w - w) / 2
	local y = meters.y - gap - h
	y = math.max(y, extract.y + extract.h + gap, safe.y)
	x = math.clamp(x, safe.x, math.max(safe.x, safe.x + safe.w - w))
	return { x = x, y = y, w = w, h = h }
end

return Captions
