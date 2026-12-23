--!strict
-- KILLER ABILITY: blink (required by movement.mode = "blink"). While CHASING, on a
-- cooldown, when the hunted survivor's last known spot is between minTargetDistance and
-- maxTargetDistance away: a TELL first (`tellSound` and the model attribute "Blink" for
-- `tellSeconds`), then a short teleport toward that spot: at most `blinkDistance`, never
-- closer than `keepDistance`, and only along a clear line (stops short of walls; it does
-- not pass through them). Leaving the chase during the tell cancels the blink.
-- Params: cooldown, firstDelay, tellSeconds, tellSound, blinkDistance, keepDistance,
-- minTargetDistance, maxTargetDistance, groundOffset.
-- Uses only the ctx API (see games/extract/docs/killers.md), so Lune can test it.

local WALL_MARGIN = 2 -- studs kept from a wall in the way
local MIN_BLINK = 3 -- a shorter hop is not worth a blink

-- Roblox API calls stay in this small function: how far the killer can go from `from`
-- along `dir` (unit) before hitting something, up to `dist`. A fake ctx may provide
-- `clearDistance` instead.
local function clearDistance(ctx: any, from: Vector3, dir: Vector3, dist: number): number
	if ctx.clearDistance then
		return ctx.clearDistance(from, dir, dist)
	end
	local world = (workspace :: any) :: Workspace? -- nil outside Roblox (Lune tests)
	if not world then
		return dist
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { ctx.model }
	local hit = world:Raycast(from, dir * dist, params)
	return if hit then math.max(0, (hit.Position - from).Magnitude - WALL_MARGIN) else dist
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

return {
	id = "blink",
	new = function(ctx: any, params: any)
		local readyAt = 0
		local chaseSince = 0
		local pendingId = 0 -- bumped to cancel a blink still in its tell

		local function lastKnown(): Vector3?
			local brain = ctx.brain
			if brain and brain.lastSeenPos then
				return brain.lastSeenPos
			end
			local t = ctx.target()
			return if t then ctx.positionOf(t) else nil
		end

		local function blink(id: number)
			if id ~= pendingId then
				return -- cancelled
			end
			ctx.setAttribute("Blink", false)
			local goal = lastKnown()
			if not goal then
				return
			end
			local from = ctx.position()
			local delta = flat(goal - from)
			local dist = math.min(params.blinkDistance, delta.Magnitude - params.keepDistance)
			if dist < MIN_BLINK then
				return
			end
			local dir = delta.Unit
			dist = math.min(dist, clearDistance(ctx, from, dir, dist))
			if dist < MIN_BLINK then
				return -- a wall in the way: no phasing
			end
			local to = from + dir * dist
			ctx.teleportTo(Vector3.new(to.X, from.Y - params.groundOffset, to.Z))
		end

		return {
			tick = function(_dt: number, intent: any)
				if intent.state ~= "chase" then
					return
				end
				local now = ctx.now()
				if now < readyAt or now < chaseSince + (params.firstDelay or 0) then
					return
				end
				local goal = lastKnown()
				if not goal then
					return
				end
				local d = flat(goal - ctx.position()).Magnitude
				if d < params.minTargetDistance or d > params.maxTargetDistance then
					return
				end
				readyAt = now + params.cooldown
				pendingId += 1
				local id = pendingId
				ctx.setAttribute("Blink", true) -- client hook: shimmer
				ctx.playSound(params.tellSound)
				ctx.after(params.tellSeconds, function()
					blink(id)
				end)
			end,
			onState = function(_from: string, to: string)
				if to == "chase" then
					chaseSince = ctx.now()
				elseif pendingId > 0 then
					pendingId += 1 -- cancel a blink still in its tell
					ctx.setAttribute("Blink", false)
				end
			end,
		}
	end,
}
