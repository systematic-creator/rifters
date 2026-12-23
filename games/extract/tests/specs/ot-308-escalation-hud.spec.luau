--!strict
return function(ctx: any)
	local Rift = ctx.loadModule(ctx.SHARED .. "RiftEscalation.luau")
	local Hud = ctx.loadModule(ctx.SHARED .. "EscalationHud.luau", {
		script = { Parent = { RiftEscalation = Rift } },
		require = function(module: any)
			return module
		end,
	})
	local endsAt = 1000
	local collapseAt = endsAt + Rift.CollapseSeconds
	local function packet(tier: any): any
		return { phase = "raid", escalation = tier, endsAt = endsAt, collapseAt = collapseAt }
	end

	ctx.test("Escalation is hidden outside overtime", function()
		ctx.eq(Hud.read(packet(0), endsAt), nil, "tier zero")
		ctx.eq(Hud.read(packet(1), endsAt - 1), nil, "early")
		ctx.eq(Hud.read(packet(5), collapseAt), nil, "collapsed")
		for _, phase in { "waiting", "deploying", "ended" } do
			local state = packet(1)
			state.phase = phase
			ctx.eq(Hud.read(state, endsAt), nil, phase)
		end
	end)

	ctx.test("Escalation follows each server tier and rounds remaining seconds up", function()
		for tier = 1, Rift.MaxTier do
			local now = endsAt + (tier - 1) * Rift.TierSeconds + 1.25
			local view = Hud.read(packet(tier), now)
			ctx.eq(view.tierText, `Rift Escalation {tier} / 5`, "tier")
			ctx.eq(view.collapseSeconds, math.ceil(collapseAt - now), "collapse")
			ctx.eq(view.nextSeconds, if tier == 5 then nil else 119, "next")
			ctx.check(string.find(view.text, if tier == 5 then "Collapse" else "Next tier 1:59", 1, true), "countdown")
		end
	end)

	ctx.test("Collapse warning begins at sixty seconds", function()
		ctx.eq(Hud.read(packet(5), collapseAt - 60.1).warning, false, "before")
		local view = Hud.read(packet(5), collapseAt - 60)
		ctx.check(view.warning, "warning")
		ctx.check(string.find(view.text, "Warning! Collapse 1:00", 1, true), "visible warning")
	end)

	ctx.test("Malformed escalation data hides the label", function()
		ctx.eq(Hud.read(nil, endsAt), nil, "missing")
		ctx.eq(Hud.read(packet(1), 0 / 0), nil, "invalid clock")
		for _, tier in { false, "2", -1, 1.5, 6, math.huge, 0 / 0 } do
			ctx.eq(Hud.read(packet(tier), endsAt), nil, "invalid tier")
		end
		for _, field in { "collapseAt", "endsAt" } do
			local state = packet(1)
			state[field] = "bad"
			ctx.eq(Hud.read(state, endsAt), nil, field)
		end
	end)
end
