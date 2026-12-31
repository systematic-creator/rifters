--!strict
-- Return living hub players to spawn with the same teleport grace as other server moves.
local Players = game:GetService("Players")
local Framework = game:GetService("ServerScriptService"):WaitForChild("Framework")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local HubLayout = require(Shared:WaitForChild("HubLayout"))
local AntiCheat = require(Framework:WaitForChild("AntiCheat"))
local Remotes = require(Framework:WaitForChild("Remotes"))
local Zones = require(Framework:WaitForChild("Zones"))
-- OT-467: Personal Realm pockets sit far outside the hub; the rules give their bounds.
local okRules, realmRules = (pcall :: any)(require, Shared:WaitForChild("PersonalRealmRules"))
local Realm: any = if okRules and type(realmRules) == "table" then realmRules else nil

local HubSafety = {}
local running = false
local HORIZONTAL_LIMIT = 900
local STEP = 0.25

function HubSafety.inVoid(position: Vector3, voidY: number?): boolean
	return position.Y < (voidY or HubLayout.VoidY)
		or math.abs(position.X) > HORIZONTAL_LIMIT
		or math.abs(position.Z) > HORIZONTAL_LIMIT
end

-- OT-467: true only for a player the server records as visiting their own Personal Realm
-- (PersonalRealmService sets `ex_realm_slot` after checking ownership; it is a server attribute)
-- and only while they are inside that pocket's bounds. Anyone else out there is still void.
function HubSafety.inRealm(player: Player, position: Vector3): boolean
	if not Realm or type(Realm.origin) ~= "function" or position.Y < Realm.PocketHeight / 2 then
		return false
	end
	local slot = player:GetAttribute("ex_realm_slot")
	if type(slot) ~= "number" or player:GetAttribute("ex_plot_slot") ~= slot then
		return false
	end
	local x, y, z = Realm.origin(slot)
	return (position - Vector3.new(x, y, z)).Magnitude <= Realm.LeaveRadius
end

function HubSafety.start()
	if running then
		return
	end
	running = true
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local root = Zones.rootOf(player)
				if
					not character
					or not root
					or not HubSafety.inVoid(root.Position)
					or HubSafety.inRealm(player, root.Position)
				then
					continue
				end
				local humanoid = Zones.humanoidOf(player)
				if not humanoid or humanoid.Health <= 0 then
					continue
				end
				local spawn = workspace:FindFirstChild("SpawnLocation")
				local target = if spawn and spawn:IsA("SpawnLocation")
					then spawn.CFrame + Vector3.new(0, spawn.Size.Y * 0.5 + 4, 0)
					else CFrame.new(HubLayout.Spawn.x, HubLayout.Spawn.y + 4.5, HubLayout.Spawn.z)
				AntiCheat.allowTeleport(player)
				character:PivotTo(target)
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero
				Remotes.fire("Message", player, "The void gave you back.")
			end
			task.wait(STEP)
		end
	end)
end

return HubSafety
