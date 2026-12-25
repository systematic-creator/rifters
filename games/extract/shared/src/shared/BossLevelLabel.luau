--!strict
local BossLevelLabel = {}

BossLevelLabel.MaxDistance = 72

function BossLevelLabel.text(name: string, level: unknown): string
	local title = name .. "\nBoss"
	if type(level) == "number" and level >= 1 and level < math.huge and level % 1 == 0 then
		return `{title} · Lv {level}`
	end
	return title
end

function BossLevelLabel.visible(distance: number, knockedOut: unknown, state: unknown): boolean
	return distance <= BossLevelLabel.MaxDistance and knockedOut ~= true and state ~= "knockout" and state ~= "dead"
end

return BossLevelLabel
