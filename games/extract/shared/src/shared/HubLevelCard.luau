--!strict
local LevelCurve = require(script.Parent.LevelCurve)

local HubLevelCard = {}

-- Keep tracking while muted so enabling popups never replays a gain.
function HubLevelCard.step(previous: number?, snapshot: any, popups: string): (number?, { string }?)
	local level = if type(snapshot) == "table" then snapshot.level else nil
	if type(level) ~= "number" or level % 1 ~= 0 or level < 1 or level > LevelCurve.Cap then
		return previous, nil
	end
	if not previous or level <= previous or popups == "Off" then
		return level, nil
	end

	local points = LevelCurve.statPoints(level, 2).free - LevelCurve.statPoints(previous, 2).free
	local range = if points == 1 then `LV {level}` else `LV {previous} to LV {level}`
	local suffix = if points == 1 then "" else "s"
	local lines = { `Level up! {range}`, `+{points} free stat point{suffix}` }
	local xp = snapshot.xp
	if level == LevelCurve.Cap then
		table.insert(lines, "Max level")
	elseif type(xp) == "number" and xp >= 0 and LevelCurve.level(xp) == level then
		local percent = math.floor(LevelCurve.progress(xp) * 100)
		table.insert(lines, `XP: {percent}% toward LV {level + 1}`)
	end
	return level, lines
end

return HubLevelCard
