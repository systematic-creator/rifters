--!strict
-- Noise events that threats can hear: footsteps, sprinting, looting, extraction.
local Noise = {}

export type NoiseEvent = { position: Vector3, radius: number, kind: string, at: number }

local events: { NoiseEvent } = {}
local KEEP_SECONDS = 3

-- OT-293 (D170): a damper scales a noise's radius before it is kept: Stealth sets one that
-- quiets a crouching or vanished Rifter's own steps, loot and searches. Callers of emit and
-- heardAt are unchanged; with no damper every radius is as given.
export type Damper = (position: Vector3, radius: number, kind: string) -> number
local damper: Damper? = nil

function Noise.setDamper(fn: Damper?)
	damper = fn
end

function Noise.emit(position: Vector3, radius: number, kind: string)
	if damper then
		local ok, scaled = pcall(damper, position, radius, kind)
		if ok and type(scaled) == "number" and scaled == scaled and scaled >= 0 then
			radius = math.min(radius, scaled) -- a damper only ever quiets
		end
	end
	table.insert(events, { position = position, radius = radius, kind = kind, at = os.clock() })
	local cutoff = os.clock() - KEEP_SECONDS
	while #events > 0 and events[1].at < cutoff do
		table.remove(events, 1)
	end
end

-- Loudest noise since `since` that can be heard at `position` (nil if none).
-- `hearing` scales every radius (a killer archetype's senses.hearing).
function Noise.heardAt(position: Vector3, since: number, hearing: number?): NoiseEvent?
	local mult = hearing or 1
	local best: NoiseEvent? = nil
	local bestScore = 0
	for _, e in events do
		if e.at >= since then
			local d = (e.position - position).Magnitude
			if d <= e.radius * mult then
				local score = e.radius * mult - d
				if score > bestScore then
					best = e
					bestScore = score
				end
			end
		end
	end
	return best
end

return Noise
