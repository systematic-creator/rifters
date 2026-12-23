--!strict
-- Skill XP from play (OT-296, Bible rev 39 D169, rev 42 D174). The one server hook every
-- system calls to raise a persistent skill: a finished container search (Salvaging or
-- Foraging), a credited mob kill (Combat), and later Blacksmith work (Smithing), brewing
-- (Alchemy) and stealth actions (Stealth, OT-293).
--
-- Server only: clients never send XP. Unknown skills are ignored, each award is clamped
-- (SkillLevels.addXp: 0..MaxAward) and a skill never passes its cap. XP is written to the
-- profile's `skills` block (cleaned by Stash.cleanSkills on load) and saved with the
-- profile. Each skill's level reaches the client as a `SkillLevel_<id>` player attribute,
-- and a level-up says so in a message.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SkillLevels = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SkillLevels"))

local ProfileStore = require(script.Parent.ProfileStore)
local Remotes = require(script.Parent.Remotes)

local SkillXp = {}

-- The award sizes and the search skill, for the call sites (SkillLevels holds the rules).
function SkillXp.awards(): { search: number, kill: number }
	return SkillLevels.Awards
end
function SkillXp.searchSkill(containerType: any): string
	return SkillLevels.searchSkill(containerType)
end

-- The attribute that carries a skill's level ("SkillLevel_combat").
function SkillXp.attribute(skillId: string): string
	return "SkillLevel_" .. skillId
end

-- Publishes every skill level from a profile.
function SkillXp.publish(player: Player)
	local profile = ProfileStore.get(player)
	local skills = if type(profile) == "table" then profile.skills else nil
	for id, level in SkillLevels.levels(skills) do
		player:SetAttribute(SkillXp.attribute(id), level)
	end
end

-- Awards `amount` XP in `skillId`. `reason` names the source ("search", "kill" ...) for
-- logs and later analytics. Returns the XP actually added (0 when nothing changed: an
-- unknown skill, no profile yet, a bad amount, or the skill is at its cap).
function SkillXp.award(player: Player, skillId: any, amount: any, reason: string?): number
	if not SkillLevels.isSkill(skillId) then
		return 0
	end
	local profile = ProfileStore.get(player)
	if type(profile) ~= "table" then
		return 0 -- not loaded yet: the award is lost, never queued from a client
	end
	if type(profile.skills) ~= "table" then
		profile.skills = {}
	end
	if player:GetAttribute(SkillXp.attribute("combat")) == nil then
		SkillXp.publish(player) -- the first award in a session publishes every level
	end
	local after, added, before, now = SkillLevels.addXp(profile.skills[skillId], amount)
	if added <= 0 then
		return 0
	end
	profile.skills[skillId] = after
	player:SetAttribute(SkillXp.attribute(skillId), now)
	if now > before then
		local text = `{SkillLevels.Names[skillId]} level {now}!`
		local unlock = SkillLevels.unlocked(skillId, after)
		local newest = unlock[#unlock]
		if newest and newest.level > before then
			text ..= ` Unlocked: {newest.name}.`
		end
		Remotes.fire("Message", player, text)
	end
	local _ = reason
	return added
end

-- Publishes levels as profiles load. Containers and MobLoot start it on first use (the map
-- scripts need no change); a profile that loaded earlier is published by its first award.
local started = false
function SkillXp.start()
	if started then
		return
	end
	started = true
	ProfileStore.onLoaded(function(player: Player)
		SkillXp.publish(player)
	end)
end

return SkillXp
