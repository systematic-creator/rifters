--!strict
-- KILLER ABILITY: music_box. A tell: the killer plays `doll_music_box` on a cooldown while
-- it is stalking, or while any survivor is within `radius`, so players hear it before
-- they see it. Silent while stunned or driven off.
-- Params: radius, cooldown, firstDelay.
-- Uses only the ctx API (see games/extract/docs/killers.md), so Lune can test it.

local SILENT = { stunned = true, retreat = true }

return {
	id = "music_box",
	new = function(ctx: any, params: any)
		local readyAt = ctx.now() + (params.firstDelay or 0)

		local function someoneNear(): boolean
			local here = ctx.position()
			for _, p in ctx.players() do
				local pos = ctx.positionOf(p)
				if pos and (pos - here).Magnitude <= params.radius then
					return true
				end
			end
			return false
		end

		return {
			tick = function(_dt: number, intent: any)
				if SILENT[intent.state] then
					return
				end
				local now = ctx.now()
				if now < readyAt then
					return
				end
				if intent.state == "stalk" or someoneNear() then
					readyAt = now + params.cooldown
					ctx.playSound("doll_music_box")
				end
			end,
		}
	end,
}
