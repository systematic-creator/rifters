--!strict
-- Floating combat popup rules (OT-284, D81, D96, D169). Pure: no Roblox state and no
-- requires, tested offline. client/CombatPopups.luau draws what these rules allow;
-- server/Melee.luau rolls crits with them. Settings has no popups field yet, so the
-- mode defaults to Full (normalizeMode falls back to it).
--   * Crits: 10 % of landed melee hits at x1.5 damage. The expected lift is
--     0.10 x 0.5 = +5 % average damage, inside the combined damage cap of +15 %
--     (Bible 3.15); range, cooldown and hit rules are untouched, so bosses stay
--     dangerous at every level.
--   * Damage popups are small (18 to 22 px in Full, D96), at most 3 on screen, and
--     hits landing within 0.3 s merge into the popup already showing.
--   * XP popups ("+N XP") show at most 2 stacked. Reduced shows fewer and smaller
--     popups; Off shows none. Crits are marked with the word CRIT (never colour
--     alone) in amber, never red (red is danger only, D96).

export type Mode = "Full" | "Reduced" | "Off"

export type Style = {
	visible: boolean,
	textSize: number,
	maxDamage: number,
	maxXp: number,
}

local PopupRules = {}

PopupRules.CritChance = 0.10
PopupRules.CritMultiplier = 1.5
PopupRules.CombinedDamageCap = 0.15 -- Bible 3.15: damage dealt +15 % from all sources
PopupRules.MergeWindow = 0.3 -- seconds; hits inside it merge (D96)
PopupRules.Lifetime = 0.9 -- seconds a damage popup rises and fades
PopupRules.XpLifetime = 1.6 -- seconds an XP popup stays
PopupRules.RiseStuds = 2.5 -- how far a damage popup rises
PopupRules.MaxDamageFull = 3
PopupRules.MaxDamageReduced = 1
PopupRules.MaxXpFull = 2
PopupRules.MaxXpReduced = 1
PopupRules.DamageSizeFull = 20
PopupRules.CritSizeFull = 26
PopupRules.DamageSizeReduced = 14
PopupRules.CritSizeReduced = 18
PopupRules.XpSizeFull = 18
PopupRules.XpSizeReduced = 14

local function finite(n: any): boolean
	return type(n) == "number" and n == n and math.abs(n) < math.huge
end

-- The mode for a raw setting value; anything unknown is Full (the default until a
-- Popups setting exists in Settings.luau).
function PopupRules.normalizeMode(raw: any): Mode
	if raw == "Reduced" then
		return "Reduced"
	end
	if raw == "Off" then
		return "Off"
	end
	return "Full"
end

-- Is this [0, 1) roll a crit? Rolls outside [0, 1) never crit.
function PopupRules.isCritRoll(roll: any): boolean
	if not finite(roll) then
		return false
	end
	return roll >= 0 and roll < PopupRules.CritChance
end

-- Rolls a crit with `rng` (returns [0, 1), like math.random with no arguments).
function PopupRules.rollCrit(rng: () -> number): boolean
	return PopupRules.isCritRoll(rng())
end

-- Damage after the crit multiplier. A non-positive or malformed base deals 0.
function PopupRules.critDamage(base: any, crit: boolean): number
	if not finite(base) or base <= 0 then
		return 0
	end
	return if crit then base * PopupRules.CritMultiplier else base
end

-- Average damage lift from crits alone: chance x (multiplier - 1) = +5 %.
function PopupRules.expectedUplift(): number
	return PopupRules.CritChance * (PopupRules.CritMultiplier - 1)
end

-- Whole damage shown on a popup, or nil when there is nothing worth showing.
function PopupRules.displayDamage(damage: any): number?
	if not finite(damage) or damage <= 0 then
		return nil
	end
	local whole = math.floor(damage + 0.5)
	return if whole > 0 then whole else nil
end

-- Popup text for a hit: "12", or "CRIT 18" for a crit (the word is the marker, so
-- the popup never relies on colour alone). Nil for a malformed or empty hit.
function PopupRules.damageText(damage: any, crit: boolean): string?
	local whole = PopupRules.displayDamage(damage)
	if whole == nil then
		return nil
	end
	return if crit then `CRIT {whole}` else tostring(whole)
end

-- "+N XP" for an extraction, or nil when no XP was gained.
function PopupRules.xpText(amount: any): string?
	local whole = PopupRules.displayDamage(amount)
	if whole == nil then
		return nil
	end
	return `+{whole} XP`
end

-- The XP an extraction popup shows, from a RaidResult payload { result, value }.
-- Only an extraction gains XP; `value` is the extracted value the server granted
-- XP from (RewardTaper.xp pays `value` at taper 1). Nil otherwise.
function PopupRules.xpFromResult(data: any): number?
	if type(data) ~= "table" or data.result ~= "extracted" then
		return nil
	end
	return PopupRules.displayDamage(data.value)
end

-- The display damage and crit flag on a HitConfirm payload, or nil when the
-- payload predates OT-284 (no damage field: older clients ignore the new fields,
-- and this client shows nothing for a hit it cannot number).
function PopupRules.hitFromConfirm(data: any): (number?, boolean)
	if type(data) ~= "table" then
		return nil, false
	end
	return PopupRules.displayDamage(data.damage), data.crit == true
end

-- How popups look and how many may show in `mode`. Off hides everything.
function PopupRules.style(mode: Mode, crit: boolean): Style
	if mode == "Off" then
		return { visible = false, textSize = 0, maxDamage = 0, maxXp = 0 }
	end
	if mode == "Reduced" then
		return {
			visible = true,
			textSize = if crit then PopupRules.CritSizeReduced else PopupRules.DamageSizeReduced,
			maxDamage = PopupRules.MaxDamageReduced,
			maxXp = PopupRules.MaxXpReduced,
		}
	end
	return {
		visible = true,
		textSize = if crit then PopupRules.CritSizeFull else PopupRules.DamageSizeFull,
		maxDamage = PopupRules.MaxDamageFull,
		maxXp = PopupRules.MaxXpFull,
	}
end

-- May another popup of `kind` ("damage" or "xp") show while `active` are up?
function PopupRules.canShow(active: number, mode: Mode, kind: string): boolean
	local style = PopupRules.style(mode, false)
	local cap = if kind == "xp" then style.maxXp else style.maxDamage
	return style.visible and active >= 0 and active < cap
end

-- Did a hit land inside the merge window of the popup showing since `lastAt`?
function PopupRules.shouldMerge(lastAt: number, now: number): boolean
	return lastAt > 0 and now >= lastAt and now - lastAt <= PopupRules.MergeWindow + 1e-9
end

-- Damage after merging two hits into one popup.
function PopupRules.mergedDamage(a: number, b: number): number
	return a + b
end

return PopupRules
