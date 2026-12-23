--!strict
-- KILLER ABILITY: laugh. On a cooldown, when survivors are within `radius`, the killer
-- laughs (sound `clown_laugh` plus a noise ping, so it is a tell players can hear) and
-- every survivor in range at that moment is revealed for `revealSeconds`: the killer
-- keeps learning where the nearest of them is, every `revealInterval`, and hunts them.
-- Params: radius, revealSeconds, revealInterval, noiseRadius, cooldown, firstDelay.
-- Uses only the ctx API (see games/extract/docs/killers.md), so Lune can test it.
--
-- The brain hunts one survivor at a time (ctx.reveal makes it hunt that player), so the
-- reveal refreshes the nearest revealed survivor instead of switching between all of them.

-- No laughing mid-attack, while stunned or while driven off.
local QUIET = { windup = true, attack = true, recover = true, stunned = true, retreat = true }

return {
	id = "laugh",
	new = function(ctx: any, params: any)
		local readyAt = ctx.now() + (params.firstDelay or 0)
		local revealed: { any } = {}
		local revealUntil = 0
		local nextReveal = 0

		local function revealNearest()
			local here = ctx.position()
			local best, bestDist = nil, math.huge
			for _, p in revealed do
				local pos = ctx.positionOf(p)
				if pos then
					local d = (pos - here).Magnitude
					if d < bestDist then
						best, bestDist = p, d
					end
				end
			end
			if best then
				ctx.reveal(best)
			end
		end

		return {
			tick = function(_dt: number, intent: any)
				if QUIET[intent.state] then
					return
				end
				local now = ctx.now()
				if now < revealUntil then
					if now >= nextReveal then
						nextReveal = now + params.revealInterval
						revealNearest()
					end
					return
				end
				if now < readyAt then
					return
				end
				local here = ctx.position()
				local inRange = {}
				for _, p in ctx.players() do
					local pos = ctx.positionOf(p)
					if pos and (pos - here).Magnitude <= params.radius then
						table.insert(inRange, p)
					end
				end
				if #inRange == 0 then
					return -- nobody to laugh at: keep the laugh ready
				end
				readyAt = now + params.cooldown
				revealed = inRange
				revealUntil = now + params.revealSeconds
				nextReveal = now + params.revealInterval
				ctx.playSound("clown_laugh")
				ctx.noise(here, params.noiseRadius)
				ctx.setAttribute("Laughing", true)
				ctx.after(math.min(params.revealSeconds, 2), function()
					ctx.setAttribute("Laughing", false)
				end)
				revealNearest()
			end,
			onState = function(_from: string, to: string)
				if to == "retreat" then
					revealUntil = 0 -- driven off: forget who it laughed at
					revealed = {}
				end
			end,
		}
	end,
}
