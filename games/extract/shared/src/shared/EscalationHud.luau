--!strict
local Rift = require(script.Parent.RiftEscalation)
local EscalationHud = {}

export type Readout = {
	tierText: string,
	nextSeconds: number?,
	collapseSeconds: number,
	warning: boolean,
	text: string,
}

local function finite(n: any): boolean
	return type(n) == "number" and n > -math.huge and n < math.huge
end

local function clock(seconds: number): string
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

-- nil hides the label. Keep the server's tier while waiting for a boundary update.
function EscalationHud.read(state: any, now: number): Readout?
	if type(state) ~= "table" or state.phase ~= "raid" or not finite(now) then
		return nil
	end
	local tier, endsAt, collapseAt = state.escalation, state.endsAt, state.collapseAt
	if
		not finite(tier)
		or tier % 1 ~= 0
		or tier < 1
		or tier > Rift.MaxTier
		or not finite(endsAt)
		or not finite(collapseAt)
		or endsAt <= 0
		or collapseAt ~= endsAt + Rift.CollapseSeconds
		or now < endsAt
		or now >= collapseAt
	then
		return nil
	end

	local remaining = math.ceil(collapseAt - now)
	local warning = remaining <= Rift.CollapseWarnSeconds
	local nextSeconds = if tier < Rift.MaxTier
		then math.max(0, math.ceil(tier * Rift.TierSeconds - (now - endsAt)))
		else nil
	local title = `Rift Escalation {tier} / {Rift.MaxTier}`
	local detail = `Collapse {clock(remaining)}`
	if warning then
		detail = "Warning! " .. detail
	elseif nextSeconds then
		detail = `Next tier {clock(nextSeconds)}`
	end
	return {
		tierText = title,
		nextSeconds = nextSeconds,
		collapseSeconds = remaining,
		warning = warning,
		text = title .. "\n" .. detail,
	}
end

return EscalationHud
