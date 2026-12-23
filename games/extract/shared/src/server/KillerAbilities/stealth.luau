--!strict
-- KILLER ABILITY: stealth. While STALKING, the killer's model fades to
-- `stalkTransparency` over `fadeSeconds` (its "Eye" parts only to `eyeTransparency`, so
-- it can still be spotted). The moment it leaves the stalk (chase, and so before any
-- attack) it is fully visible again: that snap back is the tell.
-- Params: stalkTransparency, eyeTransparency, fadeSeconds.
-- Uses only the ctx API (see games/extract/docs/killers.md), so Lune can test it.

-- Roblox API calls stay in this small function. Each visible part keeps its own base
-- transparency (`base`), and `t` (0 = as built, 1 = gone) is applied on top of it.
local function applyFade(model: any, base: { [any]: number }, t: number, eyeT: number)
	if typeof(model) ~= "Instance" then
		return
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			if base[d] == nil then
				base[d] = d.Transparency
			end
			local amount = if d.Name == "Eye" then math.min(t, eyeT) else t
			d.Transparency = base[d] + (1 - base[d]) * amount
		end
	end
end

return {
	id = "stealth",
	new = function(ctx: any, params: any)
		local base: { [any]: number } = {}
		local current = 0
		local goal = 0

		local function set(t: number)
			if t ~= current then
				current = t
				applyFade(ctx.model, base, t, params.eyeTransparency)
				ctx.setAttribute("Stealth", t) -- client hook (shimmer, whispers)
			end
		end

		return {
			tick = function(dt: number, _intent: any)
				if current < goal then
					set(math.min(goal, current + goal * dt / params.fadeSeconds))
				end
			end,
			onState = function(_from: string, to: string)
				if to == "stalk" then
					goal = params.stalkTransparency
				else
					goal = 0
					set(0) -- visible at once: the tell before a chase or an attack
				end
			end,
			fade = function(): number -- read-only, for tests
				return current
			end,
		}
	end,
}
