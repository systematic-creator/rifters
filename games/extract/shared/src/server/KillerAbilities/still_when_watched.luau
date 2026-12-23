--!strict
-- KILLER ABILITY: still_when_watched. While chasing, the killer freezes (speed 0) as long
-- as any survivor is looking at it, and moves again the moment nobody is.
-- Params: freezeSeconds (each freeze lasts this long and is renewed every tick while
-- watched, so it ends at most this long after the last look; keep it short, ~0.3 s).
-- Uses only the ctx API (see games/extract/docs/killers.md), so Lune can test it.
--
-- Covers the chase. The stalk freeze is behavior.stalk.freezeWhenWatched (brain). The
-- runtime applies speed overrides only while chasing, so freezing while wandering or
-- investigating needs a brain flag (lead agent).
return {
	id = "still_when_watched",
	new = function(ctx: any, params: any)
		local frozen = false

		local function setFrozen(v: boolean)
			if frozen ~= v then
				frozen = v
				ctx.setAttribute("Frozen", v) -- client hook: stop the crawl animation
			end
		end

		return {
			tick = function(_dt: number, intent: any)
				if intent.state ~= "chase" then
					return
				end
				if ctx.isWatched() then
					ctx.setSpeedOverride(0, params.freezeSeconds)
					setFrozen(true)
				elseif frozen then
					ctx.clearSpeedOverride()
					setFrozen(false)
				end
			end,
			onState = function(_from: string, to: string)
				if to ~= "chase" and frozen then
					ctx.clearSpeedOverride()
					setFrozen(false)
				end
			end,
		}
	end,
}
