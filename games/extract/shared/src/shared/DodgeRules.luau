--!strict
-- Dodge / dash rules (OT-286, Bible rev 39 D169, section 3.2). Pure: no Roblox APIs; the
-- server (Movement.dodge via ClassSkills) applies them. A dodge is a short server-set
-- WalkSpeed burst in the direction the Rifter is already moving, so the character still
-- collides with walls (no teleport) and the anti-cheat reads the speed the server set.
local DodgeRules = {}

DodgeRules.Distance = 10 -- studs covered by the burst
DodgeRules.Duration = 0.25 -- seconds of the burst
DodgeRules.Cooldown = 3 -- seconds between dodges
DodgeRules.StaminaCost = 1.5 -- seconds of sprint stamina (Config.StaminaMax = 6)
-- The brief i-frame window: the server marks the Rifter `Dodging` for this long. Damage code
-- that honours it is a follow-up (this listing's scope ends at the mark).
DodgeRules.IFrames = 0.2

-- The burst speed in studs per second.
function DodgeRules.speed(): number
	return DodgeRules.Distance / DodgeRules.Duration
end

-- Seconds until the next dodge (0 when ready).
function DodgeRules.cooldownLeft(now: number, lastAt: number?): number
	if not lastAt then
		return 0
	end
	return math.max(0, DodgeRules.Cooldown - (now - lastAt))
end

-- Whether a dodge may start, and why not. `minAfter` is the stamina that must be left after
-- paying (Config.StaminaMinToSprint), so a dodge never leaves an empty bar mid-burst.
function DodgeRules.check(
	now: number,
	lastAt: number?,
	stamina: number,
	exhausted: boolean,
	moving: boolean,
	minAfter: number
): (boolean, string?)
	if DodgeRules.cooldownLeft(now, lastAt) > 0 then
		return false, "cooldown"
	end
	if not moving then
		return false, "still"
	end
	if exhausted or type(stamina) ~= "number" or stamina ~= stamina or stamina - DodgeRules.StaminaCost < minAfter then
		return false, "stamina"
	end
	return true, nil
end

-- The extra distance a dodge adds over plain movement at `speed` (what the anti-cheat's
-- one-second speed window sees if it samples outside the burst).
function DodgeRules.extraDistance(speed: number): number
	return math.max(0, DodgeRules.Distance - speed * DodgeRules.Duration)
end

return table.freeze(DodgeRules)
