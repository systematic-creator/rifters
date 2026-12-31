--!strict
-- Spec 09 §10. Kit slots use character level, separate from trade skill XP.
local ClassKits = require(script.Parent.ClassKits)
local ClassResources = require(script.Parent.ClassResources)

local SkillPreviewModel = {}

export type Preview = {
	id: string,
	name: string,
	description: string,
	resourceCost: string,
	cooldown: string,
	range: string,
	nextUnlock: string,
	icon: { kind: "badge", text: string },
}

local function nextUnlock(kit: ClassKits.Kit, level: number): string
	for index, skill in kit.skills do
		local at = ClassKits.SlotLevels[index]
		if at > level then
			return `Lv {at} · {skill.name}`
		end
	end
	return "All kit skills unlocked"
end

-- Locked skills can still be inspected. Only the milestone depends on level.
function SkillPreviewModel.build(kit: ClassKits.Kit, slot: number, level: number): Preview?
	local skill = kit.skills[slot]
	if not skill then
		return nil
	end

	local family, resource = ClassResources.forClass(kit.id)
	local effect = skill.effect
	local range = "Self"
	if effect.radius then
		range = `{effect.radius} stud radius`
	elseif effect.distance then
		range = `{effect.distance} studs ahead`
	end

	return {
		id = skill.id,
		name = skill.name,
		description = skill.description,
		resourceCost = `{ClassResources.costOf(family, skill)} {resource}`,
		cooldown = `{skill.cooldown}s`,
		range = range,
		nextUnlock = nextUnlock(kit, level),
		icon = { kind = "badge", text = string.sub(skill.name, 1, 1) },
	}
end

return table.freeze(SkillPreviewModel)
