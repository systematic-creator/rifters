--!strict
-- KILLER ABILITY: burst. A short sprint while chasing, when the target is at a middle
-- distance. Params (from the archetype): speed, duration, cooldown, minDistance, maxDistance.
-- Uses only the ctx API (see games/extract/docs/killers.md), so Lune can test it.
return {
	id = "burst",
	new = function(ctx: any, params: any)
		local readyAt = 0
		return {
			tick = function(_dt: number, intent: any)
				if intent.state ~= "chase" then
					return
				end
				local now = ctx.now()
				local d = ctx.targetDistance()
				if now >= readyAt and d and d >= params.minDistance and d <= params.maxDistance then
					readyAt = now + params.cooldown
					ctx.setSpeedOverride(params.speed, params.duration)
					ctx.setAttribute("Burst", true)
					ctx.after(params.duration, function()
						ctx.setAttribute("Burst", false)
					end)
				end
			end,
			onState = function(_from: string, to: string)
				if to ~= "chase" then
					ctx.clearSpeedOverride()
				end
			end,
		}
	end,
}
