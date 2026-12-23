--!strict
-- KILLER ABILITY: erratic. While chasing, the killer weaves in an unsteady rhythm instead
-- of a straight run: a LURCH (fast, `lurchSpeed`), then a STUMBLE (near stop,
-- `stumbleSpeed`; 0 is a legal pause), then a STEADY stretch at its normal runSpeed, and
-- again. Lurches start only when the target is between minDistance and maxDistance.
-- Params: lurchSpeed, lurchSeconds, stumbleSpeed, stumbleSeconds, steadySeconds
-- ({min, max} ranges, picked at random each time), minDistance, maxDistance.
-- Uses only the ctx API (see games/extract/docs/killers.md), so Lune can test it.

local function pick(range: { number }): number
	return range[1] + math.random() * (range[2] - range[1])
end

return {
	id = "erratic",
	new = function(ctx: any, params: any)
		local phase = "steady"
		local phaseUntil = 0

		local function enter(name: string, speed: number?, seconds: number)
			phase = name
			phaseUntil = ctx.now() + seconds
			if speed then
				ctx.setSpeedOverride(speed, seconds)
			end
			ctx.setAttribute("Erratic", name) -- client hook: lurch / stumble animation
		end

		return {
			tick = function(_dt: number, intent: any)
				if intent.state ~= "chase" or ctx.now() < phaseUntil then
					return
				end
				if phase == "lurch" then
					enter("stumble", params.stumbleSpeed, pick(params.stumbleSeconds))
				elseif phase == "stumble" then
					enter("steady", nil, pick(params.steadySeconds))
				else
					local d = ctx.targetDistance()
					if d and d >= params.minDistance and d <= params.maxDistance then
						enter("lurch", params.lurchSpeed, pick(params.lurchSeconds))
					end
				end
			end,
			onState = function(_from: string, to: string)
				if to ~= "chase" then
					ctx.clearSpeedOverride()
					phase = "steady"
					phaseUntil = 0
					ctx.setAttribute("Erratic", "steady")
				end
			end,
		}
	end,
}
