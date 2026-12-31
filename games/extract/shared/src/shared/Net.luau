--!strict
-- Remote event names shared by server and client. The server creates them (Remotes.luau);
-- clients get them with Net.get(). Server -> client events only carry display data.
-- Client -> server events are requests the server validates; they never carry values.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}

Net.FolderName = "EX_Remotes"

Net.Events = {
	-- server -> client
	"RaidState", -- { phase, endsAt, mapName, theme }
	"Inventory", -- { items, weight, maxWeight, slots, maxSlots, value }
	"ExtractProgress", -- { active, name, progress, remaining }
	"Message", -- text
	"RaidResult", -- { result, value }
	"HubState", -- profile summary for the hub UI
	"SquadState", -- { mapId, mapName, count, cap, secondsLeft } or nil; Drop Select adds phase = "select", leaderId, regionId, riftId (OT-205)
	"OpenPanel", -- panel name
	"KillerChase", -- { active, killer, sound? } to the survivor being hunted (chase music)
	"TutorialState", -- { step, skipped, raidTips, place, target? } onboarding (Tutorial.luau)
	"Settings", -- { buttonScale, hudScale, leftHanded, haptics, showHints } saved player settings
	"HitConfirm", -- { x, y, z, kind = "killer" | "mob" } to the swinging player only (HitFx)
	"QuestState", -- { active, offers, caps } contract display data only (QuestService, OT-137)
	"RiftInfo", -- { rifts = { { id, name, region, x, y, z, state } } } the map's rift points (Rifts, OT-202)
	-- client -> server (requests)
	"EvolutionAction", -- (action: "start" | "tribute") the Convergence (HubEvolution)
	"ToggleFlashlight", -- (on: boolean)
	"Sprint", -- (on: boolean)
	"UseItem", -- (itemId: string) consume, or equip/unequip a weapon
	"Swing", -- () swing the equipped weapon
	"DropItem", -- (itemId: string, count: number)
	"Sell", -- (itemId: string, count: number)
	"Buy", -- (offerId: string, count: number)
	"SetLoadout", -- (itemId: string, count: number)
	"LeaveSquad", -- ()
	"FactionBuy", -- (factionId: string, offerId: string, count: number)
	"FactionSell", -- (factionId: string, itemId: string, count: number)
	"CosmeticEquip", -- (cosmeticId: string) empty clears the equipped beam
	"FactionClaim", -- (factionId: string, questKey: string)
	"TutorialAction", -- (event: string) one of Tutorial.ClientEvents (next, skip, ...)
	"SaveSettings", -- (settings: table) sanitized by Settings.sanitize (one argument: the 4-argument cap)
	"QuestAction", -- ({ action = "accept"|"abandon"|"claim"|"share", id = offerKey }) contracts (QuestService)
	"DropPick", -- ({ kind = "region"|"rift"|"confirm", id = string? }) Drop Select, leader only (HubServer, OT-205)
	"BaseAction", -- ({ action = "salvage", id = itemId | gearUid, count = n }) base actions; salvage only for now (OT-178)
	"Dodge", -- () a dodge burst in the move direction (ClassSkills, OT-286)
	"UseSkill", -- (slot: number) cast the class skill in an active slot, 1..4 (ClassSkills, OT-286)
	"Crouch", -- (on: boolean) crouch on or off (Stealth, OT-293)
	"Vanish", -- () a smoke-step vanish, on a short cooldown (Stealth, OT-293)
	"SetVanishSlot", -- (slot: number) place Vanish in active slot 1..3, or 0 to swap it out (ClassSkills, OT-486)
}

function Net.get(name: string): RemoteEvent
	local folder = ReplicatedStorage:WaitForChild(Net.FolderName)
	return folder:WaitForChild(name) :: RemoteEvent
end

return Net
